-- El libro de la tienda: el menú del juego. Un libro abierto con tapa roja, hojas de
-- papel y cinco pestañas de colores a la derecha (Tienda, Mejoras, Equipo, Metas, Bóveda).
-- Al cambiar de pestaña la hoja se dobla como papel: se parte en tiras, cada tira gira y
-- la sombra cambia con la curva. También se puede arrastrar la esquina de la hoja.
-- Se abre con el botón de la izquierda, con B o con Select (control).
-- Comprar y mejorar freidoras se hace aquí: el libro pide por RemoteEvent y el servidor valida y cobra.
-- Solo lee atributos del jugador: nunca suma plata ni compra por su cuenta.
-- Páginas y dibujos basados en el paquete LibroTienda (Muebles y Estilos quedan "muy pronto").
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local jugador = Players.LocalPlayer
local catalogo = ReplicatedStorage:WaitForChild("CatalogoFreidoras")
local colocarRemoto = ReplicatedStorage:WaitForChild("ColocarFreidora")
local mejorarRemoto = ReplicatedStorage:WaitForChild("MejorarFreidora")
local MAXIMO = catalogo:GetAttribute("Maximo") or 5
local SEGUNDOS = catalogo:GetAttribute("Segundos") or 5

local TINTA = Color3.fromHex("3A2210")
local PAPEL = Color3.fromHex("F6E6C2")
local CREMA = Color3.fromHex("FFF6E0")

-- sonidos: faltan los audios (subir assets pide permiso). Con el id vacío no suena nada.
local SONIDO_HOJA = ""
local SONIDO_TOC = ""

local function nuevo(clase, props, padre)
	local o = Instance.new(clase)
	for k, v in props do
		o[k] = v
	end
	o.Parent = padre
	return o
end

local function redondear(padre, radio)
	return nuevo("UICorner", { CornerRadius = UDim.new(0, radio) }, padre)
end

local function borde(padre, color, grosor)
	return nuevo("UIStroke", { Color = color, Thickness = grosor, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, padre)
end

local function attr(nombre, defecto)
	local v = jugador:GetAttribute(nombre)
	if v == nil then return defecto end
	return v
end

-- pantalla limpia: solo el juego (el logo y el menú de Roblox no se pueden quitar)
task.spawn(function()
	for _ = 1, 10 do
		local todo = true
		for _, tipo in { Enum.CoreGuiType.Chat, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health,
			Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.PlayerList } do
			if not pcall(StarterGui.SetCoreGuiEnabled, StarterGui, tipo, false) then todo = false end
		end
		if todo then break end
		task.wait(0.5)
	end
end)

local gui = nuevo("ScreenGui", {
	Name = "Libro",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 20,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, jugador:WaitForChild("PlayerGui"))

-- botón de la libreta (a la izquierda): moneda dorada con un libro morado, el nombre
-- debajo y una teclita en la esquina que dice con qué se abre ------------------------

local function degradado(arriba, abajo, rotacion)
	return {
		Rotation = rotacion,
		Color = ColorSequence.new(Color3.fromHex(arriba), Color3.fromHex(abajo)),
	}
end

local abrirBoton = nuevo("TextButton", {
	Name = "Abrir",
	Position = UDim2.new(0, 14, 0, 84),
	Size = UDim2.fromOffset(72, 94),
	BackgroundTransparency = 1,
	AutoButtonColor = false,
	Text = "",
	Visible = false,
}, gui)

local aro = nuevo("Frame", {
	Name = "Moneda",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromOffset(68, 68),
	BackgroundColor3 = Color3.new(1, 1, 1),
}, abrirBoton)
nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, aro)
nuevo("UIStroke", { Color = Color3.fromHex("9A5A12"), Thickness = 3 }, aro)
nuevo("UIGradient", degradado("FFD84A", "F2A81D", 90), aro)
local interior = nuevo("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.8, 0.8),
	BackgroundColor3 = Color3.new(1, 1, 1),
}, aro)
nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, interior)
nuevo("UIStroke", { Color = Color3.fromHex("E09A14"), Thickness = 2 }, interior)
nuevo("UIGradient", degradado("F5B220", "FFD84A", 90), interior)

-- el libro: páginas que asoman por la derecha y abajo, tapa morada encima
local iconoLibro = nuevo("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(34, 40),
	Rotation = 14,
	BackgroundTransparency = 1,
}, aro)
nuevo("UIScale", { Scale = 1.3 }, iconoLibro)
local paginasIcono = nuevo("Frame", {
	Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(28, 34), BackgroundColor3 = Color3.fromHex("FFF3D6"),
}, iconoLibro)
nuevo("UICorner", { CornerRadius = UDim.new(0, 5) }, paginasIcono)
nuevo("UIStroke", { Color = Color3.fromHex("2E0F35"), Thickness = 1.5 }, paginasIcono)
local tapa = nuevo("Frame", {
	Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(28, 34), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2,
}, iconoLibro)
nuevo("UICorner", { CornerRadius = UDim.new(0, 5) }, tapa)
nuevo("UIStroke", { Color = Color3.fromHex("2E0F35"), Thickness = 2 }, tapa)
nuevo("UIGradient", degradado("8E3E9A", "4E1A58", 70), tapa)
local brilloTapa = nuevo("Frame", {
	Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(10, 6), BackgroundColor3 = Color3.fromHex("D9A6E2"),
	BackgroundTransparency = 0.45, ZIndex = 3,
}, tapa)
nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, brilloTapa)

local nombreBoton = nuevo("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 72),
	Size = UDim2.new(1, 0, 0, 20),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "Libro",
	TextSize = 17,
	TextColor3 = Color3.new(1, 1, 1),
}, abrirBoton)
nuevo("UIStroke", { Color = Color3.fromHex("1E1512"), Thickness = 2 }, nombreBoton)

-- teclita en la esquina de abajo: con qué se abre (no sale en celular)
local teclita = nuevo("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.88, 0.86),
	Size = UDim2.fromOffset(26, 26),
	BackgroundColor3 = CREMA,
	ZIndex = 6,
}, aro)
nuevo("UICorner", { CornerRadius = UDim.new(0, 7) }, teclita)
nuevo("UIStroke", { Color = Color3.fromHex("1E1512"), Thickness = 2.5 }, teclita)
local letraTecla = nuevo("TextLabel", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "B",
	TextSize = 17,
	TextColor3 = Color3.fromHex("1E1512"),
	ZIndex = 7,
}, teclita)

local function pintarTecla()
	local tipo = UserInputService.PreferredInput
	if tipo == Enum.PreferredInput.KeyboardAndMouse then
		letraTecla.Text = UserInputService:GetStringForKeyCode(Enum.KeyCode.B)
		letraTecla.TextSize = 17
		teclita.Size = UDim2.fromOffset(26, 26)
		teclita.Visible = true
	elseif tipo == Enum.PreferredInput.Gamepad then
		letraTecla.Text = "Sel"
		letraTecla.TextSize = 13
		teclita.Size = UDim2.fromOffset(34, 26)
		teclita.Visible = true
	else
		teclita.Visible = false
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(pintarTecla)
pintarTecla()

local escalaAbrir = nuevo("UIScale", { Scale = 1 }, abrirBoton)

-- el libro ------------------------------------------------------------------------

local ANCHO_ESCENA, ALTO_ESCENA = 1010, 660
local ANCHO_PAG, ALTO_PAG = 450, 540 -- cada página
local LIBRO_X, LIBRO_Y = 20, 84 -- esquina del libro dentro de la escena
local TIRAS = 8 -- en cuántas tiras se parte la hoja que gira
local ANCHO_TIRA = ANCHO_PAG / TIRAS

local PESTANAS = {
	{ id = "negocio", nombre = "NEGOCIO", icono = "🏪", color = Color3.fromHex("FF5A5F") },
	{ id = "freidoras", nombre = "FREIDORAS", icono = "🍳", color = Color3.fromHex("FF9A1F") },
	{ id = "muebles", nombre = "MUEBLES", icono = "🪑", color = Color3.fromHex("27C4B0") },
	{ id = "estilos", nombre = "ESTILOS", icono = "🎨", color = Color3.fromHex("7B61FF") },
	{ id = "metas", nombre = "METAS", icono = "⭐", color = Color3.fromHex("3D9BFF") },
	{ id = "cuentas", nombre = "CUENTAS", icono = "📒", color = Color3.fromHex("4CD964") },
}
local N = #PESTANAS
local abierto, girando, objetivo = false, false, 1
local irA, refrescar, num, firmaActual
local firma = ""
local binds = {}
local arrastre = nil

local function disponible()
	return true -- el botón se ve siempre (antes aparecía al terminar el tutorial)
end

local function menosAnimacion()
	if jugador:GetAttribute("MenosAnimacion") == true then return true end
	local ok, v = pcall(function()
		return UserSettings():GetService("UserGameSettings").ReducedMotion
	end)
	return ok and v == true
end

local function sonar(id, volumen)
	if id == "" then return end
	local s = nuevo("Sound", { SoundId = id, Volume = volumen }, gui)
	s:Play()
	Debris:AddItem(s, 3)
end

local fondo = nuevo("TextButton", {
	Name = "Fondo",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.45,
	AutoButtonColor = false,
	Text = "",
	Visible = false,
	Modal = true, -- suelta el cursor mientras el libro está abierto (la cámara lo bloquea en primera persona)
}, gui)

-- la escena mide siempre 1010x660 y se escala para caber en cualquier pantalla
local escena = nuevo("Frame", {
	Name = "Escena",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(ANCHO_ESCENA, ALTO_ESCENA),
	BackgroundTransparency = 1,
	Active = true, -- que tocar el libro no cierre el menú
}, fondo)
local escalaEscena = nuevo("UIScale", { Scale = 1 }, escena)
local escalaBase = 1
local function ajustarEscala()
	local v = gui.AbsoluteSize
	escalaBase = math.max(0.3, math.min(v.X / (ANCHO_ESCENA + 20), v.Y / (ALTO_ESCENA + 10), 1.5))
	escalaEscena.Scale = escalaBase
end

local tituloLibro = nuevo("TextLabel", {
	Position = UDim2.fromOffset(24, 10), Size = UDim2.fromOffset(500, 44), BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne, Text = "Libro de la tienda", TextSize = 32, TextColor3 = Color3.new(1, 1, 1),
	TextXAlignment = Enum.TextXAlignment.Left,
}, escena)
nuevo("UIStroke", { Color = Color3.fromHex("5A2406"), Thickness = 3 }, tituloLibro)

-- tapa roja, con una sombra gruesa abajo
local sombraTapa = nuevo("Frame", {
	Position = UDim2.fromOffset(4, 82), Size = UDim2.fromOffset(932, 572), BackgroundColor3 = Color3.fromHex("3B0F06"), ZIndex = 1,
}, escena)
redondear(sombraTapa, 28)
local tapaLibro = nuevo("Frame", {
	Position = UDim2.fromOffset(4, 68), Size = UDim2.fromOffset(932, 572), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2,
}, escena)
redondear(tapaLibro, 28)
borde(tapaLibro, Color3.fromHex("3B0F06"), 5)
nuevo("UIGradient", degradado("B5452A", "8A2F1B", 90), tapaLibro)
local costura = nuevo("Frame", {
	Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 1, -24), BackgroundTransparency = 1,
}, tapaLibro)
redondear(costura, 20)
nuevo("UIStroke", { Color = Color3.fromHex("FFD58A"), Thickness = 3, Transparency = 0.6 }, costura)

-- canto de las hojas, que asoma por la derecha y abajo
local canto = nuevo("Frame", {
	Position = UDim2.fromOffset(LIBRO_X - 1, LIBRO_Y), Size = UDim2.fromOffset(2 * ANCHO_PAG + 8, ALTO_PAG + 7),
	BackgroundColor3 = Color3.fromHex("DDC58E"), ZIndex = 3,
}, escena)
redondear(canto, 20)
borde(canto, Color3.fromHex("3B0F06"), 3)

local function mitadDePagina(nombre, x)
	local m = nuevo("Frame", {
		Name = nombre,
		Position = UDim2.fromOffset(x, LIBRO_Y),
		Size = UDim2.fromOffset(ANCHO_PAG, ALTO_PAG),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ClipsDescendants = true,
		ZIndex = 4,
	}, escena)
	redondear(m, 16)
	nuevo("UIGradient", degradado("F8EACB", "F1DDB0", 90), m)
	-- el contenido de la página (se redibuja al aterrizar la hoja)
	nuevo("Frame", { Name = "Contenido", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 }, m)
	-- sombra del lomo
	local lomo = nuevo("Frame", {
		Name = "Lomo", Size = UDim2.fromOffset(70, ALTO_PAG), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 5,
		Position = nombre == "Izquierda" and UDim2.fromOffset(ANCHO_PAG - 70, 0) or UDim2.fromOffset(0, 0),
	}, m)
	nuevo("UIGradient", {
		Rotation = nombre == "Izquierda" and 0 or 180,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.78),
		}),
	}, lomo)
	-- sombra que cae sobre la página mientras pasa la hoja
	nuevo("Frame", {
		Name = "Sombra", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("2A1405"),
		BackgroundTransparency = 1, ZIndex = 9, Active = false,
	}, m)
	return m
end
local mitadIzq = mitadDePagina("Izquierda", LIBRO_X)
local mitadDer = mitadDePagina("Derecha", LIBRO_X + ANCHO_PAG)

-- lomo del libro
nuevo("Frame", {
	Position = UDim2.fromOffset(LIBRO_X + ANCHO_PAG - 4, LIBRO_Y), Size = UDim2.fromOffset(8, ALTO_PAG),
	BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 8,
}, escena)

-- capa donde gira la hoja (mide lo mismo que el libro abierto)
local capaHoja = nuevo("Frame", {
	Name = "CapaHoja",
	Position = UDim2.fromOffset(LIBRO_X, LIBRO_Y),
	Size = UDim2.fromOffset(2 * ANCHO_PAG, ALTO_PAG),
	BackgroundTransparency = 1,
	ZIndex = 6,
}, escena)

-- páginas -------------------------------------------------------------------------

local function textoPagina(padre, props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or Enum.Font.FredokaOne
	props.TextColor3 = props.TextColor3 or TINTA
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.ZIndex = 4
	return nuevo("TextLabel", props, padre)
end

-- páginas completas: dibujos y tarjetas del paquete LibroTienda, con datos reales
local dibujarPagina
do
local METAL = { "a9b2bd", "8fb3dd", "c6ccd6", "6d7bff", "ffcf4a" }
local INK = Color3.fromHex("3a2210")
local PAPER = Color3.fromHex("f8eacb")
local PAPER2 = Color3.fromHex("eed9a8")
local CARD = Color3.fromHex("fff8e6")
local GOLD = Color3.fromHex("ffc42e")
local GREEN = Color3.fromHex("4cd964")
local ORANGE = Color3.fromHex("ff9a1f")
local RED = Color3.fromHex("ff5a5f")
local GRAYBTN = Color3.fromRGB(184, 173, 148)
local FONT = Enum.Font.FredokaOne

local function C3(x)
	if typeof(x) == "string" then
		return Color3.fromHex(x)
	end
	return x
end

local function fmt(n)
	-- números grandes estilo brainrot (docs/diseno.md): 9.999 · 12,3K · 123K · 4,56M · 7B · 1,2T · 3Qa · 9Qi
	-- La K empieza en 10.000 pero divide entre 1.000. Se corta hacia abajo para no mostrar más de lo que hay.
	-- Esta función está copiada en varios scripts: si la cambias, cámbiala en todos (busca "estilo brainrot").
	n = math.floor(tonumber(n) or 0)
	if n < 0 then return "-" .. fmt(-n) end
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

local function fmtRate(r)
	if r == math.floor(r) then
		return fmt(r)
	end
	local s = string.format("%.1f", r)
	s = s:gsub("%.", ",")
	return s
end

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function corner(o, r)
	return make("UICorner", { CornerRadius = UDim.new(r, 0) }, o)
end

local function stroke(o, th, col)
	return make("UIStroke", {
		Thickness = th or 3,
		Color = col or INK,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
	}, o)
end

local function grad(o, c1, c2, rot)
	return make("UIGradient", { Color = ColorSequence.new(c1, c2), Rotation = rot or 90 }, o)
end

local function frame(p, x, y, w, h, col)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	if col then
		f.BackgroundColor3 = col
	else
		f.BackgroundTransparency = 1
	end
	f.Parent = p
	return f
end

-- o.a = alineación ("Left" por defecto), o.c = color, o.max = tamaño máximo, o.outline = contorno oscuro
local function txt(p, x, y, w, h, str, o)
	o = o or {}
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.BorderSizePixel = 0
	t.Font = FONT
	t.TextScaled = true
	t.TextWrapped = true
	t.Text = str
	t.TextColor3 = o.c or INK
	t.TextXAlignment = Enum.TextXAlignment[o.a or "Left"]
	t.TextYAlignment = Enum.TextYAlignment[o.va or "Center"]
	t.Position = UDim2.fromScale(x, y)
	t.Size = UDim2.fromScale(w, h)
	t.Parent = p
	make("UITextSizeConstraint", { MaxTextSize = o.max or 40, MinTextSize = 4 }, t)
	if o.outline then
		make("UIStroke", {
			Thickness = 2,
			Color = INK,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
			LineJoinMode = Enum.LineJoinMode.Round,
		}, t)
	end
	return t
end
-- ====================================================================
-- Íconos dibujados con cajas redondeadas (se pueden reemplazar por renders de Blender:
-- pasa { image = "rbxassetid://..." } y se usa la imagen en vez del dibujo)
-- ====================================================================
local Icon = {}

local function ibox(p, x, y, w, h, col, r, th, rot)
	local f = frame(p, x, y, w, h, col)
	if r and r > 0 then
		corner(f, r)
	end
	if th and th > 0 then
		stroke(f, th)
	end
	if rot then
		f.Rotation = rot
	end
	return f
end

local function lighter(c, a)
	return c:Lerp(Color3.new(1, 1, 1), a)
end
local function darker(c, a)
	return c:Lerp(Color3.new(0, 0, 0), a)
end

function Icon.build(kind, parent, o)
	o = o or {}
	local th = o.th or 2
	local h = make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
	}, parent)
	make("UIAspectRatioConstraint", { AspectRatio = 1 }, h)

	if o.image then
		make("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Image = o.image,
			ScaleType = Enum.ScaleType.Fit,
		}, h)
		return h
	end

	local col = o.color and C3(o.color) or nil
	local dark = INK

	if kind == "bun" then
		local c = col or Color3.fromHex("e39a3b")
		local b = ibox(h, 0.08, 0.08, 0.84, 0.84, c, 0.5, th + 1)
		grad(b, lighter(c, 0.35), darker(c, 0.18), 60)
		ibox(h, 0.26, 0.2, 0.22, 0.12, Color3.new(1, 1, 1), 0.5, 0, -25).BackgroundTransparency = 0.45
	elseif kind == "caja" then
		ibox(h, 0.08, 0.42, 0.84, 0.46, Color3.new(1, 1, 1), 0.15, th)
		ibox(h, 0.24, 0.1, 0.52, 0.34, Color3.new(1, 1, 1), 0.15, th)
		ibox(h, 0.4, 0.56, 0.2, 0.2, dark, 0.5, 0)
	elseif kind == "fritadora" then
		local lv = o.lvl or 1
		local metal = Color3.fromHex(METAL[lv] or METAL[1])
		local flames = 1 + math.floor(lv / 2)
		for i = 1, flames do
			local fx = 0.2 + (i - 1) * (0.6 / math.max(1, flames - 1)) - (flames == 1 and 0.0 or 0)
			if flames == 1 then
				fx = 0.45
			end
			ibox(h, fx, 0.84, 0.1, 0.14, Color3.fromHex(lv >= 3 and "3d9bff" or "ff9a1f"), 0.5, 0)
		end
		ibox(h, 0.1, 0.4, 0.8, 0.44, metal, 0.18, th)
		ibox(h, 0.1, 0.3, 0.8, 0.2, Color3.fromHex("f5a623"), 0.5, th)
		local buns = math.min(5, lv + 1)
		for i = 1, buns do
			local bx = 0.16 + (i - 1) * (0.5 / math.max(1, buns - 1))
			if buns == 1 then
				bx = 0.4
			end
			ibox(h, bx, 0.18 + ((i % 2) * 0.05), 0.17, 0.17, Color3.fromHex("d9822b"), 0.5, th)
		end
		ibox(h, 0.86, 0.52, 0.12, 0.07, dark, 0.5, 0)
		if lv >= 3 then
			ibox(h, 0.64, 0.56, 0.12, 0.12, GREEN, 0.3, th)
		end
		if lv >= 5 then
			ibox(h, 0.02, 0.04, 0.12, 0.12, Color3.new(1, 1, 1), 0, th, 45)
			ibox(h, 0.84, 0.08, 0.1, 0.1, Color3.new(1, 1, 1), 0, th, 45)
		end
	elseif kind == "mesa" then
		local c = col or Color3.fromHex("c98a4b")
		ibox(h, 0.06, 0.26, 0.88, 0.2, c, 0.3, th)
		ibox(h, 0.16, 0.46, 0.1, 0.4, darker(c, 0.25), 0.2, th)
		ibox(h, 0.74, 0.46, 0.1, 0.4, darker(c, 0.25), 0.2, th)
	elseif kind == "silla" then
		local c = col or Color3.fromHex("c98a4b")
		ibox(h, 0.2, 0.06, 0.14, 0.56, c, 0.3, th)
		ibox(h, 0.2, 0.48, 0.62, 0.16, c, 0.3, th)
		ibox(h, 0.2, 0.64, 0.1, 0.28, darker(c, 0.25), 0.2, th)
		ibox(h, 0.7, 0.64, 0.1, 0.28, darker(c, 0.25), 0.2, th)
	elseif kind == "adorno" then
		local g = col or GREEN
		ibox(h, 0.16, 0.2, 0.32, 0.32, g, 0.5, th)
		ibox(h, 0.48, 0.1, 0.34, 0.4, darker(g, 0.1), 0.5, th)
		ibox(h, 0.3, 0.32, 0.32, 0.3, lighter(g, 0.15), 0.5, th)
		ibox(h, 0.28, 0.58, 0.44, 0.34, Color3.fromHex("d9824b"), 0.15, th)
	elseif kind == "farol" then
		local c = col or RED
		ibox(h, 0.47, 0, 0.06, 0.14, dark, 0, 0)
		ibox(h, 0.34, 0.1, 0.32, 0.1, dark, 0.3, 0)
		ibox(h, 0.2, 0.18, 0.6, 0.62, c, 0.45, th)
		ibox(h, 0.34, 0.78, 0.32, 0.1, dark, 0.3, 0)
		ibox(h, 0.3, 0.3, 0.16, 0.12, Color3.new(1, 1, 1), 0.5, 0, -30).BackgroundTransparency = 0.5
	elseif kind == "letrero" then
		local c = col or RED
		ibox(h, 0.43, 0.5, 0.14, 0.42, Color3.fromHex("a8693a"), 0.2, th)
		ibox(h, 0.06, 0.1, 0.88, 0.44, c, 0.18, th)
		ibox(h, 0.38, 0.2, 0.24, 0.24, Color3.fromHex("e39a3b"), 0.5, th)
	elseif kind == "paleta" then
		ibox(h, 0.06, 0.12, 0.88, 0.76, Color3.fromHex("e8c88a"), 0.5, th)
		ibox(h, 0.22, 0.3, 0.17, 0.17, RED, 0.5, th)
		ibox(h, 0.5, 0.22, 0.17, 0.17, Color3.fromHex("3d9bff"), 0.5, th)
		ibox(h, 0.62, 0.5, 0.17, 0.17, GREEN, 0.5, th)
		ibox(h, 0.3, 0.58, 0.14, 0.14, dark, 0.5, 0)
	elseif kind == "estrella" then
		ibox(h, 0.2, 0.2, 0.6, 0.6, GOLD, 0.04, th)
		ibox(h, 0.2, 0.2, 0.6, 0.6, GOLD, 0.04, th, 45)
		ibox(h, 0.2, 0.2, 0.6, 0.6, GOLD, 0.04, 0, 0)
	elseif kind == "libro" then
		local c = col or Color3.new(1, 1, 1)
		ibox(h, 0.1, 0.18, 0.8, 0.66, c, 0.1, th)
		ibox(h, 0.48, 0.18, 0.04, 0.66, dark, 0, 0)
		ibox(h, 0.16, 0.34, 0.26, 0.05, dark, 0.5, 0)
		ibox(h, 0.16, 0.5, 0.26, 0.05, dark, 0.5, 0)
		ibox(h, 0.58, 0.34, 0.26, 0.05, dark, 0.5, 0)
		ibox(h, 0.58, 0.5, 0.26, 0.05, dark, 0.5, 0)
	elseif kind == "fachada" then
		local c = col or ORANGE
		ibox(h, 0.12, 0.4, 0.76, 0.5, lighter(c, 0.35), 0.06, th)
		ibox(h, 0.06, 0.18, 0.88, 0.24, c, 0.15, th)
		for i = 0, 3 do
			ibox(h, 0.12 + i * 0.2, 0.18, 0.1, 0.24, Color3.new(1, 1, 1), 0, 0)
		end
		ibox(h, 0.4, 0.6, 0.2, 0.3, dark, 0.1, 0)
	elseif kind == "uniforme" then
		local c = col or Color3.new(1, 1, 1)
		ibox(h, 0.2, 0.42, 0.6, 0.5, c, 0.22, th)
		ibox(h, 0.32, 0.1, 0.36, 0.32, Color3.fromHex("ffd9a0"), 0.3, th)
		ibox(h, 0.26, 0.02, 0.48, 0.14, Color3.new(1, 1, 1), 0.3, th)
	elseif kind == "flecha" then
		ibox(h, 0.08, 0.4, 0.5, 0.2, ORANGE, 0.3, th)
		ibox(h, 0.5, 0.26, 0.36, 0.48, ORANGE, 0.05, th, 45)
		ibox(h, 0.1, 0.4, 0.46, 0.2, ORANGE, 0.3, 0)
	elseif kind == "candado" then
		ibox(h, 0.32, 0.1, 0.36, 0.5, nil, 0.5, th + 2)
		ibox(h, 0.2, 0.42, 0.6, 0.48, Color3.fromHex("b8ad94"), 0.15, th)
		ibox(h, 0.46, 0.58, 0.08, 0.16, dark, 0.5, 0)
	end
	return h
end
local function setBtn(b, on, str)
	b:SetAttribute("on", on)
	b.BackgroundColor3 = on and b:GetAttribute("col") or GRAYBTN
	if str then
		b:FindFirstChildWhichIsA("TextLabel").Text = str
	end
end

local function button(p, x, y, w, h, str, col, cb)
	local b = make("TextButton", {
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
		BackgroundColor3 = col,
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
	}, p)
	corner(b, 0.3)
	stroke(b, 3)
	grad(b, Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175), 90)
	local sc = make("UIScale", { Scale = 1 }, b)
	txt(b, 0.06, 0.1, 0.88, 0.8, str, { a = "Center", c = Color3.new(1, 1, 1), outline = true, max = 34 })
	b:SetAttribute("on", true)
	b:SetAttribute("col", col)
	local function tw(s, t)
		TweenService:Create(sc, TweenInfo.new(t, Enum.EasingStyle.Quad), { Scale = s }):Play()
	end
	b.MouseEnter:Connect(function()
		if b:GetAttribute("on") then tw(1.05, 0.1) end
	end)
	b.MouseLeave:Connect(function()
		tw(1, 0.1)
	end)
	b.MouseButton1Down:Connect(function()
		if b:GetAttribute("on") then tw(0.93, 0.06) end
	end)
	b.MouseButton1Up:Connect(function()
		if b:GetAttribute("on") then tw(1.05, 0.08) end
	end)
	b.Activated:Connect(function()
		if girando or not b:GetAttribute("on") then return end
		cb()
	end)
	return b
end

local function cardFrame(p, x, y, w, h)
	local f = frame(p, x, y, w, h, CARD)
	corner(f, 0.1)
	stroke(f, 3)
	return f
end

local function cardBtn(p, x, y, w, h, selected, cb)
	local b = make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		BackgroundColor3 = selected and Color3.fromHex("fff0b3") or CARD,
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
	}, p)
	corner(b, 0.1)
	stroke(b, selected and 4 or 3, selected and ORANGE or INK)
	b.Activated:Connect(function()
		if not girando then cb() end
	end)
	return b
end

local function chip(p, x, y, w, h, str)
	local f = frame(p, x, y, w, h, Color3.new(1, 1, 1))
	corner(f, 0.5)
	stroke(f, 2)
	return txt(f, 0.08, 0.08, 0.84, 0.84, str, { a = "Center" })
end

local function bar(p, x, y, w, h, color)
	local bg = frame(p, x, y, w, h, Color3.new(1, 1, 1))
	corner(bg, 0.5)
	stroke(bg, 3)
	bg.ClipsDescendants = true
	local fill = frame(bg, 0, 0, 0, 1, color or GREEN)
	corner(fill, 0.5)
	return fill
end

local function pips(p, x, y, w, h, lv)
	for k = 1, 5 do
		local f = frame(p, x + (k - 1) * (w / 5), y, w / 5 - 0.012, h, k <= lv and ORANGE or Color3.new(1, 1, 1))
		corner(f, 0.3)
		stroke(f, 2)
	end
end

local function slot(p, x, y, w, h, kind, o)
	local s = frame(p, x, y, w, h)
	Icon.build(kind, s, o)
	return s
end

local function header(c, title, kind, hex)
	local ic = frame(c, 0, 0, 0.12, 0.1, C3(hex))
	corner(ic, 0.25)
	stroke(ic, 3)
	slot(ic, 0.12, 0.12, 0.76, 0.76, kind, { th = 2, color = nil })
	txt(c, 0.15, 0, 0.85, 0.1, title, { max = 44 })
	local u = frame(c, 0, 0.118, 1, 0.007, INK)
	u.BackgroundTransparency = 0.65
end


local function bind(fn)
	fn()
	binds[#binds + 1] = fn
end

num = function(nombre)
	local v = jugador:GetAttribute(nombre)
	return typeof(v) == "number" and v or 0
end

-- datos de cada nivel de freidora (los publica el servidor en CatalogoFreidoras)
local function datosNivel(nivel)
	local m = catalogo:FindFirstChild(tostring(nivel))
	return {
		nombre = m and m:GetAttribute("Nombre") or "Freidora",
		produccion = m and m:GetAttribute("Produccion") or 0,
		porToque = m and m:GetAttribute("PorToque") or 0,
		costoMejora = m and m:GetAttribute("CostoMejora") or 0, -- 0 = nivel máximo
	}
end

-- nivel de la freidora de cada puesto; 0 = puesto vacío
local function nivelesPorPuesto()
	local t = table.create(MAXIMO, 0)
	local s = jugador:GetAttribute("NivelesFreidoras")
	if typeof(s) == "string" then
		local k = 0
		for v in s:gmatch("%d+") do
			k += 1
			if k <= MAXIMO then t[k] = tonumber(v) end
		end
	end
	return t
end

-- buñuelos por segundo entre todas las freidoras (de nivel 2 en adelante fríen solas)
local function ritmo()
	local total = 0
	for _, nivel in nivelesPorPuesto() do
		if nivel > 0 then total += datosNivel(nivel).produccion / SEGUNDOS end
	end
	return total * math.max(1, num("MultEtapa"))
end

local function textoProduccion(nivel)
	local d = datosNivel(nivel)
	if d.produccion > 0 then return `+{d.produccion} cada {SEGUNDOS} s` end
	return `a mano +{d.porToque}`
end

local function moneda(p, x, y, w, h)
	local f = frame(p, x, y, w, h, Color3.fromHex("DDE3EA"))
	corner(f, 0.5)
	stroke(f, 3)
	make("UIAspectRatioConstraint", { AspectRatio = 1 }, f)
	local d = frame(f, 0.22, 0.22, 0.56, 0.56, Color3.fromHex("B9C2CC"))
	corner(d, 0.5)
	return f
end

local function tarjetaFondo(c, x, y, w, h)
	local show = frame(c, x, y, w, h, Color3.fromHex("fff0c8"))
	corner(show, 0.08)
	stroke(show, 4)
	grad(show, Color3.fromHex("fff6dc"), Color3.fromHex("ffe0a0"), 90)
	return show
end

local function barraObjetivo(c, y, h)
	local goal = cardFrame(c, 0, y, 1, h)
	local nombre = txt(goal, 0.05, 0.08, 0.9, 0.38, "", { max = 26 })
	local fill = bar(goal, 0.05, 0.56, 0.9, 0.2, GREEN)
	local cifras = txt(goal, 0.05, 0.78, 0.9, 0.18, "", { a = "Right", max = 15 })
	bind(function()
		local texto = jugador:GetAttribute("MisionTexto")
		local meta = num("MisionMeta")
		if typeof(texto) == "string" and texto ~= "" then
			nombre.Text = texto
			fill.Size = UDim2.fromScale(meta > 0 and math.clamp(num("MisionValor") / meta, 0, 1) or 0, 1)
			cifras.Text = `{fmt(num("MisionValor"))} / {fmt(meta)}`
		else
			nombre.Text = "¡Vas muy bien!"
			fill.Size = UDim2.fromScale(1, 1)
			cifras.Text = ""
		end
	end)
end

local Render = {}

Render.negocio = function(side, c)
	if side == "l" then
		header(c, "Mi negocio", "caja", "ff5a5f")
		local card = cardFrame(c, 0, 0.15, 1, 0.33)
		txt(card, 0.05, 0.06, 0.6, 0.2, "Tu plata", { max = 22 })
		moneda(card, 0.04, 0.28, 0.2, 0.42)
		local amount = txt(card, 0.27, 0.26, 0.68, 0.46, "0", { max = 56 })
		bind(function() amount.Text = fmt(num("Plata")) end)
		local rt = chip(card, 0.05, 0.76, 0.8, 0.18, "")
		bind(function() rt.Text = "+" .. fmtRate(ritmo()) .. " buñuelos por segundo" end)

		local buns = cardFrame(c, 0, 0.51, 1, 0.2)
		txt(buns, 0.05, 0.08, 0.6, 0.3, "Tus buñuelos", { max = 20 })
		slot(buns, 0.04, 0.4, 0.14, 0.5, "bun", { th = 3 })
		local nb = txt(buns, 0.22, 0.38, 0.73, 0.54, "0", { max = 40 })
		bind(function() nb.Text = fmt(num("Bunuelos")) end)

		local st = cardFrame(c, 0, 0.74, 1, 0.24)
		txt(st, 0.05, 0.08, 0.5, 0.36, "Etapa", { max = 18 })
		local et = txt(st, 0.4, 0.08, 0.55, 0.36, "", { a = "Right", max = 20, c = Color3.fromHex("2f9e47") })
		txt(st, 0.05, 0.54, 0.5, 0.36, "Freidoras", { max = 18 })
		local fr = txt(st, 0.4, 0.54, 0.55, 0.36, "", { a = "Right", max = 20 })
		bind(function()
			local n = jugador:GetAttribute("NombreEtapa")
			et.Text = typeof(n) == "string" and n or "-"
			fr.Text = `{num("Freidoras")} de {MAXIMO}`
		end)
	else
		header(c, "Siguiente objetivo", "estrella", "ffcf4a")
		barraObjetivo(c, 0.15, 0.24)
		txt(c, 0, 0.43, 1, 0.07, "Tu cocina", { max = 24 })
		local cocina = cardFrame(c, 0, 0.51, 1, 0.26)
		txt(cocina, 0.05, 0.08, 0.5, 0.36, "Nivel más alto", { max = 18 })
		local nv = txt(cocina, 0.4, 0.08, 0.55, 0.36, "", { a = "Right", max = 20 })
		txt(cocina, 0.05, 0.54, 0.5, 0.36, "Siguiente mejora", { max = 18 })
		local mj = txt(cocina, 0.4, 0.54, 0.55, 0.36, "", { a = "Right", max = 20 })
		bind(function()
			nv.Text = `{num("NivelMax")} de 5`
			local costo = num("CostoMejora")
			mj.Text = costo > 0 and fmt(costo) or "-"
		end)
		button(c, 0.1, 0.84, 0.8, 0.13, "Ver freidoras", ORANGE, function() irA(2) end)
	end
end

local selFr = 0 -- puesto elegido en la pestaña de freidoras (0 = el primero que toque)

Render.freidoras = function(side, c)
	local niveles = nivelesPorPuesto()
	local duenas = 0
	local primerVacio = nil
	for k, nivel in niveles do
		if nivel > 0 then duenas += 1 elseif not primerVacio then primerVacio = k end
	end
	if selFr < 1 or selFr > MAXIMO then selFr = primerVacio or 1 end
	local costoNueva = jugador:GetAttribute("CostoFreidora")

	if side == "l" then
		header(c, "Freidoras", "fritadora", "ff9a1f")
		for k = 1, MAXIMO do
			local nivel = niveles[k]
			local y = 0.15 + (k - 1) * 0.17
			local b = cardBtn(c, 0, y, 1, 0.155, k == selFr, function()
				selFr = k
				refrescar()
			end)
			if nivel > 0 then
				local d = datosNivel(nivel)
				slot(b, 0.03, 0.08, 0.2, 0.84, "fritadora", { lvl = nivel })
				txt(b, 0.26, 0.06, 0.72, 0.4, d.nombre, { max = 22 })
				txt(b, 0.26, 0.5, 0.72, 0.28, `Nivel {nivel}/5  ·  {textoProduccion(nivel)}`, { max = 15 })
				pips(b, 0.26, 0.8, 0.45, 0.12, nivel)
			elseif k == primerVacio and typeof(costoNueva) == "number" then
				slot(b, 0.03, 0.08, 0.2, 0.84, "fritadora", { lvl = 1 })
				txt(b, 0.26, 0.06, 0.72, 0.4, "Freidora nueva", { max = 22 })
				txt(b, 0.26, 0.5, 0.72, 0.4, `Comprar  ·  {fmt(costoNueva)}`, { max = 18, c = Color3.fromHex("2f9e47") })
			else
				slot(b, 0.03, 0.08, 0.2, 0.84, "candado", {})
				txt(b, 0.26, 0.06, 0.72, 0.4, "Bloqueada", { max = 22, c = Color3.fromHex("8a6a44") })
				txt(b, 0.26, 0.5, 0.72, 0.4, "Compra la de antes", { max = 15, c = Color3.fromHex("8a6a44") })
			end
		end
	else
		local nivel = niveles[selFr]
		if nivel > 0 then
			local d = datosNivel(nivel)
			header(c, d.nombre, "fritadora", "ffcf4a")
			local show = tarjetaFondo(c, 0, 0.15, 1, 0.34)
			slot(show, 0.04, 0.06, 0.4, 0.88, "fritadora", { lvl = nivel, th = 3 })
			if nivel < 5 then
				slot(show, 0.43, 0.3, 0.14, 0.4, "flecha", { th = 2 })
				slot(show, 0.56, 0.06, 0.4, 0.88, "fritadora", { lvl = nivel + 1, th = 3 })
			end
			txt(c, 0, 0.51, 1, 0.1, nivel == 1 and "Se fríe a mano: tócala en tu cocina." or "Fríe sola, sin que hagas nada.", { max = 18 })
			local st = cardFrame(c, 0, 0.63, 1, 0.2)
			txt(st, 0.05, 0.08, 0.45, 0.38, "Nivel", { max = 20 })
			txt(st, 0.05, 0.54, 0.5, 0.38, "Produce", { max = 20 })
			if nivel < 5 then
				txt(st, 0.45, 0.08, 0.5, 0.38, `{nivel}  »  {nivel + 1}`, { a = "Right", max = 22 })
				txt(st, 0.3, 0.54, 0.65, 0.38, `{textoProduccion(nivel)}  »  {textoProduccion(nivel + 1)}`, { a = "Right", max = 16 })
				local costo = d.costoMejora
				local b = button(c, 0.1, 0.87, 0.8, 0.12, `Mejorar  ·  {fmt(costo)}`, GREEN, function()
					mejorarRemoto:FireServer(selFr)
				end)
				bind(function() setBtn(b, num("Plata") >= costo) end)
			else
				txt(st, 0.45, 0.08, 0.5, 0.38, "5  (máximo)", { a = "Right", max = 22 })
				txt(st, 0.3, 0.54, 0.65, 0.38, textoProduccion(5), { a = "Right", max = 18 })
				chip(c, 0.2, 0.88, 0.6, 0.1, "Nivel máximo")
			end
		elseif selFr == primerVacio and typeof(costoNueva) == "number" then
			local d = datosNivel(1)
			header(c, "Freidora nueva", "fritadora", "ffcf4a")
			local show = tarjetaFondo(c, 0, 0.15, 1, 0.34)
			slot(show, 0.25, 0.06, 0.5, 0.88, "fritadora", { lvl = 1, th = 3 })
			txt(c, 0, 0.51, 1, 0.1, "Se pone sola en el siguiente puesto de tu cocina.", { max = 18 })
			local st = cardFrame(c, 0, 0.63, 1, 0.2)
			txt(st, 0.05, 0.08, 0.45, 0.38, "Empieza como", { max = 20 })
			txt(st, 0.4, 0.08, 0.55, 0.38, d.nombre, { a = "Right", max = 20 })
			txt(st, 0.05, 0.54, 0.45, 0.38, "Precio", { max = 20 })
			txt(st, 0.45, 0.54, 0.5, 0.38, fmt(costoNueva), { a = "Right", max = 22 })
			local b = button(c, 0.1, 0.87, 0.8, 0.12, `Comprar  ·  {fmt(costoNueva)}`, GREEN, function()
				colocarRemoto:FireServer()
			end)
			bind(function() setBtn(b, num("Plata") >= costoNueva) end)
		else
			header(c, "Bloqueada", "candado", "b8ad94")
			local show = tarjetaFondo(c, 0, 0.15, 1, 0.34)
			slot(show, 0.3, 0.1, 0.4, 0.8, "candado", { th = 3 })
			txt(c, 0, 0.52, 1, 0.12, duenas >= MAXIMO and "Ya tienes todas las freidoras." or "Compra primero la freidora de antes.", { max = 20 })
		end
	end
end

Render.muebles = function(side, c)
	if side == "l" then
		header(c, "Muebles", "mesa", "27c4b0")
		txt(c, 0, 0.3, 1, 0.12, "¡Muy pronto!", { a = "Center", max = 36 })
		txt(c, 0, 0.45, 1, 0.2, "Aquí vas a comprar sillas, mesas y adornos para tu local.", { a = "Center", max = 20 })
	else
		local show = tarjetaFondo(c, 0, 0.2, 1, 0.5)
		slot(show, 0.25, 0.15, 0.5, 0.7, "mesa", { th = 3 })
	end
end

Render.estilos = function(side, c)
	if side == "l" then
		header(c, "Estilos", "paleta", "7b61ff")
		txt(c, 0, 0.3, 1, 0.12, "¡Muy pronto!", { a = "Center", max = 36 })
		txt(c, 0, 0.45, 1, 0.2, "Aquí vas a cambiar el look de tus buñuelos y tu fachada.", { a = "Center", max = 20 })
	else
		local show = tarjetaFondo(c, 0, 0.2, 1, 0.5)
		slot(show, 0.25, 0.15, 0.5, 0.7, "paleta", { th = 3 })
	end
end

Render.metas = function(side, c)
	if side == "l" then
		header(c, "Objetivo actual", "estrella", "3d9bff")
		barraObjetivo(c, 0.15, 0.26)
		txt(c, 0, 0.45, 1, 0.3, "Cumple el objetivo y la meta siguiente aparece sola. Uno a la vez.", { max = 20, va = "Top" })
	else
		header(c, "Etapa", "estrella", "8cc6ff")
		local card = cardFrame(c, 0, 0.15, 1, 0.3)
		txt(card, 0.05, 0.08, 0.5, 0.3, "Ahora", { max = 18 })
		local ahora = txt(card, 0.3, 0.08, 0.65, 0.3, "", { a = "Right", max = 22, c = Color3.fromHex("2f9e47") })
		txt(card, 0.05, 0.42, 0.5, 0.3, "Multiplicador", { max = 18 })
		local mult = txt(card, 0.4, 0.42, 0.55, 0.3, "", { a = "Right", max = 22 })
		txt(card, 0.05, 0.74, 0.5, 0.22, "Sigue", { max = 16 })
		local sigue = txt(card, 0.3, 0.74, 0.65, 0.22, "", { a = "Right", max = 16 })
		txt(c, 0, 0.49, 1, 0.07, "Plata para la siguiente etapa", { max = 20 })
		local fill = bar(c, 0, 0.58, 1, 0.07, ORANGE)
		local cifras = txt(c, 0, 0.67, 1, 0.07, "", { a = "Right", max = 16 })
		bind(function()
			local n, s = jugador:GetAttribute("NombreEtapa"), jugador:GetAttribute("SiguienteEtapa")
			ahora.Text = typeof(n) == "string" and n or "-"
			sigue.Text = typeof(s) == "string" and s or "-"
			mult.Text = "x" .. fmtRate(math.max(1, num("MultEtapa")))
			local costo = num("CostoRenacer")
			fill.Size = UDim2.fromScale(costo > 0 and math.clamp(num("Plata") / costo, 0, 1) or 0, 1)
			cifras.Text = costo > 0 and `{fmt(num("Plata"))} / {fmt(costo)}` or ""
		end)
		txt(c, 0, 0.77, 1, 0.2, "Al llegar, aparece el botón ¡RENACER! en tu pantalla.", { max = 18, va = "Top" })
	end
end

Render.cuentas = function(side, c)
	if side == "l" then
		header(c, "Las cuentas", "libro", "4cd964")
		local led = cardFrame(c, 0, 0.15, 1, 0.83)
		local filas = {
			{ "Buñuelos hechos", function() return fmt(num("Producidos")) end },
			{ "Tandas perfectas", function() return fmt(num("Perfectos")) end },
			{ "Freidoras", function() return `{num("Freidoras")} de {MAXIMO}` end },
			{ "Nivel más alto", function() return `{num("NivelMax")} de 5` end },
			{ "Nivel de bóveda", function() return tostring(num("Boveda")) end },
			{ "Plata ahora", function() return fmt(num("Plata")) end },
		}
		for i, r in filas do
			local y = 0.05 + (i - 1) * 0.15
			txt(led, 0.05, y, 0.55, 0.1, r[1], { max = 20 })
			local v = txt(led, 0.5, y, 0.45, 0.1, "", { a = "Right", max = 20, c = Color3.fromHex("2f9e47") })
			bind(function() v.Text = r[2]() end)
			local linea = frame(led, 0.05, y + 0.115, 0.9, 0.006, INK)
			linea.BackgroundTransparency = 0.75
		end
	else
		header(c, "Libro de ventas", "libro", "7ee08a")
		txt(c, 0, 0.3, 1, 0.12, "¡Muy pronto!", { a = "Center", max = 36 })
		txt(c, 0, 0.45, 1, 0.2, "Aquí vas a ver cuánto vendes cada minuto.", { a = "Center", max = 20 })
	end
end

	function dibujarPagina(marco, i, lado)
		local inner = frame(marco, 0.07, 0.06, 0.86, 0.86)
		Render[PESTANAS[i].id](lado, inner)
		local numero = (i - 1) * 2 + (lado == "l" and 1 or 2)
		textoPagina(marco, {
			Position = lado == "l" and UDim2.fromOffset(38, ALTO_PAG - 38) or UDim2.fromOffset(ANCHO_PAG - 138, ALTO_PAG - 38),
			Size = UDim2.fromOffset(100, 24), Text = tostring(numero), TextSize = 16, TextColor3 = Color3.fromHex("8D7A5C"),
			TextXAlignment = lado == "l" and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right,
		})
	end
end

-- página simple para mientras gira la hoja: solo papel y barras, todo en escala para que se
-- encoja junto con la tira (sin textos ni CanvasGroup: así no pesa en un celular barato)
local function dibujarSimple(marco, i, lado)
	local p = PESTANAS[i]
	marco.BackgroundColor3 = PAPEL
	local function barra(x, y, w, h, color)
		local b = nuevo("Frame", {
			Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), BackgroundColor3 = color, BorderSizePixel = 0,
		}, marco)
		return b
	end
	if lado == "l" then
		local t = barra(0.08, 0.06, 0.84, 0.1, p.color)
		redondear(t, 10)
		for j = 0, 3 do
			barra(0.08, 0.24 + j * 0.07, j == 3 and 0.5 or 0.84, 0.025, Color3.fromHex("DCC99C"))
		end
	else
		local c = barra(0.08, 0.2, 0.84, 0.48, Color3.fromHex("FFF8E6"))
		redondear(c, 12)
		barra(0.3, 0.3, 0.4, 0.2, p.color)
		barra(0.2, 0.58, 0.6, 0.03, Color3.fromHex("DCC99C"))
	end
end

local function pintarMitad(mitad, i, lado, simple)
	local c = mitad.Contenido
	c:ClearAllChildren()
	if simple then
		dibujarSimple(c, i, lado)
	else
		dibujarPagina(c, i, lado)
	end
end

-- pestañas ------------------------------------------------------------------------

local cur = 1 -- pestaña abierta
local botonesTab = {}
local XTAB, XTAB_ACTIVA = 904, 920

for i, p in PESTANAS do
	local b = nuevo("TextButton", {
		Name = "Pestana" .. i,
		Position = UDim2.fromOffset(XTAB, 104 + (i - 1) * 80),
		Size = UDim2.fromOffset(72, 70),
		BackgroundColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		Text = "",
		ZIndex = 5,
	}, escena)
	nuevo("UICorner", { CornerRadius = UDim.new(0, 16) }, b)
	borde(b, TINTA, 4)
	nuevo("UIGradient", degradado("FFFFFF", "BBBBBB", 90), b)
	b.BackgroundColor3 = p.color
	nuevo("TextLabel", {
		Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, -4, 0, 38), BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne, Text = p.icono, TextSize = 30, ZIndex = 6,
	}, b)
	local nombre = nuevo("TextLabel", {
		Position = UDim2.new(0, 0, 1, -22), Size = UDim2.new(1, -4, 0, 18), BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne, Text = p.nombre, TextSize = 11, TextColor3 = Color3.new(1, 1, 1), ZIndex = 6,
	}, b)
	nuevo("UIStroke", { Color = Color3.fromHex("1E1512"), Thickness = 1.5 }, nombre)
	-- punto rojo: hay algo para comprar o reclamar (lo prenden las pestañas cuando tengan contenido)
	local punto = nuevo("Frame", {
		Name = "Punto", Position = UDim2.new(1, -18, 0, -8), Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = Color3.fromHex("FF5A5F"), Visible = false, ZIndex = 7,
	}, b)
	nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, punto)
	borde(punto, TINTA, 3)
	botonesTab[i] = b
end

local function marcarPestana()
	for i, b in botonesTab do
		local x = i == cur and XTAB_ACTIVA or XTAB
		TweenService:Create(b, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Position = UDim2.fromOffset(x, b.Position.Y.Offset) }):Play()
		b.ZIndex = i == cur and 6 or 5
	end
end

-- esquinas dobladas: se agarran para pasar la hoja con el dedo o el ratón
local function crearOreja(mitad, lado)
	local x = lado == "l" and 0 or ANCHO_PAG
	local pliegue = nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, ALTO_PAG), Size = UDim2.fromOffset(34, 34),
		Rotation = 45, BackgroundColor3 = Color3.fromHex("E8D09A"), ZIndex = 7,
	}, mitad)
	nuevo("UIStroke", { Color = TINTA, Thickness = 1.5, Transparency = 0.7 }, pliegue)
	local boton = nuevo("TextButton", {
		Name = "Oreja" .. lado,
		Position = UDim2.fromOffset(lado == "l" and LIBRO_X or LIBRO_X + 2 * ANCHO_PAG - 70, LIBRO_Y + ALTO_PAG - 70),
		Size = UDim2.fromOffset(70, 70), BackgroundTransparency = 1, Text = "", ZIndex = 10,
	}, escena)
	return boton, pliegue
end
local orejaIzq, plieguIzq = crearOreja(mitadIzq, "l")
local orejaDer, plieguDer = crearOreja(mitadDer, "r")
local latido = TweenService:Create(plieguDer, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = UDim2.fromOffset(46, 46) })

local function pintar()
	binds = {}
	pintarMitad(mitadIzq, cur, "l", false)
	pintarMitad(mitadDer, cur, "r", false)
	marcarPestana()
	orejaIzq.Visible = cur > 1
	plieguIzq.Visible = cur > 1
	orejaDer.Visible = cur < N
	plieguDer.Visible = cur < N
end

-- la hoja que se dobla -------------------------------------------------------------


local function suave(t)
	return t < 0.5 and 4 * t * t * t or 1 - (-2 * t + 2) ^ 3 / 2
end

-- dir = 1: la hoja de la derecha pasa a la izquierda; dir = -1: al revés
local function crearHoja(dir)
	local sig = cur + dir
	local avanza = dir > 0
	local hoja = { curl = 1, t = 0 }
	local tiras = {}
	for k = 0, TIRAS - 1 do
		local tira = nuevo("Frame", {
			Name = "Tira" .. k, BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromOffset(ANCHO_TIRA, ALTO_PAG), ZIndex = 6,
		}, capaHoja)
		-- cada cara lleva la parte de la página que le toca (en escala: se encoge con la tira)
		local idxFrente = avanza and k or (TIRAS - 1 - k)
		local idxAtras = avanza and (TIRAS - 1 - k) or k
		local frente = nuevo("Frame", { Name = "Frente", Position = UDim2.fromScale(-idxFrente, 0), Size = UDim2.fromScale(TIRAS, 1), BorderSizePixel = 0 }, tira)
		dibujarSimple(frente, cur, avanza and "r" or "l")
		local atras = nuevo("Frame", { Name = "Atras", Position = UDim2.fromScale(-idxAtras, 0), Size = UDim2.fromScale(TIRAS, 1), BorderSizePixel = 0, Visible = false }, tira)
		dibujarSimple(atras, sig, avanza and "l" or "r")
		local sombra = nuevo("Frame", {
			Name = "SombraTira", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("2A1405"), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 8,
		}, tira)
		tiras[k + 1] = { tira = tira, frente = frente, atras = atras, sombra = sombra }
	end

	local mitadBajo = avanza and mitadDer or mitadIzq -- la página que queda al descubierto
	local mitadCae = avanza and mitadIzq or mitadDer -- donde aterriza la hoja
	pintarMitad(mitadBajo, sig, avanza and "r" or "l", true)

	function hoja.poner(t, rezago)
		hoja.t = t
		local base = 180 * t
		-- el borde va adelante al levantarse y se queda atrás al caer
		local c = (rezago or math.sin(math.pi * 2 * math.min(t, 0.999))) * 82 * hoja.curl * (1 - t * 0.25)
		if c > 0 then
			c = math.min(c, (180 - 180 * t) * 0.95)
		else
			c = math.max(c, -180 * t * 0.9)
		end
		local acc, x = base, 0
		for k = 0, TIRAS - 1 do
			if k > 0 then acc += c * (2 * k / (TIRAS * (TIRAS - 1))) end
			local cs = math.cos(math.rad(acc))
			local ancho = ANCHO_TIRA * cs
			local x0, x1 = x, x + ancho
			x = x1
			local px = avanza and (ANCHO_PAG + math.min(x0, x1)) or (ANCHO_PAG - math.max(x0, x1))
			local e = tiras[k + 1]
			e.tira.Position = UDim2.fromOffset(px, 0)
			e.tira.Size = UDim2.fromOffset(math.abs(ancho) + 1, ALTO_PAG) -- +1 para que no queden rendijas
			e.frente.Visible = cs >= 0
			e.atras.Visible = cs < 0
			e.sombra.BackgroundTransparency = 1 - (1 - math.abs(cs)) * 0.55
		end
		-- sombra de la hoja sobre la página de abajo y sobre donde va a caer
		mitadBajo.Sombra.BackgroundTransparency = 1 - math.sin(math.pi * math.min(1, t * 1.6)) * 0.35
		mitadCae.Sombra.BackgroundTransparency = 1 - (t > 0.5 and math.sin(math.pi * (t - 0.5) * 2) * 0.3 or 0)
	end

	local function limpiar()
		for _, e in tiras do e.tira:Destroy() end
		mitadBajo.Sombra.BackgroundTransparency = 1
		mitadCae.Sombra.BackgroundTransparency = 1
	end

	function hoja.terminar()
		cur = sig
		limpiar()
		pintar()
		-- rebote pequeño al aterrizar
		local pos = mitadCae.Position
		TweenService:Create(mitadCae, TweenInfo.new(0.08), { Position = pos + UDim2.fromOffset(0, 2) }):Play()
		task.delay(0.08, function()
			TweenService:Create(mitadCae, TweenInfo.new(0.14, Enum.EasingStyle.Back), { Position = pos }):Play()
		end)
		sonar(SONIDO_TOC, 0.35)
	end

	function hoja.cancelar()
		limpiar()
		pintar()
	end

	hoja.poner(0)
	return hoja
end

local function animar(hoja, desde, hasta, duracion)
	local t0 = os.clock()
	while true do
		local p = math.min(1, (os.clock() - t0) / duracion)
		hoja.poner(desde + (hasta - desde) * suave(p))
		if p >= 1 or not abierto then break end -- si se cierra el libro a medias, la hoja cae de una
		RunService.RenderStepped:Wait()
	end
end

irA = function(k)
	objetivo = math.clamp(k, 1, N)
	if girando then return end
	girando = true
	latido:Cancel()
	task.spawn(function()
		while cur ~= objetivo do
			local dir = objetivo > cur and 1 or -1
			local muchas = math.abs(objetivo - cur) > 1
			local rapido = menosAnimacion()
			local hoja = crearHoja(dir)
			if rapido then
				hoja.curl = 0
			elseif muchas then
				hoja.curl = 0.7
			end
			sonar(SONIDO_HOJA, muchas and 0.4 or 0.5)
			animar(hoja, 0, 1, rapido and 0.25 or (muchas and 0.42 or 0.9))
			hoja.terminar()
		end
		girando = false
	end)
end

-- arrastrar la esquina como si fuera papel
local function empezarArrastre(input, dir)
	if girando or arrastre then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
	local sig = cur + dir
	if sig < 1 or sig > N then return end
	girando = true
	latido:Cancel()
	local hoja = crearHoja(dir)
	hoja.poner(0.04, 0.9)
	arrastre = { hoja = hoja, dir = dir, x0 = input.Position.X, tipo = input.UserInputType, movio = false, t = 0.04 }
	sonar(SONIDO_HOJA, 0.15)
end

orejaDer.InputBegan:Connect(function(input) empezarArrastre(input, 1) end)
orejaIzq.InputBegan:Connect(function(input) empezarArrastre(input, -1) end)

UserInputService.InputChanged:Connect(function(input)
	local a = arrastre
	if not a then return end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= a.tipo then return end
	local dx = (input.Position.X - a.x0) * -a.dir / escalaEscena.Scale
	if math.abs(dx) > 6 then a.movio = true end
	local t = math.clamp(dx / (ANCHO_PAG * 1.6), 0.02, 0.98)
	local levanta = math.max(0, 1 - t * 2.2)
	a.t = t
	a.hoja.poner(t, levanta * 0.9 - (t > 0.55 and (t - 0.55) * 0.6 or 0))
end)

UserInputService.InputEnded:Connect(function(input)
	local a = arrastre
	if not a or input.UserInputType ~= a.tipo then return end
	arrastre = nil
	task.spawn(function()
		-- si se suelta antes de la mitad (o casi), la hoja vuelve a su sitio
		if not a.movio or a.t > 0.3 then
			sonar(SONIDO_HOJA, 0.3)
			animar(a.hoja, a.t, 1, not a.movio and 0.85 or math.max(0.26, (1 - a.t) * 0.7))
			a.hoja.terminar()
			objetivo = cur
		else
			animar(a.hoja, a.t, 0, 0.26)
			a.hoja.cancelar()
		end
		girando = false
	end)
end)

for i, b in botonesTab do
	b.Activated:Connect(function() irA(i) end)
end

-- abrir y cerrar ------------------------------------------------------------------

local cerrarBoton = nuevo("TextButton", {
	Name = "Cerrar",
	Position = UDim2.fromOffset(952, 12), Size = UDim2.fromOffset(46, 46),
	BackgroundColor3 = Color3.fromHex("FF5A5F"), AutoButtonColor = false, Text = "X",
	Font = Enum.Font.FredokaOne, TextSize = 26, TextColor3 = Color3.new(1, 1, 1), ZIndex = 11,
}, escena)
redondear(cerrarBoton, 12)
borde(cerrarBoton, TINTA, 4)
nuevo("UIStroke", { Color = Color3.fromHex("1E1512"), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, cerrarBoton)

local function abrirLibro()
	if abierto or not disponible() then return end
	abierto = true
	fondo.Visible = true
	ajustarEscala()
	escalaEscena.Scale = escalaBase * 0.85
	TweenService:Create(escalaEscena, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = escalaBase }):Play()
	firma = firmaActual()
	pintar()
	if cur < N and not girando then latido:Play() end
end

local function cerrarLibro()
	abierto = false
	fondo.Visible = false
	latido:Cancel()
end

local function alternar()
	if abierto then cerrarLibro() else abrirLibro() end
end

abrirBoton.Activated:Connect(alternar)
cerrarBoton.Activated:Connect(cerrarLibro)
fondo.Activated:Connect(cerrarLibro)

-- B en el teclado y Select en el control
local contexto = nuevo("InputContext", { Name = "Libro" }, jugador)
local accion = nuevo("InputAction", { Name = "AbrirLibro", Type = Enum.InputActionType.Bool }, contexto)
nuevo("InputBinding", { KeyCode = Enum.KeyCode.B }, accion)
nuevo("InputBinding", { KeyCode = Enum.KeyCode.ButtonSelect }, accion)
accion.Pressed:Connect(alternar)

-- flechas del teclado y gatillos del control pasan la hoja
UserInputService.InputBegan:Connect(function(input)
	if not abierto then return end
	local k = input.KeyCode
	if k == Enum.KeyCode.Right or k == Enum.KeyCode.ButtonR1 then
		irA((girando and objetivo or cur) + 1)
	elseif k == Enum.KeyCode.Left or k == Enum.KeyCode.ButtonL1 then
		irA((girando and objetivo or cur) - 1)
	end
end)

-- el botón aparece cuando termina el tutorial, con un saltico
local visibleAntes = false
local function mostrarBoton()
	local ok = disponible()
	abrirBoton.Visible = ok
	if ok and not visibleAntes then
		escalaAbrir.Scale = 0.5
		TweenService:Create(escalaAbrir, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	visibleAntes = ok
	if not ok and abierto then cerrarLibro() end
end
jugador:GetAttributeChangedSignal("PasoInicio"):Connect(mostrarBoton)
mostrarBoton()

-- punto rojo de la pestaña de freidoras: alcanza para comprar o mejorar algo
local puntoFreidoras = botonesTab[2].Punto
local function revisarPuntos()
	local plata = num("Plata")
	local nueva = jugador:GetAttribute("CostoFreidora")
	local mejora = num("CostoMejora")
	local hay = (typeof(nueva) == "number" and plata >= nueva) or (mejora > 0 and plata >= mejora)
	puntoFreidoras.Visible = hay and cur ~= 2
end

-- lo que cambia la estructura de una página (freidoras, objetivo) redibuja; la plata y los
-- contadores se actualizan en su sitio, sin rearmar
local ATRIBUTOS_ESTRUCTURA = { "NivelesFreidoras", "Freidoras", "CostoFreidora", "MisionTexto", "NombreEtapa" }
firmaActual = function()
	local partes = {}
	for _, a in ATRIBUTOS_ESTRUCTURA do
		partes[#partes + 1] = tostring(jugador:GetAttribute(a))
	end
	return table.concat(partes, "|")
end
refrescar = function()
	if not abierto or girando or arrastre then return end
	firma = firmaActual()
	pintar()
end
for _, a in ATRIBUTOS_ESTRUCTURA do
	jugador:GetAttributeChangedSignal(a):Connect(function()
		if firmaActual() ~= firma then refrescar() end
	end)
end
task.spawn(function()
	while true do
		task.wait(0.25)
		revisarPuntos()
		if abierto and not girando then
			for _, fn in binds do pcall(fn) end
		end
	end
end)

gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustarEscala)
ajustarEscala()
