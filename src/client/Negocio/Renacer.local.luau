-- Botón dorado "¡RENACER!" que aparece cuando alcanza la plata (CostoRenacer lo
-- pone el servidor) y una ventanita que explica en una línea qué pasa.
-- Funciona con el dedo, el mouse y el control (el botón se selecciona solo).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local jugador = Players.LocalPlayer
local pedir = ReplicatedStorage:WaitForChild("Renacer")

local DORADO = Color3.fromHex("FFC83D")
local CAFE = Color3.fromHex("3B2414")
local CREMA = Color3.fromHex("FFF6E5")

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

local gui = Instance.new("ScreenGui")
gui.Name = "Renacer"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = jugador:WaitForChild("PlayerGui")

local function boton(padre, texto, color, tam, pos)
	local b = Instance.new("TextButton")
	b.Size = tam
	b.Position = pos
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.BackgroundColor3 = color
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.TextColor3 = CAFE
	b.Text = texto
	b.AutoButtonColor = true
	local r = Instance.new("UICorner")
	r.CornerRadius = UDim.new(0.3, 0)
	r.Parent = b
	local borde = Instance.new("UIStroke")
	borde.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	borde.Color = CAFE
	borde.Thickness = 3
	borde.Parent = b
	local margen = Instance.new("UIPadding")
	margen.PaddingTop, margen.PaddingBottom = UDim.new(0.15, 0), UDim.new(0.15, 0)
	margen.PaddingLeft, margen.PaddingRight = UDim.new(0.06, 0), UDim.new(0.06, 0)
	margen.Parent = b
	b.Parent = padre
	return b
end

-- botón principal, arriba al centro (no tapa el botón de freidora de abajo)
local abrir = boton(gui, "¡RENACER!", DORADO, UDim2.fromOffset(200, 56), UDim2.new(0.5, 0, 0, 110)) -- debajo del objetivo
abrir.Visible = false
local escala = Instance.new("UIScale")
escala.Parent = abrir
TweenService:Create(escala, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.08 }):Play()

-- ventana de confirmación
local ventana = Instance.new("Frame")
ventana.Size = UDim2.fromOffset(340, 220)
ventana.Position = UDim2.fromScale(0.5, 0.5)
ventana.AnchorPoint = Vector2.new(0.5, 0.5)
ventana.BackgroundColor3 = CREMA
ventana.Visible = false
ventana.Parent = gui
local r = Instance.new("UICorner")
r.CornerRadius = UDim.new(0, 18)
r.Parent = ventana
local borde = Instance.new("UIStroke")
borde.Color = CAFE
borde.Thickness = 4
borde.Parent = ventana
local titulo = Instance.new("TextLabel")
titulo.BackgroundTransparency = 1
titulo.Size = UDim2.new(1, -24, 0, 44)
titulo.Position = UDim2.fromOffset(12, 12)
titulo.Font = Enum.Font.FredokaOne
titulo.TextScaled = true
titulo.TextColor3 = CAFE
titulo.Parent = ventana
local detalle = Instance.new("TextLabel")
detalle.BackgroundTransparency = 1
detalle.Size = UDim2.new(1, -24, 0, 64)
detalle.Position = UDim2.fromOffset(12, 60)
detalle.Font = Enum.Font.FredokaOne
detalle.TextScaled = true
detalle.TextColor3 = Color3.fromHex("6B4A2E")
detalle.Parent = ventana
local si = boton(ventana, "¡SÍ!", Color3.fromHex("7CFF6B"), UDim2.fromOffset(130, 52), UDim2.new(0.5, -75, 1, -42))
local no = boton(ventana, "Todavía no", Color3.fromHex("E0D6C8"), UDim2.fromOffset(130, 52), UDim2.new(0.5, 75, 1, -42))

local function revisar()
	local costo = jugador:GetAttribute("CostoRenacer")
	local listo = (jugador:GetAttribute("PasoInicio") or 1) == 0
	abrir.Visible = listo and typeof(costo) == "number" and (jugador:GetAttribute("Plata") or 0) >= costo
	if not abrir.Visible then ventana.Visible = false end
end
for _, a in { "Plata", "CostoRenacer", "PasoInicio" } do
	jugador:GetAttributeChangedSignal(a):Connect(revisar)
end
revisar()

abrir.Activated:Connect(function()
	local etapa = (jugador:GetAttribute("Etapa") or 1) + 1
	titulo.Text = `Etapa {etapa}: {jugador:GetAttribute("SiguienteEtapa") or ""}`
	detalle.Text = "Empiezas de nuevo, pero todo vale x1000"
	ventana.Visible = true
	GuiService.SelectedObject = si
end)
no.Activated:Connect(function()
	ventana.Visible = false
	GuiService.SelectedObject = nil
end)
si.Activated:Connect(function()
	ventana.Visible = false
	GuiService.SelectedObject = nil
	pedir:FireServer()
end)

-- precio en el botón: "¡RENACER! (1M)"
local function texto()
	local c = jugador:GetAttribute("CostoRenacer")
	abrir.Text = typeof(c) == "number" and `¡RENACER! ({corto(c)})` or "¡RENACER!"
end
jugador:GetAttributeChangedSignal("CostoRenacer"):Connect(texto)
texto()
