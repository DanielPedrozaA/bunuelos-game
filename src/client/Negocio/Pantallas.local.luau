-- Pantallas del local que se mueven: el televisor muestra cuántos buñuelos ha
-- frito el jugador (en vivo) y el tablero de menú de arriba del mostrador
-- muestra precios y la próxima mejora. Corre en el cliente: solo dibuja las
-- pantallas del negocio propio y no manda nada por la red.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local jugador = Players.LocalPlayer
local CAFE = Color3.fromHex("3B2414")
local DORADO = Color3.fromHex("FFD36B")
local CREMA = Color3.fromHex("FFF6E5")
local ROJO = Color3.fromHex("E23B3B")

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

-- la cara ancha de la pieza que mira hacia adentro del local
local function caraHaciaAdentro(pieza, centro)
	local s = pieza.Size
	local delgado = (s.X <= s.Y and s.X <= s.Z) and "X" or (s.Y <= s.Z and "Y" or "Z")
	local caras = ({
		X = { Enum.NormalId.Right, Enum.NormalId.Left },
		Y = { Enum.NormalId.Top, Enum.NormalId.Bottom },
		Z = { Enum.NormalId.Back, Enum.NormalId.Front },
	})[delgado]
	local mejor, puntaje = caras[1], -math.huge
	for _, cara in caras do
		local normal = pieza.CFrame:VectorToWorldSpace(Vector3.FromNormalId(cara))
		local p = normal:Dot((centro - pieza.Position).Unit)
		if p > puntaje then mejor, puntaje = cara, p end
	end
	return mejor
end

local function texto(padre, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = CREMA
	for k, v in props do l[k] = v end
	l.Parent = padre
	return l
end

local function pantalla(pieza, centro, fondo)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "PantallaViva"
	gui.Face = caraHaciaAdentro(pieza, centro)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.MaxDistance = 90
	gui.Adornee = pieza
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = fondo
	f.BorderSizePixel = 0
	f.Parent = gui
	gui.Parent = jugador:WaitForChild("PlayerGui")
	return f, gui
end

local function pulso(etiqueta)
	local escala = Instance.new("UIScale")
	escala.Parent = etiqueta
	escala.Scale = 1.25
	TweenService:Create(escala, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(0.4, escala.Destroy, escala)
end

local function armarTv(tv, centro)
	local f = pantalla(tv, centro, Color3.fromHex("14213D"))
	local titulo = texto(f, { Size = UDim2.fromScale(0.9, 0.22), Position = UDim2.fromScale(0.05, 0.06), Text = "BUÑUELOS FRITOS", TextColor3 = DORADO })
	local function etapa()
		local e = jugador:GetAttribute("Etapa") or 1
		titulo.Text = e > 1 and `ETAPA {e}: {string.upper(jugador:GetAttribute("NombreEtapa") or "")}` or "BUÑUELOS FRITOS"
	end
	jugador:GetAttributeChangedSignal("Etapa"):Connect(etapa)
	etapa()
	local numero = texto(f, { Size = UDim2.fromScale(0.9, 0.42), Position = UDim2.fromScale(0.05, 0.3), Text = "0" })
	local abajo = texto(f, { Size = UDim2.fromScale(0.9, 0.16), Position = UDim2.fromScale(0.05, 0.78), TextColor3 = Color3.fromHex("7CFF6B") })
	local franja = Instance.new("Frame")
	franja.Size = UDim2.new(1, 0, 0.03, 0)
	franja.Position = UDim2.fromScale(0, 0.74)
	franja.BackgroundColor3 = ROJO
	franja.BorderSizePixel = 0
	franja.Parent = f

	local function refrescar()
		local n = jugador:GetAttribute("Producidos") or 0
		local nuevo = corto(n)
		if numero.Text ~= nuevo then
			numero.Text = nuevo
			pulso(numero)
		end
		-- la próxima meta (la misma escala de la montaña: 100, 1K, 10K...)
		local meta = 100
		while meta <= n do meta *= 10 end
		abajo.Text = `Próxima meta: {corto(meta)}`
	end
	jugador:GetAttributeChangedSignal("Producidos"):Connect(refrescar)
	refrescar()
end

local function armarMenu(menu, centro)
	-- la malla del tablero no dibuja SurfaceGui bien: una lámina delgada justo delante
	local cara = caraHaciaAdentro(menu, centro)
	local normal = menu.CFrame:VectorToWorldSpace(Vector3.FromNormalId(cara))
	local lamina = Instance.new("Part")
	lamina.Name = "LaminaMenu"
	lamina.Anchored = true
	lamina.CanCollide = false
	lamina.CanQuery = false
	lamina.CanTouch = false
	lamina.CastShadow = false
	lamina.Transparency = 1
	lamina.Size = Vector3.new(menu.Size.X * 0.96, menu.Size.Y * 0.9, 0.05)
	lamina.CFrame = CFrame.lookAt(menu.Position + normal * (menu.Size.Z / 2 + 0.05), menu.Position + normal * 10)
	lamina.Parent = workspace
	local f = pantalla(lamina, centro, CAFE)
	local lista = Instance.new("UIListLayout")
	lista.FillDirection = Enum.FillDirection.Horizontal
	lista.HorizontalAlignment = Enum.HorizontalAlignment.Center
	lista.VerticalAlignment = Enum.VerticalAlignment.Center
	lista.Padding = UDim.new(0.02, 0)
	lista.Parent = f
	local function tarjeta(titulo, color)
		local t = Instance.new("Frame")
		t.Size = UDim2.fromScale(0.3, 0.86)
		t.BackgroundColor3 = color
		t.BorderSizePixel = 0
		local r = Instance.new("UICorner")
		r.CornerRadius = UDim.new(0.12, 0)
		r.Parent = t
		texto(t, { Size = UDim2.fromScale(0.9, 0.34), Position = UDim2.fromScale(0.05, 0.06), Text = titulo, TextColor3 = CAFE })
		local valor = texto(t, { Size = UDim2.fromScale(0.9, 0.48), Position = UDim2.fromScale(0.05, 0.44), TextColor3 = Color3.new(1, 1, 1) })
		local borde = Instance.new("UIStroke")
		borde.Color = CAFE
		borde.Thickness = 3
		borde.Parent = valor
		t.Parent = f
		return valor
	end
	local precio = tarjeta("BUÑUELO", DORADO)
	local vendidos = tarjeta("VENTAS", Color3.fromHex("7CFF6B"))
	local nueva = tarjeta("NUEVA", Color3.fromHex("5AB4FF"))
	precio.Text = "10"

	local function refrescar()
		local v = corto(jugador:GetAttribute("Ventas") or 0)
		if vendidos.Text ~= v then
			vendidos.Text = v
			pulso(vendidos)
		end
		local costo = jugador:GetAttribute("CostoFreidora")
		nueva.Text = typeof(costo) == "number" and corto(costo) or "¡MÁX!"
	end
	for _, a in { "Ventas", "CostoFreidora" } do
		jugador:GetAttributeChangedSignal(a):Connect(refrescar)
	end
	refrescar()
end

local negocio = workspace:WaitForChild("Negocio_" .. jugador.UserId, 60)
if not negocio then return end
-- con streaming las piezas llegan de a poco: esperar a que estén
local function esperar(nombre)
	for _ = 1, 120 do
		local p = negocio:FindFirstChild(nombre, true)
		if p then return p end
		task.wait(0.5)
	end
	return nil
end
local piso = esperar("Piso__base")
local centro = piso and piso.Position or negocio:GetPivot().Position
task.spawn(function()
	local tv = esperar("Oscuro__tv")
	if tv then armarTv(tv, centro) end
end)
local menu = esperar("Pantalla__menu")
if menu then armarMenu(menu, centro) end
