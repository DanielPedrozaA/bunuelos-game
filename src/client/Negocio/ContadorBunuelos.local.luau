-- Contador de buñuelos arriba en la pantalla: un buñuelo dibujado con UI y la cantidad.
-- Lee el atributo "Bunuelos" del jugador, que pone el servidor (CopiasNegocio).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local jugador = Players.LocalPlayer

local CAFE_OSCURO = Color3.fromHex("4A2E22")
local CREMA = Color3.fromHex("FFF1C9")

local function nuevo(clase, props, padre)
	local obj = Instance.new(clase)
	for k, v in props do
		obj[k] = v
	end
	obj.Parent = padre
	return obj
end

local gui = nuevo("ScreenGui", {
	Name = "ContadorBunuelos",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, jugador:WaitForChild("PlayerGui"))

-- pastilla de fondo
local pastilla = nuevo("Frame", {
	Name = "Pastilla",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(0, 64),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = CAFE_OSCURO,
	BackgroundTransparency = 0.15,
}, gui)
nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, pastilla)
nuevo("UIStroke", { Color = Color3.fromHex("D9A441"), Thickness = 3 }, pastilla)
nuevo("UIPadding", {
	PaddingLeft = UDim.new(0, 6),
	PaddingRight = UDim.new(0, 22),
}, pastilla)
nuevo("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, 12),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, pastilla)
local escala = nuevo("UIScale", { Scale = 1 }, pastilla)

-- el "logo": un buñuelo redondo, dorado y tostado
local bunuelo = nuevo("Frame", {
	Name = "Bunuelo",
	LayoutOrder = 1,
	Size = UDim2.fromOffset(54, 54),
	BackgroundColor3 = Color3.new(1, 1, 1),
}, pastilla)
nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, bunuelo)
nuevo("UIStroke", { Color = Color3.fromHex("7A3E12"), Thickness = 2.5 }, bunuelo)
nuevo("UIGradient", {
	Rotation = 45,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("F2B54A")),
		ColorSequenceKeypoint.new(0.55, Color3.fromHex("C9711F")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("8A4614")),
	}),
}, bunuelo)
-- puntitos de la corteza
for _, punto in {
	{ 0.30, 0.62, 7 }, { 0.62, 0.70, 6 }, { 0.68, 0.38, 5 }, { 0.42, 0.40, 4 }, { 0.50, 0.82, 4 },
} do
	local p = nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(punto[1], punto[2]),
		Size = UDim2.fromOffset(punto[3], punto[3]),
		BackgroundColor3 = Color3.fromHex("A5561A"),
		BackgroundTransparency = 0.2,
	}, bunuelo)
	nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, p)
end
-- brillo de aceite
local brillo = nuevo("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.33, 0.28),
	Size = UDim2.fromOffset(14, 9),
	Rotation = -35,
	BackgroundColor3 = CREMA,
	BackgroundTransparency = 0.3,
}, bunuelo)
nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, brillo)

-- cantidad y etiqueta
local textos = nuevo("Frame", {
	Name = "Textos",
	LayoutOrder = 2,
	Size = UDim2.fromOffset(0, 54),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundTransparency = 1,
}, pastilla)
nuevo("UIListLayout", {
	FillDirection = Enum.FillDirection.Vertical,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
}, textos)
local cantidad = nuevo("TextLabel", {
	Name = "Cantidad",
	LayoutOrder = 1,
	Size = UDim2.fromOffset(0, 32),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	TextSize = 32,
	TextColor3 = Color3.new(1, 1, 1),
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "0",
}, textos)
nuevo("UIStroke", { Color = Color3.fromHex("2A1A12"), Thickness = 2 }, cantidad)
nuevo("TextLabel", {
	Name = "Etiqueta",
	LayoutOrder = 2,
	Size = UDim2.fromOffset(0, 16),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextColor3 = CREMA,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "BUÑUELOS",
}, textos)

-- 12345 -> "12.345"
local function formatear(n)
	local s = tostring(math.floor(n))
	local con = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	return (con:gsub("^%.", ""))
end

local mostrado = 0
local animacion = 0

local function actualizar(animar)
	local valor = jugador:GetAttribute("Bunuelos")
	local objetivo = typeof(valor) == "number" and valor or 0
	animacion += 1
	local mia = animacion
	if not animar or objetivo == mostrado then
		mostrado = objetivo
		cantidad.Text = formatear(objetivo)
		return
	end
	if objetivo > mostrado then
		-- pequeño salto cuando suben
		escala.Scale = 1.15
		TweenService:Create(escala, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	-- el numero cuenta hasta el nuevo valor
	local desde, inicio, duracion = mostrado, os.clock(), 0.4
	task.spawn(function()
		while mia == animacion do
			local t = math.min((os.clock() - inicio) / duracion, 1)
			mostrado = desde + (objetivo - desde) * t
			cantidad.Text = formatear(mostrado + 0.5)
			if t >= 1 then
				mostrado = objetivo
				break
			end
			task.wait()
		end
	end)
end

actualizar(false)
jugador:GetAttributeChangedSignal("Bunuelos"):Connect(function()
	actualizar(true)
end)
