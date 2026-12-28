-- Script (no LocalScript) en ServerScriptService.
-- Antes: importa negocio.fbx, deja el Model llamado "Negocio" dentro de ServerStorage.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local ANCHO_PISO = 48        -- studs; con esto se corrige la escala del import
local TAMANO_PARQUEADERO = Vector3.new(160, 30, 220)
local SEPARACION = TAMANO_PARQUEADERO.X  -- distancia entre lotes si no existe workspace.Lotes
local Balance = require(script.Parent:WaitForChild("Balance")) -- todos los números: Balance.luau
local BUNUELOS_INICIALES = Balance.Economia.BunuelosIniciales
local PLATA_INICIAL = Balance.Economia.PlataInicial

local plantilla = ServerStorage:WaitForChild("Negocio")
local generadorParqueadero = script.Parent:WaitForChild("Parqueadero")
local Parqueadero = require(generadorParqueadero)

local COLORES = {
	Pared = "F6E7C8", Zocalo = "B8372B", Oscuro = "3A2E28", Madera = "9A6234", Mesa = "6A3F22",
	Amarillo = "F2B632", Piso = "EAD9B2", Baldosa = "E5AE45", Baldosa2 = "E3C27A",
	Piedra = "8B867D", Verde = "5E8C35", Seto = "7FA33B", Metal = "B9BDC1", Vidrio = "BFE3EA",
	Insignia = "F2B632", Techo = "E8DCC0", Lampara = "FFF1C9", Pantalla = "F4E7A8",
	Bunuelo = "C9711F", Pan = "E0A653", Bandeja = "CDD0D3", Anden = "B0705A",
	Toldo = "B8372B", ToldoCrema = "F6E7C8", Harina = "F1E6CF", Foto = "D8BE8C", Retrato = "6B4A2F",
}
local MATERIALES = {
	Madera = Enum.Material.Wood, Mesa = Enum.Material.Wood, Metal = Enum.Material.Metal,
	Piedra = Enum.Material.Slate, Vidrio = Enum.Material.Glass,
	Lampara = Enum.Material.Neon, Anden = Enum.Material.Brick,
	Toldo = Enum.Material.Fabric, ToldoCrema = Enum.Material.Fabric, Harina = Enum.Material.Fabric,
}
-- color principal de cada negocio (letrero, sillas rojas, neveras...)
local TEMAS = { "C4252C", "1F6FB2", "2E8B57", "7B3FA0", "E0641E", "D63384" }

-- solo estas piezas chocan; las agrupadas (sillas, marcos...) bloquearian el paso
local SOLIDOS = { "^Piso__", "^Pared__", "^Zocalo__", "^Piedra__", "^Techo__", "^Vidrio__",
	"^Anden__", "^Madera__mostrador", "^Madera__base_vitrina" }

local function esSolido(nombre)
	if nombre:find("logo_vacio") then return false end
	for _, patron in SOLIDOS do
		if nombre:find(patron) then return true end
	end
	return false
end

local function buscar(modelo, nombre)
	return modelo:FindFirstChild(nombre, true)
end

local function pintar(modelo, tema)
	for _, p in modelo:GetDescendants() do
		if p:IsA("BasePart") then
			local grupo = p.Name:match("^(%a+)__")
			if grupo then
				local hex = (grupo == "Acento" or grupo == "Letrero") and tema or COLORES[grupo]
				if hex then p.Color = Color3.fromHex(hex) end
				if p:IsA("MeshPart") then p.TextureID = "" end
				p.Material = MATERIALES[grupo] or Enum.Material.SmoothPlastic
				p.Transparency = grupo == "Vidrio" and 0.65 or 0
			end
			p.Anchored = true
			p.CanCollide = esSolido(p.Name)
		end
	end
end

local function ponerNombre(modelo, texto)
	for _, p in modelo:GetDescendants() do
		if p:IsA("BasePart") and p.Name:find("^Letrero__") then
			local caras = p.Size.X > p.Size.Z
				and { Enum.NormalId.Front, Enum.NormalId.Back }
				or { Enum.NormalId.Left, Enum.NormalId.Right }
			for _, cara in caras do
				local gui = Instance.new("SurfaceGui")
				gui.Face = cara
				gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				gui.PixelsPerStud = 50
				local label = Instance.new("TextLabel")
				label.Size = UDim2.fromScale(1, 1)
				label.BackgroundTransparency = 1
				label.TextColor3 = Color3.new(1, 1, 1)
				label.Font = Enum.Font.FredokaOne
				label.TextScaled = true
				label.Text = texto
				label.Parent = gui
				gui.Parent = p
			end
		end
	end
end

-- llena las 3 bandejas de la vitrina con "cantidad" bunuelos.
-- Solo agrega o quita los que cambian: rearmar los 100+ buñuelos en cada venta o
-- fritura mandaba cientos de piezas por la red y ponía lento un celular barato.
local vitrinas = setmetatable({}, { __mode = "k" }) -- modelo -> { puestos, piezas, carpeta }

local function puestosVitrina(modelo, base)
	local lista = {}
	local d = math.max(base.Size.X, base.Size.Y, base.Size.Z)
	local paso = d * 1.15
	for i = 1, 3 do
		local bandeja = buscar(modelo, "Bandeja__" .. i)
		if not bandeja then continue end
		local s = bandeja.Size
		local largoEnX = s.X >= s.Z
		local columnas = math.floor(math.max(s.X, s.Z) / paso)
		local filas = math.max(1, math.floor(math.min(s.X, s.Z) / paso))
		for f = 1, filas do
			for c = 1, columnas do
				local u = (c - (columnas + 1) / 2) * paso
				local v = (f - (filas + 1) / 2) * paso
				table.insert(lista, bandeja.CFrame
					* CFrame.new(largoEnX and u or v, s.Y / 2 + d / 2, largoEnX and v or u))
			end
		end
	end
	return lista
end

local function ponerBunuelos(modelo, base, cantidad)
	local v = vitrinas[modelo]
	if not v then
		local carpeta = Instance.new("Folder")
		carpeta.Name = "MisBunuelos"
		carpeta.Parent = modelo
		v = { puestos = puestosVitrina(modelo, base), piezas = {}, carpeta = carpeta }
		vitrinas[modelo] = v
	end
	local quiero = math.clamp(math.floor(tonumber(cantidad) or 0), 0, #v.puestos)
	for i = #v.piezas, quiero + 1, -1 do
		v.piezas[i]:Destroy()
		v.piezas[i] = nil
	end
	for i = #v.piezas + 1, quiero do
		local b = base:Clone()
		b.Name = "Bunuelo"
		b.Transparency = 0
		b.CastShadow = false -- sombras de piezas chicas: costo sin ganancia visible
		b.CanQuery = false
		b.CanTouch = false
		b.CFrame = v.puestos[i]
		b.Parent = v.carpeta
		v.piezas[i] = b
	end
end

-- parqueadero alrededor del negocio; "destino" es el centro del fondo del negocio
local function crearParqueadero(m, destino, tam)
	local pm = Instance.new("ProceduralModel")
	pm.Name = "Parqueadero"
	local atributos = { AnchoLocal = tam.X + 4, FondoLocal = tam.Z + 4 }
	local escalon = buscar(m, "Piedra__escfre0") -- escaleras de la entrada
	if escalon then
		atributos.PuertaX = destino:PointToObjectSpace(escalon.Position).X
	end
	for nombre, v in atributos do
		pm:SetAttribute(nombre, v)
	end
	pm.Size = TAMANO_PARQUEADERO
	pm.Generator = generadorParqueadero
	-- el hueco del generador queda centrado en el negocio
	pm:PivotTo(destino * CFrame.new(0, 0, -Parqueadero.centroLocal(TAMANO_PARQUEADERO, atributos)))
	pm.Parent = m
	return pm
end

local lotes = {}  -- numero de lote -> jugador
local negocios = {}

local function cframeLote(n)
	local carpeta = workspace:FindFirstChild("Lotes")
	local parte = carpeta and carpeta:FindFirstChild(tostring(n))
	if parte then
		return parte.CFrame * CFrame.new(0, parte.Size.Y / 2, 0)
	end
	return CFrame.new((n - 1) * SEPARACION, 0, 0)
end

local function crearNegocio(jugador)
	-- lo guardado (Guardado.legacy.luau) va antes de armar el negocio, así la
	-- montaña no cuenta los buñuelos guardados como recién fritos
	local datos = ServerStorage:WaitForChild("CargarProgreso"):Invoke(jugador)
	if not jugador.Parent then return end
	jugador:SetAttribute("Plata", datos and datos.plata or PLATA_INICIAL) -- solo el servidor la cambia
	jugador:SetAttribute("Bunuelos", datos and datos.bunuelos or BUNUELOS_INICIALES)
	local n = 1
	while lotes[n] do n += 1 end
	lotes[n] = jugador

	local m = plantilla:Clone()
	m.Name = "Negocio_" .. jugador.UserId

	local piso = buscar(m, "Piso__base")
	assert(piso, "No encuentro Piso__base dentro de ServerStorage.Negocio")
	m:ScaleTo(m:GetScale() * ANCHO_PISO / piso.Size.X) -- el local es más largo que ancho: se mide por el ancho

	pintar(m, TEMAS[(n - 1) % #TEMAS + 1])
	ponerNombre(m, "Buñuelos de " .. jugador.DisplayName)

	-- apoyar en el lote
	local caja, tam = m:GetBoundingBox()
	local fondoCentro = CFrame.new(caja.Position - Vector3.new(0, tam.Y / 2, 0))
	local destino = cframeLote(n)
	m:PivotTo(destino * fondoCentro:ToObjectSpace(m:GetPivot()))
	crearParqueadero(m, destino, tam)
	m.Parent = workspace


	local base = buscar(m, "Bunuelo__plantilla")
	if base then
		base.Transparency = 1
		ponerBunuelos(m, base, jugador:GetAttribute("Bunuelos"))
		-- para sumar desde tu juego: jugador:SetAttribute("Bunuelos", nuevaCantidad)
		jugador:GetAttributeChangedSignal("Bunuelos"):Connect(function()
			ponerBunuelos(m, base, jugador:GetAttribute("Bunuelos"))
		end)
	end
	local acera = buscar(m, "Anden__acera")
	local function alFrente(personaje) -- aparecer dentro del local, detrás del mostrador, mirando la cocina
		personaje:WaitForChild("HumanoidRootPart")
		task.wait(0.2)
		-- en el pasillo entre la vitrina y las freidoras, mirando a lo largo de la cocina
		local donde = piso.CFrame * CFrame.new(-10, piso.Size.Y / 2 + 3, 8.4)
		personaje:PivotTo(CFrame.lookAt(donde.Position, (donde * CFrame.new(5, 0, 0)).Position))
	end
	jugador.CharacterAdded:Connect(alFrente)
	if jugador.Character then task.spawn(alFrente, jugador.Character) end
	negocios[jugador] = { modelo = m, lote = n }
end

Players.PlayerAdded:Connect(crearNegocio)
for _, jugador in Players:GetPlayers() do
	task.spawn(crearNegocio, jugador)
end

Players.PlayerRemoving:Connect(function(jugador)
	local datos = negocios[jugador]
	if datos then
		datos.modelo:Destroy()
		lotes[datos.lote] = nil
		negocios[jugador] = nil
	end
end)
