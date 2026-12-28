-- Inicio: el primer minuto del jugador nuevo (ver docs/pruebas-primer-minuto.md).
--   0-5 s   aparece en su acera mirando una freidora que brilla
--   5-10 s  frie su primer buñuelo (sale una tanda grande)
--   10-30 s llega su primer cliente y paga
--   30-45 s meta a la vista: la segunda freidora y cuánto le falta
--   45-60 s regalo: aceite turbo x2 por 2 minutos
--   1-2 min compra en el libro su segunda freidora, la paila de gas (fríe sola), y termina el tutorial
-- Sin pop-ups ni textos largos: el cliente (Inicio.local.luau) solo muestra una pista corta.
-- Cada paso queda en Analytics → Funnels (onboarding).
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local Balance = require(script.Parent:WaitForChild("Balance")) -- todos los números: Balance.luau
local TURBO_SEGUNDOS = Balance.Inicio.TurboSegundos
local ESPERA_REGALO = Balance.Inicio.EsperaRegalo -- segundos después de la primera venta

-- PasoInicio (atributo del jugador, lo lee el cliente):
local FREIR, CLIENTE, META, LISTO = 1, 2, 3, 0

local PASOS_FUNNEL = {
	"Entró",
	"Frió su primer buñuelo",
	"Primer cliente pagó",
	"Recibió el aceite turbo",
	"Compró la paila de gas",
}

local function registrar(jugador, paso)
	pcall(AnalyticsService.LogOnboardingFunnelStepEvent, AnalyticsService, jugador, paso, PASOS_FUNNEL[paso])
end

local function esperarAtributo(jugador, nombre, condicion)
	while jugador.Parent and not condicion(jugador:GetAttribute(nombre)) do
		task.wait(0.2)
	end
	return jugador.Parent ~= nil
end

local function mirarHacia(jugador, objetivo)
	local personaje = jugador.Character
	local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart")
	if not raiz or not objetivo.Parent then return end
	local p = objetivo:GetPivot().Position
	personaje:PivotTo(CFrame.lookAt(raiz.Position, Vector3.new(p.X, raiz.Position.Y, p.Z)))
end

local function empezar(jugador)
	-- a qué apunta la guía dorada (Guia.local.luau); vacío = nada que señalar
	local guia = Instance.new("ObjectValue")
	guia.Name = "Objetivo"
	guia.Parent = jugador
	-- quien vuelve con progreso guardado ya hizo el tutorial
	if ServerStorage:WaitForChild("CargarProgreso"):Invoke(jugador) then
		jugador:SetAttribute("PasoInicio", LISTO)
		return
	end
	local negocio = workspace:WaitForChild("Negocio_" .. jugador.UserId, 30)
	if not negocio then return end
	registrar(jugador, 1)
	jugador:SetAttribute("PasoInicio", FREIR)

	local freidora = ServerStorage:WaitForChild("FreidoraInicial"):Invoke(jugador)
	if not freidora then
		jugador:SetAttribute("PasoInicio", LISTO)
		return
	end

	-- aparecer mirando la freidora (CopiasNegocio lo pone en la acera 0,2 s después de aparecer)
	local function alAparecer()
		task.wait(0.4)
		mirarHacia(jugador, freidora)
	end
	local conexion = jugador.CharacterAdded:Connect(alAparecer)
	if jugador.Character then task.spawn(alAparecer) end

	-- la freidora brilla hasta que la usa
	local brillo = Instance.new("Highlight")
	brillo.FillColor = Color3.fromHex("FFD36B")
	brillo.FillTransparency = 0.6
	brillo.OutlineColor = Color3.new(1, 1, 1)
	brillo.DepthMode = Enum.HighlightDepthMode.Occluded -- que no tape al personaje ni se vea a través de todo
	brillo.Parent = freidora
	guia.Value = freidora
	task.spawn(function()
		while brillo.Parent do
			for _, t in { 0.55, 0.85 } do
				brillo.FillTransparency = t
				task.wait(0.6)
			end
		end
	end)

	-- 1. freír
	if not esperarAtributo(jugador, "YaFrio", function(v) return v == true end) then return end
	brillo:Destroy()
	registrar(jugador, 2)
	jugador:SetAttribute("PasoInicio", CLIENTE)
	guia.Value = nil -- Clientes.legacy.luau apunta al cliente cuando llega a la caja

	-- 2. primer cliente (lo trae Clientes.legacy.luau apenas frie)
	if not esperarAtributo(jugador, "Ventas", function(v) return typeof(v) == "number" and v >= 1 end) then return end
	registrar(jugador, 3)
	jugador:SetAttribute("PasoInicio", META)
	if freidora.Parent then guia.Value = freidora end

	-- 3. regalo poco después: primero dar, después pedir
	task.delay(ESPERA_REGALO, function()
		if not jugador.Parent then return end
		jugador:SetAttribute("TurboHasta", os.time() + TURBO_SEGUNDOS)
		registrar(jugador, 4)
	end)

	-- 4. compra la paila de gas en el libro (fríe sola). Mientras junta, la guía señala su
	-- freidora; cuando ya le alcanza, deja de señalarla y late el botón del libro (cliente)
	task.spawn(function()
		while jugador.Parent and jugador:GetAttribute("PasoInicio") == META do
			local costo = jugador:GetAttribute("CostoFreidora")
			if guia.Value == freidora and costo and (jugador:GetAttribute("Plata") or 0) >= costo then guia.Value = nil end
			task.wait(0.3)
		end
	end)
	if not esperarAtributo(jugador, "NivelMax", function(v) return typeof(v) == "number" and v >= 2 end) then return end
	registrar(jugador, 5)
	jugador:SetAttribute("PasoInicio", LISTO)
	guia.Value = nil
	conexion:Disconnect()
end

Players.PlayerAdded:Connect(empezar)
for _, jugador in Players:GetPlayers() do
	task.spawn(empezar, jugador)
end
