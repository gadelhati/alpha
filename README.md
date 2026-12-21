# Alpha

Jogo Roblox em Luau com combate, estilos de artes marciais, sprint, fireball, defesa, progressao por nivel e persistencia de Level/XP.

O repositorio organiza os scripts por servico Roblox, mas nao inclui configuracao Rojo/Foreman nem build/testes automatizados. A validacao principal deve ser feita no Roblox Studio.

## Estrutura

```text
ReplicatedStorage/
  Modules/                 Configuracoes e controladores usados pelo cliente
ServerScriptService/
  ServerMain.server.luau   Inicializacao e roteamento de RemoteEvents
  Modules/                 Handlers, configuracao e dados do servidor
  CreateMartialArtsTools.server.luau
  ServerDash.server.luau   Implementacao de dash legado
StarterPlayer/
  StarterCharacterScripts/ Scripts inicializados por personagem
  StarterPlayerScripts/    Scripts persistentes no cliente
```

| Pasta | Destino no Explorer |
| --- | --- |
| `ReplicatedStorage/` | `game.ReplicatedStorage` |
| `ServerScriptService/` | `game.ServerScriptService` |
| `StarterPlayer/StarterCharacterScripts/` | `StarterPlayer > StarterCharacterScripts` |
| `StarterPlayer/StarterPlayerScripts/` | `StarterPlayer > StarterPlayerScripts` |

Veja [ARCHITECTURE_OVERVIEW.md](./ARCHITECTURE_OVERVIEW.md) para a divisao de responsabilidades, fluxos de dados e contratos remotos.

## Instalar e iniciar

1. Abra um lugar no Roblox Studio.
2. Copie cada pasta para o servico correspondente na tabela acima.
3. Inicie Play Test com um servidor.
4. Habilite acesso a DataStores nas configuracoes do jogo se quiser testar persistencia.

`CreateMartialArtsTools.server.luau` cria Tools de teste e, por padrao, entrega todas aos jogadores em cada respawn. Desative `AUTO_GIVE_TOOLS` antes de usar um inventario proprio ou publicar.

## Comandos e controles

| Acao | Comando |
| --- | --- |
| Ataques melee | Ative um dos botoes de ataque (losangos) na interface. Os golpes mudam ao equipar uma Tool de arte marcial. |
| Sprint | Ative o losango `Run` na interface; o servidor encerra a corrida se o personagem parar ou ficar sem stamina. |
| Fireball | Pressione `F`; o alvo e a posicao indicada pelo mouse. |
| Pulo duplo | Pressione o comando normal de pulo novamente enquanto estiver no ar; consome stamina conforme `ConfigModule`. |
| Parry | Pressione `Q` ou ative o botao de defesa na interface. |
| Block | Segure `Left Shift`; solte para encerrar. |
| Dash principal | Mantenha pressionado o botao de dash da interface e pressione `W`, `A`, `S` ou `D` para escolher a direcao. |
| Estilo marcial | Equipe uma Tool `Karate`, `MuayThai`, `KungFu` ou `Taekwondo`; desequipe para voltar ao combate basico. |

Os botoes de ataque, sprint, parry e dash tambem podem ser usados em dispositivos com interface touch. Os comandos podem variar conforme configuracoes e scripts ativos.

### Dash legado

`ClientDash.client.luau` e `ServerDash.server.luau` implementam outro dash por toque duplo de `W`, `A` ou `D`, usando `DashEvent`. Esse fluxo existe em paralelo ao dash principal por `DefenseEvent`; evite habilitar ou alterar os dois como se fossem um unico sistema.

### Comando por voz experimental

`StarterPlayerScripts/Sound.client.luau` requer um `AudioDeviceInput` disponivel no cliente e classifica comandos falados. A calibracao inicial pede duas vogais (`AH`) e dois chiados (`SHHH`); pressione `K` para calibrar novamente.

| Som reconhecido | Acao |
| --- | --- |
| `PA` | Fireball na direcao da camera |
| `SHA` | Ataque `PunchR` |
| `SHAAA` | Dash para tras |
| `AH` | Alterna sprint |
| `AAAH` | Alterna block |

O prototipo envia pedidos aos mesmos RemoteEvents que o jogo. Os estados alternados pela voz sao locais ao script; evite misturar esses toggles com o sprint/block acionados por outros controles.

## Sistemas principais

- Combate melee: custo/cooldown e hitboxes temporarias validados pelo servidor.
- Estilos: `MartialArtsConfig` define os golpes que aparecem ao equipar uma Tool.
- Recursos: vida, stamina e mana por personagem; regeneracao e progresso por nivel.
- Sprint: velocidade vinculada ao nivel, consumo de stamina e encerramento por inatividade.
- Fireball: custo de mana, cooldown, projeteis, dano e XP configurados no servidor.
- Defesa: dash, block, parry e stun.
- Persistencia: `leaderstats.Level` e `leaderstats.XP` salvos no DataStore.
- UI: barras de recursos, botoes de acao e feedback de combo.

## Configuracao

- [ConfigModule.luau](./ReplicatedStorage/Modules/ConfigModule.luau): assets e opcoes de UI, combo, pulo duplo e fireball do cliente.
- [MartialArtsConfig.luau](./ReplicatedStorage/Modules/MartialArtsConfig.luau): estilos e ataques; e a fonte de verdade para os botoes de combate.
- [DefenseSystemConfig.luau](./ReplicatedStorage/Modules/DefenseSystemConfig.luau): dash, block, parry e reducao de dano.
- [ServerConfig.luau](./ServerScriptService/Modules/ServerConfig.luau): combate, movimento, atributos, nivelamento e DataStore.
- [FireballConfig.luau](./ServerScriptService/Modules/FireballConfig.luau): fireball autoritativa do servidor.

Ao alterar golpes, mantenha tipo, membro, animacao e custo consistentes entre as configuracoes e os handlers.

## RemoteEvents

Os remotes principais sao criados por `ServerMain` diretamente em `ReplicatedStorage`:

| Remote | Direcao | Uso |
| --- | --- | --- |
| `CombatEvent` | Cliente -> servidor | Solicita golpe melee (`attackType`, `limb`). |
| `FireballEvent` | Cliente -> servidor | Solicita fireball com posicao alvo. |
| `DefenseEvent` | Cliente -> servidor | Solicita dash, inicio/fim de block e parry. |
| `SprintEvent` | Bidirecional | Solicita estado de sprint e informa encerramento ao cliente. |
| `CombatFeedback` | Servidor -> cliente | Erros de combate e fireball. |
| `SprintFeedback` | Servidor -> cliente | Erros/notificacoes de sprint. |
| `ComboEvent` | Servidor -> cliente | Alvo atingido e dano para a UI. |
| `DefenseFeedback` | Servidor -> cliente | Erros de defesa. |
| `DashEvent` | Cliente -> servidor | Dash legado, separado do `DefenseEvent`. |

Valide no servidor os nomes, tipos e limites dos argumentos sempre que um contrato remoto mudar.

## Dados e testes

O jogador recebe `leaderstats.Level` e `leaderstats.XP`. O DataStore definido em `ServerConfig.DataStore.Name` usa a chave `Player_<UserId>`. O nivel tambem influencia vida, stamina, mana e velocidade de sprint.

No Studio, teste entrada/saida, respawn, morte, ataques, cooldowns, stamina, mana, sprint, fireball, troca de estilo, dash, block, parry, level up e persistencia. Para chamadas de servidor, inclua casos invalidos e confira os logs de cliente e servidor.
