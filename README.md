<a id="topo"></a>
# 🃏 Truco Ladrão!

Projeto pessoal e de faculdade de um jogo de cartas 2D feito na **Godot 4** por iniciantes, inspirado em **Truco** e **Balatro**.  
*Personal & college 2D card game project made in **Godot 4** by beginners, inspired by **Truco** and **Balatro**.*

<a id="sumario"></a>
## 📑 Sumário / Table of Contents

- 🇧🇷 **[Versão em Português](#portugues)**
  - [🎮 Como Funciona](#pt-como-funciona)
  - [✅ O que já foi feito (CORE do Jogo)](#pt-core)
  - [🛠️ O que falta implementar (Placeholders e Pendências)](#pt-pendencias)
  - [📁 Estrutura do Projeto](#pt-estrutura)
  - [▶️ Como Rodar](#pt-como-rodar)
- 🇺🇸 **[English Version](#english)**
  - [🎮 How It Works](#en-how-it-works)
  - [✅ What's Already Implemented (Core Game)](#en-core)
  - [🛠️ Placeholders & Unfinished Parts (To-Do / Future Updates)](#en-todo)
  - [📁 Project Structure](#en-structure)
  - [▶️ How to Run](#en-how-to-run)

---

<a id="portugues"></a>
## 🇧🇷 Versão em Português

Um jogo de cartas 2D feito na **Godot 4** por mim e mais 2 amigos como um projeto pessoal e de faculdade, enquanto aprendemos desenvolvimento de jogos como iniciantes.

O jogo é inspirado no clássico **Truco** brasileiro (com manilhas fixas) misturado com uma pegada estilo **Balatro**: antes de cada partida, você escolhe um poder especial para dar aquela "roubadinha" nas regras da mão — como aumentar o valor de uma carta sua, enfraquecer uma carta do bot, trocar cartas ou espiar a mão do adversário.

> 🚧 **Status do projeto:** Versão de entrega jogável. O **CORE do jogo 1v1 está completo** (com IA própria em `BotAI.gd`, Truco completo com contra-aumento, Mão de Onze, Mão de Ferro e animações na mesa), restando apenas polimentos visuais, menus extras e efeitos sonoros.

<a id="pt-como-funciona"></a>
### 🎮 Como Funciona

1. Comece no **Menu Principal** (`Jogar` / `Sair`).
2. Escolha **1 entre 4 poderes** na tela de seleção para levar para a partida.
3. Jogue uma partida **1v1 de Truco contra o Bot** até **12 pontos**, podendo usar seu poder 1 vez por mão e pedir Truco (`3`, `6`, `9`, `12`) para aumentar a aposta.

#### ⚡ Os 4 Poderes
- ⬆️ **Aumentar Carta (`Poder_1`):** Aumenta em `+1` o valor de uma das suas cartas nesta mão.
- 🔄 **Trocar Carta (`Poder_2`):** Escolhe uma carta sua e troca por uma carta virada do bot.
- ⬇️ **Enfraquecer Carta (`Poder_3`):** Diminui em `-1` o valor de uma carta do bot nesta mão.
- 👁️ **Espiar Carta (`Poder_4`):** Revela uma das cartas viradas do bot antes de jogar.

<a id="pt-core"></a>
### ✅ O que já foi feito (CORE do Jogo)

#### 🃏 Baralho e Regras do Truco
- **Baralho completo de 40 cartas** (`Carta.gd`, `Baralho.gd`) com os 4 naipes (`Ouros`, `Espadas`, `Copas`, `Paus`) e sprites próprios para todas as cartas e para o verso (`Verso.png`).
- **Hierarquia de manilhas fixas:** 4 de Paus (Zap) > 7 de Copas > Ás de Espadas > 7 de Ouros, seguidos por `3 > 2 > As > K > J > Q > 7 > 6 > 5 > 4`.
- **Modificadores por mão:** Cada carta separa `valor_base` e `valor`, garantindo que buffs/debuffs dos poderes valham apenas na mão atual e resetem corretamente na próxima distribuição (`Globais.distribuir()`).

#### 🔁 Fluxo da Partida, Distribuição e Rodadas (`mesa.gd`)
- **Animação de distribuição do baralho (`animar_distribuicao_baralho()`):** No início de cada mão, uma pilha de versos surge no centro da mesa, distribui as cartas da esquerda para a direita para o bot e para o jogador (revelando as do jogador com *flip*, exceto na Mão de Ferro) e desaparece revertendo a animação inicial.
- **Melhor de 3 vazas por mão**, controlando vitórias, derrotas e empates (`W`, `L`, `E`), incluindo regras de desempate do Truco (quem ganha após empate ou quem levou a primeira vaza decide em caso de empate na 3ª).
- **Alternância de turnos:** Quem começa cada partida e cada mão alterna automaticamente; quem vence uma vaza começa jogando a próxima (e empates mantêm quem começou).
- **Partida até 12 pontos:** Placar visual (`00`–`12`), botão de próxima rodada entre mãos e encerramento automático ao atingir 12 pontos (retornando ao Menu Principal após uma pequena pausa).

#### 📢 Sistema de Truco
- **Apostas progressivas (`3 → 6 → 9 → 12`):** Tanto o jogador quanto o bot podem pedir Truco e aumentar para Seis, Nove ou Doze (`BotaoTruco` atualiza dinamicamente texturas e máscara de clique por transparência).
- **Painel de resposta ao Truco do bot:** Quando o bot pede Truco/aumento, aparece um painel com `ACEITAR` e `RECUSAR` (além da opção de aceitar jogando uma carta na sua vez ou aumentar pelo `BotaoTruco`).
- **Animação de tremor (`animar_tremor_truco()`):** Ao pedir Truco, Seis, Nove ou Doze, um *tween* faz a mesa tremer com intensidade crescente proporcional ao valor da aposta.

#### ✋ Mão de Onze e Mão de Ferro
- **Mão de Onze do Jogador (`pponto == 11`):** Ao atingir 11 pontos, o jogador vê suas cartas e escolhe entre `JOGAR (3 pts)` ou `CORRER (1 pt)`, com o Truco desativado.
- **Mão de Onze do Bot (`bponto == 11`):** O bot avalia sua mão (`BotAI.decidir_mao_de_onze()`) para decidir se joga valendo 3 pontos ou corre entregando 1 ponto ao jogador, também com o Truco desativado.
- **Mão de Ferro (`11 × 11`):** Quando ambos chegam a 11 pontos, a mão é jogada às escuras (cartas viradas para baixo até serem jogadas), sem Truco e sem poderes.

#### ✨ Sistema de Poderes (`poderes.tscn`, `poderes.gd`, `Globais.gd`, `mesa.gd`)
- **Tela de seleção de poderes** com ícones próprios, máscaras de clique por alpha e caixa de descrição ao passar o mouse.
- **1 uso por mão**, com ativação, cancelamento (clicando novamente no poder antes de confirmar o alvo) e estados visuais no botão (disponível, ativo/destacado e desativado/usado).
- **Animações e feedback visual:** Animações de *tween* nos poderes 1 e 3, troca automática do sprite da carta ao aumentar o valor e ícones indicadores em cartas modificadas (como Zap buffado com `valor > 14` e cartas enfraquecidas do bot quando reveladas).

#### 🤖 IA do Bot (`BotAI.gd`)
- **Estilos por mão:** A cada mão o bot adota um perfil (`EQUILIBRADO`, `AGRESSIVO`, `CAUTELOSO` ou `MALANDRO`) e simula tempo de decisão (`agendar_jogada_bot()`).
- **Avaliação de força e memória de blefe:** Considera manilhas já vistas na mesa, vazas ganhas/perdidas, poder usado pelo jogador e histórico de pedidos de Truco do jogador para detectar blefes.
- **Decisões completas:** Escolhe cartas estrategicamente (`escolher_indice_carta()`), pede e contra-aumenta Truco com blefes ocasionais (`decidir_pedir_truco()`, `decidir_resposta_truco()`) e decide a Mão de Onze (`decidir_mao_de_onze()`).

#### 🖼️ Cenas, Interface e Áudio
- Fluxo funcional entre as 3 cenas: `menu.tscn` → `poderes.tscn` → `Main.tscn`.
- Mensagens de status na tela (`status_label`) indicando de quem é a vez, instruções dos poderes, pedidos de Truco, Mão de Onze e fim da partida.
- Música de fundo em loop (`AudioStreamPlayer` em `Main.tscn`).

<a id="pt-pendencias"></a>
### 🛠️ O que falta implementar (Placeholders e Pendências)

#### 🎨 Placeholders que ainda estão no jogo
- **Cenário de fundo:** A mesa, o menu principal e a tela de poderes ainda usam o fundo provisório `sprites/PlaceHolders/cenario.png`.
- **Botões genéricos:** `sprites/PlaceHolders/Butao.png` ainda é usado nos botões do Menu Principal (`Jogar`, `Sair`) e no botão de próxima mão (`botaoproxrodada`).
- **Marcadores de resultado das vazas:** Ainda usam sprites provisórios (`Win.png`, `Loss.png`, `Emp.png`).
- **Placar:** Está funcional, mas o visual e o posicionamento ainda são sujeitos a mudanças.

#### 🧩 Menus, Recursos e Polimento que faltam
- **Menu Principal incompleto:** Ainda falta a opção de **Configurações** (volume geral, volume da música e volume dos efeitos sonoros) e um botão de **Como Jogar** explicando as regras do Truco e os poderes.
- **Menu / Pausa durante a partida:** Ainda não existe um botão de menu/pausa na mesa (para ajustar volume, reiniciar ou voltar ao menu principal).
- **Efeitos sonoros e acabamento:** Efeitos sonoros (jogar carta, pedir truco, ativar poder), animações ao jogar cartas na mesa e uma tela própria de vitória/derrota no fim da partida em vez de voltar direto ao menu após 2 segundos.

<a id="pt-estrutura"></a>
### 📁 Estrutura do Projeto

- `menu.tscn` / `menu.gd` — Tela de Menu Principal.
- `poderes.tscn` / `poderes.gd` — Tela de escolha de poderes antes da partida.
- `Main.tscn` / `mesa.gd` — Mesa principal, loop de rodadas, animações, Truco, Mão de Onze/Ferro, poderes e HUD.
- `BotAI.gd` — Inteligência artificial do bot (avaliação de mão, estilos, memória de blefe, seleção de cartas, Truco e Mão de Onze).
- `Baralho.gd` / `Carta.gd` — Criação do baralho e modelo de dados das cartas.
- `Globais.gd` — Singleton (*Autoload*) que gerencia baralho, mãos, estado dos poderes e funções auxiliares.
- `sprites/` — Sprites das cartas, elementos de GUI, áudio e placeholders (`sprites/PlaceHolders/`).

<a id="pt-como-rodar"></a>
### ▶️ Como Rodar

1. Abra a **Godot 4** (configurada na versão `4.7` em `project.godot`).
2. Importe/abra o arquivo `project.godot` desta pasta.
3. Aperte **Play (`F5`)** para iniciar pelo Menu Principal.
4. *(Opcional — Modo Teste)*: a branch `teste` habilita controle manual do bot (cartas do bot visíveis, clique nas cartas do bot para jogar por ele e painel para pedir/responder Truco e Mão de Onze do bot).

[⬆️ Voltar ao Sumário](#sumario)

---

<a id="english"></a>
## 🇺🇸 English Version

A 2D card game made in **Godot 4** by me and 2 friends as a personal and college project while learning game development as beginners.

It is inspired by the Brazilian card game **Truco** (using fixed manilhas) mixed with a **Balatro**-style twist: before each match, you pick a special power that lets you bend the rules of a hand — like boosting your own card, weakening the bot's card, swapping cards, or peeking at what the bot is holding.

> 🚧 **Project status:** Playable delivery build. The **core 1v1 game loop is complete** (featuring dedicated Bot AI in `BotAI.gd`, full Truco with counter-raises, Mão de Onze, Mão de Ferro, and table animations), with only placeholder art polish, extra menus, and SFX remaining.

<a id="en-how-it-works"></a>
### 🎮 How It Works

1. Start from the **Main Menu** (`Jogar` / `Sair`).
2. Choose **1 of 4 powers** on the Power Selection screen to bring into the match.
3. Play a **1v1 Truco match against a Bot** up to **12 points**, using your chosen power once per hand and calling Truco (`3`, `6`, `9`, `12`) to raise the stakes.

#### ⚡ The 4 Powers
- ⬆️ **Aumentar Carta (`Poder_1`):** Increases one of your cards' value by `+1` for the current hand.
- 🔄 **Trocar Carta (`Poder_2`):** Lets you pick one of your cards and swap it with one of the bot's face-down cards.
- ⬇️ **Enfraquecer Carta (`Poder_3`):** Decreases one of the bot's cards' value by `-1` for the current hand.
- 👁️ **Espiar Carta (`Poder_4`):** Reveals one of the bot's face-down cards before playing.

<a id="en-core"></a>
### ✅ What's Already Implemented (Core Game)

#### 🃏 Deck & Truco Rules
- **40-card Truco deck** (`Carta.gd`, `Baralho.gd`) with all 4 suits (`Ouros`, `Espadas`, `Copas`, `Paus`) and custom sprites for every card plus the card back (`Verso.png`).
- **Fixed manilha hierarchy:** 4 of Paus (Zap) > 7 of Copas > Ace of Espadas > 7 of Ouros, followed by `3 > 2 > As > K > J > Q > 7 > 6 > 5 > 4`.
- **Per-hand value modifiers:** Cards separate `valor_base` and `valor`, so buffs/debuffs from powers only apply to the current hand and reset cleanly on the next deal (`Globais.distribuir()`).

#### 🔁 Core Match, Dealing & Round Loop (`mesa.gd`)
- **Deck dealing animation (`animar_distribuicao_baralho()`):** At the start of each hand, a stacked deck of card backs appears at the center of the table, deals cards left-to-right to the bot and player (flipping the player's cards face-up, except in Mão de Ferro), and disappears by reversing the entrance animation.
- **Best-of-3 tricks (vazas) per hand**, tracking wins, losses, and ties (`W`, `L`, `E`), including Truco tie-breaking rules (winning after a tied trick or resolving a tied 3rd trick via the first-trick winner).
- **Turn & lead alternation:** Who starts each match and each hand alternates automatically; whoever wins a trick leads the next one (and ties keep the previous leader).
- **12-point match flow:** Visual scoreboard (`00`–`12`), next-hand button between hands, and automatic match end at 12 points (returning to the Main Menu after a short delay).

#### 📢 Truco Betting System
- **Progressive raises (`3 → 6 → 9 → 12`):** Both player and bot can call Truco and counter-raise to Six, Nine, or Twelve (`BotaoTruco` dynamically swaps its normal/pressed sprites and alpha click masks).
- **Bot Truco response panel:** When the bot calls Truco/raise, a panel appears with `ACEITAR` and `RECUSAR` buttons (in addition to accepting by playing a card on your turn or raising via `BotaoTruco`).
- **Shake tween animation (`animar_tremor_truco()`):** Calling Truco, Six, Nine, or Twelve triggers a table shake tween whose intensity scales with the stakes.

#### ✋ Mão de Onze & Mão de Ferro
- **Player Mão de Onze (`pponto == 11`):** Upon reaching 11 points, the player sees their cards and chooses between `JOGAR (3 pts)` or `CORRER (1 pt)`, with Truco disabled.
- **Bot Mão de Onze (`bponto == 11`):** The bot evaluates its hand (`BotAI.decidir_mao_de_onze()`) to decide whether to play for 3 points or fold for 1 point, also with Truco disabled.
- **Mão de Ferro (`11 × 11`):** When both reach 11 points, the hand is played blind (cards stay face-down until played), with Truco and powers disabled.

#### ✨ Powers System (`poderes.tscn`, `poderes.gd`, `Globais.gd`, `mesa.gd`)
- **Power selection screen** with custom icons, alpha click masks, and hover tooltips describing each power.
- **1 use per hand** with activation, cancellation (clicking the power button again before picking a target), and visual button states (available, active/highlighted, disabled/used).
- **Visual feedback & animations:** Tween animations when applying powers 1 and 3, dynamic card sprite updates when a card's value increases, and small power badge indicators on boosted Zap cards (`valor > 14`) and weakened bot cards when revealed.

#### 🤖 Bot AI (`BotAI.gd`)
- **Per-hand playstyles:** Each hand the bot rolls a style (`EQUILIBRADO`, `AGRESSIVO`, `CAUTELOSO`, or `MALANDRO`) and simulates thinking time (`agendar_jogada_bot()`).
- **Hand evaluation & bluff memory:** Tracks manilhas already seen on the table, tricks won/lost, player power usage, and player Truco history to detect bluffs.
- **Full decision making:** Plays cards strategically (`escolher_indice_carta()`), calls and counter-raises Truco with occasional bluffs (`decidir_pedir_truco()`, `decidir_resposta_truco()`), and decides Mão de Onze (`decidir_mao_de_onze()`).

#### 🖼️ Scenes, HUD & Audio
- Complete scene flow across `menu.tscn` → `poderes.tscn` → `Main.tscn`.
- On-screen status text (`status_label`) guiding turn order, power targeting, Truco calls, Mão de Onze, and match outcomes.
- Looping background music (`AudioStreamPlayer` in `Main.tscn`).

<a id="en-todo"></a>
### 🛠️ Placeholders & Unfinished Parts (To-Do / Future Updates)

#### 🎨 Placeholders Currently in the Game
- **Background art:** The table, main menu, and power selection screen all still use the placeholder `sprites/PlaceHolders/cenario.png`.
- **Generic button sprites:** `sprites/PlaceHolders/Butao.png` is still used for the Main Menu buttons (`Jogar`, `Sair`) and the next-hand button (`botaoproxrodada`).
- **Trick result markers:** Still using placeholder sprites (`Win.png`, `Loss.png`, `Emp.png`).
- **Scoreboard:** Works as intended for now, but its visuals and layout are still subject to change.

#### 🧩 Missing Menus, Features & Polish
- **Main Menu options:** Still missing a **Settings** menu (master volume, music volume, and sound effects volume) and a **How to Play** screen explaining Truco and the powers.
- **In-game Menu / Pause:** There is currently no pause or menu button during a match (to adjust volume, restart, or return to the main menu).
- **SFX & Juice:** Sound effects (playing cards, calling Truco, using powers), card-play movement animations onto the table, and a proper end-of-match screen instead of returning straight to the menu after 2 seconds.

<a id="en-structure"></a>
### 📁 Project Structure

- `menu.tscn` / `menu.gd` — Main Menu screen.
- `poderes.tscn` / `poderes.gd` — Pre-match power selection screen.
- `Main.tscn` / `mesa.gd` — Main game table, round loop, animations, Truco, Mão de Onze/Ferro, powers, and HUD.
- `BotAI.gd` — Bot AI (hand evaluation, playstyles, bluff memory, card selection, Truco & Mão de Onze decisions).
- `Baralho.gd` / `Carta.gd` — Deck creation and card data model.
- `Globais.gd` — Autoload singleton managing the deck, hands, power state, and shared helpers.
- `sprites/` — Card art, GUI assets, audio, and current placeholder sprites (`sprites/PlaceHolders/`).

<a id="en-how-to-run"></a>
### ▶️ How to Run

1. Open **Godot 4** (configured with Godot `4.7` in `project.godot`).
2. Import/open `project.godot` from this folder.
3. Press **Play (`F5`)** to launch from the Main Menu.
4. *(Optional — Test Mode)*: the `teste` branch enables manual bot control (bot cards visible, click bot cards to play for the bot, and a panel to trigger/respond to bot Truco and Mão de Onze).

[⬆️ Back to Table of Contents](#sumario)
