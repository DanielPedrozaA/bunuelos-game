-- Botón para comprar otra freidora. La freidora va sola al siguiente puesto de la
-- cocina (el servidor decide dónde y cobra); aquí solo se pide.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local MAXIMO = 5

local jugador = Players.LocalPlayer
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

local ROJO = Color3.fromHex("A8432A")
local GRIS = Color3.fromHex("6E625C")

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
	-- comprar más freidoras se enseña después del tutorial (una mecánica a la vez)
	local paso = jugador:GetAttribute("PasoInicio")
	local cuantas = jugador:GetAttribute("Freidoras") or 0
	-- solo aparece cuando ya casi alcanza: la pantalla no se llena de botones
	boton.Visible = (paso == nil or paso == 0) and cuantas < MAXIMO
		and (jugador:GetAttribute("Plata") or 0) >= costo() * 0.5
	local precio = costo()
	boton.Text = `+ FREIDORA  {formatear(precio)}`
	boton.BackgroundColor3 = alcanza() and ROJO or GRIS
	if alcanza() and not alcanzabaAntes then
		escala.Scale = 1.2
		TweenService:Create(escala, TweenInfo.new(0.5, Enum.EasingStyle.Elastic), { Scale = 1 }):Play()
	end
	alcanzabaAntes = alcanza()
end

boton.Activated:Connect(function()
	if alcanza() then colocar:FireServer() end
end)

for _, atributo in { "Freidoras", "Plata", "CostoFreidora", "PasoInicio" } do
	jugador:GetAttributeChangedSignal(atributo):Connect(texto)
end
texto()
