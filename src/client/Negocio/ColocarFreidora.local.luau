-- Boton para colocar freidoras. Solo muestra la vista previa; el servidor decide.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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

local fantasma = nil
local destino = nil
local giro = 0

local function texto()
	if fantasma then
		boton.Text = "CANCELAR  (R: girar)"
	else
		boton.Text = `FREIDORA  {jugador:GetAttribute("Freidoras") or 0}/{MAXIMO}`
	end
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
	if (jugador:GetAttribute("Freidoras") or 0) >= MAXIMO then return end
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
	if input.KeyCode == Enum.KeyCode.R then
		giro = (giro + 45) % 360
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

jugador:GetAttributeChangedSignal("Freidoras"):Connect(texto)
texto()
