-- Pistas del primer minuto. Lee el atributo "PasoInicio" que pone el servidor (Inicio.legacy.luau).
-- Una sola pista corta en el centro de abajo, junto a la acción; nada de pop-ups.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local jugador = Players.LocalPlayer

local CONTORNO = Color3.fromHex("1E1512")
local FREIR, CLIENTE, META = 1, 2, 3

local gui = Instance.new("ScreenGui")
gui.Name = "Inicio"
gui.ResetOnSpawn = false
gui.Parent = jugador:WaitForChild("PlayerGui")

local function etiqueta(props, padre)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	for k, v in props do l[k] = v end
	local borde = Instance.new("UIStroke")
	borde.Color = CONTORNO
	borde.Thickness = 2.5
	borde.Parent = l
	l.Parent = padre
	return l
end

-- pista: texto grande y corto, centrado, encima del botón de la freidora
local pista = etiqueta({
	Name = "Pista",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -160),
	Size = UDim2.fromOffset(420, 44),
	Visible = false,
}, gui)
local escalaPista = Instance.new("UIScale")
escalaPista.Parent = pista

-- barra de meta: cuánto falta para la siguiente freidora
local meta = Instance.new("Frame")
meta.Name = "Meta"
meta.AnchorPoint = Vector2.new(0.5, 1)
meta.Position = UDim2.new(0.5, 0, 1, -150)
meta.Size = UDim2.fromOffset(300, 30)
meta.BackgroundColor3 = Color3.fromHex("3A2A20")
meta.Visible = false
meta.Parent = gui
Instance.new("UICorner", meta).CornerRadius = UDim.new(1, 0)
local bordeMeta = Instance.new("UIStroke")
bordeMeta.Color = CONTORNO
bordeMeta.Thickness = 3
bordeMeta.Parent = meta
local relleno = Instance.new("Frame")
relleno.BackgroundColor3 = Color3.fromHex("F5B83D")
relleno.Size = UDim2.fromScale(0, 1)
relleno.Parent = meta
Instance.new("UICorner", relleno).CornerRadius = UDim.new(1, 0)
local textoMeta = etiqueta({
	Size = UDim2.new(1, -16, 1, -6),
	Position = UDim2.fromOffset(8, 3),
	ZIndex = 2,
}, meta)

-- turbo: una ficha pequeña con la cuenta regresiva, debajo de los contadores
local turbo = etiqueta({
	Name = "Turbo",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 110),
	Size = UDim2.fromOffset(150, 30),
	TextColor3 = Color3.fromHex("FFD36B"),
	Visible = false,
}, gui)

-- anuncio grande y breve del regalo (se va solo, no hay que cerrarlo)
local regalo = etiqueta({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.38),
	Size = UDim2.fromOffset(460, 70),
	TextColor3 = Color3.fromHex("FFD36B"),
	Text = "¡REGALO! ACEITE TURBO x2",
	Visible = false,
}, gui)
local escalaRegalo = Instance.new("UIScale")
escalaRegalo.Parent = regalo

local function latido(escala)
	escala.Scale = 1.25
	TweenService:Create(escala, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

local function formatear(n)
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", ""))
end

local ultimoPaso = nil
local function refrescar()
	local paso = jugador:GetAttribute("PasoInicio")
	local plata = jugador:GetAttribute("Plata") or 0
	local costo = jugador:GetAttribute("CostoFreidora")

	if paso == FREIR then
		pista.Text = "¡Toca la freidora y fríe!"
	elseif paso == CLIENTE then
		pista.Text = "¡Ahí viene tu primer cliente!"
	end
	pista.Visible = paso == FREIR or paso == CLIENTE
	if paso ~= ultimoPaso and pista.Visible then latido(escalaPista) end

	-- la meta se ve desde la primera venta y hasta comprar la segunda freidora
	meta.Visible = paso == META and typeof(costo) == "number" and costo > 0
	if meta.Visible then
		-- la barra arranca con algo ganado para que no se sienta lejos
		local avance = math.clamp(plata / costo, 0, 1)
		relleno.Size = UDim2.fromScale(math.max(avance, 0.08), 1)
		if plata >= costo then
			textoMeta.Text = "¡Ya te alcanza otra freidora!"
		else
			textoMeta.Text = `Otra freidora: {formatear(plata)} / {formatear(costo)}`
		end
	end
	ultimoPaso = paso
end

for _, atributo in { "PasoInicio", "Plata", "CostoFreidora" } do
	jugador:GetAttributeChangedSignal(atributo):Connect(refrescar)
end
refrescar()

jugador:GetAttributeChangedSignal("TurboHasta"):Connect(function()
	regalo.Visible = true
	latido(escalaRegalo)
	task.delay(2.5, function() regalo.Visible = false end)
end)

-- cuenta regresiva del turbo
task.spawn(function()
	while true do
		local hasta = jugador:GetAttribute("TurboHasta")
		local queda = typeof(hasta) == "number" and hasta - os.time() or 0
		-- os.time del cliente puede diferir unos segundos del servidor; es solo para mostrar
		turbo.Visible = queda > 0
		if queda > 0 then
			turbo.Text = string.format("TURBO x2  %d:%02d", queda // 60, queda % 60)
		end
		task.wait(0.5)
	end
end)
