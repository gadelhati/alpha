-- StarterPlayer/StarterPlayerScripts/Sound.client.luau
--!strict
-- ComandoPorSom (LocalScript) -> StarterPlayer > StarterPlayerScripts
--
-- Classifica o som do microfone em 5 classes acústicas e dispara um comando
-- do Alpha. Tudo roda no cliente: nenhum áudio sai da máquina do jogador.
--
-- Vocabulário (língua inventada "Aesh"):
--   PA    -> plosiva curta   -> fireball
--   SHA   -> fricativa curta -> ataque melee
--   SHAAA -> fricativa longa -> recuar / dash
--   AH    -> vogal curta     -> avançar / sprint
--   AAAH  -> vogal longa     -> escudo / block
--
-- Ajuste os limiares olhando o painel de log na tela.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

------------------------------------------------------------------
-- CONFIGURAÇÃO (calibre com o painel de log)
------------------------------------------------------------------
local CONFIG = {
	DEBUG = true,
	LINHAS_LOG = 10,

	-- Limiares de RMS (0..1). O piso de ruído é medido automaticamente
	-- nos primeiros 2 s e somado a estes valores.
	LIMIAR_INICIO = 0.06,
	LIMIAR_FIM = 0.035,
	RUIDO_PISO_MIN = 0.005,   -- piso mínimo para não ficar sensível demais
	TEMPO_SILENCIO = 0.10,    -- s abaixo do limiar antes de fechar o som
	COOLDOWN = 0.20,          -- s de pausa após cada comando

	-- Classificação
	DUR_PLOSIVA_MAX = 0.16,   -- s: abaixo disso + pico alto = "PA"
	PICO_PLOSIVA_MIN = 0.30,
	DUR_LONGO = 0.60,         -- s: acima disso = "longa"

	FREQ_CORTE_ALTA = 4000,   -- Hz
	RAZAO_FRICATIVA = 0.38,   -- fração de energia acima do corte
	NYQUIST = 24000,          -- sample rate 48 kHz / 2
}

------------------------------------------------------------------
-- COMANDOS: conecte aos RemoteEvents do Alpha
------------------------------------------------------------------
-- O projeto pai expõe estes RemoteEvents (ver README):
--   FireballEvent, CombatEvent, SprintEvent, DefenseEvent
-- Descomente e ajuste os nomes conforme o ClientMain do Alpha.
local function disparar(nome: string)
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		or ReplicatedStorage:FindFirstChild("RemoteEvents")
	if not remotes then
		warn("[Som] pasta de RemoteEvents não encontrada; comando:", nome)
		return
	end

	if nome == "fireball" then
		local ev = remotes:FindFirstChild("FireballEvent")
		if ev and ev:IsA("RemoteEvent") then
			-- posição alvo: use o mouse ou a frente do personagem
			local cam = workspace.CurrentCamera
			local alvo = cam and cam.CFrame.LookVector * 50 or Vector3.new(0, 0, -50)
			ev:FireServer(alvo)
		end
	elseif nome == "ataque" then
		local ev = remotes:FindFirstChild("CombatEvent")
		if ev and ev:IsA("RemoteEvent") then
			ev:FireServer("Punch", "RightArm")
		end
	elseif nome == "recuar" or nome == "avancar" then
		local ev = remotes:FindFirstChild("SprintEvent")
		if ev and ev:IsA("RemoteEvent") then
			ev:FireServer(nome == "recuar")
		end
	elseif nome == "escudo" then
		local ev = remotes:FindFirstChild("DefenseEvent")
		if ev and ev:IsA("RemoteEvent") then
			ev:FireServer("Block", true)
		end
	end
end

-- Mapa classe acústica -> ação
local comandos: { [string]: () -> () } = {
	["plosiva_curta"]   = function() disparar("fireball") end,
	["fricativa_curta"] = function() disparar("ataque")   end,
	["fricativa_longa"] = function() disparar("recuar")   end,
	["vogal_curta"]     = function() disparar("avancar")  end,
	["vogal_longa"]     = function() disparar("escudo")   end,
}

-- Rótulos legíveis para o log
local ROTULO: { [string]: string } = {
	["plosiva_curta"]   = "PA",
	["fricativa_curta"] = "SHA",
	["fricativa_longa"] = "SHAAA",
	["vogal_curta"]     = "AH",
	["vogal_longa"]     = "AAAH",
}

------------------------------------------------------------------
-- Painel de log na tela
------------------------------------------------------------------
local label: TextLabel? = nil
local linhas: { string } = {}
local cabecalho = ""

local function atualizarPainel()
	if label then
		label.Text = cabecalho .. "\n" .. table.concat(linhas, "\n")
	end
end

local function log(msg: string)
	print(msg)
	table.insert(linhas, msg)
	if #linhas > CONFIG.LINHAS_LOG then
		table.remove(linhas, 1)
	end
	atualizarPainel()
end

if CONFIG.DEBUG then
	local gui = Instance.new("ScreenGui")
	gui.Name = "LogSom"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromOffset(500, 220)
	l.Position = UDim2.fromOffset(10, 10)
	l.BackgroundColor3 = Color3.new(0, 0, 0)
	l.BackgroundTransparency = 0.4
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.Font = Enum.Font.Code
	l.TextSize = 14
	l.Text = "aguardando microfone..."
	l.Parent = gui
	label = l
end

------------------------------------------------------------------
-- Conexão do microfone ao analisador
------------------------------------------------------------------
local function esperarMicrofone(): AudioDeviceInput
	local limite = os.clock() + 10
	local input = player:FindFirstChildOfClass("AudioDeviceInput")
	while not input do
		if os.clock() > limite then
			local nomes = {}
			for _, c in ipairs(player:GetChildren()) do
				table.insert(nomes, c.ClassName)
			end
			log("sem AudioDeviceInput. Filhos do Player: " .. table.concat(nomes, ", "))
			limite = math.huge
		end
		task.wait(0.25)
		input = player:FindFirstChildOfClass("AudioDeviceInput")
	end
	return input :: AudioDeviceInput
end

local input = esperarMicrofone()
log("microfone encontrado")

local analyzer = Instance.new("AudioAnalyzer")
analyzer.Name = "AnalisadorComando"
analyzer.SpectrumEnabled = true
analyzer.Parent = player

local wire = Instance.new("Wire")
wire.SourceInstance = input
wire.TargetInstance = analyzer
wire.Parent = analyzer

------------------------------------------------------------------
-- Medição de piso de ruído (primeiros 2 s)
------------------------------------------------------------------
local pisoRuido = CONFIG.RUIDO_PISO_MIN
do
	local amostras, soma = 0, 0
	local t0 = os.clock()
	while os.clock() - t0 < 2 do
		soma += analyzer.RmsLevel
		amostras += 1
		task.wait(0.05)
	end
	if amostras > 0 then
		pisoRuido = math.max(CONFIG.RUIDO_PISO_MIN, soma / amostras)
	end
	log(string.format("piso de ruído medido: %.4f", pisoRuido))
end

local limiarInicio = CONFIG.LIMIAR_INICIO + pisoRuido
local limiarFim = CONFIG.LIMIAR_FIM + pisoRuido
log(string.format("limiares: inicio=%.3f fim=%.3f", limiarInicio, limiarFim))

------------------------------------------------------------------
-- Análise por frame
------------------------------------------------------------------
local function razaoEnergiaAlta(): number
	local espectro = analyzer:GetSpectrum()
	local n = #espectro
	if n == 0 then
		return 0
	end
	local alta, total = 0, 0
	for i, mag in ipairs(espectro) do
		local freq = ((i - 0.5) / n) * CONFIG.NYQUIST
		local e = mag * mag
		total += e
		if freq >= CONFIG.FREQ_CORTE_ALTA then
			alta += e
		end
	end
	return if total > 0 then alta / total else 0
end

local function classificar(duracao: number, pico: number, razaoMedia: number): string?
	if duracao <= CONFIG.DUR_PLOSIVA_MAX then
		if pico >= CONFIG.PICO_PLOSIVA_MIN then
			return "plosiva_curta"
		end
		return nil -- estalo fraco: ignora
	end
	local tamanho = if duracao >= CONFIG.DUR_LONGO then "longa" else "curta"
	local tipo = if razaoMedia >= CONFIG.RAZAO_FRICATIVA then "fricativa" else "vogal"
	return tipo .. "_" .. tamanho
end

-- Estado do segmento sonoro atual
local ativo = false
local inicio = 0
local ultimoAcima = 0
local pico = 0
local somaRazao = 0
local quadros = 0
local bloqueadoAte = 0

local function fecharSegmento(agora: number)
	local duracao = ultimoAcima - inicio
	local razao = if quadros > 0 then somaRazao / quadros else 0
	local nome = classificar(duracao, pico, razao)

	if CONFIG.DEBUG then
		local rotulo = if nome then (ROTULO[nome] or nome) else "—"
		log(string.format("[som] dur=%.2fs pico=%.2f altas=%.2f -> %s (%s)",
			duracao, pico, razao, tostring(nome), rotulo))
	end

	ativo = false
	bloqueadoAte = agora + CONFIG.COOLDOWN

	if nome and comandos[nome] then
		task.spawn(comandos[nome])
	end
end

RunService.Heartbeat:Connect(function()
	local agora = os.clock()
	local rms = analyzer.RmsLevel
	local picoAtual = analyzer.PeakLevel

	if CONFIG.DEBUG then
		cabecalho = string.format(
			"rms=%.3f pico=%.3f piso=%.3f %s",
			rms, picoAtual, pisoRuido,
			if ativo then "[GRAVANDO]" else ""
		)
		atualizarPainel()
	end

	if agora < bloqueadoAte then
		return
	end

	if not ativo then
		if rms >= limiarInicio then
			ativo = true
			inicio = agora
			ultimoAcima = agora
			pico = picoAtual
			somaRazao = 0
			quadros = 0
		end
		return
	end

	if rms >= limiarFim then
		ultimoAcima = agora
	end
	pico = math.max(pico, picoAtual)
	somaRazao += razaoEnergiaAlta()
	quadros += 1

	if agora - ultimoAcima >= CONFIG.TEMPO_SILENCIO then
		fecharSegmento(agora)
	end
end)