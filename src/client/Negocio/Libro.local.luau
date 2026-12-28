-- El libro de la tienda: el menú del juego. Un libro viejo de cocina, abierto: tapa de cuero
-- raspada, hojas manchadas y rotas, y pestañas de tela a la derecha (Tienda, Cocina, Metas, Cuentas).
-- Al cambiar de pestaña la hoja se dobla como papel: se parte en tiras, cada tira lleva su
-- pedazo de la página de verdad y la sombra cambia con la curva. Siempre es una sola hoja. También se puede arrastrar la esquina de la hoja.
-- Se abre con el botón de la izquierda, con B o con Select (control).
-- Cada freidora es una máquina distinta que se compra; ninguna se mejora. Aquí se compran (Tienda) y
-- se ponen o se guardan (Cocina): el libro pide por RemoteEvent y el servidor valida y cobra. Para
-- poner una, el libro se cierra y Colocacion.local.luau saca el fantasma: el jugador escoge el lugar.
-- Solo lee atributos del jugador: nunca suma plata ni compra por su cuenta.
-- Los dibujos salen de art/libro (Muebles y Estilos están escondidas hasta que tengan contenido).
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local jugador = Players.LocalPlayer
local catalogo = ReplicatedStorage:WaitForChild("CatalogoFreidoras")
local comprarRemoto = ReplicatedStorage:WaitForChild("ComprarFreidora")
local guardarRemoto = ReplicatedStorage:WaitForChild("GuardarFreidora")
local MAXIMO = catalogo:GetAttribute("Maximo") or 5
local comprada = 0 -- nivel que se acaba de pedir en la Tienda
local ponerEnLocal -- se define con abrir y cerrar
local cocinaLlena -- se define con los datos
local SEGUNDOS = catalogo:GetAttribute("Segundos") or 5

local TINTA = Color3.fromHex("3A2210")
local PAPEL = Color3.fromHex("F6E6C2")
local CREMA = Color3.fromHex("FFF6E0")

-- sonidos: faltan los audios (subir assets pide permiso). Con el id vacío no suena nada.
local SONIDO_HOJA = ""
local SONIDO_TOC = ""

-- imágenes subidas a Roblox (art/libro y art/iconos). Con el id vacío el libro funciona
-- igual, con cajas de color y el modelo 3D de cada freidora (faltan los íconos 4 y 5).
local IMAGENES = {
	hojas = "rbxassetid://132593899046296",
	tapa = "rbxassetid://110018887096704",
	piezas = "rbxassetid://75751503251995",
	freidora1 = "rbxassetid://133657369297222",
	freidora2 = "rbxassetid://79677784515547",
	freidora3 = "rbxassetid://92714934873670",
	freidora4 = "", freidora5 = "",
}
local function hayImagen(cual)
	return IMAGENES[cual] ~= ""
end
local function ponerImagen(o, cual)
	o.Image = IMAGENES[cual]
end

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

-- piezas dibujadas de libro_piezas.png: r = pedazo de la imagen; corte = centro que se estira
-- (las esquinas no) y k = tamaño de esas esquinas; color y radio = la caja si no hay imagen
local PIEZAS = {
	marco = { r = { 0, 0, 240, 160 }, corte = { 28, 28, 212, 132 }, k = 0.55, color = "FBEFCF", radio = 10 },
	marcoSi = { r = { 248, 0, 240, 160 }, corte = { 28, 28, 212, 132 }, k = 0.55, color = "F2C666", radio = 10 },
	placa = { r = { 496, 0, 240, 72 }, corte = { 26, 24, 214, 48 }, k = 0.7, color = "4A2A18", radio = 4 },
	cinta = { r = { 744, 0, 260, 64 }, corte = { 36, 20, 224, 44 }, k = 0.55, color = "FBEBC0", radio = 2 },
	verde = { r = { 0, 168, 248, 88 }, corte = { 30, 26, 218, 60 }, k = 0.75, color = "4C8A33", radio = 8 },
	mostaza = { r = { 256, 168, 248, 88 }, corte = { 30, 26, 218, 60 }, k = 0.6, color = "CC8A2C", radio = 8 },
	barra = { r = { 512, 168, 248, 48 }, corte = { 22, 18, 226, 30 }, k = 0.8, color = "C9A66A", radio = 4 },
	relleno = { r = { 768, 168, 248, 48 }, corte = { 14, 18, 234, 30 }, k = 0.8, color = "D98A22", radio = 4 },
	adornoIzq = { r = { 512, 256, 150, 52 } },
	adornoDer = { r = { 672, 256, 150, 52 } },
	separador = { r = { 512, 224, 496, 26 } },
	foto = { r = { 0, 264, 424, 306 }, color = "B9643A", radio = 4 },
	tela = { r = { 432, 316, 124, 112 }, color = "FFFFFF", radio = 10 },
	icoTienda = { r = { 568, 316, 100, 100 }, color = "F6CE6B", radio = 8 },
	icoCocina = { r = { 676, 316, 100, 100 }, color = "F6CE6B", radio = 8 },
	icoMetas = { r = { 784, 316, 100, 100 }, color = "F6CE6B", radio = 8 },
	icoCuentas = { r = { 892, 316, 100, 100 }, color = "F6CE6B", radio = 8 },
	sello = { r = { 432, 440, 110, 112 }, color = "B3261E", radio = 32 },
	moneda = { r = { 556, 440, 90, 92 }, color = "EDBE55", radio = 40 },
	bunuelo = { r = { 656, 440, 90, 92 }, color = "E39A3B", radio = 40 },
	sorpresa = { r = { 756, 440, 110, 110 }, color = "C9A66A", radio = 40 },
	libro = { r = { 0, 580, 200, 224 }, color = "8B3220", radio = 8 },
	marcapaginas = { r = { 212, 580, 40, 148 }, color = "B3261E", radio = 0 },
}
local escalaBase = 1 -- cuánto se achica o agranda el libro para caber en la pantalla
local cortadas = setmetatable({}, { __mode = "k" }) -- las que tienen corte: sus esquinas siguen esa escala

local function pieza(padre, nombre, props)
	local d = PIEZAS[nombre]
	local o
	if hayImagen("piezas") then
		o = Instance.new("ImageLabel")
		ponerImagen(o, "piezas")
		o.ImageRectOffset = Vector2.new(d.r[1], d.r[2])
		o.ImageRectSize = Vector2.new(d.r[3], d.r[4])
		o.BackgroundTransparency = 1
		if d.corte then
			o.ScaleType = Enum.ScaleType.Slice
			o.SliceCenter = Rect.new(d.corte[1], d.corte[2], d.corte[3], d.corte[4])
			o.SliceScale = d.k * escalaBase
			cortadas[o] = d.k
		end
	else
		o = Instance.new("Frame")
		if d.color then
			o.BackgroundColor3 = Color3.fromHex(d.color)
			redondear(o, d.radio)
			borde(o, TINTA, 2.5)
		else
			o.BackgroundTransparency = 1
		end
	end
	o.Name = nombre
	o.BorderSizePixel = 0
	o.Size = UDim2.fromScale(1, 1)
	o.ZIndex = 0
	for k, v in props or {} do
		o[k] = v
	end
	o.Parent = padre
	return o
end

-- cambia el dibujo de una pieza ya puesta (del mismo tamaño y corte)
local function cambiarPieza(o, nombre)
	local d = PIEZAS[nombre]
	if o:IsA("ImageLabel") then
		o.ImageRectOffset = Vector2.new(d.r[1], d.r[2])
	else
		o.BackgroundColor3 = Color3.fromHex(d.color)
	end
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

-- botón del libro (a la izquierda): el libro cerrado, el nombre debajo y una teclita en la
-- esquina que dice con qué se abre ---------------------------------------------------

local function degradado(arriba, abajo, rotacion)
	return {
		Rotation = rotacion,
		Color = ColorSequence.new(Color3.fromHex(arriba), Color3.fromHex(abajo)),
	}
end

local abrirBoton = nuevo("TextButton", {
	Name = "Abrir",
	Position = UDim2.new(0, 14, 0, 84),
	Size = UDim2.fromOffset(76, 104),
	BackgroundTransparency = 1,
	AutoButtonColor = false,
	Text = "",
	Visible = false,
}, gui)

local aro = nuevo("Frame", {
	Name = "Dibujo", Size = UDim2.fromOffset(74, 82), BackgroundTransparency = 1,
}, abrirBoton)
pieza(aro, "libro")
-- punto rojo: ya alcanza para comprar la siguiente freidora
local puntoAbrir = nuevo("Frame", {
	Name = "Punto", Position = UDim2.fromOffset(56, -4), Size = UDim2.fromOffset(22, 22),
	BackgroundColor3 = Color3.fromHex("D8392E"), Visible = false, ZIndex = 7,
}, aro)
redondear(puntoAbrir, 11)
borde(puntoAbrir, TINTA, 3)

local nombreBoton = nuevo("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 82),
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
local TIRAS = 6 -- en cuántas tiras se parte la hoja que gira
local ANCHO_TIRA = ANCHO_PAG / TIRAS

local PESTANAS = {
	{ id = "tienda", nombre = "Tienda", pieza = "icoTienda", color = Color3.fromHex("C24A34") },
	{ id = "cocina", nombre = "Cocina", pieza = "icoCocina", color = Color3.fromHex("CE8A2A") },
	-- cuando tengan contenido (sus páginas ya están en Render):
	-- { id = "muebles", nombre = "Muebles", pieza = "icoTienda", color = Color3.fromHex("27C4B0") },
	-- { id = "estilos", nombre = "Estilos", pieza = "icoTienda", color = Color3.fromHex("7B61FF") },
	{ id = "metas", nombre = "Metas", pieza = "icoMetas", color = Color3.fromHex("4B7DA3") },
	{ id = "cuentas", nombre = "Cuentas", pieza = "icoCuentas", color = Color3.fromHex("6A9146") },
}
local N = #PESTANAS
local abierto, girando, objetivo = false, false, 1
local irA, refrescar, num, firmaActual, pintarDerecha, enfocar
local firma = ""
local binds = {} -- por cada página dibujada, las funciones que actualizan sus números
local colector = {} -- donde bind() guarda las de la página que se está dibujando
local arrastre = nil
local elegida = 0 -- freidora elegida en la tienda (0 = la que conviene comprar)

local function disponible()
	return true -- el botón se ve siempre (antes aparecía al terminar el tutorial)
end

local function menosAnimacion()
	if jugador:GetAttribute("MenosAnimacion") == true or GuiService.ReducedMotionEnabled then return true end
	local ok, v = pcall(function()
		return UserSettings():GetService("UserGameSettings").ReducedMotion
	end)
	return ok and v == true
end

-- crece al pasar el ratón y se hunde al tocarlo
local function reaccion(boton)
	local escala = nuevo("UIScale", { Scale = 1 }, boton)
	local function a(valor, tiempo)
		TweenService:Create(escala, TweenInfo.new(tiempo, Enum.EasingStyle.Quad), { Scale = valor }):Play()
	end
	boton.MouseEnter:Connect(function() a(1.07, 0.1) end)
	boton.MouseLeave:Connect(function() a(1, 0.1) end)
	boton.MouseButton1Down:Connect(function() a(0.92, 0.05) end)
	boton.MouseButton1Up:Connect(function() a(1, 0.1) end)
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
local function ajustarEscala()
	local v = gui.AbsoluteSize
	escalaBase = math.max(0.3, math.min(v.X / (ANCHO_ESCENA + 20), v.Y / (ALTO_ESCENA + 10), 1.5))
	escalaEscena.Scale = escalaBase
	for o, k in cortadas do o.SliceScale = k * escalaBase end
end

local tituloLibro = nuevo("TextLabel", {
	Position = UDim2.fromOffset(24, 10), Size = UDim2.fromOffset(500, 44), BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne, Text = "Libro de la tienda", TextSize = 32, TextColor3 = Color3.new(1, 1, 1),
	TextXAlignment = Enum.TextXAlignment.Left,
}, escena)
nuevo("UIStroke", { Color = Color3.fromHex("5A2406"), Thickness = 3 }, tituloLibro)

-- tapa de cuero gastada; el canto de las hojas viene en el mismo dibujo
pieza(escena, "marcapaginas", { Position = UDim2.fromOffset(330, 600), Size = UDim2.fromOffset(20, 66), ZIndex = 1 })
if hayImagen("tapa") then
	local tapaLibro = nuevo("ImageLabel", {
		Name = "Tapa", Position = UDim2.fromOffset(LIBRO_X - 30, LIBRO_Y - 28), Size = UDim2.fromOffset(960, 600),
		BackgroundTransparency = 1, ZIndex = 2,
	}, escena)
	ponerImagen(tapaLibro, "tapa")
else
	local tapaLibro = nuevo("Frame", {
		Name = "Tapa", Position = UDim2.fromOffset(4, 68), Size = UDim2.fromOffset(932, 572), BackgroundColor3 = Color3.fromHex("7E2A1C"), ZIndex = 2,
	}, escena)
	redondear(tapaLibro, 12)
	borde(tapaLibro, TINTA, 5)
end

-- el papel de una página (la hoja que gira usa el mismo)
local function papel(padre, lado)
	if hayImagen("hojas") then
		local h = nuevo("ImageLabel", {
			Name = "Papel", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0,
			ImageRectOffset = Vector2.new(lado == "l" and 0 or 512, 0), ImageRectSize = Vector2.new(512, 614),
		}, padre)
		ponerImagen(h, "hojas")
	else
		local h = nuevo("Frame", {
			Name = "Papel", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 0,
		}, padre)
		nuevo("UIGradient", {
			Rotation = lado == "l" and 0 or 180,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHex("DDBF86")), ColorSequenceKeypoint.new(0.1, Color3.fromHex("EFDCB0")),
				ColorSequenceKeypoint.new(0.85, Color3.fromHex("E8D09A")), ColorSequenceKeypoint.new(1, Color3.fromHex("9C7A4A")),
			}),
		}, h)
	end
end

local function mitadDePagina(nombre, x)
	local m = nuevo("Frame", {
		Name = nombre,
		Position = UDim2.fromOffset(x, LIBRO_Y),
		Size = UDim2.fromOffset(ANCHO_PAG, ALTO_PAG),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 4,
	}, escena)
	papel(m, nombre == "Izquierda" and "l" or "r")
	-- sombra que cae sobre la página mientras pasa la hoja
	nuevo("Frame", {
		Name = "Sombra", Position = UDim2.fromOffset(6, 8), Size = UDim2.new(1, -12, 1, -16), BackgroundColor3 = Color3.fromHex("2A1405"),
		BackgroundTransparency = 1, ZIndex = 9, Active = false,
	}, m)
	return m
end
local mitadIzq = mitadDePagina("Izquierda", LIBRO_X)
local mitadDer = mitadDePagina("Derecha", LIBRO_X + ANCHO_PAG)

-- capa donde gira la hoja (mide lo mismo que el libro abierto)
local capaHoja = nuevo("Frame", {
	Name = "CapaHoja",
	Position = UDim2.fromOffset(LIBRO_X, LIBRO_Y),
	Size = UDim2.fromOffset(2 * ANCHO_PAG, ALTO_PAG),
	BackgroundTransparency = 1,
	ZIndex = 6,
}, escena)

-- páginas -------------------------------------------------------------------------

-- páginas completas: dibujos y tarjetas del paquete LibroTienda, con datos reales
local dibujarPagina, dibujarIcono, formatear
do
local VERDE_TINTA = Color3.fromHex("23621F") -- tinta verde de los números
local METAL = { "a9b2bd", "8fb3dd", "c6ccd6", "6d7bff", "ffcf4a" }
local INK = Color3.fromHex("3a2210")
local GOLD = Color3.fromHex("ffc42e")
local GREEN = Color3.fromHex("4cd964")
local ORANGE = Color3.fromHex("ff9a1f")
local RED = Color3.fromHex("ff5a5f")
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
-- Íconos dibujados con cajas redondeadas. La freidora usa su dibujo de art/iconos o, si
-- todavía no tiene, el modelo 3D que se pone en la cocina.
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

	if kind == "fritadora" then
		local nivel = o.lvl or 1
		if hayImagen("freidora" .. nivel) then
			local i = make("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Fit }, h)
			ponerImagen(i, "freidora" .. nivel)
			return h
		end
		-- sin dibujo todavía: el modelo 3D que se pone en la cocina, quieto
		local modelo = catalogo:FindFirstChild(tostring(nivel))
		if modelo then
			local v = make("ViewportFrame", {
				BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
				Ambient = Color3.fromRGB(190, 175, 155), LightColor = Color3.fromRGB(255, 240, 215), LightDirection = Vector3.new(-1, -1.5, 1),
			}, h)
			local copia = modelo:Clone()
			copia.Parent = v
			local caja, tam = copia:GetBoundingBox()
			local camara = make("Camera", { FieldOfView = 30 }, v)
			camara.CFrame = CFrame.lookAt(caja.Position + Vector3.new(0.6, 0.55, -1).Unit * tam.Magnitude * 1.95, caja.Position)
			v.CurrentCamera = camara
			return h
		end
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
	if o.silueta then
		for _, d in h:GetDescendants() do
			if d:IsA("Frame") then
				d.BackgroundColor3 = Color3.fromHex("8a7a5c")
			elseif d:IsA("UIStroke") then
				d.Color = Color3.fromHex("8a7a5c")
			end
		end
	end
	return h
end
dibujarIcono = Icon.build
formatear = fmt
-- tabla pintada con clavos; estilo = "verde" (lo principal) o "mostaza" (lo demás)
local function button(p, x, y, w, h, str, estilo, cb)
	local b = make("TextButton", {
		Name = estilo == "verde" and "Principal" or "Boton", -- con control, el libro elige el principal al abrir
		AutoButtonColor = false,
		Text = "",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), -- para que crezca desde el centro
		Position = UDim2.fromScale(x + w / 2, y + h / 2),
		Size = UDim2.fromScale(w, h),
	}, p)
	pieza(b, estilo)
	local sc = make("UIScale", { Scale = 1 }, b)
	txt(b, 0.08, 0.12, 0.84, 0.66, str, { a = "Center", c = CREMA, outline = true, max = 34 })
	local function tw(s, t)
		TweenService:Create(sc, TweenInfo.new(t, Enum.EasingStyle.Quad), { Scale = s }):Play()
	end
	b.MouseEnter:Connect(function()
		tw(1.05, 0.1)
	end)
	b.MouseLeave:Connect(function()
		tw(1, 0.1)
	end)
	b.MouseButton1Down:Connect(function()
		tw(0.93, 0.06)
	end)
	b.MouseButton1Up:Connect(function()
		tw(1, 0.08)
	end)
	b.Activated:Connect(function()
		if not girando then cb() end
	end)
	return b
end

local function cardFrame(p, x, y, w, h)
	local f = frame(p, x, y, w, h)
	pieza(f, "marco")
	return f
end

local function cardBtn(p, x, y, w, h, selected, cb)
	local b = make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
	}, p)
	local fondoMarco = pieza(b, selected and "marcoSi" or "marco")
	b.Activated:Connect(function()
		if not girando then cb() end
	end)
	return b, fondoMarco
end

-- tira de papel con un texto corto
local function chip(p, x, y, w, h, str)
	local f = frame(p, x, y, w, h)
	pieza(f, "cinta")
	return txt(f, 0.11, 0.16, 0.78, 0.64, str, { a = "Center", max = 26 })
end

local function bar(p, x, y, w, h)
	local bg = frame(p, x, y, w, h)
	pieza(bg, "barra")
	local dentro = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10) }, bg)
	local relleno = pieza(dentro, "relleno", { ZIndex = 1, Size = UDim2.fromScale(0, 1), Visible = false })
	return function(parte) -- 0 a 1; casi vacía no se dibuja (quedaría una rayita)
		parte = math.clamp(parte, 0, 1)
		relleno.Visible = parte > 0.03
		relleno.Size = UDim2.fromScale(parte, 1)
	end
end

local function slot(p, x, y, w, h, kind, o)
	local s = frame(p, x, y, w, h)
	Icon.build(kind, s, o)
	return s
end

-- título en una placa de tinta, con cucharones y buñuelos a los lados si es corto
local function header(c, title)
	local largo = #title > 13
	local x, w = largo and 0.06 or 0.21, largo and 0.88 or 0.58
	local f = frame(c, x, 0, w, 0.115)
	pieza(f, "placa")
	txt(f, 0.08, 0.17, 0.84, 0.66, title, { a = "Center", c = CREMA, max = 34 })
	if not largo then
		pieza(c, "adornoIzq", { Position = UDim2.fromScale(0, 0.012), Size = UDim2.fromScale(0.2, 0.088) })
		pieza(c, "adornoDer", { Position = UDim2.fromScale(0.8, 0.012), Size = UDim2.fromScale(0.2, 0.088) })
	end
end

local function separador(c, y)
	pieza(c, "separador", { Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, 0.04) })
end

local function bind(fn)
	fn()
	colector[#colector + 1] = fn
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
		precio = m and m:GetAttribute("Precio") or math.huge,
	}
end

local NIVELES = 0 -- cuántas freidoras distintas hay en el catálogo
while catalogo:FindFirstChild(tostring(NIVELES + 1)) do NIVELES += 1 end

-- lista de números que publica el servidor ("2,1,0,0,0")
local function lista(nombre, cuantos)
	local t = table.create(cuantos, 0)
	local s = jugador:GetAttribute(nombre)
	if typeof(s) == "string" then
		local k = 0
		for v in s:gmatch("%d+") do
			k += 1
			if k <= cuantos then t[k] = tonumber(v) end
		end
	end
	return t
end

-- nivel de la freidora de cada puesto de la cocina; 0 = puesto vacío
local function nivelesPorPuesto()
	return lista("NivelesFreidoras", MAXIMO)
end

-- ya no cabe otra puesta: primero hay que guardar una
cocinaLlena = function()
	return num("Freidoras") >= MAXIMO
end

-- cuántas máquinas guardadas hay de cada nivel
local function bodega()
	return lista("InvFreidoras", NIVELES)
end

-- cuántas tiene de cada nivel (puestas y guardadas) y cuál es la mejor
local function misMaquinas()
	local t, mejor = bodega(), 0
	for _, nivel in nivelesPorPuesto() do
		if nivel > 0 then t[nivel] += 1 end
	end
	for nivel, n in t do
		if n > 0 then mejor = nivel end
	end
	return t, mejor
end

-- buñuelos por segundo entre todas las freidoras puestas
local function ritmo()
	local total = 0
	for _, nivel in nivelesPorPuesto() do
		if nivel > 0 then total += datosNivel(nivel).produccion / SEGUNDOS end
	end
	return total * math.max(1, num("MultEtapa"))
end

local function moneda(p, x, y, w, h)
	local f = frame(p, x, y, w, h)
	make("UIAspectRatioConstraint", { AspectRatio = 1 }, f)
	pieza(f, "moneda")
	return f
end

-- mientras no alcanza la plata: una barra que se llena ("350 / 800"); cuando alcanza, un
-- botón verde que late. El servidor vuelve a revisar la plata y cobra.
local function botonCompra(c, y, h, verbo, costo, cb)
	local falta = frame(c, 0.05, y, 0.9, h)
	local relleno = bar(falta, 0, 0.12, 1, 0.76)
	local cifras = txt(falta, 0.05, 0.22, 0.9, 0.56, "", { a = "Center", max = 32 })
	local b, esperando = nil, false
	b = button(c, 0.05, y, 0.9, h, `{verbo}  {fmt(costo)}`, "verde", function()
		-- un toque = un pedido: muestra "..." hasta que el servidor conteste (la compra
		-- redibuja la página) o pasen 2 segundos
		if esperando then return end
		esperando = true
		local letrero = b:FindFirstChildWhichIsA("TextLabel")
		local antes = letrero.Text
		letrero.Text = "..."
		cb()
		task.delay(2, function()
			esperando = false
			if letrero.Parent then letrero.Text = antes end
		end)
	end)
	local latir = nil
	bind(function()
		local plata = num("Plata")
		local alcanza = plata >= costo
		b.Visible = alcanza
		falta.Visible = not alcanza
		relleno(costo > 0 and plata / costo or 1)
		cifras.Text = `{fmt(plata)} / {fmt(costo)}`
		if alcanza and not latir and not menosAnimacion() then
			latir = TweenService:Create(b, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
				Size = UDim2.fromScale(0.95, h * 1.08),
			})
			latir:Play()
		elseif not alcanza and latir then
			latir:Cancel()
			latir = nil
		end
	end)
end

-- foto pegada con cinta
local function tarjetaFondo(c, x, y, w, h)
	local show = frame(c, x, y, w, h)
	pieza(show, "foto")
	return show
end

local function barraObjetivo(c, y, h)
	local goal = cardFrame(c, 0, y, 1, h)
	local nombre = txt(goal, 0.07, 0.1, 0.86, 0.38, "", { max = 26, a = "Center" })
	local fill = bar(goal, 0.07, 0.52, 0.86, 0.32)
	local cifras = txt(goal, 0.1, 0.57, 0.8, 0.22, "", { a = "Center", max = 20 })
	bind(function()
		local texto = jugador:GetAttribute("MisionTexto")
		local meta = num("MisionMeta")
		if typeof(texto) == "string" and texto ~= "" then
			nombre.Text = texto
			fill(meta > 0 and num("MisionValor") / meta or 0)
			cifras.Text = `{fmt(num("MisionValor"))} / {fmt(meta)}`
		else
			nombre.Text = "Sigue las pistas del juego"
			fill(0)
			cifras.Text = ""
		end
	end)
end

local Render = {}

-- cinco casillas: dos filas de dos y una ancha abajo
local function casilla(i)
	local y = 0.14 + (i - 1) // 2 * 0.285
	if i == 5 then return 0, y, 1, 0.27, true end
	return (i - 1) % 2 * 0.51, y, 0.49, 0.27, false
end

-- la tienda: cada freidora es un producto distinto; se puede comprar otra igual cuantas veces quiera
Render.tienda = function(side, c)
	local tengo, mejor = misMaquinas()
	local tope = math.min(mejor + 1, NIVELES) -- hasta dónde se conoce; lo demás es sorpresa
	if elegida < 1 or elegida > tope then
		elegida = math.clamp(num("SiguienteFreidora"), 1, tope)
	end
	if side == "l" then
		header(c, "Freidoras")
		local fondos = {}
		local function elegir(nivel)
			if nivel == elegida then return end
			elegida = nivel
			for n, f in fondos do cambiarPieza(f, n == nivel and "marcoSi" or "marco") end
			pintarDerecha()
		end
		for nivel = 1, NIVELES do
			local x, y, w, h, ancha = casilla(nivel)
			if nivel <= tope then
				local b, f = cardBtn(c, x, y, w, h, nivel == elegida, function() elegir(nivel) end)
				fondos[nivel] = f
				local precio
				if ancha then
					slot(b, 0.02, -0.05, 0.48, 1.1, "fritadora", { lvl = nivel })
					precio = frame(b, 0.48, 0.5, 0.48, 0.32)
				else
					slot(b, 0.05, -0.07, 0.9, 0.86, "fritadora", { lvl = nivel })
					precio = frame(b, 0.08, 0.67, 0.84, 0.29)
				end
				pieza(precio, "cinta")
				moneda(precio, 0.13, 0.13, 0.2, 0.7)
				txt(precio, 0.34, 0.14, 0.52, 0.66, fmt(datosNivel(nivel).precio), { max = 24, a = "Center" })
				if tengo[nivel] > 0 then
					txt(b, ancha and 0.5 or 0.64, 0.06, 0.3, 0.24, `x{tengo[nivel]}`, { a = ancha and "Center" or "Right", max = 24 })
				else
					local nueva = txt(b, ancha and 0.5 or 0.04, 0.07, 0.46, 0.22, "¡Nueva!", { max = 22, c = Color3.fromHex("FFD36B"), outline = true })
					nueva.Rotation = -6
				end
			else
				local f = cardFrame(c, x, y, w, h)
				local s = frame(f, 0.2, 0.14, 0.6, 0.72)
				make("UIAspectRatioConstraint", { AspectRatio = 1 }, s)
				s.AnchorPoint = Vector2.new(0.5, 0.5)
				s.Position = UDim2.fromScale(0.5, 0.5)
				pieza(s, "sorpresa")
				if not hayImagen("piezas") then txt(s, 0.1, 0.1, 0.8, 0.8, "?", { a = "Center", max = 60 }) end
			end
		end
	else
		local nivel = elegida
		local d = datosNivel(nivel)
		header(c, d.nombre)
		local show = tarjetaFondo(c, 0.06, 0.125, 0.88, 0.52)
		slot(show, 0.08, 0.02, 0.84, 0.96, "fritadora", { lvl = nivel })
		chip(c, 0, 0.655, 0.49, 0.095, "¡Fríe sola!")
		-- cada 5 segundos da números enteros, más fáciles que "0,4 por segundo"
		chip(c, 0.51, 0.655, 0.49, 0.095, `+{fmtRate(d.produccion / SEGUNDOS * 5)} cada 5 s`)
		local destino = cocinaLlena() and "Cocina llena: va a la bodega" or "Tú escoges dónde ponerla"
		txt(c, 0.02, 0.76, 0.96, 0.065, destino, { a = "Center", max = 20 })
		botonCompra(c, 0.835, 0.155, "Comprar", d.precio, function()
			comprada = nivel
			comprarRemoto:FireServer(nivel)
		end)
	end
end

-- la cocina: qué máquinas están puestas (izquierda) y cuáles guardadas (derecha)
Render.cocina = function(side, c)
	local puestos = nivelesPorPuesto()
	local cuantas = 0
	for _, nivel in puestos do
		if nivel > 0 then cuantas += 1 end
	end
	local llena = cocinaLlena()
	if side == "l" then
		header(c, "Mi cocina")
		for i, nivel in puestos do
			local x, y, w, h, ancha = casilla(i)
			local f = cardFrame(c, x, y, w, h)
			if nivel > 0 then
				local solo = cuantas == 1 -- siempre queda una para freír
				if ancha then
					slot(f, 0.02, -0.05, 0.48, 1.1, "fritadora", { lvl = nivel })
				else
					slot(f, 0.05, solo and 0 or -0.07, 0.9, solo and 1 or 0.86, "fritadora", { lvl = nivel })
				end
				if not solo then
					button(f, ancha and 0.5 or 0.1, ancha and 0.33 or 0.66, ancha and 0.44 or 0.8, ancha and 0.36 or 0.31, "Guardar", "mostaza", function()
						guardarRemoto:FireServer(i)
					end)
				end
			else
				txt(f, 0.1, 0.35, 0.8, 0.3, "Vacío", { a = "Center", max = 24 }).TextTransparency = 0.45
			end
		end
	else
		header(c, "Bodega")
		local fila = 0
		for nivel, n in bodega() do
			if n > 0 then
				local f = cardFrame(c, 0, 0.14 + fila * 0.145, 1, 0.135)
				fila += 1
				slot(f, 0.01, -0.08, 0.2, 1.16, "fritadora", { lvl = nivel })
				txt(f, 0.21, 0.1, 0.4, 0.44, datosNivel(nivel).nombre, { max = 20 })
				txt(f, 0.21, 0.54, 0.4, 0.34, `x{n}`, { max = 20 })
				if not llena then
					button(f, 0.63, 0.12, 0.34, 0.78, "Poner", "mostaza", function() ponerEnLocal(nivel) end)
				else
					txt(f, 0.63, 0.2, 0.34, 0.6, "Cocina llena", { a = "Center", max = 17 })
				end
			end
		end
		if fila == 0 then
			txt(c, 0.05, 0.34, 0.9, 0.16, "Aquí quedan las freidoras que guardes.", { a = "Center", max = 26 })
		end
		local rt = chip(c, 0.02, 0.885, 0.96, 0.1, "")
		bind(function() rt.Text = `+{fmtRate(ritmo())} buñuelos por segundo` end)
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
		header(c, "Objetivo")
		barraObjetivo(c, 0.16, 0.3)
		separador(c, 0.5)
		txt(c, 0.05, 0.58, 0.9, 0.2, "Cumple uno y aparece el siguiente.", { max = 24, a = "Center" })
	else
		header(c, "Etapa")
		local card = cardFrame(c, 0, 0.16, 1, 0.3)
		local ahora = txt(card, 0.07, 0.12, 0.86, 0.42, "", { a = "Center", max = 34, c = VERDE_TINTA })
		local mult = txt(card, 0.07, 0.56, 0.86, 0.3, "", { a = "Center", max = 24 })
		separador(c, 0.5)
		local sigue = txt(c, 0, 0.57, 1, 0.08, "", { a = "Center", max = 24 })
		local fill = bar(c, 0, 0.67, 1, 0.11)
		local cifras = txt(c, 0.05, 0.69, 0.9, 0.07, "", { a = "Center", max = 22 })
		bind(function()
			local n, s = jugador:GetAttribute("NombreEtapa"), jugador:GetAttribute("SiguienteEtapa")
			ahora.Text = typeof(n) == "string" and n or "-"
			sigue.Text = typeof(s) == "string" and `Sigue: {s}` or ""
			mult.Text = `Todo vale x{fmtRate(math.max(1, num("MultEtapa")))}`
			local costo = num("CostoRenacer")
			fill(costo > 0 and num("Plata") / costo or 0)
			cifras.Text = costo > 0 and `{fmt(num("Plata"))} / {fmt(costo)}` or ""
		end)
		txt(c, 0.03, 0.81, 0.94, 0.14, "Al llenarla aparece ¡RENACER!", { max = 22, a = "Center" })
	end
end

Render.cuentas = function(side, c)
	local filas
	if side == "l" then
		header(c, "Las cuentas")
		filas = {
			{ "Plata", function() return fmt(num("Plata")) end },
			{ "Buñuelos hechos", function() return fmt(num("Producidos")) end },
			{ "Clientes atendidos", function() return fmt(num("Ventas")) end },
		}
	else
		header(c, "Mi negocio")
		filas = {
			{ "Freidoras en la cocina", function() return `{num("Freidoras")} de {MAXIMO}` end },
			{ "Mejor freidora", function() return datosNivel(math.max(1, num("NivelMax"))).nombre end },
			{ "Bóveda", function() return num("Boveda") > 0 and `Nivel {num("Boveda")}` or "Sin bóveda" end },
		}
	end
	for i, r in filas do
		local fila = cardFrame(c, 0, 0.15 + (i - 1) * 0.28, 1, 0.26)
		txt(fila, 0.07, 0.12, 0.86, 0.28, r[1], { max = 22 })
		local v = txt(fila, 0.07, 0.42, 0.86, 0.42, "", { max = 38, c = VERDE_TINTA })
		bind(function() v.Text = r[2]() end)
	end
end

	function dibujarPagina(marco, i, lado)
		-- deja libre el lomo (oscuro) y la hilera de buñuelos dibujada al pie
		local inner = frame(marco, lado == "l" and 0.06 or 0.1, 0.045, 0.84, 0.875)
		Render[PESTANAS[i].id](lado, inner)
	end
end

-- el contenido de una página va en un marco aparte: así el que sigue se prepara escondido
-- mientras gira la hoja y al aterrizar solo se cambia uno por otro
local contenidos = {} -- mitad -> marco visible
local function crearContenido(mitad, i, lado)
	local c = nuevo("Frame", { Name = "Contenido", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 })
	colector = {}
	dibujarPagina(c, i, lado)
	binds[c] = colector
	c.Parent = mitad
	return c
end

local function quitarContenido(c)
	if not c then return end
	binds[c] = nil
	c:Destroy()
end

local function pintarMitad(mitad, i, lado)
	quitarContenido(contenidos[mitad])
	contenidos[mitad] = crearContenido(mitad, i, lado)
end

-- copia plana de una página: cada pieza suelta con su lugar en píxeles de la escena, para
-- repartirla entre las tiras de la hoja (cada tira solo carga lo que le toca)
local function aplanar(contenido)
	local k = contenido.AbsoluteSize.X / ANCHO_PAG
	local origen = contenido.AbsolutePosition
	local piezas = {}
	local function ver(obj)
		for _, h in obj:GetChildren() do
			if h:IsA("GuiObject") and h.Visible then
				if h.BackgroundTransparency < 1 or h:IsA("TextLabel") or h:IsA("ImageLabel") or h:IsA("ViewportFrame") then
					local p
					if h:FindFirstChildWhichIsA("GuiObject") then
						-- tarjeta o botón: solo el fondo con sus esquinas y borde; lo de adentro va aparte
						p = nuevo("Frame", { BackgroundColor3 = h.BackgroundColor3, BackgroundTransparency = h.BackgroundTransparency, BorderSizePixel = 0 })
						for _, hijo in h:GetChildren() do
							if hijo:IsA("UICorner") or hijo:IsA("UIStroke") or hijo:IsA("UIGradient") then hijo:Clone().Parent = p end
						end
					else
						p = h:Clone()
						local proporcion = p:FindFirstChildOfClass("UIAspectRatioConstraint")
						if proporcion then proporcion:Destroy() end
					end
					local lugar, tam = (h.AbsolutePosition - origen) / k, h.AbsoluteSize / k
					p.AnchorPoint = Vector2.zero
					p.Size = UDim2.fromOffset(tam.X, tam.Y)
					p.ZIndex = #piezas + 1
					local margen = 5 + (h.Rotation ~= 0 and tam.Magnitude / 4 or 0)
					piezas[#piezas + 1] = { obj = p, lugar = lugar, desde = lugar.X - margen, hasta = lugar.X + tam.X + margen }
				end
				ver(h)
			end
		end
	end
	ver(contenido)
	return piezas
end

-- pestañas ------------------------------------------------------------------------

local cur = 1 -- pestaña abierta
local botonesTab = {}
-- lengüetas de tela cosida que salen de debajo de las hojas; la abierta sale más
local ANCHO_TAB, ALTO_TAB = 106, 98
local XTAB, XTAB_ACTIVA = 886 + ANCHO_TAB / 2, 904 + ANCHO_TAB / 2

for i, p in PESTANAS do
	local b = nuevo("TextButton", {
		Name = "Pestana" .. i,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(XTAB, 124 + (i - 1) * 108 + ALTO_TAB / 2),
		Size = UDim2.fromOffset(ANCHO_TAB, ALTO_TAB),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 3,
	}, escena)
	local tela = pieza(b, "tela")
	if tela:IsA("ImageLabel") then tela.ImageColor3 = p.color else tela.BackgroundColor3 = p.color end
	pieza(b, p.pieza, { Position = UDim2.fromOffset(42, 11), Size = UDim2.fromOffset(52, 52), ZIndex = 2 })
	local nombre = nuevo("TextLabel", {
		Position = UDim2.new(0, 34, 1, -37), Size = UDim2.fromOffset(68, 24), BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne, Text = p.nombre, TextSize = 16, TextColor3 = CREMA, ZIndex = 3,
	}, b)
	nuevo("UIStroke", { Color = Color3.fromHex("1E1512"), Thickness = 2 }, nombre)
	-- punto rojo: alcanza para comprar la siguiente
	local punto = nuevo("Frame", {
		Name = "Punto", Position = UDim2.new(1, -20, 0, -6), Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = Color3.fromHex("D8392E"), Visible = false, ZIndex = 7,
	}, b)
	nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, punto)
	borde(punto, TINTA, 3)
	reaccion(b)
	botonesTab[i] = b
end

local function marcarPestana(cual)
	for i, b in botonesTab do
		local x = i == cual and XTAB_ACTIVA or XTAB
		TweenService:Create(b, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Position = UDim2.fromOffset(x, b.Position.Y.Offset) }):Play()
	end
end

-- esquinas dobladas: se agarran para pasar la hoja con el dedo o el ratón
local function crearOreja(mitad, lado)
	local x = lado == "l" and 0 or ANCHO_PAG
	local pliegue = nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, ALTO_PAG), Size = UDim2.fromOffset(34, 34),
		Rotation = 45, BackgroundColor3 = Color3.fromHex("D2AC6C"), ZIndex = 7,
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

local function mostrarOrejas()
	orejaIzq.Visible = cur > 1
	-- la hoja dibujada ya trae su doblez: el pliegue liso solo va con las cajas de color
	local liso = not hayImagen("hojas")
	plieguIzq.Visible = liso and cur > 1
	orejaDer.Visible = cur < N
	plieguDer.Visible = liso and cur < N
end

local function pintar()
	pintarMitad(mitadIzq, cur, "l")
	pintarMitad(mitadDer, cur, "r")
	marcarPestana(cur)
	mostrarOrejas()
end

pintarDerecha = function()
	if not girando then pintarMitad(mitadDer, cur, "r") end
end

-- la hoja que se dobla -------------------------------------------------------------


local function suave(t)
	return t < 0.5 and 4 * t * t * t or 1 - (-2 * t + 2) ^ 3 / 2
end

-- pasa de la página actual a "sig" en una sola hoja, esté cerca o lejos.
-- Hacia adelante la hoja de la derecha cae a la izquierda; hacia atrás, al revés.
-- porPartes: arma la hoja en varios cuadros (no se nota: queda encima, igual a la página)
local function crearHoja(sig, porPartes)
	local function pausa()
		if porPartes then RunService.RenderStepped:Wait() end
	end
	local avanza = sig > cur
	local ladoBajo, ladoCae = avanza and "r" or "l", avanza and "l" or "r"
	local mitadBajo = avanza and mitadDer or mitadIzq -- la página que queda al descubierto
	local mitadCae = avanza and mitadIzq or mitadDer -- donde aterriza la hoja
	local viejoBajo, viejoCae = contenidos[mitadBajo], contenidos[mitadCae]
	local piezasFrente = aplanar(viejoBajo)
	pausa()
	-- la página de abajo y la que va en la espalda de la hoja se arman con la hoja ya en movimiento, por
	-- partes, para que ningún cuadro cargue con todo el trabajo (celular barato)
	local nuevoBajo, nuevoCae, piezasAtras = nil, nil, nil
	local cuadros = 0
	local function armarBajo()
		if not nuevoBajo then nuevoBajo = crearContenido(mitadBajo, sig, ladoBajo) end
	end
	local function armarCae()
		if nuevoCae then return end
		nuevoCae = crearContenido(mitadCae, sig, ladoCae)
		nuevoCae.Visible = false
	end
	local function armarAtras()
		armarCae()
		if not piezasAtras then piezasAtras = aplanar(nuevoCae) end
	end

	-- una cara de una tira: papel con las piezas que caen en ese pedazo
	local function cara(tira, nombre, idx, piezas, lado)
		local f = nuevo("Frame", {
			Name = nombre, Size = UDim2.fromOffset(ANCHO_PAG, ALTO_PAG), BackgroundTransparency = 1,
		})
		papel(f, lado)
		for _, p in piezas do
			if p.hasta > idx * ANCHO_TIRA and p.desde < (idx + 1) * ANCHO_TIRA then
				local o = p.obj:Clone()
				o.Position = UDim2.fromOffset(p.lugar.X, p.lugar.Y)
				o.Parent = f
			end
		end
		f.Parent = tira -- al final: armarla fuera de la pantalla cuesta mucho menos
		return f
	end

	local hoja = { curl = 1, t = 0 }
	local tiras = {}
	for k = 0, TIRAS - 1 do
		local tira = nuevo("Frame", {
			Name = "Tira" .. k, BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromOffset(ANCHO_TIRA, ALTO_PAG), ZIndex = 6,
		})
		local idxFrente = avanza and k or (TIRAS - 1 - k)
		local idxAtras = avanza and (TIRAS - 1 - k) or k
		local frente = cara(tira, "Frente", idxFrente, piezasFrente, ladoBajo)
		local sombra = nuevo("Frame", {
			Name = "SombraTira", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("2A1405"), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 8,
		}, tira)
		tiras[k + 1] = { tira = tira, frente = frente, atras = nil, sombra = sombra, idxFrente = idxFrente, idxAtras = idxAtras }
		tira.Position = UDim2.fromOffset(avanza and ANCHO_PAG + k * ANCHO_TIRA or ANCHO_PAG - (k + 1) * ANCHO_TIRA, 0)
		frente.Position = UDim2.fromOffset(-idxFrente * ANCHO_TIRA, 0)
		tira.Parent = capaHoja
		if k % 2 == 1 then pausa() end
	end

	for _, p in piezasFrente do p.obj:Destroy() end

	function hoja.poner(t, rezago)
		cuadros += 1
		if cuadros == 2 then armarBajo() elseif cuadros == 3 then armarCae() elseif cuadros == 5 then armarAtras() end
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
			-- el papel no se puede aplastar (la letra se achicaría): la tira muestra su centro
			local corrido = (ANCHO_TIRA - math.abs(ancho)) / 2
			e.frente.Position = UDim2.fromOffset(-e.idxFrente * ANCHO_TIRA - corrido, 0)
			if cs < 0 and not e.atras then
				armarAtras()
				e.atras = cara(e.tira, "Atras", e.idxAtras, piezasAtras, ladoCae)
			end
			if e.atras then
				e.atras.Position = UDim2.fromOffset(-e.idxAtras * ANCHO_TIRA - corrido, 0)
				e.atras.Visible = cs < 0
			end
			e.frente.Visible = cs >= 0
			e.sombra.BackgroundTransparency = 1 - (1 - math.abs(cs)) * 0.55
		end
		-- sombra de la hoja sobre la página de abajo y sobre donde va a caer
		mitadBajo.Sombra.BackgroundTransparency = 1 - math.sin(math.pi * math.min(1, t * 1.6)) * 0.35
		mitadCae.Sombra.BackgroundTransparency = 1 - (t > 0.5 and math.sin(math.pi * (t - 0.5) * 2) * 0.3 or 0)
	end

	local function limpiar()
		for _, e in tiras do e.tira:Destroy() end
		if piezasAtras then
			for _, p in piezasAtras do p.obj:Destroy() end
		end
		mitadBajo.Sombra.BackgroundTransparency = 1
		mitadCae.Sombra.BackgroundTransparency = 1
		mostrarOrejas()
	end

	function hoja.terminar()
		cur = sig
		armarBajo()
		armarCae()
		viejoCae.Visible = false
		task.delay(0.05, function() -- la limpieza, un momento después de aterrizar
			quitarContenido(viejoBajo)
			quitarContenido(viejoCae)
			enfocar()
		end)
		nuevoCae.Visible = true
		contenidos[mitadBajo], contenidos[mitadCae] = nuevoBajo, nuevoCae
		limpiar()
		-- rebote pequeño al aterrizar
		local pos = UDim2.fromOffset(mitadCae == mitadIzq and LIBRO_X or LIBRO_X + ANCHO_PAG, LIBRO_Y)
		TweenService:Create(mitadCae, TweenInfo.new(0.08), { Position = pos + UDim2.fromOffset(0, 2) }):Play()
		task.delay(0.08, function()
			TweenService:Create(mitadCae, TweenInfo.new(0.14, Enum.EasingStyle.Back), { Position = pos }):Play()
		end)
		sonar(SONIDO_TOC, 0.35)
	end

	function hoja.cancelar()
		quitarContenido(nuevoBajo)
		quitarContenido(nuevoCae)
		viejoBajo.Visible = true
		limpiar()
		marcarPestana(cur)
	end

	viejoBajo.Visible = false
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

-- con control: si no hay nada elegido dentro del libro, elige el botón principal de la
-- página o, si no hay, la pestaña abierta
enfocar = function()
	if not abierto or UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then return end
	local elegido = GuiService.SelectedObject
	if elegido and elegido:IsDescendantOf(escena) then return end
	for _, mitad in { mitadDer, mitadIzq } do
		local c = contenidos[mitad]
		local b = c and c:FindFirstChild("Principal", true)
		if b and b.Visible then
			GuiService.SelectedObject = b
			return
		end
	end
	GuiService.SelectedObject = botonesTab[cur]
end

-- si algo cambió (una compra, un objetivo) mientras giraba la hoja, se redibuja al final
local function soltarHoja()
	girando = false
	if firmaActual() ~= firma then refrescar() end
end

irA = function(k)
	objetivo = math.clamp(k, 1, N)
	if arrastre then return end
	marcarPestana(objetivo) -- la pestaña responde de una, sin esperar la hoja
	if girando or objetivo == cur then return end
	girando = true
	latido:Cancel()
	task.spawn(function()
		while cur ~= objetivo do
			local hoja = crearHoja(objetivo, true)
			local rapido = menosAnimacion()
			if rapido then hoja.curl = 0 end
			sonar(SONIDO_HOJA, 0.5)
			animar(hoja, 0, 1, rapido and 0.2 or 0.45)
			hoja.terminar()
		end
		soltarHoja()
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
	local hoja = crearHoja(sig)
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
			animar(a.hoja, a.t, 1, not a.movio and 0.45 or math.max(0.26, (1 - a.t) * 0.7))
			a.hoja.terminar()
			objetivo = cur
			marcarPestana(cur)
		else
			animar(a.hoja, a.t, 0, 0.26)
			a.hoja.cancelar()
		end
		soltarHoja()
	end)
end)

for i, b in botonesTab do
	b.Activated:Connect(function() irA(i) end)
end

-- abrir y cerrar ------------------------------------------------------------------

-- sello de cera
local cerrarBoton = nuevo("TextButton", {
	Name = "Cerrar",
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(938, 66), Size = UDim2.fromOffset(76, 76),
	BackgroundTransparency = 1, AutoButtonColor = false, Text = hayImagen("piezas") and "" or "X",
	Font = Enum.Font.FredokaOne, TextSize = 36, TextColor3 = CREMA, ZIndex = 11,
}, escena)
pieza(cerrarBoton, "sello")

reaccion(cerrarBoton)

-- la plata y el objetivo se ven dentro del libro; los de afuera se esconden para que no asomen detrás
local plataLibro = nuevo("Frame", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(884, 4), Size = UDim2.fromOffset(220, 50),
	BackgroundTransparency = 1,
}, escena)
pieza(plataLibro, "cinta")
pieza(plataLibro, "moneda", { Position = UDim2.fromOffset(22, 6), Size = UDim2.fromOffset(38, 38), ZIndex = 2 })
local cifraLibro = nuevo("TextLabel", {
	Position = UDim2.fromOffset(62, 0), Size = UDim2.new(1, -92, 1, -2), BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne, Text = "0", TextSize = 28, TextColor3 = TINTA,
	TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2,
}, plataLibro)
local function pintarPlata()
	cifraLibro.Text = formatear(num("Plata"))
end
jugador:GetAttributeChangedSignal("Plata"):Connect(function()
	if abierto then pintarPlata() end
end)

local function mostrarContador(si)
	for _, nombre in { "Contadores", "Objetivos", "Colocacion", "Inicio" } do
		local afuera = gui.Parent and gui.Parent:FindFirstChild(nombre)
		if afuera and afuera:IsA("ScreenGui") then afuera.Enabled = si end
	end
end

-- con el libro abierto, el control no se sale de él y B lo cierra
escena.SelectionGroup = true
for _, hacia in { "Up", "Down", "Left", "Right" } do
	escena["SelectionBehavior" .. hacia] = Enum.SelectionBehavior.Stop
end
fondo.Selectable = false
orejaIzq.Selectable = false
orejaDer.Selectable = false
local cerrarConB = nuevo("InputContext", { Name = "LibroCerrar", Enabled = false }, jugador)
local accionCerrar = nuevo("InputAction", { Name = "CerrarLibro", Type = Enum.InputActionType.Bool }, cerrarConB)
nuevo("InputBinding", { KeyCode = Enum.KeyCode.ButtonB }, accionCerrar)

local function abrirLibro()
	if abierto or not disponible() then return end
	local colocacion = gui.Parent and gui.Parent:FindFirstChild("Colocacion")
	if colocacion and colocacion.Controles.Visible then return end -- está poniendo una freidora
	abierto = true
	elegida = 0
	fondo.Visible = true
	fondo.Modal = true
	mostrarContador(false)
	pintarPlata()
	ajustarEscala()
	if menosAnimacion() then
		fondo.BackgroundTransparency = 0.45
	else
		fondo.BackgroundTransparency = 1
		escalaEscena.Scale = escalaBase * 0.8
		TweenService:Create(fondo, TweenInfo.new(0.2), { BackgroundTransparency = 0.45 }):Play()
		TweenService:Create(escalaEscena, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = escalaBase }):Play()
	end
	if not girando then
		firma = firmaActual()
		pintar()
		if cur < N then latido:Play() end
	end
	cerrarConB.Enabled = true
	enfocar()
end

local function cerrarLibro()
	if not abierto then return end
	abierto = false
	fondo.Modal = false
	cerrarConB.Enabled = false
	local elegido = GuiService.SelectedObject
	if elegido and elegido:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
	mostrarContador(true)
	latido:Cancel()
	if menosAnimacion() then
		fondo.Visible = false
		return
	end
	TweenService:Create(fondo, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
	local t = TweenService:Create(escalaEscena, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = escalaBase * 0.4 })
	t.Completed:Once(function()
		if not abierto then fondo.Visible = false end
	end)
	t:Play()
end

-- cierra el libro y saca el fantasma de esa freidora para escoger dónde va
ponerEnLocal = function(nivel)
	cerrarLibro()
	local inputs = ReplicatedStorage:FindFirstChild("ColocacionInputs")
	if inputs then inputs.EntrarFantasma:Fire(nivel) end
end

local function alternar()
	if abierto then cerrarLibro() else abrirLibro() end
end

abrirBoton.Activated:Connect(alternar)
cerrarBoton.Activated:Connect(cerrarLibro)
accionCerrar.Pressed:Connect(cerrarLibro)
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

-- punto rojo en la Tienda y en el botón del libro: alcanza para la freidora que sigue.
-- En el tutorial, además, el botón late: es lo único que hay que tocar.
local puntoTienda, puntoCocina = botonesTab[1].Punto, botonesTab[2].Punto
local latirAbrir = TweenService:Create(escalaAbrir, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.2 })
local latiendo = false
local function revisarPuntos()
	local costo = jugador:GetAttribute("CostoFreidora")
	local hay = typeof(costo) == "number" and num("Plata") >= costo
	puntoTienda.Visible = hay and cur ~= 1
	-- hay una guardada y cabe en el local: punto en la Cocina
	local porPoner = not cocinaLlena() and tostring(jugador:GetAttribute("InvFreidoras")):find("[1-9]") ~= nil
	puntoCocina.Visible = porPoner and cur ~= 2
	puntoAbrir.Visible = hay or porPoner
	local debe = hay and not abierto and jugador:GetAttribute("PasoInicio") == 3 and not menosAnimacion()
	if debe ~= latiendo then
		latiendo = debe
		if debe then
			latirAbrir:Play()
		else
			latirAbrir:Cancel()
			escalaAbrir.Scale = 1
		end
	end
end

-- lo que cambia la estructura de una página (freidoras, objetivo) redibuja; la plata y los
-- contadores se actualizan en su sitio, sin rearmar
local ATRIBUTOS_ESTRUCTURA = { "NivelesFreidoras", "InvFreidoras", "SiguienteFreidora", "MisionTexto", "NombreEtapa" }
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
	enfocar()
end

-- celebrar una compra: el letrero salta y unas monedas saltan una sola vez
local function celebrar(texto)
	local letrero = nuevo("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(LIBRO_X + ANCHO_PAG * 1.5, LIBRO_Y + 230),
		Size = UDim2.fromOffset(420, 100), BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = texto,
		TextSize = 76, TextColor3 = Color3.fromHex("FFD36B"), ZIndex = 13,
	}, escena)
	nuevo("UIStroke", { Color = Color3.fromHex("1E1512"), Thickness = 6 }, letrero)
	Debris:AddItem(letrero, 1.2)
	if menosAnimacion() then return end
	local escala = nuevo("UIScale", { Scale = 0.3 }, letrero)
	TweenService:Create(escala, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	for i = 1, 12 do
		local m = nuevo("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = letrero.Position, Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = Color3.fromHex("FFC83D"), ZIndex = 12,
		}, escena)
		redondear(m, 13)
		borde(m, Color3.fromHex("9A5A12"), 3)
		local giro = math.rad(i * 30)
		TweenService:Create(m, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = letrero.Position + UDim2.fromOffset(math.cos(giro) * 210, math.sin(giro) * 150),
			Size = UDim2.fromOffset(6, 6),
		}):Play()
		Debris:AddItem(m, 0.6)
	end
end

-- cuántas máquinas tiene en total: guardar o poner no la cambia, comprar sí
local function contarMaquinas()
	local n = 0
	for v in tostring(jugador:GetAttribute("NivelesFreidoras") or ""):gmatch("%d+") do
		if v ~= "0" then n += 1 end
	end
	for v in tostring(jugador:GetAttribute("InvFreidoras") or ""):gmatch("%d+") do n += tonumber(v) end
	return n
end
local maquinasAntes = contarMaquinas()
local pendiente = false
-- los dos atributos llegan uno detrás del otro: se redibuja una sola vez, con los dos puestos
local function alCambiar()
	if pendiente then return end
	pendiente = true
	task.delay(0.05, function()
		pendiente = false
		local ahora = contarMaquinas()
		if abierto and ahora > maquinasAntes then
			celebrar("¡Nueva!")
			-- recién comprada: si cabe, sigue ponerla en el local
			local nivel = comprada
			comprada = 0
			if nivel > 0 and not cocinaLlena() then
				task.delay(0.9, function()
					if abierto then ponerEnLocal(nivel) end
				end)
			end
		end
		maquinasAntes = ahora
		if firmaActual() ~= firma then refrescar() end
	end)
end

for _, a in ATRIBUTOS_ESTRUCTURA do
	jugador:GetAttributeChangedSignal(a):Connect(alCambiar)
end
task.spawn(function()
	while true do
		task.wait(0.25)
		revisarPuntos()
		if abierto and not girando then
			for _, lista in binds do
				for _, fn in lista do pcall(fn) end
			end
		end
	end
end)

gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustarEscala)
ajustarEscala()
