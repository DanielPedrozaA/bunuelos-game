-- Buñuelos que viajan por la banda transportadora hasta la montaña.
-- Solo en el cliente y solo en el negocio propio: piezas locales, con tope,
-- animadas con Tween (sin física) para que no pese en un celular barato.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local jugador = Players.LocalPlayer
local VIAJE = 3      -- segundos de punta a punta
local MASA = { Color3.fromHex("C9711F"), Color3.fromHex("E39A3B") }

local negocio = workspace:WaitForChild("Negocio_" .. jugador.UserId, 60)
if not negocio then return end
local banda = negocio:WaitForChild("Banda", 60)
if not banda then return end

local carpeta = Instance.new("Folder")
carpeta.Name = "BunuelosEnBanda"
carpeta.Parent = workspace

local function soltar(cinta, nivel)
	local largo = cinta.Size.X
	local b = Instance.new("Part")
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.new(0.8, 0.8, 0.8)
	b.Color = MASA[math.random(#MASA)]
	b.Material = nivel >= 3 and Enum.Material.Foil or Enum.Material.SmoothPlastic
	b.Anchored = true
	b.CanCollide = false
	b.CanQuery = false
	b.CanTouch = false
	b.CastShadow = false
	local alto = cinta.Size.Y / 2 + 0.4
	local lado = (math.random() - 0.5) * 1.2
	b.CFrame = cinta.CFrame * CFrame.new(-largo / 2 + 0.5, alto, lado)
	b.Parent = carpeta
	local t = TweenService:Create(b, TweenInfo.new(VIAJE, Enum.EasingStyle.Linear),
		{ CFrame = cinta.CFrame * CFrame.new(largo / 2 - 0.2, alto, lado) * CFrame.Angles(0, 0, -math.pi * 4) })
	t:Play()
	t.Completed:Connect(function()
		-- cae en la montaña
		local caer = TweenService:Create(b, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ CFrame = b.CFrame * CFrame.new(1.5, -1.5, 0), Size = Vector3.new(0.2, 0.2, 0.2) })
		caer:Play()
		caer.Completed:Connect(function() b:Destroy() end)
	end)
end

while banda.Parent do
	local nivel = banda:GetAttribute("Nivel") or 0
	local produce = (jugador:GetAttribute("NivelMax") or 1) >= 2
	if nivel >= 1 and produce then
		for _, cinta in banda:GetChildren() do
			if cinta.Name == "Cinta" and #carpeta:GetChildren() < 16 then
				soltar(cinta, nivel)
			end
		end
		task.wait(0.9 - nivel * 0.15)
	else
		task.wait(1)
	end
end
