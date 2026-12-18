-- Metas de producción: cada vez que el total frito ("Producidos") pasa 100,
-- 1.000, 10.000... baja del techo del local un buñuelo gigante sobre las mesas,
-- llueven buñuelos, sale un letrero grande y el jugador recibe un premio en plata.
-- (Antes había una pila de bolas en el parqueadero; se quitó: todo pasa adentro.)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Balance = require(script.Parent:WaitForChild("Balance")) -- todos los números: Balance.luau
local PREMIO_POR_META = Balance.Economia.PremioPorMeta        -- plata del premio por cada buñuelo de la meta (100 -> 100)

local MASAS = {
	Color3.fromHex("C9711F"), Color3.fromHex("D9822B"), Color3.fromHex("B8641A"), Color3.fromHex("E39A3B"),
}

local DORADO = Color3.fromHex("FFD36B")
local CONTORNO = Color3.fromHex("1E1512")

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

local function letrero(adornee, alto, ancho, altoPx)
	local b = Instance.new("BillboardGui")
	b.Adornee = adornee
	b.Size = UDim2.fromOffset(ancho, altoPx)
	b.StudsOffsetWorldSpace = Vector3.new(0, alto, 0)
	b.LightInfluence = 0
	b.MaxDistance = 250
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = DORADO
	l.Parent = b
	local borde = Instance.new("UIStroke")
	borde.Color = CONTORNO
	borde.Thickness = 3
	borde.Parent = l
	b.Parent = adornee
	return b, l
end

local function bola(tam, color)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(tam, tam, tam)
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

-- La pila de bolas en el parqueadero se veía rara: ya no se arma. Queda solo el
-- punto donde caen las celebraciones de las metas, dentro del local (en el
-- comedor), para que todo pase adentro.
local function montar(jugador, negocio)
	local piso = negocio:WaitForChild("Negocio", 10) and negocio:FindFirstChild("Piso__base", true)
	if not piso then return end
	local montana = Instance.new("Model")
	montana.Name = "Montana"
	local centro = Instance.new("Part")
	centro.Name = "Centro"
	centro.Anchored = true
	centro.CanCollide = false
	centro.CanQuery = false
	centro.CanTouch = false
	centro.Transparency = 1
	centro.Size = Vector3.new(1, 1, 1)
	centro.CFrame = piso.CFrame * CFrame.new(2, piso.Size.Y / 2, -5)
	centro.Parent = montana
	montana.PrimaryPart = centro
	montana.Parent = negocio
	return montana, centro
end

-- metas: buñuelo gigante del cielo + lluvia de buñuelos + premio
local function celebrarMeta(jugador, negocio, meta)
	local montana = negocio:FindFirstChild("Montana")
	local centro = montana and montana:FindFirstChild("Centro")
	if not centro then return end
	local arriba = centro.Position + Vector3.new(0, 11, 0) -- desde el techo del local

	-- 1. el buñuelo gigante cae y rebota
	local gigante = bola(4.5, Color3.fromHex("D9822B"))
	gigante.Name = "BunueloGigante"
	gigante.Material = Enum.Material.SmoothPlastic
	gigante.CFrame = CFrame.new(arriba)
	local brillo = Instance.new("Highlight")
	brillo.FillColor = DORADO
	brillo.FillTransparency = 0.85
	brillo.OutlineColor = Color3.new(1, 1, 1)
	brillo.Parent = gigante
	local luz = Instance.new("PointLight")
	luz.Color = DORADO
	luz.Shadows = false
	luz.Range = 20
	luz.Brightness = 1.5
	luz.Parent = gigante
	gigante.Parent = workspace
	local suelo = centro.Position + Vector3.new(0, 5.5, 0) -- flota sobre las mesas
	local caer = TweenService:Create(gigante, TweenInfo.new(1.1, Enum.EasingStyle.Bounce), { CFrame = CFrame.new(suelo) })
	caer:Play()

	-- 2. lluvia de buñuelos alrededor
	for i = 1, 20 do
		task.delay(i * 0.05, function()
			-- anclados y sin choque: caen rebotando hasta el suelo sin empujar a nadie
			local b = bola(1.1, MASAS[(i % #MASAS) + 1])
			b.CanQuery = false
			local x, z = math.random(-14, 14), math.random(-7, 7)
			local abajo = centro.Position + Vector3.new(x, 0.1, z)
			b.CFrame = CFrame.new(abajo + Vector3.new(0, 9 + math.random(0, 2), 0))
			b.Parent = workspace
			TweenService:Create(b, TweenInfo.new(1 + math.random() * 0.4, Enum.EasingStyle.Bounce), { CFrame = CFrame.new(abajo) }):Play()
			task.delay(3, function()
				TweenService:Create(b, TweenInfo.new(0.4), { Size = Vector3.new(0.1, 0.1, 0.1) }):Play()
			end)
			Debris:AddItem(b, 3.5)
		end)
	end

	-- 3. confeti y letrero grande cuando aterriza
	task.delay(0.6, function()
		local confeti = Instance.new("ParticleEmitter")
		confeti.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("FF5A5A")),
			ColorSequenceKeypoint.new(0.33, DORADO),
			ColorSequenceKeypoint.new(0.66, Color3.fromHex("5AD17A")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("5AB4FF")),
		})
		confeti.Rate = 0
		confeti.Lifetime = NumberRange.new(1.5, 2.5)
		confeti.Speed = NumberRange.new(25, 40)
		confeti.SpreadAngle = Vector2.new(60, 60)
		confeti.EmissionDirection = Enum.NormalId.Top
		confeti.Acceleration = Vector3.new(0, -35, 0)
		confeti.Drag = 1.2
		confeti.Rotation = NumberRange.new(0, 360)
		confeti.RotSpeed = NumberRange.new(-300, 300)
		confeti.Size = NumberSequence.new(0.6)
		confeti.Parent = gigante
		confeti:Emit(120)
		local cartel, texto = letrero(gigante, 4, 420, 90)
		texto.Text = `¡{corto(meta)} BUÑUELOS FRITOS!`
		local escala = Instance.new("UIScale")
		escala.Scale = 0.2
		escala.Parent = texto
		TweenService:Create(escala, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		local premio = meta * PREMIO_POR_META
		jugador:SetAttribute("Plata", (jugador:GetAttribute("Plata") or 0) + premio)
		local _, texto2 = letrero(gigante, 2.5, 260, 44)
		texto2.TextColor3 = Color3.new(1, 1, 1)
		texto2.Text = `+{corto(premio)} de plata`
	end)

	-- 4. el gigante se encoge y se va
	task.delay(4.5, function()
		TweenService:Create(gigante, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = Vector3.new(0.1, 0.1, 0.1) }):Play()
	end)
	Debris:AddItem(gigante, 5.2)
end

local function seguir(jugador)
	local negocio = workspace:WaitForChild("Negocio_" .. jugador.UserId, 30)
	if not negocio then return end
	while jugador.Parent and jugador:GetAttribute("Bunuelos") == nil do task.wait(0.2) end
	if not jugador.Parent then return end
	montar(jugador, negocio)

	-- "Producidos": todo lo que ha frito (sube cuando suben los buñuelos; vender no lo baja)
	jugador:SetAttribute("Producidos", jugador:GetAttribute("Producidos") or 0)
	local anterior = jugador:GetAttribute("Bunuelos") or 0
	local siguiente = 100
	while siguiente <= (jugador:GetAttribute("Producidos") or 0) do siguiente *= 10 end
	jugador:GetAttributeChangedSignal("Bunuelos"):Connect(function()
		local ahora = jugador:GetAttribute("Bunuelos") or 0
		if ahora > anterior then
			local total = (jugador:GetAttribute("Producidos") or 0) + (ahora - anterior)
			jugador:SetAttribute("Producidos", total)
			while total >= siguiente do
				celebrarMeta(jugador, negocio, siguiente)
				siguiente *= 10
			end
		end
		anterior = ahora
	end)
end

Players.PlayerAdded:Connect(seguir)
for _, jugador in Players:GetPlayers() do
	task.spawn(seguir, jugador)
end
