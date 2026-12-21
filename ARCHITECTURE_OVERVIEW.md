# Visao geral da arquitetura

Este projeto e um conjunto de scripts Luau organizado para ser copiado manualmente aos servicos Roblox. As pastas representam a hierarquia do Explorer; nao ha configuracao de sincronizacao ou build no repositorio.

## Camadas

### Cliente

`StarterPlayer/StarterCharacterScripts/ClientMain.client.luau` coordena os controladores ligados ao personagem atual. Ao respawn, limpa os controladores antigos, cria novamente animacoes, sons, GUI e sistemas de combate.

Os modulos de `ReplicatedStorage/Modules/` cuidam de uma responsabilidade de cliente:

- `CombatController`: animacao/feedback local e solicitacao de ataque.
- `SprintController`: estado visual e solicitacao de sprint.
- `FireballController`: input e solicitacao de fireball.
- `DefenseController`: input de dash, block e parry.
- `MartialArtsController`: observa Tools equipadas e seleciona os golpes do estilo.
- `GUIManager`: construcao e atualizacao da interface.
- `AnimationManager`, `SoundManager` e `ComboController`: recursos de animacao, som e combo.
- `DoubleJumpController`: pulo duplo local.

O cliente pode antecipar animacoes e verificar recursos para UX, mas essas verificacoes nao substituem a validacao do servidor.

### Servidor

`ServerScriptService/ServerMain.server.luau` cria os RemoteEvents principais, inicia os dados dos jogadores, configura stats em cada personagem, encaminha pedidos aos handlers e agenda auto-save.

Os modulos em `ServerScriptService/Modules/` concentram autoridade:

- `CombatHandler`: valida ataque, cooldown e stamina; cria hitbox e concede XP por acerto.
- `SprintHandler`: valida jogador, controla velocidade e dreno de stamina.
- `FireballHandler`: valida mana/cooldown e cria projeteis, dano e recompensa.
- `DefenseHandler`: guarda estados de dash, block, parry e stun; calcula reducao quando chamado.
- `PlayerStatsManager`: inicializa e regenera vida, stamina e mana no personagem.
- `PlayerDataManager`: carrega, atualiza e salva Level/XP.
- `ServerConfig` e `FireballConfig`: parametros do servidor.

### Configuracao compartilhada

- `ConfigModule`: UI, assets, custo local e parametros de sistemas de cliente.
- `MartialArtsConfig`: estilos, golpes, membros e limiares da interface. E a fonte dos botoes de ataques basicos e estilos equipados.
- `DefenseSystemConfig`: parametros compartilhados de defesa.

As configuracoes cliente melhoram a experiencia, mas valores de dano, recursos, cooldown e posicoes finais precisam ser aplicados/validados no servidor.

## Fluxos principais

### Entrada, personagem e saida

1. `ServerMain` cria os dados do jogador via `PlayerDataManager`.
2. Em `CharacterAdded`, aguarda o Humanoid e cria `PlayerStatsManager`.
3. `ClientMain` inicializa controladores e interface; em respawn limpa e recria as instancias ligadas ao personagem.
4. Em `PlayerRemoving`, o servidor salva dados e limpa os caches dos handlers.
5. O servidor tambem executa auto-save de jogadores com dados carregados.

### Ataque melee

1. A GUI mostra os golpes de `MartialArtsConfig.Styles.Basic` ou do estilo da Tool equipada.
2. `CombatController` toca animacao e solicita `(attackType, limb)` por `CombatEvent`.
3. `ServerMain` encaminha o pedido a `CombatHandler`.
4. O handler valida personagem, cooldown e stamina e cria uma hitbox temporaria.
5. Em um acerto, aplica dano, concede XP e envia `ComboEvent` para a interface do atacante.

### Sprint e recursos

`SprintController` solicita inicio/fim por `SprintEvent`. `SprintHandler` valida vida e stamina, altera `WalkSpeed` e consome stamina enquanto o jogador se move. `PlayerStatsManager` regenera stamina e mana no intervalo configurado. O cliente atualiza as barras a partir dos valores do Humanoid e de `leaderstats`.

### Fireball

`FireballController` coleta a posicao do mouse, toca feedback local e envia o alvo por `FireballEvent`. `FireballHandler` valida mana e cooldown, cria o projetil no servidor e aplica dano/XP em colisao.

### Defesa

`DefenseController` envia acoes por `DefenseEvent`: `"Dash"` com direcao, `"BlockStart"`, `"BlockEnd"` e `"Parry"`. `DefenseHandler` mantem os estados e fornece `CalculateDamageReduction` para consultar i-frames, parry e block.

## Contratos de RemoteEvent

O servidor cria estes eventos diretamente dentro de `ReplicatedStorage`:

| Nome | Direcao normal | Argumentos/resultado |
| --- | --- | --- |
| `CombatEvent` | Cliente -> servidor | `attackType`, `limb` |
| `FireballEvent` | Cliente -> servidor | Posicao alvo |
| `DefenseEvent` | Cliente -> servidor | `action`, opcional `data` |
| `SprintEvent` | Bidirecional | Estado booleano de sprint |
| `CombatFeedback` | Servidor -> cliente | `"Erro"` ou `"Fireball"` e mensagem |
| `SprintFeedback` | Servidor -> cliente | Titulo e mensagem |
| `ComboEvent` | Servidor -> cliente | Nome do alvo e dano |
| `DefenseFeedback` | Servidor -> cliente | `"Erro"` e mensagem |

`ServerDash.server.luau` cria ainda `DashEvent`, um canal independente do `DefenseEvent`.

## Pontos de atencao conhecidos

- Ha dois sistemas de dash ativos: o fluxo integrado `DefenseEvent`/`DefenseController` e o fluxo antigo `DashEvent`/`ClientDash`. Eles tem controles e validacoes distintos; alteracoes devem deixar claro qual sistema esta sendo modificado.
- `Sound.client.luau` e um prototipo opcional de controle por voz. O ataque `SHA` passa por um `BindableFunction` local para reutilizar `CombatController`; os outros comandos chamam os RemoteEvents existentes. Os toggles locais de sprint/block nao sincronizam o estado iniciado por outros controles.
- `DefenseHandler.CalculateDamageReduction` existe, mas o dano melee e o da fireball sao aplicados diretamente pelos respectivos handlers. Block, parry e i-frames nao afetam esses danos ate que o calculo de defesa seja conectado aos pontos de aplicacao.
- `PlayerStatsManager` contem metodos auxiliares que nao participam dos handlers atuais; antes de adicionar dependencias entre esses modulos, defina qual componente sera dono de cada estado.
- A criacao de Tools e o auto-give sao de teste. `AUTO_GIVE_TOOLS` esta `true` no script de criacao.

## Diretrizes de evolucao

- Mantenha uma unica fonte de verdade para cada comportamento/configuracao e centralize apresentacao no componente que controla a interface.
- Mantenha handlers do servidor independentes da interface; compartilhe apenas contratos e configuracoes necessarios.
- Ao adicionar um RemoteEvent, documente direcao, argumentos, validacao do servidor e consumidores.
- Limpe conexoes, tarefas e estado indexado por jogador/personagem em saida e respawn.
- Valide manualmente os fluxos no Roblox Studio; o repositorio nao tem testes automatizados configurados.
