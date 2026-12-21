# Instrucoes para agentes

Este repositorio contem um jogo Roblox em Luau. Preserve o comportamento existente, mantenha compatibilidade com Roblox Studio e prefira mudancas pequenas, coesas e simples.

## Mapa do projeto

As pastas espelham os servicos do Explorer:

- `ReplicatedStorage/Modules/` -> modulos compartilhados e controladores do cliente.
- `ServerScriptService/` -> scripts e modulos autoritativos do servidor.
- `StarterPlayer/StarterCharacterScripts/` -> scripts recriados com cada personagem.
- `StarterPlayer/StarterPlayerScripts/` -> scripts do cliente independentes do personagem.

Nao renomeie arquivos ou remova a extensao `.luau` sem necessidade. O repositorio nao tem configuracao Rojo/Foreman nem suite automatizada de build.

## Limites de responsabilidade

- Cliente: input, animacoes, sons e interface; solicita acoes por RemoteEvents.
- Servidor: valida ataques, recursos, cooldowns, estados, danos, movimento e dados persistidos.
- Configuracoes visuais e compartilhadas ficam em `ReplicatedStorage/Modules/`.
- Dados de nivel e XP sao gerenciados por `ServerScriptService/Modules/PlayerDataManager.luau`.
- Nunca confie no cliente para calcular dano, conceder XP ou definir posicoes finais.

Leia [ARCHITECTURE_OVERVIEW.md](./ARCHITECTURE_OVERVIEW.md) para os fluxos e contratos entre sistemas.

## Convencoes

- Use Luau idiomatico, tabulacao e camelCase para variaveis locais e funcoes.
- Preserve classes baseadas em `table`, `setmetatable` e `__index`; metodos usam `function Classe:Metodo(...)`.
- Prefira `task.wait`, `task.spawn`, `task.delay` e `task.cancel`.
- Aguarde ou verifique instancias esperadas com `WaitForChild`/`FindFirstChild` e trate ausencia explicitamente.
- Limpe conexoes, tarefas e tabelas indexadas por jogador/personagem durante respawn ou saida.
- Preserve notificacoes e feedback existentes ao jogador.
- Reutilize configuracoes e helpers existentes; evite duplicar regras ou layouts entre controladores.

## Configuracao e consistencia

- `ConfigModule.luau`: assets, UI, combos, pulo duplo, fireball e parametros usados pelo cliente.
- `MartialArtsConfig.luau`: estilos, golpes, custos e membros associados.
- `DefenseSystemConfig.luau`: parametros de dash, block e parry.
- `ServerConfig.luau`: combate, movimento, atributos, nivelamento e DataStore.
- `FireballConfig.luau`: custo, dano, velocidade e vida da fireball no servidor.

Ao alterar ataques, mantenha `MartialArtsConfig`, `CombatController` e `CombatHandler` consistentes. Ao alterar valores compartilhados, verifique todos os consumidores cliente/servidor.

## RemoteEvents

`ServerMain.server.luau` cria os remotes principais diretamente em `ReplicatedStorage`:

- Cliente -> servidor: `CombatEvent`, `FireballEvent`, `DefenseEvent`.
- Bidirecional: `SprintEvent`.
- Servidor -> cliente: `CombatFeedback`, `SprintFeedback`, `ComboEvent`, `DefenseFeedback`.

O dash legado tambem declara `DashEvent` em `ServerDash.server.luau`; nao confunda esse fluxo separado com `DefenseEvent`. Antes de adicionar ou alterar um RemoteEvent, atualize seus produtores, consumidores e a documentacao.

## Persistencia e estado

- A fonte de verdade de nivel e XP e `PlayerDataManager`; use `UserId` como chave persistente.
- Acesse DataStores com `pcall` e as tentativas configuradas em `ServerConfig.DataStore`.
- Salve ao atualizar/remover dados sem criar salvamentos excessivos.
- O servidor deve validar personagem vivo, cooldown, stamina/mana e argumentos remotos.
- Ao alterar defesa ou dano, considere melee e fireball. `DefenseHandler.CalculateDamageReduction` precisa estar conectado ao ponto de aplicacao do dano para afetar ataques.

## Validacao

Nao ha build ou testes automatizados configurados. Para mudancas de codigo, valide no Roblox Studio:

1. Sincronize as pastas para os servicos listados acima e inicie Play Test com servidor.
2. Confira entrada de jogador, respawn, morte e saida.
3. Teste os fluxos afetados e estados invalidos (argumento ausente, membro invalido, recurso insuficiente, cooldown e personagem morto).
4. Verifique Output do cliente/servidor.

Antes de concluir, procure por `require` quebrado, nomes divergentes de instancias/remotes, conexoes/tarefas sem cleanup e acessos inseguros a `Character`.
