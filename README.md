# Alpha - Sistema de combate Roblox

Projeto de jogo Roblox escrito em Luau. Ele combina combate melee, artes marciais equipadas por Tools, corrida, fireball, defesa, progresso por nivel e persistencia via DataStore.

Os arquivos nao devem ser executados diretamente fora do Roblox Studio. Eles sao organizados por servico para facilitar a sincronizacao manual ou por uma ferramenta de sincronizacao de projeto.

## Funcionalidades

- Combate melee com hitboxes temporarias nos membros.
- Quatro estilos de artes marciais: Karate, Muay Thai, Kung Fu e Taekwondo.
- Sistema basico de combo e recompensa de XP por acertos.
- Corrida com velocidade por nivel e consumo de stamina.
- Pulo duplo configuravel.
- Fireball com mana, cooldown, projeteis e dano.
- Dash, block e parry.
- Vida, stamina e mana baseados no nivel.
- Leaderstats persistidos com Level e XP.
- Auto-save periodico e salvamento ao sair do servidor.
- Interface com losangos de acoes, barras e controles de defesa.

## Estrutura do projeto

```text
ReplicatedStorage/
  Modules/
    ConfigModule.luau
    MartialArtsConfig.luau
    DefenseSystemConfig.luau
    *Controller.luau
    *Manager.luau

ServerScriptServer/
  ServerMain.server.luau
  ServerDash.server.luau
  CreateMartialArtsTools.server.luau
  Modules/
    *Handler.server.luau
    PlayerDataManager.server.luau
    PlayerStatsManager.server.luau
    ServerConfig.server.luau
    FireballConfig.server.luau

StarterPlayer/
  StarterCharacterScripts/
  StarterPlayerScripts/
```

No Roblox Studio, a estrutura corresponde aos seguintes servicos:

| Pasta do repositorio | Destino no Explorer |
| --- | --- |
| `ReplicatedStorage/` | `game.ReplicatedStorage` |
| `ServerScriptServer/` | `game.ServerScriptService` |
| `StarterPlayer/StarterCharacterScripts/` | `StarterPlayer > StarterCharacterScripts` |
| `StarterPlayer/StarterPlayerScripts/` | `StarterPlayer > StarterPlayerScripts` |

Observacao: o nome `ServerScriptServer/` representa `ServerScriptService` no projeto atual. Ele nao deve ser confundido com `ServerStorage`.

## Inicializacao

1. Abra o projeto em um lugar novo ou existente no Roblox Studio.
2. Coloque o conteudo de `ReplicatedStorage/` em `ReplicatedStorage`.
3. Coloque o conteudo de `ServerScriptServer/` em `ServerScriptService`.
4. Coloque os scripts de `StarterCharacterScripts/` em `StarterPlayer > StarterCharacterScripts`.
5. Coloque os scripts de `StarterPlayerScripts/` em `StarterPlayer > StarterPlayerScripts`.
6. Execute `CreateMartialArtsTools.server.luau` uma vez quando quiser recriar as Tools de teste no ReplicatedStorage.
7. Inicie o Play Test.

O script `CreateMartialArtsTools.server.luau` possui `AUTO_GIVE_TOOLS = true` por padrao. Nesse modo, todas as Tools sao colocadas no Backpack dos jogadores para facilitar testes. Defina o valor como `false` antes de publicar ou integrar um sistema de inventario.

## Arquitetura

### Servidor

`ServerMain.server.luau` cria ou procura os RemoteEvents, inicia os dados do jogador e encaminha as requisicoes aos handlers.

- `CombatHandler`: valida ataques, stamina e cooldown; cria hitboxes temporarias.
- `SprintHandler`: aplica velocidade de sprint e consume stamina.
- `FireballHandler`: valida mana e cooldown; cria e move projeteis.
- `DefenseHandler`: processa dash, block e parry.
- `PlayerStatsManager`: cria e regenera vida, stamina e mana por personagem.
- `PlayerDataManager`: carrega, salva e atualiza Level/XP no DataStore.

### Cliente

`ClientMain.client.luau` inicializa os controladores do personagem atual e reinicializa os sistemas apos respawn.

- `CombatController`: executa animacoes, sons e solicita ataques ao servidor.
- `SprintController`: envia ativacao e desativacao de sprint.
- `FireballController`: coleta a posicao do mouse e envia a fireball.
- `DefenseController`: trata teclado, botoes, dash, block e parry.
- `MartialArtsController`: troca os golpes da GUI conforme a Tool equipada.
- `AnimationManager`, `SoundManager` e `GUIManager`: gerenciam assets e interface.

## Configuracao

Os principais parametros ficam nos modulos abaixo:

- `ReplicatedStorage/Modules/ConfigModule.luau`: ataques, assets, UI, stamina, combo, pulo duplo e fireball do cliente.
- `ReplicatedStorage/Modules/MartialArtsConfig.luau`: estilos e golpes das artes marciais.
- `ReplicatedStorage/Modules/DefenseSystemConfig.luau`: parametros de dash, block e parry.
- `ServerScriptServer/Modules/ServerConfig.server.luau`: combate, movimento, atributos, nivelamento e DataStore.
- `ServerScriptServer/Modules/FireballConfig.server.luau`: parametros da fireball no servidor.

Alteracoes de ataque devem manter consistencia entre o tipo de ataque, o membro usado pela hitbox e o custo de stamina.

## RemoteEvents

| Remote | Origem | Uso |
| --- | --- | --- |
| `CombatEvent` | Cliente -> Servidor | Tipo de ataque e membro |
| `CombatFeedback` | Servidor -> Cliente | Erros de combate/fireball |
| `SprintEvent` | Bidirecional | Estado de sprint |
| `SprintFeedback` | Servidor -> Cliente | Erros e notificacoes de stamina |
| `ComboEvent` | Servidor -> Cliente | Alvo atingido e dano |
| `FireballEvent` | Cliente -> Servidor | Posicao alvo da fireball |
| `DefenseEvent` | Cliente -> Servidor | Dash, block e parry |
| `DefenseFeedback` | Servidor -> Cliente | Feedback de defesa |

## Controles

| Acao | Controle |
| --- | --- |
| Ataques melee | Losangos da UI |
| Corrida | Losango lateral Run |
| Fireball | Tecla F |
| Pulo duplo | Pulo normal no ar |
| Parry | Tecla Q |
| Block | Segurar Left Shift |
| Dash | Pressionar o botao de dash e escolher W, A, S ou D |
| Artes marciais | Equipar uma Tool no Backpack |

Os controles exatos podem ser alterados nos modulos de configuracao compartilhada.

## Dados persistidos

Cada jogador recebe uma pasta `leaderstats` com:

- `Level`
- `XP`

Os dados sao armazenados no DataStore nomeado por `ServerConfig.DataStore.Name`, com chave `Player_<UserId>`. Em caso de falha temporaria, o sistema usa tentativas e delay configurados em `ServerConfig.DataStore`.

Os dados nao sao usados apenas localmente: o nivel afeta vida, stamina, mana e velocidade de sprint.

## Fluxo de entrada e respawn

Ao entrar no jogo:

1. `PlayerDataManager` carrega Level/XP e cria os leaderstats.
2. Ao criar o personagem, `PlayerStatsManager` cria os valores de stamina e mana.
3. `ClientMain` inicializa controladores e interface.
4. As interfaces e controles sao reconstruidos em cada respawn.

Ao sair, o servidor limpa handlers, cooldowns, tasks e salva os dados do jogador.

## Validacao manual

Nao ha suite de testes automatizada ou configuracao de build neste repositorio. Use o modo Play do Studio e verifique:

- Criacao e espera dos jogadores ja presentes.
- Entrada, morte e respawn.
- Ataque, cooldown e consumo de stamina.
- Dano, XP e level up.
- Corrida, regeneracao e perda de stamina.
- Fireball contra alvo e obstaculo.
- Troca entre estilo basico e artes marciais.
- Dash, block e parry em cenarios validos e invalidos.
- Salvamento ao sair e recuperacao do DataStore.
- Ausencia de erros no Output do servidor e do cliente.

## Consideracoes de desenvolvimento

- A validacao final de recursos e danos deve permanecer no servidor.
- Antes de adicionar um RemoteEvent, documente o contrato neste README e em `AGENTS.md`.
- Ao criar uma nova Tool, adicione o estilo correspondente em `MartialArtsConfig.luau`.
- Ao renomear um ataque ou membro, atualize cliente, servidor e configuracoes.
- Ao mudar o destino das pastas, preserve a separacao entre ReplicatedStorage, ServerScriptService e StarterPlayer.