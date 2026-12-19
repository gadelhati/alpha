-- StarterPlayer/StarterPlayerScripts/Sound.client.luau

--!strict
-- ComandoPorSom (LocalScript) -> colocar em StarterPlayer > StarterPlayerScripts
-- Classifica o som do microfone em plosiva, fricativa ou vogal (curta/longa)
-- e dispara um comando, como se fosse um botão.
-- Tudo roda no cliente: nenhum áudio sai da máquina do jogador.
-- Inclui painel de log na tela para calibrar durante o teste.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

------------------------------------------------------------------
-- CONFIGURAÇÃO (ajuste olhando o painel de log)
------------------------------------------------------------------
local CONFIG = {
	DEBUG = true,           -- mostra painel na tela e imprime no Output
	LINHAS_LOG = 8,

	LIMIAR_INICIO = 0.05,   -- RMS para começar a contar um som
	LIMIAR_FIM = 0.03,      -- RMS abaixo do qual o som é considerado encerrado
	TEMPO_SILENCIO = 0.06,  -- s abaixo do limiar antes de fechar o som
	COOLDOWN = 0.15,        -- s de pausa após cada comando

	DUR_PLOSIVA_MAX = 0.12, -- s: abaixo disso e com pico alto = "Pá!"
	PICO_PLOSIVA_MIN = 0.25,
	DUR_LONGO = 0.60,       -- s: acima disso o som é "longo"

	FREQ_CORTE_ALTA = 4000, -- Hz: energia acima disso conta como "alta"
	RAZAO_FRICATIVA = 0.45, -- fração de energia alta para ser fricativa
	NYQUIST = 24000,        -- sample rate 48 kHz / 2 (calibre se necessário)
}

------------------------------------------------------------------
-- COMANDOS: troque pelas ações do seu jogo
------------------------------------------------------------------
local comandos: { [string]: () -> () } = {
	["plosiva_curta"] = function() print("Magia: projétil") end,
	["fricativa_curta"] = function() print("Ordem: atacar") end,
	["fricativa_longa"] = function() print("Ordem: recuar") end,
	["vogal_curta"] = function() print("Ordem: avançar") end,
	["vogal_longa"] = function() print("Magia: escudo") end,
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
	l.Size = UDim2.fromOffset(460, 190)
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
		return nil -- estalo fraco/ruído: ignora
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
		log(string.format("[som] dur=%.2fs pico=%.2f altas=%.2f -> %s",
			duracao, pico, razao, tostring(nome)))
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
		cabecalho = string.format("rms=%.3f pico=%.3f %s", rms, picoAtual, if ativo then "[GRAVANDO]" else "")
		atualizarPainel()
	end

	if agora < bloqueadoAte then
		return
	end

	if not ativo then
		if rms >= CONFIG.LIMIAR_INICIO then
			ativo = true
			inicio = agora
			ultimoAcima = agora
			pico = picoAtual
			somaRazao = 0
			quadros = 0
		end
		return
	end

	if rms >= CONFIG.LIMIAR_FIM then
		ultimoAcima = agora
	end
	pico = math.max(pico, picoAtual)
	somaRazao += razaoEnergiaAlta()
	quadros += 1

	if agora - ultimoAcima >= CONFIG.TEMPO_SILENCIO then
		fecharSegmento(agora)
	end
end)
