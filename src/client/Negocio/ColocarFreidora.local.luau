-- Boton para colocar freidoras. Solo muestra la vista previa; el servidor decide.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local MAXIMO = 5

local jugador = Players.LocalPlayer
local plantilla = ReplicatedStorage:WaitForChild("Freidora")
local colocar = ReplicatedStorage:WaitForChild("ColocarFreidora")

local gui = Instance.new("ScreenGui")
gui.Name = "ColocarFreidora"
gui.ResetOnSpawn = false
gui.Parent = jugador:WaitForChild("PlayerGui")

local boton = Instance.new("TextButton")
boton.AnchorPoint = Vector2.new(0.5, 1)
boton.Position = UDim2.new(0.5, 0, 1, -90)
boton.Size = UDim2.fromOffset(240, 52)
boton.BackgroundColor3 = Color3.fromHex("A8432A")
boton.TextColor3 = Color3.fromHex("FFF1C9")
boton.Font = Enum.Font.FredokaOne
boton.TextSize = 22
boton.Parent = gui
Instance.new("UICorner", boton).CornerRadius = UDim.new(1, 0)
local escala = Instance.new("UIScale")
escala.Parent = boton

-- botón redondo para girar mientras se coloca (sirve con el dedo, el mouse y el control)
local girar = Instance.new("TextButton")
girar.Name = "Girar"
girar.AnchorPoint = Vector2.new(0, 1)
girar.Position = UDim2.new(0.5, 128, 1, -90)
girar.Size = UDim2.fromOffset(96, 52)
girar.BackgroundColor3 = Color3.fromHex("F5B83D")
girar.TextColor3 = Color3.fromHex("3A2A20")
girar.Font = Enum.Font.FredokaOne
girar.TextSize = 20
girar.Text = "GIRAR"
girar.Visible = false
girar.Parent = gui
Instance.new("UICorner", girar).CornerRadius = UDim.new(1, 0)

local ROJO = Color3.fromHex("A8432A")
local GRIS = Color3.fromHex("6E625C")

local fantasma = nil
local destino = nil
local giro = 0

-- 12345 -> "12.345"
local function formatear(n)
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", ""))
end

local function costo()
	local c = jugador:GetAttribute("CostoFreidora")
	return typeof(c) == "number" and c or 0
end

local function alcanza()
	return (jugador:GetAttribute("Plata") or 0) >= costo()
end

local alcanzabaAntes = false
local function texto()
	-- durante los primeros pasos del tutorial el botón no estorba (la UI aparece cuando hace falta)
	local paso = jugador:GetAttribute("PasoInicio")
	-- comprar más freidoras se enseña después del tutorial (una mecánica a la vez)
	boton.Visible = paso == nil or paso == 0
	local cuantas = jugador:GetAttribute("Freidoras") or 0
	if fantasma then
		boton.Text = "CANCELAR"
		boton.BackgroundColor3 = ROJO
	elseif cuantas >= MAXIMO then
		boton.Text = `FREIDORAS  {cuantas}/{MAXIMO}`
		boton.BackgroundColor3 = GRIS
	else
		local precio = costo()
		boton.Text = precio > 0 and `FREIDORA  {formatear(precio)}` or "FREIDORA  GRATIS"
		boton.BackgroundColor3 = alcanza() and ROJO or GRIS
		-- salta cuando le empieza a alcanzar la plata
		if alcanza() and not alcanzabaAntes then
			escala.Scale = 1.2
			TweenService:Create(escala, TweenInfo.new(0.5, Enum.EasingStyle.Elastic), { Scale = 1 }):Play()
		end
	end
	alcanzabaAntes = alcanza()
	girar.Visible = fantasma ~= nil
end

local function cancelar()
	if fantasma then
		fantasma:Destroy()
		fantasma = nil
	end
	destino = nil
	texto()
end

local function empezar()
	if (jugador:GetAttribute("Freidoras") or 0) >= MAXIMO or not alcanza() then return end
	fantasma = plantilla:Clone()
	for _, p in fantasma:GetDescendants() do
		if p:IsA("BasePart") then
			if p.Transparency < 1 then p.Transparency = 0.5 end
			p.CanCollide = false
			p.CanQuery = false
		end
	end
	fantasma.Parent = workspace
	texto()
end

local function apuntar(punto)
	if not fantasma then return end
	local rayo = workspace.CurrentCamera:ViewportPointToRay(punto.X, punto.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { fantasma, jugador.Character }
	local golpe = workspace:Raycast(rayo.Origin, rayo.Direction * 500, params)
	if golpe and golpe.Normal.Y > 0.9 then
		destino = golpe.Position
		fantasma:PivotTo(CFrame.new(destino) * CFrame.Angles(0, math.rad(giro), 0))
	end
end

local function confirmar()
	if fantasma and destino then
		colocar:FireServer(destino, giro)
		cancelar()
	end
end

local function girarFantasma()
	if not fantasma then return end
	giro = (giro + 45) % 360
	if destino then
		fantasma:PivotTo(CFrame.new(destino) * CFrame.Angles(0, math.rad(giro), 0))
	end
end
girar.Activated:Connect(girarFantasma)

boton.Activated:Connect(function()
	if fantasma then cancelar() else empezar() end
end)

RunService.RenderStepped:Connect(function()
	if fantasma and UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then
		apuntar(UserInputService:GetMouseLocation())
	end
end)

UserInputService.InputBegan:Connect(function(input, usadoPorUI)
	if usadoPorUI or not fantasma then return end
	if input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.ButtonR1 then
		girarFantasma()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		apuntar(UserInputService:GetMouseLocation())
		confirmar()
	end
end)

-- en celular: tocar el suelo la coloca
UserInputService.TouchTapInWorld:Connect(function(punto, usadoPorUI)
	if usadoPorUI or not fantasma then return end
	local margen = game:GetService("GuiService"):GetGuiInset()
	apuntar(punto + margen)
	confirmar()
end)

for _, atributo in { "Freidoras", "Plata", "CostoFreidora", "PasoInicio" } do
	jugador:GetAttributeChangedSignal(atributo):Connect(texto)
end
texto()
