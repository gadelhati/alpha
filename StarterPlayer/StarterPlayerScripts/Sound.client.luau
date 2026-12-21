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
-- IMPORTANTE: AudioAnalyzer:GetSpectrum() devolve SEMPRE um array vazio quando a
-- entrada vem de um AudioDeviceInput (restrição do Roblox para microfones). Por isso
-- as "altas" ficavam em 0.00. Aqui elas são medidas com um AudioFilter passa-altas
-- ligado a um segundo AudioAnalyzer: altas = energia acima de FREQ_CORTE_ALTA.
--
-- Na partida há uma calibração rápida (AH x2, depois SHHH x2) que ajusta os limites
-- de "chiado" à sua voz e ao seu microfone. Tecla K = refazer a calibração.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local TECLA_CALIBRAR = Enum.KeyCode.K

------------------------------------------------------------------
-- CONFIGURAÇÃO (calibre com o painel de log)
------------------------------------------------------------------
local CONFIG = {
	DEBUG = true,
	LINHAS_LOG = 10,
	BANNER_S = 1.5,           -- s que o aviso "RECONHECIDO" fica na tela

	-- Limiares de RMS (0..1). O piso de ruído é medido automaticamente
	-- nos primeiros 2 s e somado a estes valores.
	LIMIAR_INICIO = 0.06,
	LIMIAR_FIM = 0.035,
	RUIDO_PISO_MIN = 0.005,   -- piso mínimo para não ficar sensível demais
	TEMPO_SILENCIO = 0.10,    -- s abaixo do limiar antes de fechar o som
	COOLDOWN = 0.20,          -- s de pausa após cada comando

	-- Classificação por duração
	DUR_PLOSIVA_MAX = 0.16,   -- s: abaixo disso + pico alto = "PA"
	PICO_PLOSIVA_MIN = 0.30,
	DUR_LONGO = 0.60,         -- s: acima disso = "longa"

	-- Chiado (SH): energia acima de FREQ_CORTE_ALTA, medida por filtro passa-altas
	FREQ_CORTE_ALTA = 3000,   -- Hz (SH tem energia a partir de ~2,5 kHz)
	RAZAO_QUADRO = 0.40,      -- fração de energia nas altas para um quadro contar como chiado
	FRAC_FRICATIVA = 0.15,    -- fração dos quadros do som que precisa ser chiado
	QUADROS_FRIC_MIN = 4,     -- mínimo de quadros de chiado (~65 ms)
	ALTA_MIN = 0.006,         -- piso do limiar de início da banda alta
	MULT_RUIDO_ALTA = 4,      -- limiar da banda alta = ruído da banda x isto
	CALIBRAR_ALTAS = true,    -- false pula a calibração e usa os valores acima
}

------------------------------------------------------------------
-- COMANDOS enviados aos RemoteEvents do Alpha
------------------------------------------------------------------
local voiceSprinting = false
local voiceBlocking = false

local sprintEvent = ReplicatedStorage:WaitForChild("SprintEvent") :: RemoteEvent
sprintEvent.OnClientEvent:Connect(function(isSprinting: boolean)
	if not isSprinting then
		voiceSprinting = false
	end
end)

local function getRemote(name: string): RemoteEvent?
	local remote = ReplicatedStorage:FindFirstChild(name)
	if remote and remote:IsA("RemoteEvent") then
		return remote
	end

	warn("[Som] RemoteEvent nao encontrado:", name)
	return nil
end

local function disparar(nome: string)
	if nome == "fireball" then
		local remote = getRemote("FireballEvent")
		local camera = workspace.CurrentCamera
		if remote and camera then
			remote:FireServer(camera.CFrame.Position + camera.CFrame.LookVector * 50)
		end
	elseif nome == "ataque" then
		local remote = getRemote("CombatEvent")
		if remote then
			remote:FireServer("PunchR", "RightHand")
		end
	elseif nome == "recuar" then
		local remote = getRemote("DefenseEvent")
		if remote then
			remote:FireServer("Dash", "S")
		end
	elseif nome == "avancar" then
		voiceSprinting = not voiceSprinting
		sprintEvent:FireServer(voiceSprinting)
	elseif nome == "escudo" then
		local remote = getRemote("DefenseEvent")
		if remote then
			voiceBlocking = not voiceBlocking
			remote:FireServer(voiceBlocking and "BlockStart" or "BlockEnd")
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

-- O que cada som faz (aparece no aviso "RECONHECIDO")
local DESCRICAO: { [string]: string } = {
	["plosiva_curta"]   = "fireball",
	["fricativa_curta"] = "ataque",
	["fricativa_longa"] = "recuar",
	["vogal_curta"]     = "avançar",
	["vogal_longa"]     = "escudo",
}

------------------------------------------------------------------
-- Painel de log e aviso na tela
------------------------------------------------------------------
local label: TextLabel? = nil
local banner: TextLabel? = nil
local bannerAte = 0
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

local function mostrarBanner(texto: string, cor: Color3)
	local b = banner
	if b then
		b.Text = texto
		b.TextColor3 = cor
		b.Visible = true
		bannerAte = os.clock() + CONFIG.BANNER_S
	end
end

do
	local gui = Instance.new("ScreenGui")
	gui.Name = "LogSom"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	if CONFIG.DEBUG then
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromOffset(520, 230)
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

	local b = Instance.new("TextLabel")
	b.Name = "Reconhecido"
	b.AnchorPoint = Vector2.new(0.5, 0)
	b.Position = UDim2.fromScale(0.5, 0.08)
	b.Size = UDim2.fromOffset(480, 56)
	b.BackgroundColor3 = Color3.new(0, 0, 0)
	b.BackgroundTransparency = 0.35
	b.Font = Enum.Font.GothamBold
	b.TextSize = 26
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Text = ""
	b.Visible = false
	b.Parent = gui
	banner = b
end

------------------------------------------------------------------
-- Conexão do microfone aos analisadores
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

-- Analisador do sinal inteiro (volume). Sem SpectrumEnabled: o espectro não
-- funciona com microfone e desligá-lo economiza processamento.
local analyzer = Instance.new("AudioAnalyzer")
analyzer.Name = "AnalisadorComando"
analyzer.Parent = player

local wire = Instance.new("Wire")
wire.SourceInstance = input
wire.TargetInstance = analyzer
wire.Parent = analyzer

-- Banda alta: microfone -> passa-altas -> segundo analisador
local filtroAlta = Instance.new("AudioFilter")
filtroAlta.Name = "FiltroAltas"
filtroAlta.FilterType = Enum.AudioFilterType.Highpass24dB
filtroAlta.Frequency = CONFIG.FREQ_CORTE_ALTA
filtroAlta.Q = math.sqrt(2) / 2
filtroAlta.Parent = player

local analyzerAlta = Instance.new("AudioAnalyzer")
analyzerAlta.Name = "AnalisadorAltas"
analyzerAlta.Parent = player

local wireFiltro = Instance.new("Wire")
wireFiltro.SourceInstance = input
wireFiltro.TargetInstance = filtroAlta
wireFiltro.Parent = filtroAlta

local wireAlta = Instance.new("Wire")
wireAlta.SourceInstance = filtroAlta
wireAlta.TargetInstance = analyzerAlta
wireAlta.Parent = analyzerAlta

------------------------------------------------------------------
-- Medição de piso de ruído (primeiros 2 s), do sinal inteiro e das altas
------------------------------------------------------------------
local pisoRuido = CONFIG.RUIDO_PISO_MIN
local pisoAlta = 0
do
	local n, somaT, somaA = 0, 0, 0
	local t0 = os.clock()
	while os.clock() - t0 < 2 do
		somaT += analyzer.RmsLevel
		somaA += analyzerAlta.RmsLevel
		n += 1
		task.wait(0.05)
	end
	if n > 0 then
		pisoRuido = math.max(CONFIG.RUIDO_PISO_MIN, somaT / n)
		pisoAlta = somaA / n
	end
	log(string.format("piso de ruído: total=%.4f altas=%.4f", pisoRuido, pisoAlta))
end

local limiarInicio = CONFIG.LIMIAR_INICIO + pisoRuido
local limiarFim = CONFIG.LIMIAR_FIM + pisoRuido
local limiarInicioAlta = math.max(CONFIG.ALTA_MIN, pisoAlta * CONFIG.MULT_RUIDO_ALTA)
local limiarFimAlta = limiarInicioAlta * 0.6
local razaoQuadro = CONFIG.RAZAO_QUADRO
log(string.format("limiares: inicio=%.3f fim=%.3f altas=%.3f", limiarInicio, limiarFim, limiarInicioAlta))

------------------------------------------------------------------
-- Estado do segmento sonoro atual
------------------------------------------------------------------
local ativo = false
local inicio = 0
local ultimoAcima = 0
local pico = 0
local quadrosAtivos = 0
local quadrosFric = 0
local razoes: { number } = {}   -- fração de energia nas altas, por quadro
local altasSeg: { number } = {} -- RMS da banda alta, por quadro
local bloqueadoAte = 0

-- um quadro de som: mede quanto da energia está acima do corte
local function contarQuadro(rms: number, alta: number)
	local et = rms * rms
	local razao = if et > 0 then math.min(alta * alta / et, 1) else 0
	quadrosAtivos += 1
	if razao >= razaoQuadro then
		quadrosFric += 1
	end
	table.insert(razoes, razao)
	table.insert(altasSeg, alta)
end

------------------------------------------------------------------
-- Calibração das altas: AH x2 (vogal) e SHHH x2 (chiado)
------------------------------------------------------------------
local PASSOS = {
	{ tipo = "vogal", texto = "AH (vogal curta)", n = 2 },
	{ tipo = "fric",  texto = "SHHH (chiado ~1 s)", n = 2 },
}
local modoCalib = CONFIG.CALIBRAR_ALTAS
local passoCalib = 1
local feitosPasso = 0
local calibVogal: { number } = {}
local calibFric: { number } = {}
local calibAltas: { number } = {}

local function percentil(v: { number }, p: number): number
	if #v == 0 then
		return 0
	end
	local c = table.clone(v)
	table.sort(c)
	return c[math.clamp(math.ceil(#c * p), 1, #c)]
end

local function reiniciarCalibracao()
	modoCalib = true
	passoCalib = 1
	feitosPasso = 0
	calibVogal, calibFric, calibAltas = {}, {}, {}
	log("calibração: diga " .. PASSOS[1].texto .. " " .. PASSOS[1].n .. "x")
end

local function concluirCalib()
	modoCalib = false
	local vogalP90 = percentil(calibVogal, 0.9)
	local fricMed = percentil(calibFric, 0.5)
	if fricMed - vogalP90 >= 0.15 then
		razaoQuadro = vogalP90 + 0.4 * (fricMed - vogalP90)
		local altaMed = percentil(calibAltas, 0.5)
		limiarInicioAlta = math.max(pisoAlta * 3, altaMed * 0.3)
		limiarFimAlta = limiarInicioAlta * 0.6
		log(string.format("calibrado: vogal=%.2f chiado=%.2f -> limite=%.2f altas>=%.3f",
			vogalP90, fricMed, razaoQuadro, limiarInicioAlta))
	else
		log(string.format("aviso: chiado (%.2f) parecido com vogal (%.2f); mantive os padrões. Baixe FREQ_CORTE_ALTA",
			fricMed, vogalP90))
	end
end

local function registrarCalib(duracao: number)
	local passo = PASSOS[passoCalib]
	if duracao < 0.15 or #razoes < 4 then
		log("curto demais; repita: " .. passo.texto)
		return
	end
	if passo.tipo == "vogal" then
		for _, r in ipairs(razoes) do
			table.insert(calibVogal, r)
		end
	else
		for _, r in ipairs(razoes) do
			table.insert(calibFric, r)
		end
		for _, a in ipairs(altasSeg) do
			table.insert(calibAltas, a)
		end
	end
	feitosPasso += 1
	log(string.format("ok %s (%d/%d)", passo.texto, feitosPasso, passo.n))
	if feitosPasso >= passo.n then
		passoCalib += 1
		feitosPasso = 0
		if passoCalib > #PASSOS then
			concluirCalib()
		else
			log("agora diga " .. PASSOS[passoCalib].texto .. " " .. PASSOS[passoCalib].n .. "x")
		end
	end
end

if modoCalib then
	reiniciarCalibracao()
end

------------------------------------------------------------------
-- Classificação
------------------------------------------------------------------
local function classificar(duracao: number, picoSeg: number, fracFric: number, nFric: number): string?
	if duracao <= CONFIG.DUR_PLOSIVA_MAX then
		if picoSeg >= CONFIG.PICO_PLOSIVA_MIN then
			return "plosiva_curta"
		end
		return nil -- estalo fraco: ignora
	end
	local tamanho = if duracao >= CONFIG.DUR_LONGO then "longa" else "curta"
	local chiado = nFric >= CONFIG.QUADROS_FRIC_MIN and fracFric >= CONFIG.FRAC_FRICATIVA
	local tipo = if chiado then "fricativa" else "vogal"
	return tipo .. "_" .. tamanho
end

local function fecharSegmento(agora: number)
	local duracao = ultimoAcima - inicio
	local fracFric = if quadrosAtivos > 0 then quadrosFric / quadrosAtivos else 0

	ativo = false
	bloqueadoAte = agora + CONFIG.COOLDOWN

	if modoCalib then
		registrarCalib(duracao)
		return
	end

	local nome = classificar(duracao, pico, fracFric, quadrosFric)

	if CONFIG.DEBUG then
		local rotulo = if nome then (ROTULO[nome] or nome) else "-"
		log(string.format("[som] dur=%.2fs pico=%.2f chiado=%d%% -> %s (%s)",
			duracao, pico, math.floor(fracFric * 100 + 0.5), tostring(nome), rotulo))
	end

	if nome and comandos[nome] then
		local texto = string.format("RECONHECIDO: %s (%s)", ROTULO[nome] or nome, DESCRICAO[nome] or nome)
		log(texto)
		mostrarBanner(texto, Color3.fromRGB(80, 255, 120))
		task.spawn(comandos[nome])
	end
end

------------------------------------------------------------------
-- Laço principal
------------------------------------------------------------------
RunService.Heartbeat:Connect(function()
	local agora = os.clock()
	local rms = analyzer.RmsLevel
	local alta = analyzerAlta.RmsLevel
	local picoAtual = analyzer.PeakLevel

	if CONFIG.DEBUG then
		local estado = ""
		if modoCalib then
			local passo = PASSOS[math.min(passoCalib, #PASSOS)]
			estado = string.format("CALIBRANDO: diga %s (%d/%d)", passo.texto, feitosPasso, passo.n)
		end
		cabecalho = string.format("rms=%.3f altas=%.3f piso=%.3f %s\n%s",
			rms, alta, pisoRuido, if ativo then "[GRAVANDO]" else "", estado)
		atualizarPainel()
	end

	local b = banner
	if b and b.Visible and agora > bannerAte then
		b.Visible = false
	end

	if agora < bloqueadoAte then
		return
	end

	if not ativo then
		if rms >= limiarInicio or alta >= limiarInicioAlta then
			ativo = true
			inicio = agora
			ultimoAcima = agora
			pico = picoAtual
			quadrosAtivos = 0
			quadrosFric = 0
			table.clear(razoes)
			table.clear(altasSeg)
			contarQuadro(rms, alta)
		end
		return
	end

	if rms >= limiarFim or alta >= limiarFimAlta then
		ultimoAcima = agora
		contarQuadro(rms, alta)
	end
	pico = math.max(pico, picoAtual)

	if agora - ultimoAcima >= CONFIG.TEMPO_SILENCIO then
		fecharSegmento(agora)
	end
end)

UserInputService.InputBegan:Connect(function(tecla: InputObject, processado: boolean)
	if not processado and tecla.KeyCode == TECLA_CALIBRAR then
		ativo = false
		reiniciarCalibracao()
	end
end)