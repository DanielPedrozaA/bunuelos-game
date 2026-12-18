-- Robos y bóveda (primera versión, entre jugadores del mismo servidor).
-- Cualquiera puede entrar al local de otro y mantener "Robar" en su vitrina 3 s.
-- Reglas (docs/diseno.md, Raids y defensa):
--   * Solo se roban buñuelos expuestos: los que la bóveda no protege. La plata y
--     las mejoras nunca.
--   * Tope por robo: 15% de lo expuesto.
--   * Escudo de novato (menos de 1.000 fritos o en el tutorial), escudo de 5 min
--     después de que te roban y 60 s de espera para el ladrón.
--   * Defensa en persona: si el dueño llega a su vitrina mientras le roban, el
--     robo falla y el ladrón paga una multa que va al dueño.
-- El servidor decide todo; el cliente solo ve avisos (Avisos.local.luau).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Balance = require(script.Parent:WaitForChild("Balance")) -- todos los números: Balance.luau
local RB = Balance.Robos
local TOPE = RB.Tope
local ESCUDO = RB.Escudo
local ESPERA_LADRON = RB.EsperaLadron
local NOVATO = RB.Novato
local DEFENSA = RB.Defensa -- studs del dueño a su vitrina para atrapar al ladrón
local MULTA = RB.Multa -- de la plata del ladrón, al dueño, si lo atrapan
local PROTEGE = RB.Protege
local COSTO_BOVEDA = RB.CostosBoveda
local PRECIO = Balance.Economia.PrecioBunuelo

local aviso = Instance.new("RemoteEvent")
aviso.Name = "Aviso"
aviso.Parent = ReplicatedStorage

local function corto(n)
	-- números grandes estilo brainrot (docs/diseno.md): 9.999 · 12,3K · 123K · 4,56M · 7B · 1,2T · 3Qa · 9Qi
	-- La K empieza en 10.000 pero divide entre 1.000. Se corta hacia abajo para no mostrar más de lo que hay.
	-- Esta función está copiada en varios scripts: si la cambias, cámbiala en todos (busca "estilo brainrot").
	n = math.floor(tonumber(n) or 0)
	if n < 0 then return "-" .. corto(-n) end
	for _, u in { { 1e18, "Qi" }, { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K", 1e4 } } do
		if n >= (u[3] or u[1]) then
			local v = n / u[1]
			local s
			if v >= 100 then
				s = string.format("%.0f", math.floor(v))
			elseif v >= 10 then
				s = string.format("%.1f", math.floor(v * 10 + 1e-9) / 10)
			else
				s = string.format("%.2f", math.floor(v * 100 + 1e-9) / 100)
			end
			if s:find("%.") then
				s = s:gsub("0+$", ""):gsub("%.$", "")
			end
			return (s:gsub("%.", ",")) .. u[2]
		end
	end
	local s = string.format("%d", n):reverse():gsub("(%d%d%d)", "%1."):reverse()
	return (s:gsub("^%.", ""))
end

local function avisar(jugador, texto, color)
	aviso:FireClient(jugador, texto, color)
end

local escudoHasta = {} -- jugador -> os.clock()
local ladronEspera = {} -- jugador -> os.clock()
local robando = {} -- dueño -> ladrón

local function protegido(dueno)
	if (dueno:GetAttribute("PasoInicio") or 1) ~= 0 then return "Está aprendiendo, no se le puede robar" end
	if (dueno:GetAttribute("Producidos") or 0) < NOVATO then return "Es novato, todavía no se le puede robar" end
	if (escudoHasta[dueno] or 0) > os.clock() then return "Tiene escudo, intenta más tarde" end
	return nil
end

local function expuestos(dueno)
	local b = dueno:GetAttribute("Bunuelos") or 0
	return math.floor(b * (1 - (PROTEGE[dueno:GetAttribute("Boveda") or 0] or 0)))
end

local function cerca(jugador, parte, distancia)
	local raiz = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart")
	return raiz and (raiz.Position - parte.Position).Magnitude <= distancia
end

-- alarma: luz roja que parpadea sobre la vitrina mientras roban
local function alarma(vitrina, segundos)
	local foco = Instance.new("Part")
	foco.Name = "Alarma"
	foco.Shape = Enum.PartType.Ball
	foco.Size = Vector3.new(1.2, 1.2, 1.2)
	foco.Color = Color3.fromHex("FF2A2A")
	foco.Material = Enum.Material.Neon
	foco.Anchored = true
	foco.CanCollide = false
	foco.CanQuery = false
	foco.CanTouch = false
	foco.CastShadow = false
	foco.CFrame = vitrina.CFrame * CFrame.new(0, vitrina.Size.Y / 2 + 3, 0)
	local luz = Instance.new("PointLight")
	luz.Color = foco.Color
	luz.Range = 20
	luz.Brightness = 3
	luz.Shadows = false
	luz.Parent = foco
	foco.Parent = workspace
	TweenService:Create(luz, TweenInfo.new(0.25, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true), { Brightness = 0 }):Play()
	Debris:AddItem(foco, segundos)
	return foco
end

local function preparar(dueno, negocio)
	local vitrina = negocio:WaitForChild("Negocio", 10) and negocio:FindFirstChild("Vidrio__vitrina", true)
	if not vitrina then return end
	local boton = Instance.new("ProximityPrompt")
	boton.Name = "Robar"
	boton.ActionText = "Robar"
	boton.ObjectText = `Vitrina de {dueno.DisplayName}`
	boton.HoldDuration = 3
	boton.MaxActivationDistance = 10
	boton.RequiresLineOfSight = false
	boton.Style = Enum.ProximityPromptStyle.Default
	boton.Parent = vitrina
	-- el dueño no ve su propio botón (lo esconde Avisos.local.luau por el atributo)
	boton:SetAttribute("NoParaDueno", dueno.UserId)

	local foco
	boton.PromptButtonHoldBegan:Connect(function(ladron)
		if ladron == dueno then return end
		local razon = protegido(dueno)
		if razon then avisar(ladron, razon, "FF8A80") return end
		if robando[dueno] then return end
		robando[dueno] = ladron
		foco = alarma(vitrina, 4)
		avisar(dueno, `¡{ladron.DisplayName} te está robando! ¡Corre a tu vitrina!`, "FF5A5A")
	end)
	boton.PromptButtonHoldEnded:Connect(function(ladron)
		if robando[dueno] == ladron then robando[dueno] = nil end
		if foco then foco:Destroy() foco = nil end
	end)
	boton.Triggered:Connect(function(ladron)
		if robando[dueno] ~= ladron then return end
		robando[dueno] = nil
		if foco then foco:Destroy() foco = nil end
		if ladron == dueno or not dueno.Parent or not ladron.Parent then return end
		if not cerca(ladron, vitrina, 14) then return end
		if (ladronEspera[ladron] or 0) > os.clock() then
			avisar(ladron, "Espera un poco antes de volver a robar", "FF8A80")
			return
		end
		local razon = protegido(dueno)
		if razon then avisar(ladron, razon, "FF8A80") return end
		ladronEspera[ladron] = os.clock() + ESPERA_LADRON

		-- defensa en persona: el dueño llegó a tiempo
		if cerca(dueno, vitrina, DEFENSA) then
			local plata = ladron:GetAttribute("Plata") or 0
			local multa = math.floor(plata * MULTA)
			ladron:SetAttribute("Plata", plata - multa)
			dueno:SetAttribute("Plata", (dueno:GetAttribute("Plata") or 0) + multa)
			avisar(ladron, `¡Te atraparon! Pagas {corto(multa)} de multa`, "FF5A5A")
			avisar(dueno, `¡Atrapaste a {ladron.DisplayName}! +{corto(multa)}`, "7CFF6B")
			return
		end

		local robo = math.floor(expuestos(dueno) * TOPE)
		if robo < 1 then
			avisar(ladron, "La bóveda lo protege todo", "FF8A80")
			return
		end
		dueno:SetAttribute("Bunuelos", math.max(0, (dueno:GetAttribute("Bunuelos") or 0) - robo))
		-- el ladrón los vende de una, al precio de su propia etapa
		local pago = math.floor(robo / (dueno:GetAttribute("MultEtapa") or 1) * PRECIO * (ladron:GetAttribute("MultEtapa") or 1))
		ladron:SetAttribute("Plata", (ladron:GetAttribute("Plata") or 0) + pago)
		escudoHasta[dueno] = os.clock() + ESCUDO
		avisar(ladron, `¡Robaste {corto(robo)} buñuelos! +{corto(pago)}`, "7CFF6B")
		avisar(dueno, `{ladron.DisplayName} te robó {corto(robo)} buñuelos. Tienes escudo 5 min`, "FF8A80")
	end)
end

-- bóveda: caja fuerte al lado de la caja registradora; cada nivel protege más
local function armarBoveda(dueno, negocio)
	-- en la cocina, al fondo a la izquierda junto al estante (no estorba el pasillo)
	local piso = negocio:FindFirstChild("Piso__base", true)
	if not piso then return end
	local base = piso.CFrame * CFrame.new(-19.8, piso.Size.Y / 2, 12) * CFrame.Angles(0, math.rad(-90), 0)
	local modelo = Instance.new("Model")
	modelo.Name = "Boveda"
	local function pieza(nombre, tam, c, color, material)
		local p = Instance.new("Part")
		p.Name = nombre
		p.Size = tam
		p.CFrame = c
		p.Color = color
		p.Material = material or Enum.Material.Metal
		p.Anchored = true
		p.CanCollide = nombre == "Cuerpo"
		p.CanTouch = false
		p.CastShadow = nombre == "Cuerpo"
		p.Parent = modelo
		return p
	end
	local cuerpo = pieza("Cuerpo", Vector3.new(2.6, 3, 2.4), base * CFrame.new(0, 1.5, 0), Color3.fromHex("4A5560"))
	pieza("Puerta", Vector3.new(2, 2.4, 0.15), base * CFrame.new(0, 1.5, -1.25), Color3.fromHex("6B7A88"))
	local rueda = pieza("Rueda", Vector3.new(0.2, 1, 1), base * CFrame.new(0, 1.6, -1.38) * CFrame.Angles(0, math.rad(90), 0),
		Color3.fromHex("FFC83D"), Enum.Material.Foil)
	rueda.Shape = Enum.PartType.Cylinder
	modelo.PrimaryPart = cuerpo
	modelo.Parent = negocio

	local boton = Instance.new("ProximityPrompt")
	boton.Name = "Boveda"
	boton.KeyboardKeyCode = Enum.KeyCode.F
	boton.GamepadKeyCode = Enum.KeyCode.ButtonY
	boton.HoldDuration = 0
	boton.MaxActivationDistance = 10
	boton.RequiresLineOfSight = false
	boton:SetAttribute("SoloDueno", dueno.UserId) -- los demás no lo ven (Avisos.local.luau)
	boton.Parent = cuerpo
	local function refrescar()
		local n = dueno:GetAttribute("Boveda") or 0
		local costo = COSTO_BOVEDA[n + 1]
		local mult = dueno:GetAttribute("MultEtapa") or 1
		boton.ObjectText = `Bóveda: protege {math.floor((PROTEGE[n] or 0) * 100)}%`
		boton.Enabled = costo ~= nil and (dueno:GetAttribute("PasoInicio") or 1) == 0
		dueno:SetAttribute("CostoBoveda", costo and costo * mult) -- Objetivos
		if costo then
			boton.ActionText = `Mejorar ({math.floor(PROTEGE[n + 1] * 100)}%): {corto(costo * mult)}`
		end
		rueda.Color = n >= 3 and Color3.fromHex("7CFF6B") or Color3.fromHex("FFC83D")
	end
	for _, a in { "Boveda", "PasoInicio", "MultEtapa" } do
		dueno:GetAttributeChangedSignal(a):Connect(refrescar)
	end
	refrescar()
	local ultimo = 0
	boton.Triggered:Connect(function(quien)
		if quien ~= dueno or os.clock() - ultimo < 0.5 then return end
		ultimo = os.clock()
		local n = dueno:GetAttribute("Boveda") or 0
		local costo = COSTO_BOVEDA[n + 1]
		if not costo then return end
		costo *= dueno:GetAttribute("MultEtapa") or 1
		local plata = dueno:GetAttribute("Plata") or 0
		if plata < costo then
			avisar(dueno, `Te faltan {corto(costo - plata)}`, "FF8A80")
			return
		end
		dueno:SetAttribute("Plata", plata - costo)
		dueno:SetAttribute("Boveda", n + 1)
		avisar(dueno, `¡Bóveda nivel {n + 1}! Protege el {math.floor(PROTEGE[n + 1] * 100)}% de tus buñuelos`, "FFD36B")
		TweenService:Create(rueda, TweenInfo.new(0.8, Enum.EasingStyle.Back), { CFrame = rueda.CFrame * CFrame.Angles(math.pi, 0, 0) }):Play()
	end)
end

local function seguir(jugador)
	local datos = ServerStorage:WaitForChild("CargarProgreso"):Invoke(jugador)
	jugador:SetAttribute("Boveda", math.clamp(math.floor(datos and tonumber(datos.boveda) or 0), 0, #COSTO_BOVEDA))
	local negocio = workspace:WaitForChild("Negocio_" .. jugador.UserId, 30)
	if not negocio then return end
	preparar(jugador, negocio)
	armarBoveda(jugador, negocio)
end

Players.PlayerAdded:Connect(seguir)
for _, jugador in Players:GetPlayers() do task.spawn(seguir, jugador) end
Players.PlayerRemoving:Connect(function(jugador)
	escudoHasta[jugador] = nil
	ladronEspera[jugador] = nil
	robando[jugador] = nil
end)
