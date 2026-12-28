-- Sonidos del juego, todos en el cliente y solo para el propio jugador.
-- Escucha lo que ya cambia (atributos, botones, avisos): ningún script del
-- servidor tiene que saber de sonidos. Audios públicos de la Creator Store,
-- probados en esta experiencia (cargan y duran 0,2 a 3 s).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local jugador = Players.LocalPlayer

local AUDIOS = {
	moneda = { 1169806635, 0.35 },
	caja = { 134810204798705, 0.5 },
	pop = { 140323850218372, 0.6 },
	mejora = { 112485797063762, 0.6 },
	alarma = { 3165700530, 0.6 },
	fanfarria = { 9045808811, 0.55 },
}

local sonidos = {}
for nombre, a in AUDIOS do
	local s = Instance.new("Sound")
	s.Name = "Sonido_" .. nombre
	s.SoundId = "rbxassetid://" .. a[1]
	s.Volume = a[2]
	s.Parent = SoundService
	sonidos[nombre] = s
end

local ultimo = {}
local function sonar(nombre, espera)
	if os.clock() - (ultimo[nombre] or 0) < (espera or 0.12) then return end
	ultimo[nombre] = os.clock()
	local s = sonidos[nombre]
	if s then
		s.PlaybackSpeed = nombre == "moneda" and (0.95 + math.random() * 0.15) or 1
		s.TimePosition = 0
		s:Play()
	end
end

-- plata que sube: moneda (si sube mucho de golpe, caja registradora)
local plata = jugador:GetAttribute("Plata") or 0
jugador:GetAttributeChangedSignal("Plata"):Connect(function()
	local ahora = jugador:GetAttribute("Plata") or 0
	if ahora > plata then
		if ahora - plata >= math.max(100, plata * 0.2) then sonar("caja", 0.6) else sonar("moneda") end
	end
	plata = ahora
end)

-- mejoras compradas: freidora, banda, bóveda, cajero
for _, a in { "NivelMaxTotal", "MultBanda", "Boveda", "Cajero", "FreidorasTotales" } do
	local antes = jugador:GetAttribute(a)
	jugador:GetAttributeChangedSignal(a):Connect(function()
		local v = jugador:GetAttribute(a)
		local sube = (typeof(v) == "number" and typeof(antes) == "number" and v > antes) or (v == true and antes ~= true)
		antes = v
		if sube then sonar("mejora", 0.5) end
	end)
end

-- metas de la montaña (100, 1K, 10K...) y renacer: fanfarria
local producidos = jugador:GetAttribute("Producidos") or 0
jugador:GetAttributeChangedSignal("Producidos"):Connect(function()
	local ahora = jugador:GetAttribute("Producidos") or 0
	local meta = 100
	while meta <= producidos do meta *= 10 end
	if ahora >= meta then sonar("fanfarria", 2) end
	producidos = ahora
end)
jugador:GetAttributeChangedSignal("Etapa"):Connect(function() sonar("fanfarria", 2) end)
-- objetivo cumplido (Objetivos.legacy.luau pasa al siguiente)
local mision = jugador:GetAttribute("Mision")
jugador:GetAttributeChangedSignal("Mision"):Connect(function()
	local ahora = jugador:GetAttribute("Mision")
	if mision and ahora ~= mision then sonar("fanfarria", 2) end
	mision = ahora
end)

-- freír a mano: pop
ProximityPromptService.PromptTriggered:Connect(function(boton)
	if boton.Name == "Freir" then sonar("pop", 0.1) end
end)

-- alguien me está robando: alarma
ReplicatedStorage:WaitForChild("Aviso").OnClientEvent:Connect(function(texto)
	if typeof(texto) == "string" and texto:find("te está robando") then sonar("alarma", 1) end
end)
