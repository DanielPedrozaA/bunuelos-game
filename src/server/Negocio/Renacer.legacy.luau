-- Renacer: con suficiente plata el jugador pasa a la siguiente etapa (Puesto →
-- Panadería → Fábrica → ...). Empieza de nuevo con una paila de barro, pero todo
-- lo que fríe y vende vale x1000 por etapa. La montaña y el total frito se quedan.
-- El servidor decide si alcanza y qué se reinicia; el cliente solo pide.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Debris = game:GetService("Debris")

local ETAPAS = { "El puesto", "Panadería", "Fábrica", "Mega fábrica", "Ciudad buñuelo", "El espacio" }
local Balance = require(script.Parent:WaitForChild("Balance")) -- todos los números: Balance.luau
local BASE = Balance.Renacer.Base -- plata para salir de la etapa 1
local SALTO = Balance.Renacer.Salto  -- cada etapa multiplica la producción y el precio para renacer

local pedir = Instance.new("RemoteEvent")
pedir.Name = "Renacer"
pedir.Parent = ReplicatedStorage

-- avisa a Banda y Caja para que se reinicien
local renacio = Instance.new("BindableEvent")
renacio.Name = "Renacio"
renacio.Parent = ServerStorage

local function nombreEtapa(n)
	return ETAPAS[n] or `Galaxia {n - #ETAPAS}`
end

local function costo(etapa)
	return BASE * SALTO ^ (etapa - 1)
end

local function ponerEtapa(jugador, etapa)
	jugador:SetAttribute("Etapa", etapa)
	jugador:SetAttribute("MultEtapa", SALTO ^ (etapa - 1))
	jugador:SetAttribute("NombreEtapa", nombreEtapa(etapa))
	jugador:SetAttribute("SiguienteEtapa", nombreEtapa(etapa + 1))
	jugador:SetAttribute("CostoRenacer", costo(etapa)) -- el cliente muestra el botón cuando alcanza
end

local function celebrar(jugador, etapa)
	local negocio = workspace:FindFirstChild("Negocio_" .. jugador.UserId)
	local raiz = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart")
	if not negocio or not raiz then return end
	local centro = Instance.new("Part")
	centro.Anchored = true
	centro.CanCollide = false
	centro.CanQuery = false
	centro.CanTouch = false
	centro.Transparency = 1
	centro.Size = Vector3.new(1, 1, 1)
	centro.CFrame = raiz.CFrame
	centro.Parent = workspace
	local confeti = Instance.new("ParticleEmitter")
	confeti.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	confeti.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("FF5A5A")),
		ColorSequenceKeypoint.new(0.33, Color3.fromHex("FFD36B")),
		ColorSequenceKeypoint.new(0.66, Color3.fromHex("5AB4FF")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("C77DFF")),
	})
	confeti.Rate = 0
	confeti.Lifetime = NumberRange.new(1, 2)
	confeti.Speed = NumberRange.new(15, 30)
	confeti.SpreadAngle = Vector2.new(180, 180)
	confeti.Size = NumberSequence.new(1, 0)
	confeti.Parent = centro
	confeti:Emit(200)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(420, 120)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 7, 0)
	gui.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.fromHex("FFD36B")
	t.Text = `¡ETAPA {etapa}!\n{string.upper(nombreEtapa(etapa))}`
	local borde = Instance.new("UIStroke")
	borde.Thickness = 4
	borde.Color = Color3.fromHex("1E1512")
	borde.Parent = t
	t.Parent = gui
	gui.Parent = centro
	Debris:AddItem(centro, 4)
end

local ultimo = {}
pedir.OnServerEvent:Connect(function(jugador)
	if os.clock() - (ultimo[jugador] or 0) < 2 then return end
	ultimo[jugador] = os.clock()
	if (jugador:GetAttribute("PasoInicio") or 1) ~= 0 then return end
	local etapa = jugador:GetAttribute("Etapa") or 1
	local plata = jugador:GetAttribute("Plata")
	if typeof(plata) ~= "number" or plata < costo(etapa) then return end

	-- reiniciar: plata, buñuelos, freidoras (vuelve la paila de barro), banda y caja
	etapa += 1
	ponerEtapa(jugador, etapa)
	jugador:SetAttribute("Plata", 0)
	jugador:SetAttribute("Caja", 0)
	jugador:SetAttribute("Bunuelos", 12)
	local negocio = workspace:FindFirstChild("Negocio_" .. jugador.UserId)
	local carpeta = negocio and negocio:FindFirstChild("Freidoras")
	if carpeta then carpeta:ClearAllChildren() end
	jugador:SetAttribute("FreidorasGuardadas", nil) -- la bodega también empieza vacía
	ServerStorage:WaitForChild("FreidoraInicial"):Invoke(jugador)
	renacio:Fire(jugador)
	celebrar(jugador, etapa)
end)

local function seguir(jugador)
	local datos = ServerStorage:WaitForChild("CargarProgreso"):Invoke(jugador)
	ponerEtapa(jugador, math.max(1, math.floor(datos and tonumber(datos.etapa) or 1)))
end

Players.PlayerAdded:Connect(seguir)
for _, jugador in Players:GetPlayers() do task.spawn(seguir, jugador) end
Players.PlayerRemoving:Connect(function(jugador) ultimo[jugador] = nil end)
