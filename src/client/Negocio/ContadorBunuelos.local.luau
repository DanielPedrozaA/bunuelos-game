-- Contadores de arriba en la pantalla: plata y buñuelos, cada uno en una barra con su icono.
-- Leen los atributos "Plata" y "Bunuelos" del jugador, que pone el servidor (CopiasNegocio).
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local jugador = Players.LocalPlayer

local CREMA = Color3.fromHex("FFF1C9")
local CONTORNO = Color3.fromHex("1E1512")

local function nuevo(clase, props, padre)
	local obj = Instance.new(clase)
	for k, v in props do
		obj[k] = v
	end
	obj.Parent = padre
	return obj
end

local function degradado(arriba, abajo, rotacion)
	return {
		Rotation = rotacion,
		Color = ColorSequence.new(Color3.fromHex(arriba), Color3.fromHex(abajo)),
	}
end

local gui = nuevo("ScreenGui", {
	Name = "Contadores",
	ResetOnSpawn = false,
	IgnoreGuiInset = true, -- que pueda llegar hasta el borde de arriba
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, jugador:WaitForChild("PlayerGui"))

local columna = nuevo("Frame", {
	Name = "Columna",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 22),
	Size = UDim2.fromOffset(0, 0),
	AutomaticSize = Enum.AutomaticSize.XY,
	BackgroundTransparency = 1,
}, gui)
nuevo("UIListLayout", {
	Padding = UDim.new(0, 4),
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
	SortOrder = Enum.SortOrder.LayoutOrder,
}, columna)

-- la lista de jugadores de Roblox ocupa esta esquina; cada quien tiene su negocio, no hace falta
task.spawn(function()
	for _ = 1, 10 do
		if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.PlayerList, false) then
			break
		end
		task.wait(0.5)
	end
end)
nuevo("UIScale", { Scale = 0.7 }, columna) -- tamaño de todo el conjunto

-- iconos (redondos, 56 x 56) -------------------------------------------------

local function iconoPlata(padre)
	local anillo = nuevo("Frame", {
		Name = "Icono",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(56, 56),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 2,
	}, padre)
	nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, anillo)
	nuevo("UIStroke", { Color = Color3.fromHex("8A5A14"), Thickness = 3 }, anillo)
	nuevo("UIGradient", degradado("F5CB5C", "C8902A", 45), anillo)
	-- remaches del borde
	for i = 0, 11 do
		local a = math.rad(i * 30)
		local r = nuevo("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + 0.4 * math.cos(a), 0.5 + 0.4 * math.sin(a)),
			Size = UDim2.fromOffset(4, 4),
			BackgroundColor3 = Color3.fromHex("9A6A18"),
			ZIndex = 2,
		}, anillo)
		nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, r)
	end
	-- moneda de plata
	local centro = nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.64, 0.64),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
	}, anillo)
	nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, centro)
	nuevo("UIStroke", { Color = Color3.fromHex("9AA0A6"), Thickness = 2 }, centro)
	nuevo("UIGradient", degradado("FFFFFF", "B9BFC6", 45), centro)
	for _, y in { 0.36, 0.60 } do
		nuevo("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, y),
			Size = UDim2.fromScale(1, 0.4),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			Text = "~",
			TextSize = 24,
			TextColor3 = Color3.fromHex("8C939A"),
			ZIndex = 4,
		}, centro)
	end
	local brillo = nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.34, 0.26),
		Size = UDim2.fromOffset(12, 7),
		Rotation = -35,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.3,
		ZIndex = 4,
	}, centro)
	nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, brillo)
	return anillo
end

local function iconoBunuelo(padre)
	local bunuelo = nuevo("Frame", {
		Name = "Icono",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(56, 56),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 2,
	}, padre)
	nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, bunuelo)
	nuevo("UIStroke", { Color = Color3.fromHex("8A4614"), Thickness = 3.5 }, bunuelo)
	nuevo("UIGradient", degradado("F5A552", "C9631F", 45), bunuelo)
	-- puntitos de la corteza
	for _, punto in {
		{ 0.30, 0.64, 8 }, { 0.62, 0.72, 7 }, { 0.70, 0.40, 6 },
		{ 0.46, 0.44, 5 }, { 0.50, 0.84, 5 }, { 0.80, 0.62, 4 },
	} do
		local p = nuevo("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(punto[1], punto[2]),
			Size = UDim2.fromOffset(punto[3], punto[3]),
			BackgroundColor3 = Color3.fromHex("F7C48A"),
			BackgroundTransparency = 0.25,
			ZIndex = 3,
		}, bunuelo)
		nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, p)
	end
	local brillo = nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.36, 0.26),
		Size = UDim2.fromOffset(16, 10),
		Rotation = -35,
		BackgroundColor3 = CREMA,
		BackgroundTransparency = 0.35,
		ZIndex = 3,
	}, bunuelo)
	nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, brillo)
	return bunuelo
end

-- barra con valor a la derecha e icono encima de su extremo ------------------

local function crearFila(orden, colorArriba, colorAbajo, crearIcono)
	local fila = nuevo("Frame", {
		LayoutOrder = orden,
		Size = UDim2.fromOffset(230, 56),
		BackgroundTransparency = 1,
	}, columna)
	local barra = nuevo("Frame", {
		Name = "Barra",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, -28, 0, 38),
		BackgroundColor3 = Color3.new(1, 1, 1),
	}, fila)
	nuevo("UICorner", { CornerRadius = UDim.new(0, 14) }, barra)
	nuevo("UIStroke", { Color = CONTORNO, Thickness = 3 }, barra)
	nuevo("UIGradient", degradado(colorArriba, colorAbajo, 90), barra)
	local reflejo = nuevo("Frame", {
		Position = UDim2.new(0, 10, 0, 4),
		Size = UDim2.new(1, -40, 0, 5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.78,
	}, barra)
	nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, reflejo)

	local valor = nuevo("TextLabel", {
		Name = "Valor",
		Size = UDim2.new(1, -40, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextSize = 26,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "0",
	}, barra)
	nuevo("UIStroke", { Color = CONTORNO, Thickness = 2.5 }, valor)

	local icono = crearIcono(fila)
	local escala = nuevo("UIScale", { Scale = 1 }, icono)
	return valor, escala
end

local function formatear(n)
	-- números grandes estilo brainrot (docs/diseno.md): 9.999 · 12,3K · 123K · 4,56M · 7B · 1,2T · 3Qa · 9Qi
	-- La K empieza en 10.000 pero divide entre 1.000. Se corta hacia abajo para no mostrar más de lo que hay.
	-- Esta función está copiada en varios scripts: si la cambias, cámbiala en todos (busca "estilo brainrot").
	n = math.floor(tonumber(n) or 0)
	if n < 0 then return "-" .. formatear(-n) end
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

-- muestra el atributo del jugador y lo anima cuando cambia
local function conectar(atributo, etiqueta, escala)
	local mostrado = 0
	local animacion = 0

	local function actualizar(animar)
		local valor = jugador:GetAttribute(atributo)
		local objetivo = typeof(valor) == "number" and valor or 0
		animacion += 1
		local mia = animacion
		if not animar or objetivo == mostrado then
			mostrado = objetivo
			etiqueta.Text = formatear(objetivo)
			return
		end
		if objetivo > mostrado then
			-- pequeño salto del icono cuando suben
			escala.Scale = 1.15
			TweenService:Create(escala, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		-- el numero cuenta hasta el nuevo valor
		local desde, inicio, duracion = mostrado, os.clock(), 0.4
		task.spawn(function()
			while mia == animacion do
				local t = math.min((os.clock() - inicio) / duracion, 1)
				mostrado = desde + (objetivo - desde) * t
				etiqueta.Text = formatear(mostrado + 0.5)
				if t >= 1 then
					mostrado = objetivo
					break
				end
				task.wait()
			end
		end)
	end

	actualizar(false)
	jugador:GetAttributeChangedSignal(atributo):Connect(function()
		actualizar(true)
	end)
end

local plataValor, plataEscala = crearFila(1, "4F5E60", "2E3A3C", iconoPlata)
local bunuelosValor, bunuelosEscala = crearFila(2, "7A4A24", "4F2E14", iconoBunuelo)
conectar("Plata", plataValor, plataEscala)
conectar("Bunuelos", bunuelosValor, bunuelosEscala)
