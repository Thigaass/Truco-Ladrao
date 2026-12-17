<a id="topo"></a>
# 🃏 Truco Ladrão!

Projeto pessoal e de faculdade de um jogo de cartas 2D feito na **Godot 4** por iniciantes, inspirado em **Truco** e **Balatro**.  
*Personal & college 2D card game project made in **Godot 4** by beginners, inspired by **Truco** and **Balatro**.*

<a id="sumario"></a>
## 📑 Sumário / Table of Contents

- 🇧🇷 **[Versão em Português](#portugues)**
  - [🎮 Como Funciona](#pt-como-funciona)
  - [✅ Funcionalidades Implementadas](#pt-core)
  - [📁 Estrutura do Projeto](#pt-estrutura)
  - [▶️ Como Rodar](#pt-como-rodar)
- 🇺🇸 **[English Version](#english)**
  - [🎮 How It Works](#en-how-it-works)
  - [✅ Implemented Features](#en-core)
  - [📁 Project Structure](#en-structure)
  - [▶️ How to Run](#en-how-to-run)

---

<a id="portugues"></a>
## 🇧🇷 Versão em Português

Um jogo de cartas 2D feito na **Godot 4** por mim e mais 2 amigos como um projeto pessoal e de faculdade, enquanto aprendemos desenvolvimento de jogos como iniciantes.

O jogo é inspirado no clássico **Truco** brasileiro (com manilhas fixas) misturado com uma pegada estilo **Balatro**: antes de cada partida, você escolhe um poder especial para dar aquela "roubadinha" nas regras da mão — como aumentar o valor de uma carta sua, enfraquecer uma carta do bot, trocar cartas ou espiar a mão do adversário.

> ✅ **Status do projeto:** Jogo finalizado (versão final jogável). Todo o escopo 1v1 está completo — com menus completos (`Como Jogar` e `Configurações`), guia visual de manilhas, sistema completo de efeitos sonoros (SFX), arte e fonte atualizadas, menu de pausa, tela própria de fim de partida, IA do bot aprimorada e preservação de grid, estrutura e proporção em diferentes tamanhos de tela.

<a id="pt-como-funciona"></a>
### 🎮 Como Funciona

1. Comece no **Menu Principal** (`Jogar`, `Como Jogar`, `Configurações`, `Sair`).
2. Escolha **1 entre 4 poderes** na tela de seleção para levar para a partida (ou use `VOLTAR` / `Esc` para retornar ao menu).
3. Jogue uma partida **1v1 de Truco contra o Bot** até **12 pontos**, podendo usar seu poder 1 vez por mão e pedir Truco (`3`, `6`, `9`, `12`) para aumentar a aposta.

#### ⚡ Os 4 Poderes
- ⬆️ **Aumentar Carta (`Poder_1`):** Aumenta em `+1` o valor de uma das suas cartas nesta mão.
- 🔄 **Trocar Carta (`Poder_2`):** Escolhe uma carta sua e troca por uma carta virada do bot.
- ⬇️ **Enfraquecer Carta (`Poder_3`):** Diminui em `-1` o valor de uma carta do bot nesta mão.
- 👁️ **Espiar Carta (`Poder_4`):** Revela uma das cartas viradas do bot antes de jogar.

<a id="pt-core"></a>
### ✅ Funcionalidades Implementadas

#### 🃏 Baralho e Regras do Truco
- **Baralho completo de 40 cartas** (`Carta.gd`, `Baralho.gd`) com os 4 naipes (`Ouros`, `Espadas`, `Copas`, `Paus`), sprites próprios para todas as cartas — incluindo artes atualizadas para `J`, `Q` e `K` — e verso (`Verso.png`).
- **Hierarquia de manilhas fixas:** 4 de Paus (Zap) > 7 de Copas > Ás de Espadas > 7 de Ouros, seguidos por `3 > 2 > As > K > J > Q > 7 > 6 > 5 > 4`.
- **Modificadores por mão:** Cada carta separa `valor_base` e `valor`, garantindo que buffs/debuffs dos poderes valham apenas na mão atual e resetem corretamente na próxima distribuição (`Globais.distribuir()`).

#### 🔁 Fluxo da Partida, Distribuição e Animações (`mesa.gd`)
- **Animação de distribuição do baralho (`animar_distribuicao_baralho()`):** No início de cada mão, uma pilha de versos surge no centro da mesa, distribui as cartas da esquerda para a direita para o bot e para o jogador (revelando as do jogador com *flip*, exceto na Mão de Ferro) e desaparece revertendo a animação inicial.
- **Hover e animação de jogada:** Passar o mouse sobre as cartas da sua mão eleva e destaca a carta (`_on_carta_jogador_hover()`); ao jogar, a carta desliza e escala até a mesa (`animar_carta_para_mesa()`).
- **Melhor de 3 vazas por mão**, controlando vitórias, derrotas e empates (`W`, `L`, `E`), incluindo regras de desempate do Truco (quem ganha após empate ou quem levou a primeira vaza decide em caso de empate na 3ª).
- **Alternância de turnos:** Quem começa cada partida e cada mão alterna automaticamente; quem vence uma vaza começa jogando a próxima (e empates mantêm quem começou).
- **Partida até 12 pontos:** Placar customizado (`sprites/GUI/Numeros/Placar.png` e `00.png`–`12.png`), indicador dinâmico do valor da mão (`criar_valor_mao()`, exibindo `VALENDO: X PONTO(S)` ou `MÃO DE FERRO (1 pt)` com mudança de cor para apostas altas) e botão de próxima rodada com sprite próprio (`sprites/GUI/SetaProxRodada.png`, máscara alpha e feedback visual de hover/clique).

#### 📢 Sistema de Truco e Blefe
- **Apostas progressivas (`3 → 6 → 9 → 12`):** Tanto o jogador quanto o bot podem pedir Truco e aumentar para Seis, Nove ou Doze (`BotaoTruco` atualiza dinamicamente texturas e máscara de clique por transparência).
- **Painel de resposta ao Truco do bot:** Quando o bot pede Truco/aumento, aparece um painel com `ACEITAR` e `RECUSAR` (além da opção de aceitar jogando uma carta na sua vez ou aumentar pelo `BotaoTruco`).
- **Efeito combinado de Truco (`executar_efeito_truco()`):** Ao pedir Truco, Seis, Nove ou Doze, `animar_tremor_truco()` faz a mesa tremer com intensidade crescente proporcional à aposta em sincronia com as vozes e trovão (`tocar_sfx_truco()`), bloqueando novas ações até a conclusão do efeito.
- **Detecção de blefe ao correr (`correr()`, `bot_perderia_mao()`, `_simular_mao()`):** Ao recusar um Truco do bot, as cartas restantes do bot são reveladas com animação de *flip* (`revelar_cartas_bot()`) e uma simulação verifica se o jogador teria vencido a mão — em caso positivo, exibe aviso de que caiu no blefe e toca o som de pato (`som_pato`).

#### ✋ Mão de Onze e Mão de Ferro
- **Mão de Onze do Jogador (`pponto == 11`):** Ao atingir 11 pontos, o jogador vê suas cartas e escolhe entre `JOGAR (3 pts)` ou `CORRER (1 pt)`, com o Truco desativado.
- **Mão de Onze do Bot (`bponto == 11`):** O bot avalia sua mão (`BotAI.decidir_mao_de_onze()`) para decidir se joga valendo 3 pontos ou corre entregando 1 ponto ao jogador, também com o Truco desativado.
- **Mão de Ferro (`11 × 11`):** Quando ambos chegam a 11 pontos, a mão vale `1` ponto e é jogada às escuras (cartas viradas para baixo até serem jogadas), sem Truco e sem poderes, disparando o efeito sonoro de trovão ao iniciar.

#### ✨ Sistema de Poderes (`poderes.tscn`, `poderes.gd`, `Globais.gd`, `mesa.gd`)
- **Tela de seleção de poderes** com título (`Escolha seu Poder`), ícones próprios, máscaras de clique por alpha, caixa de descrição ao passar o mouse e botão `VOLTAR` (ou tecla `Esc`).
- **1 uso por mão**, com ativação, cancelamento (clicando novamente no poder antes de confirmar o alvo) e estados visuais no botão (disponível, ativo/destacado e desativado/usado).
- **Animações e feedback visual:** Animações de *tween* nos poderes 1 e 3, troca automática do sprite da carta ao aumentar o valor e ícones indicadores em cartas modificadas (como Zap buffado com `valor > 14` e cartas enfraquecidas do bot quando reveladas).
- **Áudio reativo na troca (`Poder_2`):** O efeito sonoro varia conforme o jogador recebeu uma carta melhor (`poder_trocar_positivo`) ou pior/igual (`poder_trocar_negativo`).

#### 🤖 IA do Bot (`BotAI.gd`)
- **Estilos por mão:** A cada mão o bot adota um perfil (`EQUILIBRADO`, `AGRESSIVO`, `CAUTELOSO` ou `MALANDRO`) e simula tempo de decisão (`agendar_jogada_bot()`).
- **Avaliação de força (`avaliar_forca_mao()`):** Considera as cartas restantes e eventual carta já jogada pelo bot na vaza, manilhas altas já vistas na mesa, vazas ganhas/perdidas, poder usado pelo jogador e checagem matemática de vitória/derrota imediata ou vitória garantida (`_tem_vitoria_garantida()`, `_eh_vitoria_imediata()`, `_contar_cartas_imbativeis()`, levando em conta o `Poder_1`).
- **Memória e blefes:** Registra histórico de pedidos de Truco do jogador para detectar blefes entre mãos (`calcular_suspeita_blefe()`), escolhe cartas estrategicamente (`escolher_indice_carta()`), pede e contra-aumenta Truco com blefes ocasionais — incluindo blefe na última vaza quando o jogador abre com carta fraca — e decide a Mão de Onze (`decidir_mao_de_onze()`).

#### 🖼️ Menus, Interface e Pausa (`menu.gd`, `menu.tscn`, `mesa.gd`, `project.godot`)
- **Menu Principal:** Logo própria (`sprites/GUI/Titulo.png`) e botões customizados em `sprites/GUI/BotaoMenu/` (`Jogar`, `Como Jogar`, `Configurações`, `Sair`) com feedback visual de hover/clique.
- **Modal Como Jogar:** Resumo das regras, ordem das cartas, descrição dos poderes e guia visual de manilhas (`sprites/GUI/manilhas.png`), fechável por `FECHAR` ou `Esc`.
- **Modal de Configurações:** Controles deslizantes e switches de mudo independentes para **música** e **efeitos sonoros**, além da opção de **Tela cheia**, com switches de alto contraste (`Globais.estilizar_switch()`).
- **Menu de Pausa na mesa:** Acessível pelo botão `PAUSA` ou tecla `Esc` (pausando a árvore da cena), com os mesmos ajustes de áudio e tela cheia e as ações `CONTINUAR`, `REINICIAR PARTIDA`, `TROCAR PODER` e `MENU PRINCIPAL`.
- **Tela de Fim de Partida (`criar_tela_fim_partida()`):** Ao atingir 12 pontos, exibe o resultado (`VOCÊ VENCEU!` / `O BOT VENCEU!`), o placar final e opções para `JOGAR NOVAMENTE`, `TROCAR PODER` ou voltar ao `MENU PRINCIPAL`.
- **Guia visual de manilhas na mesa (`criar_guia_manilhas()`):** Referência fixa no canto inferior esquerdo durante toda a partida (`sprites/GUI/manilhas.png`).
- **Visual e janela:** Fonte global customizada (`fontes/Monocraft.ttc`), ícone do projeto em `sprites/cartas/4_Paus.png` e viewport base `1920×1080` (`16:9`) configurada com `canvas_items` e `aspect="keep"` (com fundo de borda preto), garantindo que o jogo mantenha sua grid, estrutura e proporção em telas de tamanhos e resoluções diferentes.

#### 🔊 Áudio e Efeitos Sonoros (`Globais.gd`, `sprites/Sons/`)
- **Música de fundo:** Toca em loop durante a partida em `Main.tscn`, com volume e mudo ajustados via `Globais.aplicar_volume_musica()`.
- **Sistema centralizado de SFX (`Globais.tocar_sfx()`):** Pool de 8 `AudioStreamPlayer`s, cache pré-carregado no autoload, variação opcional de pitch e sorteio sem repetição consecutiva para sons com múltiplas variações.
- **Cobertura completa em `sprites/Sons/SFX/`:**
  - **Cartas:** entrega na distribuição (`Entregar_1..3`) e jogada na mesa (`Jogar_1..3`).
  - **Truco:** múltiplas falas de Truco, Seis, Nove e Doze combinadas com trovão (`Trovao.wav`).
  - **Poderes:** `Poder_Aumentar`, `Poder_Diminuir`, `Poder_VerCarta`, `Poder_CartaTroca(positivo)` e `Poder_CartaTrocar`.
  - **UI e Eventos:** início de partida, seleção/retorno nos menus, vitória e derrota de partida e de round, empate/amarrou, som de pato ao cair no blefe (`Som_Pato.wav`) e aviso sonoro `VamoMarreco.wav` após 60 segundos de inatividade do jogador.

<a id="pt-estrutura"></a>
### 📁 Estrutura do Projeto

- `menu.tscn` / `menu.gd` — Tela de Menu Principal com botões customizados e modais de **Como Jogar** e **Configurações**.
- `poderes.tscn` / `poderes.gd` — Tela de escolha de poderes antes da partida, com descrição por hover e botão de retorno.
- `Main.tscn` / `mesa.gd` — Mesa principal, loop de rodadas, animações, Truco, simulação de blefe, Mão de Onze/Ferro, poderes, menu de pausa, tela de fim de partida e HUD.
- `BotAI.gd` — Inteligência artificial do bot (avaliação de mão, cartas imbatíveis, estilos, memória de blefe, seleção de cartas, Truco e Mão de Onze).
- `Baralho.gd` / `Carta.gd` — Criação do baralho e modelo de dados das cartas.
- `Globais.gd` — Singleton (*Autoload*) que gerencia baralho, mãos, estado dos poderes, pool/cache de SFX, volume de música/efeitos, tela cheia e estilização de switches.
- `fontes/` — Fonte customizada `Monocraft.ttc` aplicada globalmente na interface.
- `sprites/` — Cartas (`sprites/cartas/`), interface em `sprites/GUI/` (`BotaoMenu/`, `BotaoPoder/`, `BotaoTruco/`, `Numeros/`, `Titulo.png`, `manilhas.png`, `SetaProxRodada.png`), trilha e efeitos sonoros em `sprites/Sons/` (`SFX/`) e cenário/sprites adicionais em `sprites/PlaceHolders/`.

<a id="pt-como-rodar"></a>
### ▶️ Como Rodar

1. Abra a **Godot 4** (configurada na versão `4.7`, renderer `Forward Plus` em `project.godot`).
2. Importe/abra o arquivo `project.godot` desta pasta.
3. Aperte **Play (`F5`)** para iniciar pelo Menu Principal.
4. *(Opcional — Modo Teste)*: a branch `teste` habilita controle manual do bot (cartas do bot visíveis, clique nas cartas do bot para jogar por ele e painel para pedir/responder Truco e Mão de Onze do bot).

[⬆️ Voltar ao Sumário](#sumario)

---

<a id="english"></a>
## 🇺🇸 English Version

A 2D card game made in **Godot 4** by me and 2 friends as a personal and college project while learning game development as beginners.

It is inspired by the Brazilian card game **Truco** (using fixed manilhas) mixed with a **Balatro**-style twist: before each match, you pick a special power that lets you bend the rules of a hand — like boosting your own card, weakening the bot's card, swapping cards, or peeking at what the bot is holding.

> ✅ **Project status:** Finished game (playable final build). The entire 1v1 scope is complete — featuring full menus (`Como Jogar` & `Configurações`), visual manilha guide, complete SFX system, updated art and font, pause menu, dedicated end-of-match screen, improved Bot AI, and layout, grid, and aspect ratio preservation across different screen sizes.

<a id="en-how-it-works"></a>
### 🎮 How It Works

1. Start from the **Main Menu** (`Jogar`, `Como Jogar`, `Configurações`, `Sair`).
2. Choose **1 of 4 powers** on the Power Selection screen to bring into the match (or use `VOLTAR` / `Esc` to return to the menu).
3. Play a **1v1 Truco match against a Bot** up to **12 points**, using your chosen power once per hand and calling Truco (`3`, `6`, `9`, `12`) to raise the stakes.

#### ⚡ The 4 Powers
- ⬆️ **Aumentar Carta (`Poder_1`):** Increases one of your cards' value by `+1` for the current hand.
- 🔄 **Trocar Carta (`Poder_2`):** Lets you pick one of your cards and swap it with one of the bot's face-down cards.
- ⬇️ **Enfraquecer Carta (`Poder_3`):** Decreases one of the bot's cards' value by `-1` for the current hand.
- 👁️ **Espiar Carta (`Poder_4`):** Reveals one of the bot's face-down cards before playing.

<a id="en-core"></a>
### ✅ Implemented Features

#### 🃏 Deck & Truco Rules
- **40-card Truco deck** (`Carta.gd`, `Baralho.gd`) with all 4 suits (`Ouros`, `Espadas`, `Copas`, `Paus`), custom sprites for every card — including updated `J`, `Q`, and `K` artwork — plus the card back (`Verso.png`).
- **Fixed manilha hierarchy:** 4 of Paus (Zap) > 7 of Copas > Ace of Espadas > 7 of Ouros, followed by `3 > 2 > As > K > J > Q > 7 > 6 > 5 > 4`.
- **Per-hand value modifiers:** Cards separate `valor_base` and `valor`, so buffs/debuffs from powers only apply to the current hand and reset cleanly on the next deal (`Globais.distribuir()`).

#### 🔁 Core Match, Dealing & Animations (`mesa.gd`)
- **Deck dealing animation (`animar_distribuicao_baralho()`):** At the start of each hand, a stacked deck of card backs appears at the center of the table, deals cards left-to-right to the bot and player (flipping the player's cards face-up, except in Mão de Ferro), and disappears by reversing the entrance animation.
- **Card hover & play animations:** Hovering over cards in your hand raises and slightly scales them (`_on_carta_jogador_hover()`); playing a card slides and scales it smoothly onto the table (`animar_carta_para_mesa()`).
- **Best-of-3 tricks (vazas) per hand**, tracking wins, losses, and ties (`W`, `L`, `E`), including Truco tie-breaking rules (winning after a tied trick or resolving a tied 3rd trick via the first-trick winner).
- **Turn & lead alternation:** Who starts each match and each hand alternates automatically; whoever wins a trick leads the next one (and ties keep the previous leader).
- **12-point match flow:** Custom scoreboard (`sprites/GUI/Numeros/Placar.png` and `00.png`–`12.png`), dynamic hand stakes badge (`criar_valor_mao()`, showing `VALENDO: X PONTO(S)` or `MÃO DE FERRO (1 pt)` with color-coded stakes), and a custom next-hand button (`sprites/GUI/SetaProxRodada.png`, alpha click mask, and hover/press feedback).

#### 📢 Truco Betting & Bluff Detection
- **Progressive raises (`3 → 6 → 9 → 12`):** Both player and bot can call Truco and counter-raise to Six, Nine, or Twelve (`BotaoTruco` dynamically swaps its normal/pressed sprites and alpha click masks).
- **Bot Truco response panel:** When the bot calls Truco/raise, a panel appears with `ACEITAR` and `RECUSAR` buttons (in addition to accepting by playing a card on your turn or raising via `BotaoTruco`).
- **Combined Truco effect (`executar_efeito_truco()`):** Calling Truco, Six, Nine, or Twelve triggers `animar_tremor_truco()` with stake-scaled screen shake synced to voice lines and thunder (`tocar_sfx_truco()`), locking inputs until the effect finishes.
- **Bluff detection when folding (`correr()`, `bot_perderia_mao()`, `_simular_mao()`):** Folding to a bot's Truco flips the bot's remaining cards (`revelar_cartas_bot()`) and simulates whether the player would have won the hand — if so, it notifies you fell for a bluff and plays the duck sound (`som_pato`).

#### ✋ Mão de Onze & Mão de Ferro
- **Player Mão de Onze (`pponto == 11`):** Upon reaching 11 points, the player sees their cards and chooses between `JOGAR (3 pts)` or `CORRER (1 pt)`, with Truco disabled.
- **Bot Mão de Onze (`bponto == 11`):** The bot evaluates its hand (`BotAI.decidir_mao_de_onze()`) to decide whether to play for 3 points or fold for 1 point, also with Truco disabled.
- **Mão de Ferro (`11 × 11`):** When both reach 11 points, the hand is worth `1` point and played blind (cards stay face-down until played), with Truco and powers disabled, triggering a thunder SFX at the start.

#### ✨ Powers System (`poderes.tscn`, `poderes.gd`, `Globais.gd`, `mesa.gd`)
- **Power selection screen** with header title (`Escolha seu Poder`), custom icons, alpha click masks, hover tooltips describing each power, and a `VOLTAR` button (or `Esc` key).
- **1 use per hand** with activation, cancellation (clicking the power button again before picking a target), and visual button states (available, active/highlighted, disabled/used).
- **Visual feedback & animations:** Tween animations when applying powers 1 and 3, dynamic card sprite updates when a card's value increases, and small power badge indicators on boosted Zap cards (`valor > 14`) and weakened bot cards when revealed.
- **Reactive swap audio (`Poder_2`):** Plays a positive (`poder_trocar_positivo`) or negative (`poder_trocar_negativo`) SFX depending on whether you received a stronger card.

#### 🤖 Bot AI (`BotAI.gd`)
- **Per-hand playstyles:** Each hand the bot rolls a style (`EQUILIBRADO`, `AGRESSIVO`, `CAUTELOSO`, or `MALANDRO`) and simulates thinking time (`agendar_jogada_bot()`).
- **Hand evaluation (`avaliar_forca_mao()`):** Evaluates remaining cards plus any card the bot already played in the current trick, high manilhas already seen on the table, tricks won/lost, player power usage, and mathematical checks for immediate win/loss or guaranteed victory (`_tem_vitoria_garantida()`, `_eh_vitoria_imediata()`, `_contar_cartas_imbativeis()`, accounting for `Poder_1`).
- **Bluff memory & decision making:** Tracks player Truco history across hands to detect bluffs (`calcular_suspeita_blefe()`), selects cards strategically (`escolher_indice_carta()`), calls and counter-raises Truco with occasional bluffs — including last-trick bluffs when the player leads with a weak card — and decides Mão de Onze (`decidir_mao_de_onze()`).

#### 🖼️ Menus, HUD & Pause (`menu.gd`, `menu.tscn`, `mesa.gd`, `project.godot`)
- **Main Menu:** Custom game logo (`sprites/GUI/Titulo.png`) and custom menu buttons in `sprites/GUI/BotaoMenu/` (`Jogar`, `Como Jogar`, `Configurações`, `Sair`) with hover/press feedback.
- **How to Play modal (`Como Jogar`):** Summarizes rules, card ranking, powers, and displays the visual manilha guide (`sprites/GUI/manilhas.png`), dismissible via `FECHAR` or `Esc`.
- **Settings modal (`Configurações`):** Independent volume sliders and mute switches for **music** and **SFX**, plus a **Fullscreen** toggle styled with high-contrast switches (`Globais.estilizar_switch()`).
- **In-game Pause menu:** Opened via the `PAUSA` button or `Esc` (pauses the scene tree), offering the same audio/fullscreen controls along with `CONTINUAR`, `REINICIAR PARTIDA`, `TROCAR PODER`, and `MENU PRINCIPAL`.
- **End-of-Match screen (`criar_tela_fim_partida()`):** Displays the match outcome (`VOCÊ VENCEU!` / `O BOT VENCEU!`), final score, and buttons for `JOGAR NOVAMENTE`, `TROCAR PODER`, and `MENU PRINCIPAL`.
- **In-match manilha reference (`criar_guia_manilhas()`):** Fixed bottom-left reference card (`sprites/GUI/manilhas.png`) visible during matches.
- **Visuals & windowing:** Global custom font (`fontes/Monocraft.ttc`), project icon set to `sprites/cartas/4_Paus.png`, and `1920×1080` (`16:9`) base viewport configured with `canvas_items` and `aspect="keep"` (with black letterbox/pillarbox background), ensuring the game preserves its grid, layout structure, and proportions across different screen sizes and resolutions.

#### 🔊 Audio & Sound Effects (`Globais.gd`, `sprites/Sons/`)
- **Background music:** Loops during matches in `Main.tscn`, with volume and mute applied via `Globais.aplicar_volume_musica()`.
- **Centralized SFX pool (`Globais.tocar_sfx()`):** 8-player `AudioStreamPlayer` pool with preloaded cache, optional pitch variation, and non-repeating random selection for multi-clip sounds.
- **Full SFX coverage in `sprites/Sons/SFX/`:**
  - **Cards:** dealing (`Entregar_1..3`) and playing (`Jogar_1..3`).
  - **Truco:** multiple Truco, Seis, Nove, and Doze voice lines paired with thunder (`Trovao.wav`).
  - **Powers:** `Poder_Aumentar`, `Poder_Diminuir`, `Poder_VerCarta`, `Poder_CartaTroca(positivo)`, and `Poder_CartaTrocar`.
  - **UI & Extras:** game start, menu select/back, match win/loss, round win/loss/tie, duck sound on falling for a bluff (`Som_Pato.wav`), and an idle taunt (`VamoMarreco.wav`) after 60 seconds of player inactivity.

<a id="en-structure"></a>
### 📁 Project Structure

- `menu.tscn` / `menu.gd` — Main Menu screen with custom buttons plus **Como Jogar** and **Configurações** modals.
- `poderes.tscn` / `poderes.gd` — Pre-match power selection screen with hover descriptions and back navigation.
- `Main.tscn` / `mesa.gd` — Main game table, round loop, animations, Truco, bluff simulation, Mão de Onze/Ferro, powers, pause menu, end-of-match screen, and HUD.
- `BotAI.gd` — Bot AI (hand evaluation, unbeatable card tracking, playstyles, bluff memory, card selection, Truco & Mão de Onze decisions).
- `Baralho.gd` / `Carta.gd` — Deck creation and card data model.
- `Globais.gd` — Autoload singleton managing the deck, hands, power state, SFX pool/cache, music & SFX volume, fullscreen toggle, and switch styling.
- `fontes/` — Global UI font (`Monocraft.ttc`).
- `sprites/` — Card art (`sprites/cartas/`), GUI assets in `sprites/GUI/` (`BotaoMenu/`, `BotaoPoder/`, `BotaoTruco/`, `Numeros/`, `Titulo.png`, `manilhas.png`, `SetaProxRodada.png`), music & `SFX/` in `sprites/Sons/`, and background/additional sprites in `sprites/PlaceHolders/`.

<a id="en-how-to-run"></a>
### ▶️ How to Run

1. Open **Godot 4** (configured with Godot `4.7` and `Forward Plus` renderer in `project.godot`).
2. Import/open `project.godot` from this folder.
3. Press **Play (`F5`)** to launch from the Main Menu.
4. *(Optional — Test Mode)*: the `teste` branch enables manual bot control (bot cards visible, click bot cards to play for the bot, and a panel to trigger/respond to bot Truco and Mão de Onze).

[⬆️ Back to Table of Contents](#sumario)
