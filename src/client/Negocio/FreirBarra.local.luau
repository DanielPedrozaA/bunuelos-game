-- Barra de freír: cuando una freidora del jugador tiene una tanda en el aceite
-- (atributo FrieDesde, en hora del servidor), una barra se llena en el centro de
-- la pantalla. Tocar "¡Sacar!" en la zona dorada da el doble. Solo dibuja: el
-- servidor (Freidoras.legacy.luau) mide el tiempo y decide cuánto sale.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

-- los mismos números de Freidoras.legacy.luau
local DURA = 3
local QUEMA = 1.5
local DORADA_DESDE, DORADA_HASTA = 0.6, 0.8

local jugador = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "FreirBarra"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = jugador:WaitForChild("PlayerGui")

local caja = Instance.new("Frame")
caja.AnchorPoint = Vector2.new(0.5, 0.5)
caja.Position = UDim2.fromScale(0.5, 0.32)
caja.Size = UDim2.fromOffset(300, 70)
caja.BackgroundTransparency = 1
caja.Parent = gui

local titulo = Instance.new("TextLabel")
titulo.BackgroundTransparency = 1
titulo.Size = UDim2.new(1, 0, 0, 30)
titulo.Font = Enum.Font.FredokaOne
titulo.TextScaled = true
titulo.TextColor3 = Color3.new(1, 1, 1)
titulo.Text = "¡Saca en lo dorado!"
local borde = Instance.new("UIStroke")
borde.Color = Color3.fromHex("1E1512")
borde.Thickness = 2.5
borde.Parent = titulo
titulo.Parent = caja

local barra = Instance.new("Frame")
barra.Position = UDim2.fromOffset(0, 36)
barra.Size = UDim2.new(1, 0, 0, 28)
barra.BackgroundColor3 = Color3.fromHex("3A2A20")
barra.Parent = caja
Instance.new("UICorner", barra).CornerRadius = UDim.new(0, 10)
local marco = Instance.new("UIStroke")
marco.Color = Color3.fromHex("FFF1C9")
marco.Thickness = 2
marco.Parent = barra

local dorada = Instance.new("Frame")
dorada.Position = UDim2.fromScale(DORADA_DESDE, 0)
dorada.Size = UDim2.fromScale(DORADA_HASTA - DORADA_DESDE, 1)
dorada.BackgroundColor3 = Color3.fromHex("FFD36B")
dorada.BorderSizePixel = 0
dorada.Parent = barra

local relleno = Instance.new("Frame")
relleno.Size = UDim2.fromScale(0, 1)
relleno.BackgroundColor3 = Color3.fromHex("E39A3B")
relleno.BackgroundTransparency = 0.35
relleno.BorderSizePixel = 0
relleno.Parent = barra
Instance.new("UICorner", relleno).CornerRadius = UDim.new(0, 10)

local aguja = Instance.new("Frame")
aguja.AnchorPoint = Vector2.new(0.5, 0.5)
aguja.Position = UDim2.fromScale(0, 0.5)
aguja.Size = UDim2.new(0, 8, 1, 12)
aguja.BackgroundColor3 = Color3.new(1, 1, 1)
aguja.Parent = barra
Instance.new("UICorner", aguja).CornerRadius = UDim.new(1, 0)

local escala = Instance.new("UIScale")
escala.Parent = caja

local activa = nil -- freidora cuya tanda se dibuja (la última que empezó)

local function mirar(freidora)
	freidora:GetAttributeChangedSignal("FrieDesde"):Connect(function()
		if freidora:GetAttribute("FrieDesde") then
			activa = freidora
			escala.Scale = 0.6
			TweenService:Create(escala, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		elseif activa == freidora then
			activa = nil
		end
	end)
end

task.spawn(function()
	local negocio = workspace:WaitForChild("Negocio_" .. jugador.UserId, 60)
	local carpeta = negocio and negocio:WaitForChild("Freidoras", 60)
	if not carpeta then return end
	for _, f in carpeta:GetChildren() do mirar(f) end
	carpeta.ChildAdded:Connect(mirar)
end)

RunService.RenderStepped:Connect(function()
	local desde = activa and activa.Parent and activa:GetAttribute("FrieDesde")
	gui.Enabled = desde ~= nil
	if not desde then return end
	local avance = (workspace:GetServerTimeNow() - desde) / DURA
	local x = math.clamp(avance, 0, 1)
	relleno.Size = UDim2.fromScale(x, 1)
	aguja.Position = UDim2.fromScale(x, 0.5)
	local enDorada = avance >= DORADA_DESDE and avance <= DORADA_HASTA
	aguja.BackgroundColor3 = enDorada and Color3.fromHex("FFD36B") or Color3.new(1, 1, 1)
	if avance > 1 then
		titulo.Text = "¡Se está quemando!"
		titulo.TextColor3 = Color3.fromHex("FF8A80")
	elseif enDorada then
		titulo.Text = "¡AHORA!"
		titulo.TextColor3 = Color3.fromHex("FFD36B")
	else
		titulo.Text = "¡Saca en lo dorado!"
		titulo.TextColor3 = Color3.new(1, 1, 1)
	end
	if avance > 1 + QUEMA / DURA + 0.5 then gui.Enabled = false end
end)
