-- Panel del objetivo: arriba al centro, una sola cosa que hacer, con su barra de
-- avance. Lo decide el servidor (Objetivos.legacy.luau); aquí solo se dibuja.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local jugador = Players.LocalPlayer
local CONTORNO = Color3.fromHex("1E1512")
local DORADO = Color3.fromHex("FFD36B")

local gui = Instance.new("ScreenGui")
gui.Name = "Objetivos"
gui.ResetOnSpawn = false
gui.Parent = jugador:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, 8)
panel.Size = UDim2.fromOffset(340, 76)
panel.BackgroundColor3 = Color3.fromHex("3A2A20")
panel.BackgroundTransparency = 0.1
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 16)
local marco = Instance.new("UIStroke")
marco.Color = DORADO
marco.Thickness = 3
marco.Parent = panel
local escala = Instance.new("UIScale")
escala.Parent = panel

local function texto(props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	for k, v in props do l[k] = v end
	local b = Instance.new("UIStroke")
	b.Color = CONTORNO
	b.Thickness = 2
	b.Parent = l
	l.Parent = panel
	return l
end

texto({ Text = "OBJETIVO", TextColor3 = DORADO, Size = UDim2.new(1, -20, 0, 16), Position = UDim2.fromOffset(10, 5) })
local titulo = texto({ Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 21) })

local barra = Instance.new("Frame")
barra.Position = UDim2.fromOffset(14, 52)
barra.Size = UDim2.new(1, -28, 0, 16)
barra.BackgroundColor3 = Color3.fromHex("1E1512")
barra.Parent = panel
Instance.new("UICorner", barra).CornerRadius = UDim.new(1, 0)
local relleno = Instance.new("Frame")
relleno.Size = UDim2.fromScale(0, 1)
relleno.BackgroundColor3 = Color3.fromHex("F5B83D")
relleno.Parent = barra
Instance.new("UICorner", relleno).CornerRadius = UDim.new(1, 0)
local cuenta = Instance.new("TextLabel")
cuenta.BackgroundTransparency = 1
cuenta.Size = UDim2.fromScale(1, 1)
cuenta.Font = Enum.Font.FredokaOne
cuenta.TextScaled = true
cuenta.TextColor3 = Color3.new(1, 1, 1)
cuenta.ZIndex = 2
cuenta.Parent = barra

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

local listoAntes = false
local celebraciones = 0 -- mientras dura una, el panel no tapa su letrero
local function refrescar()
	local paso = jugador:GetAttribute("PasoInicio")
	local nombre = jugador:GetAttribute("MisionTexto")
	panel.Visible = celebraciones == 0 and paso == 0 and typeof(nombre) == "string"
	if not panel.Visible then return end
	titulo.Text = nombre
	local valor = jugador:GetAttribute("MisionValor") or 0
	local meta = jugador:GetAttribute("MisionMeta") or 1
	local avance = meta > 0 and math.clamp(valor / meta, 0, 1) or 0
	TweenService:Create(relleno, TweenInfo.new(0.25), { Size = UDim2.fromScale(avance, 1) }):Play()
	cuenta.Text = `{corto(valor)} / {corto(meta)}`
	local listo = avance >= 1
	relleno.BackgroundColor3 = listo and Color3.fromHex("7CFF6B") or Color3.fromHex("F5B83D")
	-- salta cuando ya se puede hacer
	if listo and not listoAntes then
		escala.Scale = 1.15
		TweenService:Create(escala, TweenInfo.new(0.5, Enum.EasingStyle.Elastic), { Scale = 1 }):Play()
	end
	listoAntes = listo
end

local ultimaMision = jugador:GetAttribute("Mision")
jugador:GetAttributeChangedSignal("Mision"):Connect(function()
	local ahora = jugador:GetAttribute("Mision")
	if ultimaMision and ahora ~= ultimaMision then
		-- objetivo nuevo: el panel entra con un saltico
		escala.Scale = 0.6
		TweenService:Create(escala, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	ultimaMision = ahora
	refrescar()
end)
for _, a in { "PasoInicio", "MisionTexto", "MisionValor", "MisionMeta" } do
	jugador:GetAttributeChangedSignal(a):Connect(refrescar)
end
refrescar()

-- la celebración de una freidora nueva (Freidoras.legacy.luau) cerca de mí
workspace.ChildAdded:Connect(function(parte)
	if parte.Name ~= "Celebracion" or not parte:IsA("BasePart") then return end
	local raiz = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart")
	if not raiz or (parte.Position - raiz.Position).Magnitude > 40 then return end
	celebraciones += 1
	refrescar()
	task.delay(3, function()
		celebraciones -= 1
		refrescar()
	end)
end)
