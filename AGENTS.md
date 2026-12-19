# Instrucoes para agentes

Este repositorio contem a implementacao de um jogo Roblox em Luau. Os agentes devem preservar o comportamento do projeto e manter o codigo compativel com o runtime do Roblox Studio.

## Estrutura esperada no Roblox

O nome das pastas no disco e uma representacao do caminho no Explorer do Roblox:

- `ReplicatedStorage/` -> `game.ReplicatedStorage`
  - Modulos compartilhados e controladores executados no cliente.
- `ServerScriptServer/` -> `game.ServerScriptService`
  - Scripts principais, handlers e modulos executados no servidor.
- `StarterPlayer/StarterCharacterScripts/` -> `StarterPlayer > StarterCharacterScripts`
- `StarterPlayer/StarterPlayerScripts/` -> `StarterPlayer > StarterPlayerScripts`

Nao renomeie arquivos ou remova a estrutura `.luau` sem necessidade: os scripts possuem metadados de contexto no proprio nome e o projeto atual nao usa uma configuracao Rojo/Foreman no repositorio.

## Fluxo arquitetural

- O cliente deve apenas reagir a input, tocar animacoes e chamar `RemoteEvents`.
- O servidor deve validar todos os recursos, cooldowns, estados, danos e posicoes recebidas.
- Configuracoes compartilhadas ficam em `ReplicatedStorage/Modules/`.
- Autoridade de dados, combate, movimento, defesa e persistencia fica em `ServerScriptService/`.
- Recursos persistidos ficam no DataStore do jogador: nivel e XP.
- Inputs e UI nao sao garantia: nunca confie no cliente para calcular dano ou consumir recursos.

## Alteracoes de codigo

- Use Luau idiomatico, indentacao por tabulacao e nomes em camelCase para funcoes e variaveis locais.
- Preserve classes existentes implementadas com `table`, `setmetatable` e `__index`.
- Metodos de instancia usam `function Classe:Metodo(...)`; funcoes simples usam `function Nome(...)`.
- Use `task.wait`, `task.spawn`, `task.delay` e `task.cancel` em vez de primitivas antigas quando houver substituicao direta.
- Use `WaitForChild`/`FindFirstChild` para referencias esperadas e trate instancias ausentes de forma explicita.
- Desconecte ou cancele timers, tasks e conexoes em rotinas de cleanup quando um personagem ou jogador sair.
- Evite vazamentos em tabelas indexadas por `Player` ou `UserId`; limpe os estados em `CleanupPlayer`/`Cleanup`.
- Preserve feedback ao jogador por RemoteEvents ou `SetCore("SendNotification")`.

## Configuracoes

- `ConfigModule.luau`: assets, custos de stamina do cliente, UI e parametros gerais.
- `MartialArtsConfig.luau`: estilos basicos e estilos associados a Tools.
- `DefenseSystemConfig.luau`: dash, block, parry e reducao de dano.
- `ServerConfig.server.luau`: vida, stamina, mana, dano, sprint, nivelamento e DataStore.
- `FireballConfig.server.luau`: custo, dano, velocidade e vida da fireball.

Ao alterar um valor compartilhado, verifique explicitamente os modulos cliente e servidor que o utilizam. Mantenha os nomes dos ataques e membros consistentes entre `MartialArtsConfig`, `ConfigModule`, `CombatController` e `CombatHandler`.

## Remotes

Os Remotes ativos sao criados ou esperados em `ServerMain.server.luau`:

- `CombatEvent`: ataque do cliente para o servidor.
- `CombatFeedback`: feedback de ataque/fireball para o cliente.
- `SprintEvent`: estado de corrida bidirecional.
- `SprintFeedback`: notificacoes de sprint.
- `ComboEvent`: acerto e dano para a UI de combo.
- `FireballEvent`: posicao de lancamento da fireball.
- `DefenseEvent`: dash, block e parry.
- `DefenseFeedback`: feedback de defesa.

Ao criar um novo RemoteEvent:

1. Declare a criacao ou busca em `ServerMain.server.luau`.
2. Aguarde o mesmo nome no cliente.
3. Valide o formato e os limites dos argumentos no servidor.
4. Atualize este documento e o README quando a API remota mudar.

## Persistencia e seguranca

- `PlayerDataManager` e a fonte dos dados persistidos de nivel e XP.
- Use `pcall` e as tentativas definidas em `ServerConfig.DataStore` ao acessar DataStores.
- Salve ao atualizar dados e ao remover o jogador, mas evite salvar em excesso.
- `UserId` deve ser usado como chave persistente ou cache quando aplicavel.
- Nunca envie dano, XP, recursos ou posicoes finais do cliente como dados confiaveis.
- O servidor deve impedir ataques quando o jogador estiver morto, sem stamina, em cooldown ou com personagem invalido.

## Sistemas conhecidos

- `CombatHandler`: stamina, cooldown, hitbox de membros e XP por acerto.
- `SprintHandler`: velocidade por nivel e consumo de stamina.
- `PlayerStatsManager`: vida, stamina, mana e regeneracao por personagem.
- `FireballHandler`: validacao, projeteis, dano e XP.
- `DefenseHandler`: estados de dash, block, parry e stun.
- `MartialArtsController`: troca de golpes conforme a Tool equipada.

Ao alterar combate ou defesa, considere todas as formas de dano: melee, fireball e futuros projeteis. A reducao de dano em `DefenseHandler` deve ser conectada ao ponto real de aplicacao do dano; nao adicionamos essa chamada apenas na configuracao.

## Testes e validacao

Nao existe suite automatizada ou arquivo de build configurado neste repositorio. A validacao principal deve ser feita no Roblox Studio:

1. Sincronize as pastas para os servicos correspondentes.
2. Inicie uma sessao com pelo menos um servidor de teste.
3. Verifique o jogador ja existente e o fluxo de `PlayerAdded`.
4. Teste respawn, morte, saida e entrada de jogador.
5. Teste stamina, mana, XP, level up e auto-save.
6. Teste ataque, sprint, fireball, dash, block, parry e troca de Tool.
7. Confira logs do servidor e warnings no Output do Studio.

Para mudancas no servidor, teste tambem os casos invalidos: argumentos remotos ausentes, membros inexistentes, stamina insuficiente, cooldown ativo e personagem morto.

## Ferramentas

Use os comandos disponiveis no ambiente apenas para ler, alterar e validar arquivos. Depois de editar um `.luau`, revise o diff e procure por:

- `require` apontando para modulos inexistentes.
- nomes de instancias divergentes.
- conexoes criadas em respawn que nao sao limpas.
- argumentos remotos nao validados.
- accessos a `Character` sem aguardar ou verificar existencia.