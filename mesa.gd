extends Node2D

# Nós da cena
@onready var baralho_node: Node2D = $Baralho
@onready var musica: AudioStreamPlayer = $Musica

# Containers e elementos de interface
var container_rodada: Node2D
var BotaoTruco: TextureButton
var BotaoPoder: TextureButton
var botaoproxrodada: TextureButton
var painel_truco_bot: PanelContainer
var botao_aceitar_truco: Button
var botao_recusar_truco: Button
var painel_mao_de_onze: PanelContainer
var botao_jogar_onze: Button
var botao_correr_onze: Button
var painel_controles_bot: PanelContainer
var botao_truco_bot: Button
var botao_bot_aceitar: Button
var botao_bot_correr: Button
var botao_bot_jogar_onze: Button
var botao_bot_correr_onze: Button
var placar_sprite: Sprite2D
var placar_player: Sprite2D
var placar_bot: Sprite2D
var painel_valor_mao: PanelContainer
var label_valor_mao: Label
var botao_pausa: Button
var camada_pausa: CanvasLayer
var slider_volume_pausa: HSlider
var label_volume_pausa: Label
var check_mudo_pausa: CheckButton
var check_tela_cheia_pausa: CheckButton
var camada_fim_partida: CanvasLayer
var label_titulo_fim: Label
var label_placar_fim: Label
var status_label: Label
var cache_truco: Dictionary = {}

# Estado da partida e placar
var pponto: int = 0
var bponto: int = 0
var ponto: int = 1
var truco: int = 0
var ultimo_a_trucar: int = 0 # 0 = ninguém, 1 = jogador, 2 = bot
var truco_pendente_jogador: bool = false
var nivel_truco_proposto: int = 0
var truco_pendente_bot: bool = false
var nivel_truco_proposto_bot: int = 0
var bot_retomara_jogada_apos_truco: bool = false
var decidindo_mao_de_onze: bool = false
var decidindo_mao_de_onze_bot: bool = false
var mao_de_ferro: bool = false
var jogador_comeca_mao: bool = true
var bot_ai: BotAI = BotAI.new()

# Estado da rodada atual
var W: int = 0
var L: int = 0
var E: int = 0
var valor: int = 0
var valor2: int = 0
var cartas_jogadas: int = 0
var primeiramao: int = 0
var vaza_atual: int = 0
var cartas_na_vaza: int = 0
var jogador_comecou_vaza: bool = true
var vez_do_jogador: bool = true
var bot_pensando: bool = false
var rodada_id: int = 0
var rodfim: bool = false
var animando_poder: bool = false
var animando_distribuicao: bool = false
var animando_jogada: bool = false
var menu_pausa_aberto: bool = false
var fim_de_partida: bool = false
var tween_tremor: Tween = null

# Cartas do bot na mesa
var areas_bot: Array[Area2D] = []
var cartas_bot: Array[Carta] = []
var sprites_bot: Array[Sprite2D] = []

# Estado de troca (poder 2)
var aguard_bot: bool = false
var carta_troca: Carta
var area_troca: Area2D


#region Ciclo de Vida

func _ready() -> void:
	Globais.resetar_poderes()
	jogador_comeca_mao = Globais.jogador_comeca_proxima_partida
	Globais.jogador_comeca_proxima_partida = not Globais.jogador_comeca_proxima_partida

	if musica.stream == null:
		musica.stream = load("res://sprites/Sons/Baroes do autismo(ver1).wav")
	musica.finished.connect(func():
		if is_inside_tree():
			musica.play()
	)
	Globais.aplicar_volume_musica(musica)
	musica.play()

	criar_fundo()
	container_rodada = Node2D.new()
	add_child(container_rodada)

	baralho_node.criarBaralho()
	criar_botao()
	criar_placar()
	criar_valor_mao()
	criar_status_label()
	criar_menu_pausa()
	criar_tela_fim_partida()
	atualizar_controles()
	turno()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if not fim_de_partida:
			get_viewport().set_input_as_handled()
			alternar_pausa()


func _exit_tree() -> void:
	_resetar_tremor()
	if is_instance_valid(musica):
		musica.stop()


func _resetar_tremor() -> void:
	if tween_tremor != null and tween_tremor.is_valid():
		tween_tremor.kill()
	tween_tremor = null
	position = Vector2.ZERO

#endregion


#region Interface (Fundo, Botões e Placar)

func criar_fundo() -> void:
	var camada := CanvasLayer.new()
	camada.layer = -1
	add_child(camada)

	var fundo := TextureRect.new()
	fundo.texture = load("res://sprites/PlaceHolders/cenario.png")
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_SCALE
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(fundo)


func criar_botao() -> void:
	BotaoTruco = TextureButton.new()
	BotaoPoder = TextureButton.new()

	BotaoTruco.ignore_texture_size = true
	BotaoTruco.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	BotaoTruco.custom_minimum_size = Vector2(290, 290)
	BotaoTruco.size = Vector2(290, 290)
	BotaoTruco.scale = Vector2.ONE

	Globais.sprite_poder(BotaoPoder)

	add_child(BotaoTruco)
	add_child(BotaoPoder)

	criar_painel_truco_bot()
	criar_painel_mao_de_onze()
	criar_painel_controles_bot()

	posicionar_botoes()
	get_viewport().size_changed.connect(posicionar_botoes)

	BotaoTruco.pressed.connect(trucar)
	BotaoPoder.pressed.connect(usar_poder)

	atualizar_controles()


func criar_painel_truco_bot() -> void:
	painel_truco_bot = PanelContainer.new()
	painel_truco_bot.visible = false
	painel_truco_bot.z_index = 15

	var estilo_painel := StyleBoxFlat.new()
	estilo_painel.bg_color = Color(0.08, 0.08, 0.1, 0.90)
	estilo_painel.border_color = Color(0.95, 0.78, 0.3, 0.95)
	estilo_painel.set_border_width_all(2)
	estilo_painel.set_corner_radius_all(12)
	estilo_painel.content_margin_left = 16.0
	estilo_painel.content_margin_right = 16.0
	estilo_painel.content_margin_top = 12.0
	estilo_painel.content_margin_bottom = 12.0
	painel_truco_bot.add_theme_stylebox_override("panel", estilo_painel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	painel_truco_bot.add_child(hbox)

	botao_aceitar_truco = Button.new()
	botao_aceitar_truco.custom_minimum_size = Vector2(240, 56)
	botao_aceitar_truco.add_theme_font_size_override("font_size", 24)
	botao_aceitar_truco.add_theme_color_override("font_color", Color.WHITE)
	botao_aceitar_truco.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.16, 0.52, 0.24), Color(0.32, 0.85, 0.42)))
	botao_aceitar_truco.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.22, 0.64, 0.31), Color(0.42, 0.95, 0.52)))
	botao_aceitar_truco.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.12, 0.40, 0.18), Color(0.32, 0.85, 0.42)))
	botao_aceitar_truco.pressed.connect(aceitar_truco_bot)
	hbox.add_child(botao_aceitar_truco)

	botao_recusar_truco = Button.new()
	botao_recusar_truco.custom_minimum_size = Vector2(240, 56)
	botao_recusar_truco.add_theme_font_size_override("font_size", 24)
	botao_recusar_truco.add_theme_color_override("font_color", Color.WHITE)
	botao_recusar_truco.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.58, 0.16, 0.16), Color(0.95, 0.35, 0.35)))
	botao_recusar_truco.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.72, 0.22, 0.22), Color(0.95, 0.35, 0.35)))
	botao_recusar_truco.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.45, 0.12, 0.12), Color(0.95, 0.35, 0.35)))
	botao_recusar_truco.pressed.connect(correr)
	hbox.add_child(botao_recusar_truco)

	add_child(painel_truco_bot)


func criar_painel_mao_de_onze() -> void:
	painel_mao_de_onze = PanelContainer.new()
	painel_mao_de_onze.visible = false
	painel_mao_de_onze.z_index = 15

	var estilo_painel := StyleBoxFlat.new()
	estilo_painel.bg_color = Color(0.08, 0.08, 0.1, 0.90)
	estilo_painel.border_color = Color(0.95, 0.78, 0.3, 0.95)
	estilo_painel.set_border_width_all(2)
	estilo_painel.set_corner_radius_all(12)
	estilo_painel.content_margin_left = 16.0
	estilo_painel.content_margin_right = 16.0
	estilo_painel.content_margin_top = 12.0
	estilo_painel.content_margin_bottom = 12.0
	painel_mao_de_onze.add_theme_stylebox_override("panel", estilo_painel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	painel_mao_de_onze.add_child(hbox)

	botao_jogar_onze = Button.new()
	botao_jogar_onze.text = "JOGAR (3 pts)"
	botao_jogar_onze.custom_minimum_size = Vector2(220, 56)
	botao_jogar_onze.add_theme_font_size_override("font_size", 24)
	botao_jogar_onze.add_theme_color_override("font_color", Color.WHITE)
	botao_jogar_onze.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.16, 0.52, 0.24), Color(0.32, 0.85, 0.42)))
	botao_jogar_onze.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.22, 0.64, 0.31), Color(0.42, 0.95, 0.52)))
	botao_jogar_onze.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.12, 0.40, 0.18), Color(0.32, 0.85, 0.42)))
	botao_jogar_onze.pressed.connect(aceitar_mao_de_onze)
	hbox.add_child(botao_jogar_onze)

	botao_correr_onze = Button.new()
	botao_correr_onze.text = "CORRER (1 pt)"
	botao_correr_onze.custom_minimum_size = Vector2(220, 56)
	botao_correr_onze.add_theme_font_size_override("font_size", 24)
	botao_correr_onze.add_theme_color_override("font_color", Color.WHITE)
	botao_correr_onze.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.58, 0.16, 0.16), Color(0.95, 0.35, 0.35)))
	botao_correr_onze.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.72, 0.22, 0.22), Color(0.95, 0.35, 0.35)))
	botao_correr_onze.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.45, 0.12, 0.12), Color(0.95, 0.35, 0.35)))
	botao_correr_onze.pressed.connect(correr_mao_de_onze)
	hbox.add_child(botao_correr_onze)

	add_child(painel_mao_de_onze)


func criar_painel_controles_bot() -> void:
	painel_controles_bot = PanelContainer.new()
	painel_controles_bot.z_index = 15

	var estilo_painel := StyleBoxFlat.new()
	estilo_painel.bg_color = Color(0.08, 0.08, 0.1, 0.90)
	estilo_painel.border_color = Color(0.95, 0.78, 0.3, 0.95)
	estilo_painel.set_border_width_all(2)
	estilo_painel.set_corner_radius_all(12)
	estilo_painel.content_margin_left = 14.0
	estilo_painel.content_margin_right = 14.0
	estilo_painel.content_margin_top = 12.0
	estilo_painel.content_margin_bottom = 12.0
	painel_controles_bot.add_theme_stylebox_override("panel", estilo_painel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	painel_controles_bot.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "MODO TESTE — BOT"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 18)
	titulo.add_theme_color_override("font_color", Color(0.95, 0.78, 0.3, 1.0))
	vbox.add_child(titulo)

	botao_truco_bot = Button.new()
	botao_truco_bot.custom_minimum_size = Vector2(250, 48)
	botao_truco_bot.add_theme_font_size_override("font_size", 20)
	botao_truco_bot.add_theme_color_override("font_color", Color.WHITE)
	botao_truco_bot.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.68, 0.42, 0.10), Color(0.95, 0.72, 0.25)))
	botao_truco_bot.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.80, 0.50, 0.14), Color(1.0, 0.82, 0.35)))
	botao_truco_bot.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.54, 0.32, 0.08), Color(0.95, 0.72, 0.25)))
	botao_truco_bot.pressed.connect(bot_trucar_manual)
	vbox.add_child(botao_truco_bot)

	botao_bot_aceitar = Button.new()
	botao_bot_aceitar.visible = false
	botao_bot_aceitar.custom_minimum_size = Vector2(250, 48)
	botao_bot_aceitar.add_theme_font_size_override("font_size", 20)
	botao_bot_aceitar.add_theme_color_override("font_color", Color.WHITE)
	botao_bot_aceitar.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.16, 0.52, 0.24), Color(0.32, 0.85, 0.42)))
	botao_bot_aceitar.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.22, 0.64, 0.31), Color(0.42, 0.95, 0.52)))
	botao_bot_aceitar.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.12, 0.40, 0.18), Color(0.32, 0.85, 0.42)))
	botao_bot_aceitar.pressed.connect(bot_aceitar_truco_manual)
	vbox.add_child(botao_bot_aceitar)

	botao_bot_correr = Button.new()
	botao_bot_correr.visible = false
	botao_bot_correr.custom_minimum_size = Vector2(250, 48)
	botao_bot_correr.add_theme_font_size_override("font_size", 20)
	botao_bot_correr.add_theme_color_override("font_color", Color.WHITE)
	botao_bot_correr.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.58, 0.16, 0.16), Color(0.95, 0.35, 0.35)))
	botao_bot_correr.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.72, 0.22, 0.22), Color(0.95, 0.35, 0.35)))
	botao_bot_correr.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.45, 0.12, 0.12), Color(0.95, 0.35, 0.35)))
	botao_bot_correr.pressed.connect(bot_correr_truco_manual)
	vbox.add_child(botao_bot_correr)

	botao_bot_jogar_onze = Button.new()
	botao_bot_jogar_onze.text = "BOT: JOGAR (3 pts)"
	botao_bot_jogar_onze.visible = false
	botao_bot_jogar_onze.custom_minimum_size = Vector2(250, 48)
	botao_bot_jogar_onze.add_theme_font_size_override("font_size", 20)
	botao_bot_jogar_onze.add_theme_color_override("font_color", Color.WHITE)
	botao_bot_jogar_onze.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.16, 0.52, 0.24), Color(0.32, 0.85, 0.42)))
	botao_bot_jogar_onze.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.22, 0.64, 0.31), Color(0.42, 0.95, 0.52)))
	botao_bot_jogar_onze.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.12, 0.40, 0.18), Color(0.32, 0.85, 0.42)))
	botao_bot_jogar_onze.pressed.connect(bot_aceitar_mao_de_onze_manual)
	vbox.add_child(botao_bot_jogar_onze)

	botao_bot_correr_onze = Button.new()
	botao_bot_correr_onze.text = "BOT: CORRER (1 pt)"
	botao_bot_correr_onze.visible = false
	botao_bot_correr_onze.custom_minimum_size = Vector2(250, 48)
	botao_bot_correr_onze.add_theme_font_size_override("font_size", 20)
	botao_bot_correr_onze.add_theme_color_override("font_color", Color.WHITE)
	botao_bot_correr_onze.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.58, 0.16, 0.16), Color(0.95, 0.35, 0.35)))
	botao_bot_correr_onze.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.72, 0.22, 0.22), Color(0.95, 0.35, 0.35)))
	botao_bot_correr_onze.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.45, 0.12, 0.12), Color(0.95, 0.35, 0.35)))
	botao_bot_correr_onze.pressed.connect(bot_correr_mao_de_onze_manual)
	vbox.add_child(botao_bot_correr_onze)

	add_child(painel_controles_bot)


func _criar_estilo_botao(cor_fundo: Color, cor_borda: Color) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor_fundo
	estilo.border_color = cor_borda
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 14.0
	estilo.content_margin_right = 14.0
	estilo.content_margin_top = 8.0
	estilo.content_margin_bottom = 8.0
	return estilo


func posicionar_botoes() -> void:
	if not is_instance_valid(BotaoTruco) or not is_instance_valid(BotaoPoder):
		return

	var tamanho_viewport: Vector2 = get_viewport_rect().size
	var altura_viewport: float = tamanho_viewport.y
	var centro_y: float = clampf(altura_viewport - 96.0, 1045.0, 1125.0)
	BotaoTruco.position = Vector2(704.0, centro_y - 148.0)
	BotaoPoder.position = Vector2(933.0, centro_y - 127.0)

	if is_instance_valid(painel_truco_bot):
		painel_truco_bot.reset_size()
		var largura_painel: float = painel_truco_bot.get_combined_minimum_size().x
		painel_truco_bot.position = Vector2((tamanho_viewport.x - largura_painel) * 0.5, 330.0)
	if is_instance_valid(painel_mao_de_onze):
		painel_mao_de_onze.reset_size()
		var largura_painel_onze: float = painel_mao_de_onze.get_combined_minimum_size().x
		painel_mao_de_onze.position = Vector2((tamanho_viewport.x - largura_painel_onze) * 0.5, 330.0)
	if is_instance_valid(painel_controles_bot):
		painel_controles_bot.reset_size()
		var tamanho_bot: Vector2 = painel_controles_bot.get_combined_minimum_size()
		painel_controles_bot.size = tamanho_bot
		painel_controles_bot.position = Vector2(maxf(1260.0, tamanho_viewport.x - tamanho_bot.x - 40.0), 110.0)


func obter_nome_nivel_truco(nivel: int) -> String:
	match nivel:
		1:
			return "TRUCO"
		2:
			return "SEIS"
		3:
			return "NOVE"
		4:
			return "DOZE"
		_:
			return "TRUCO"


func pode_jogador_trucar() -> bool:
	if rodfim or fim_de_partida or menu_pausa_aberto or animando_poder or animando_distribuicao or animando_jogada or bot_pensando or aguard_bot or Globais.poder_ativo():
		return false
	if decidindo_mao_de_onze or decidindo_mao_de_onze_bot or truco_pendente_bot or mao_de_ferro or pponto >= 11 or bponto >= 11:
		return false
	if truco_pendente_jogador:
		return nivel_truco_proposto < 4
	return vez_do_jogador and truco < 4 and ultimo_a_trucar != 1


func pode_jogador_correr() -> bool:
	if rodfim or fim_de_partida or menu_pausa_aberto or animando_poder or animando_distribuicao or animando_jogada or bot_pensando or decidindo_mao_de_onze or decidindo_mao_de_onze_bot or truco_pendente_bot:
		return false
	return truco_pendente_jogador


func pode_bot_trucar() -> bool:
	if rodfim or animando_poder or animando_distribuicao or aguard_bot or Globais.poder_ativo():
		return false
	if decidindo_mao_de_onze or decidindo_mao_de_onze_bot or mao_de_ferro or pponto >= 11 or bponto >= 11:
		return false
	if truco_pendente_bot:
		return nivel_truco_proposto_bot < 4
	if truco_pendente_jogador:
		return false
	return (not vez_do_jogador) and truco < 4 and ultimo_a_trucar != 2


func atualizar_controles() -> void:
	atualizar_botao_truco()
	atualizar_visual_botao_poder()
	atualizar_painel_truco_bot()
	atualizar_painel_mao_de_onze()
	atualizar_painel_controles_bot()
	atualizar_valor_mao()


func atualizar_painel_controles_bot() -> void:
	if not is_instance_valid(painel_controles_bot):
		return

	var nivel_bot_base: int = nivel_truco_proposto_bot if truco_pendente_bot else truco
	var proximo_nivel_bot: int = mini(nivel_bot_base + 1, 4)
	botao_truco_bot.text = "BOT: %s (%d)" % [obter_nome_nivel_truco(proximo_nivel_bot), 3 * proximo_nivel_bot]
	botao_truco_bot.disabled = not pode_bot_trucar()

	botao_bot_aceitar.visible = truco_pendente_bot and not rodfim
	if botao_bot_aceitar.visible:
		botao_bot_aceitar.text = "BOT: ACEITAR (%d pts)" % (3 * nivel_truco_proposto_bot)

	botao_bot_correr.visible = truco_pendente_bot and not rodfim
	if botao_bot_correr.visible:
		botao_bot_correr.text = "BOT: CORRER (%d pts)" % ponto

	botao_bot_jogar_onze.visible = decidindo_mao_de_onze_bot and not rodfim
	botao_bot_correr_onze.visible = decidindo_mao_de_onze_bot and not rodfim

	painel_controles_bot.reset_size()
	var tamanho_bot: Vector2 = painel_controles_bot.get_combined_minimum_size()
	painel_controles_bot.size = tamanho_bot
	painel_controles_bot.position = Vector2(maxf(1260.0, get_viewport_rect().size.x - tamanho_bot.x - 40.0), 110.0)


func atualizar_painel_truco_bot() -> void:
	if not is_instance_valid(painel_truco_bot):
		return

	painel_truco_bot.visible = truco_pendente_jogador and not rodfim
	if not painel_truco_bot.visible:
		return

	var valor_proposto: int = 3 * nivel_truco_proposto
	botao_aceitar_truco.text = "ACEITAR (%d pts)" % valor_proposto
	botao_recusar_truco.text = "RECUSAR (%d %s)" % [ponto, "pt" if ponto == 1 else "pts"]

	painel_truco_bot.reset_size()
	var tamanho: Vector2 = painel_truco_bot.get_combined_minimum_size()
	painel_truco_bot.size = tamanho
	painel_truco_bot.position = Vector2((get_viewport_rect().size.x - tamanho.x) * 0.5, 330.0)


func atualizar_painel_mao_de_onze() -> void:
	if not is_instance_valid(painel_mao_de_onze):
		return

	painel_mao_de_onze.visible = decidindo_mao_de_onze and not rodfim
	if not painel_mao_de_onze.visible:
		return

	painel_mao_de_onze.reset_size()
	var tamanho: Vector2 = painel_mao_de_onze.get_combined_minimum_size()
	painel_mao_de_onze.size = tamanho
	painel_mao_de_onze.position = Vector2((get_viewport_rect().size.x - tamanho.x) * 0.5, 330.0)


func atualizar_botao_truco() -> void:
	if not is_instance_valid(BotaoTruco):
		return

	var nivel_exibido: int = nivel_truco_proposto if truco_pendente_jogador else truco
	var nivel: int = mini(nivel_exibido, 4)
	if not cache_truco.has(nivel):
		var tex_normal: Texture2D
		var tex_pressed: Texture2D

		match nivel:
			0:
				tex_normal = load("res://sprites/GUI/BotaoTruco/Botao3AntesdeApertar.png")
				tex_pressed = load("res://sprites/GUI/BotaoTruco/Botao3Apertado.png")
			1:
				tex_normal = load("res://sprites/GUI/BotaoTruco/Botao6AntesdeApertar.png")
				tex_pressed = load("res://sprites/GUI/BotaoTruco/Botao6Apertado.png")
			2:
				tex_normal = load("res://sprites/GUI/BotaoTruco/Botao9AntesdeApertar.png")
				tex_pressed = load("res://sprites/GUI/BotaoTruco/Botao9Apertado.png")
			3:
				tex_normal = load("res://sprites/GUI/BotaoTruco/Botao12AntesdeApertar.png")
				tex_pressed = load("res://sprites/GUI/BotaoTruco/Botao12Apertado.png")
			_:
				tex_normal = load("res://sprites/GUI/BotaoTruco/Botao12Apertado.png")
				tex_pressed = load("res://sprites/GUI/BotaoTruco/Botao12Apertado.png")

		var mascara: BitMap = Globais.criar_mascara_alpha(tex_normal)

		cache_truco[nivel] = {
			"normal": tex_normal,
			"pressed": tex_pressed,
			"mask": mascara,
		}

	var dados: Dictionary = cache_truco[nivel]
	BotaoTruco.texture_normal = dados["normal"]
	BotaoTruco.texture_hover = dados["normal"]
	BotaoTruco.texture_pressed = dados["pressed"]
	BotaoTruco.texture_disabled = dados["pressed"]
	BotaoTruco.texture_click_mask = dados["mask"]

	BotaoTruco.disabled = not pode_jogador_trucar()
	BotaoTruco.modulate = Color.WHITE if not BotaoTruco.disabled else Color(0.6, 0.6, 0.6, 0.85)


func criar_placar() -> void:
	placar_sprite = Sprite2D.new()
	placar_sprite.texture = load("res://sprites/GUI/Numeros/Placar.png")
	placar_sprite.position = Vector2(345, 210)
	placar_sprite.scale = Vector2(2.0, 2.0)
	add_child(placar_sprite)

	placar_player = Sprite2D.new()
	placar_player.position = Vector2(-69, -12)
	placar_sprite.add_child(placar_player)

	placar_bot = Sprite2D.new()
	placar_bot.position = Vector2(56, -12)
	placar_sprite.add_child(placar_bot)

	atualizar_placar()


func atualizar_placar() -> void:
	placar_player.texture = load("res://sprites/GUI/Numeros/%02d.png" % clampi(pponto, 0, 12))
	placar_player.visible = true

	placar_bot.texture = load("res://sprites/GUI/Numeros/%02d.png" % clampi(bponto, 0, 12))
	placar_bot.visible = true


func criar_status_label() -> void:
	status_label = Label.new()
	status_label.position = Vector2(460, 35)
	status_label.size = Vector2(1000, 48)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_label.add_theme_font_size_override("font_size", 28)
	status_label.add_theme_color_override("font_color", Color.WHITE)
	status_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	status_label.add_theme_constant_override("outline_size", 6)
	add_child(status_label)


func criar_valor_mao() -> void:
	painel_valor_mao = PanelContainer.new()
	painel_valor_mao.z_index = 5
	painel_valor_mao.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.08, 0.08, 0.1, 0.88)
	estilo.border_color = Color(0.95, 0.78, 0.3, 0.95)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 14.0
	estilo.content_margin_right = 14.0
	estilo.content_margin_top = 6.0
	estilo.content_margin_bottom = 6.0
	painel_valor_mao.add_theme_stylebox_override("panel", estilo)

	label_valor_mao = Label.new()
	label_valor_mao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_valor_mao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label_valor_mao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label_valor_mao.add_theme_font_size_override("font_size", 22)
	label_valor_mao.add_theme_color_override("font_color", Color.WHITE)
	label_valor_mao.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label_valor_mao.add_theme_constant_override("outline_size", 4)
	painel_valor_mao.add_child(label_valor_mao)

	add_child(painel_valor_mao)
	atualizar_valor_mao()


func atualizar_valor_mao() -> void:
	if not is_instance_valid(painel_valor_mao) or not is_instance_valid(label_valor_mao):
		return

	var estilo := painel_valor_mao.get_theme_stylebox("panel") as StyleBoxFlat
	if mao_de_ferro:
		label_valor_mao.text = "MÃO DE FERRO (1 pt)"
		label_valor_mao.add_theme_color_override("font_color", Color(1.0, 0.55, 0.35, 1.0))
		if estilo != null:
			estilo.border_color = Color(1.0, 0.45, 0.25, 0.95)
	else:
		label_valor_mao.text = "VALENDO: %d %s" % [ponto, "PONTO" if ponto == 1 else "PONTOS"]
		if ponto >= 9:
			label_valor_mao.add_theme_color_override("font_color", Color(1.0, 0.42, 0.32, 1.0))
		elif ponto >= 3:
			label_valor_mao.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
		else:
			label_valor_mao.add_theme_color_override("font_color", Color.WHITE)
		if estilo != null:
			estilo.border_color = Color(0.95, 0.78, 0.3, 0.95)

	painel_valor_mao.reset_size()
	var tamanho: Vector2 = painel_valor_mao.get_combined_minimum_size()
	painel_valor_mao.size = tamanho
	painel_valor_mao.position = Vector2(345.0 - tamanho.x * 0.5, 300.0)


func criar_menu_pausa() -> void:
	botao_pausa = Button.new()
	botao_pausa.text = "PAUSA"
	botao_pausa.position = Vector2(24.0, 24.0)
	botao_pausa.size = Vector2(130.0, 46.0)
	botao_pausa.z_index = 25
	botao_pausa.add_theme_font_size_override("font_size", 20)
	botao_pausa.add_theme_color_override("font_color", Color.WHITE)
	botao_pausa.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.12, 0.12, 0.16, 0.92), Color(0.95, 0.78, 0.3, 0.95)))
	botao_pausa.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.20, 0.20, 0.26, 0.95), Color(1.0, 0.85, 0.4, 1.0)))
	botao_pausa.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.08, 0.08, 0.12, 0.95), Color(0.95, 0.78, 0.3, 0.95)))
	botao_pausa.pressed.connect(alternar_pausa)
	add_child(botao_pausa)

	camada_pausa = CanvasLayer.new()
	camada_pausa.layer = 30
	camada_pausa.visible = false
	add_child(camada_pausa)

	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.72)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	camada_pausa.add_child(overlay)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(centro)

	var painel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.08, 0.08, 0.1, 0.96)
	estilo.border_color = Color(0.95, 0.78, 0.3, 0.95)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(12)
	estilo.content_margin_left = 28.0
	estilo.content_margin_right = 28.0
	estilo.content_margin_top = 24.0
	estilo.content_margin_bottom = 24.0
	painel.add_theme_stylebox_override("panel", estilo)
	centro.add_child(painel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	painel.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "PAUSA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 34)
	titulo.add_theme_color_override("font_color", Color(0.95, 0.78, 0.3, 1.0))
	vbox.add_child(titulo)

	var linha_vol := HBoxContainer.new()
	linha_vol.add_theme_constant_override("separation", 12)
	vbox.add_child(linha_vol)

	var lbl_vol := Label.new()
	lbl_vol.text = "Volume:"
	lbl_vol.add_theme_font_size_override("font_size", 20)
	lbl_vol.add_theme_color_override("font_color", Color.WHITE)
	linha_vol.add_child(lbl_vol)

	slider_volume_pausa = HSlider.new()
	slider_volume_pausa.min_value = 0.0
	slider_volume_pausa.max_value = 1.0
	slider_volume_pausa.step = 0.05
	slider_volume_pausa.custom_minimum_size = Vector2(210, 28)
	slider_volume_pausa.value = Globais.volume_musica
	slider_volume_pausa.value_changed.connect(func(v: float):
		Globais.volume_musica = v
		Globais.aplicar_volume_musica(musica)
		_atualizar_label_volume_pausa()
	)
	linha_vol.add_child(slider_volume_pausa)

	label_volume_pausa = Label.new()
	label_volume_pausa.custom_minimum_size = Vector2(56, 0)
	label_volume_pausa.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label_volume_pausa.add_theme_font_size_override("font_size", 20)
	label_volume_pausa.add_theme_color_override("font_color", Color.WHITE)
	linha_vol.add_child(label_volume_pausa)
	_atualizar_label_volume_pausa()

	check_mudo_pausa = CheckButton.new()
	check_mudo_pausa.text = "Silenciar música"
	check_mudo_pausa.add_theme_font_size_override("font_size", 20)
	check_mudo_pausa.button_pressed = Globais.musica_mutada
	check_mudo_pausa.toggled.connect(func(ativado: bool):
		Globais.musica_mutada = ativado
		Globais.aplicar_volume_musica(musica)
	)
	vbox.add_child(check_mudo_pausa)

	check_tela_cheia_pausa = CheckButton.new()
	check_tela_cheia_pausa.text = "Tela cheia"
	check_tela_cheia_pausa.add_theme_font_size_override("font_size", 20)
	check_tela_cheia_pausa.button_pressed = Globais.esta_em_tela_cheia()
	check_tela_cheia_pausa.toggled.connect(func(ativado: bool):
		Globais.alternar_tela_cheia(ativado)
	)
	vbox.add_child(check_tela_cheia_pausa)

	var btn_continuar := Button.new()
	btn_continuar.text = "CONTINUAR"
	btn_continuar.custom_minimum_size = Vector2(300, 48)
	btn_continuar.add_theme_font_size_override("font_size", 22)
	btn_continuar.add_theme_color_override("font_color", Color.WHITE)
	btn_continuar.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.16, 0.52, 0.24), Color(0.32, 0.85, 0.42)))
	btn_continuar.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.22, 0.64, 0.31), Color(0.42, 0.95, 0.52)))
	btn_continuar.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.12, 0.40, 0.18), Color(0.32, 0.85, 0.42)))
	btn_continuar.pressed.connect(alternar_pausa)
	vbox.add_child(btn_continuar)

	var btn_reiniciar := Button.new()
	btn_reiniciar.text = "REINICIAR PARTIDA"
	btn_reiniciar.custom_minimum_size = Vector2(300, 48)
	btn_reiniciar.add_theme_font_size_override("font_size", 20)
	btn_reiniciar.add_theme_color_override("font_color", Color.WHITE)
	btn_reiniciar.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.22, 0.32, 0.52), Color(0.45, 0.65, 0.95)))
	btn_reiniciar.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.28, 0.40, 0.65), Color(0.55, 0.75, 1.0)))
	btn_reiniciar.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.16, 0.24, 0.40), Color(0.45, 0.65, 0.95)))
	btn_reiniciar.pressed.connect(func(): get_tree().reload_current_scene())
	vbox.add_child(btn_reiniciar)

	var btn_trocar_poder := Button.new()
	btn_trocar_poder.text = "TROCAR PODER"
	btn_trocar_poder.custom_minimum_size = Vector2(300, 48)
	btn_trocar_poder.add_theme_font_size_override("font_size", 20)
	btn_trocar_poder.add_theme_color_override("font_color", Color.WHITE)
	btn_trocar_poder.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.55, 0.38, 0.12), Color(0.95, 0.72, 0.25)))
	btn_trocar_poder.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.68, 0.48, 0.16), Color(1.0, 0.82, 0.35)))
	btn_trocar_poder.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.42, 0.28, 0.08), Color(0.95, 0.72, 0.25)))
	btn_trocar_poder.pressed.connect(func():
		Globais.resetar_poderes()
		get_tree().change_scene_to_file("res://poderes.tscn")
	)
	vbox.add_child(btn_trocar_poder)

	var btn_menu := Button.new()
	btn_menu.text = "MENU PRINCIPAL"
	btn_menu.custom_minimum_size = Vector2(300, 48)
	btn_menu.add_theme_font_size_override("font_size", 20)
	btn_menu.add_theme_color_override("font_color", Color.WHITE)
	btn_menu.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.58, 0.16, 0.16), Color(0.95, 0.35, 0.35)))
	btn_menu.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.72, 0.22, 0.22), Color(0.95, 0.35, 0.35)))
	btn_menu.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.45, 0.12, 0.12), Color(0.95, 0.35, 0.35)))
	btn_menu.pressed.connect(func():
		Globais.resetar_poderes()
		get_tree().change_scene_to_file("res://menu.tscn")
	)
	vbox.add_child(btn_menu)


func _atualizar_label_volume_pausa() -> void:
	if is_instance_valid(label_volume_pausa):
		label_volume_pausa.text = "%d%%" % int(round(Globais.volume_musica * 100.0))


func alternar_pausa() -> void:
	if fim_de_partida or not is_instance_valid(camada_pausa):
		return

	menu_pausa_aberto = not menu_pausa_aberto
	if menu_pausa_aberto:
		if is_instance_valid(slider_volume_pausa):
			slider_volume_pausa.value = Globais.volume_musica
		_atualizar_label_volume_pausa()
		if is_instance_valid(check_mudo_pausa):
			check_mudo_pausa.button_pressed = Globais.musica_mutada
		if is_instance_valid(check_tela_cheia_pausa):
			check_tela_cheia_pausa.button_pressed = Globais.esta_em_tela_cheia()
		camada_pausa.visible = true
	else:
		camada_pausa.visible = false
	atualizar_controles()


func criar_tela_fim_partida() -> void:
	camada_fim_partida = CanvasLayer.new()
	camada_fim_partida.layer = 35
	camada_fim_partida.visible = false
	add_child(camada_fim_partida)

	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.78)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	camada_fim_partida.add_child(overlay)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(centro)

	var painel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.08, 0.08, 0.1, 0.96)
	estilo.border_color = Color(0.95, 0.78, 0.3, 0.95)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(14)
	estilo.content_margin_left = 34.0
	estilo.content_margin_right = 34.0
	estilo.content_margin_top = 28.0
	estilo.content_margin_bottom = 28.0
	painel.add_theme_stylebox_override("panel", estilo)
	centro.add_child(painel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	painel.add_child(vbox)

	label_titulo_fim = Label.new()
	label_titulo_fim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_titulo_fim.add_theme_font_size_override("font_size", 38)
	vbox.add_child(label_titulo_fim)

	label_placar_fim = Label.new()
	label_placar_fim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_placar_fim.add_theme_font_size_override("font_size", 24)
	label_placar_fim.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(label_placar_fim)

	var btn_jogar_novamente := Button.new()
	btn_jogar_novamente.text = "JOGAR NOVAMENTE"
	btn_jogar_novamente.custom_minimum_size = Vector2(320, 52)
	btn_jogar_novamente.add_theme_font_size_override("font_size", 22)
	btn_jogar_novamente.add_theme_color_override("font_color", Color.WHITE)
	btn_jogar_novamente.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.16, 0.52, 0.24), Color(0.32, 0.85, 0.42)))
	btn_jogar_novamente.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.22, 0.64, 0.31), Color(0.42, 0.95, 0.52)))
	btn_jogar_novamente.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.12, 0.40, 0.18), Color(0.32, 0.85, 0.42)))
	btn_jogar_novamente.pressed.connect(func(): get_tree().reload_current_scene())
	vbox.add_child(btn_jogar_novamente)

	var btn_trocar_poder := Button.new()
	btn_trocar_poder.text = "TROCAR PODER"
	btn_trocar_poder.custom_minimum_size = Vector2(320, 52)
	btn_trocar_poder.add_theme_font_size_override("font_size", 22)
	btn_trocar_poder.add_theme_color_override("font_color", Color.WHITE)
	btn_trocar_poder.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.55, 0.38, 0.12), Color(0.95, 0.72, 0.25)))
	btn_trocar_poder.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.68, 0.48, 0.16), Color(1.0, 0.82, 0.35)))
	btn_trocar_poder.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.42, 0.28, 0.08), Color(0.95, 0.72, 0.25)))
	btn_trocar_poder.pressed.connect(func():
		Globais.resetar_poderes()
		get_tree().change_scene_to_file("res://poderes.tscn")
	)
	vbox.add_child(btn_trocar_poder)

	var btn_menu := Button.new()
	btn_menu.text = "MENU PRINCIPAL"
	btn_menu.custom_minimum_size = Vector2(320, 52)
	btn_menu.add_theme_font_size_override("font_size", 22)
	btn_menu.add_theme_color_override("font_color", Color.WHITE)
	btn_menu.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.58, 0.16, 0.16), Color(0.95, 0.35, 0.35)))
	btn_menu.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.72, 0.22, 0.22), Color(0.95, 0.35, 0.35)))
	btn_menu.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.45, 0.12, 0.12), Color(0.95, 0.35, 0.35)))
	btn_menu.pressed.connect(func():
		Globais.resetar_poderes()
		get_tree().change_scene_to_file("res://menu.tscn")
	)
	vbox.add_child(btn_menu)


func mostrar_tela_fim_partida(jogador_venceu: bool) -> void:
	if not is_instance_valid(camada_fim_partida):
		return

	if jogador_venceu:
		label_titulo_fim.text = "VOCÊ VENCEU!"
		label_titulo_fim.add_theme_color_override("font_color", Color(0.42, 0.95, 0.52, 1.0))
	else:
		label_titulo_fim.text = "O BOT VENCEU!"
		label_titulo_fim.add_theme_color_override("font_color", Color(0.95, 0.38, 0.38, 1.0))

	label_placar_fim.text = "Placar final: Você %d × %d Bot" % [mini(pponto, 12), mini(bponto, 12)]
	camada_fim_partida.visible = true

#endregion


#region Fluxo da Rodada

const POSICAO_BARALHO := Vector2(960.0, 480.0)

func turno() -> void:
	var id_atual: int = rodada_id
	Globais.distribuir()
	bot_ai.iniciar_nova_mao()

	vaza_atual = 0
	cartas_na_vaza = 0
	bot_pensando = false
	truco_pendente_jogador = false
	nivel_truco_proposto = 0
	truco_pendente_bot = false
	nivel_truco_proposto_bot = 0
	bot_retomara_jogada_apos_truco = false
	decidindo_mao_de_onze = false
	decidindo_mao_de_onze_bot = false
	mao_de_ferro = (pponto == 11 and bponto == 11)
	jogador_comecou_vaza = jogador_comeca_mao
	vez_do_jogador = jogador_comeca_mao

	var tex_verso: Texture2D = load("res://sprites/cartas/Verso.png")
	var areas_jogador: Array[Area2D] = []

	# Cartas do jogador
	for i in range(3):
		var carta := Globais.maoP[i]
		var area := Area2D.new()
		area.input_pickable = true
		area.collision_layer = 1
		area.visible = false

		var sprite := Sprite2D.new()
		sprite.scale = Vector2(0.45, 0.45)
		sprite.texture = tex_verso
		area.add_child(sprite)

		var colisao := CollisionShape2D.new()
		var forma := RectangleShape2D.new()
		forma.size = tex_verso.get_size() * sprite.scale
		colisao.shape = forma
		area.add_child(colisao)

		area.position = POSICAO_BARALHO
		area.set_meta("pos_destino", Vector2(775 + i * 170, 850))
		area.set_meta("na_mao", true)
		area.set_meta("y_base", 850.0)
		area.set_meta("carta", carta)
		area.set_meta("sprite", sprite)
		area.input_event.connect(carta_clicada.bind(area))
		area.mouse_entered.connect(_on_carta_jogador_hover.bind(area, true))
		area.mouse_exited.connect(_on_carta_jogador_hover.bind(area, false))
		container_rodada.add_child(area)
		areas_jogador.append(area)

	# Cartas do bot
	for j in range(3):
		var carta2 := Globais.maoO[j]
		var area2 := Area2D.new()
		area2.input_pickable = true
		area2.collision_layer = 1
		area2.visible = false

		var sprite2 := Sprite2D.new()
		sprite2.scale = Vector2(0.45, 0.45)
		sprite2.texture = tex_verso
		area2.add_child(sprite2)

		var colisao2 := CollisionShape2D.new()
		var forma2 := RectangleShape2D.new()
		forma2.size = tex_verso.get_size() * sprite2.scale
		colisao2.shape = forma2
		area2.add_child(colisao2)

		area2.set_meta("pos_destino", Vector2(775 + j * 170, 200))
		area2.set_meta("carta", carta2)
		area2.set_meta("sprite", sprite2)
		area2.input_event.connect(bot_carta_clicada.bind(area2))
		area2.position = POSICAO_BARALHO
		container_rodada.add_child(area2)

		areas_bot.append(area2)
		cartas_bot.append(carta2)
		sprites_bot.append(sprite2)

	animando_distribuicao = true
	atualizar_controles()
	status_label.text = "Distribuindo cartas..."
	await animar_distribuicao_baralho(areas_jogador, areas_bot, id_atual)
	if not is_inside_tree() or rodfim or id_atual != rodada_id:
		animando_distribuicao = false
		return
	animando_distribuicao = false

	if mao_de_ferro:
		ponto = 1
		atualizar_controles()
		if vez_do_jogador:
			status_label.text = "Mão de Ferro (11x11)! Cartas às escuras — você começa!"
		else:
			status_label.text = "Mão de Ferro (11x11)! Cartas às escuras — vez do bot! Clique em uma carta do bot."
	elif pponto == 11 and bponto < 11:
		decidindo_mao_de_onze = true
		atualizar_controles()
		status_label.text = "Mão de Onze! Veja suas cartas: jogue valendo 3 pontos ou corra entregando 1."
	elif bponto == 11 and pponto < 11:
		processar_mao_de_onze_bot()
	else:
		atualizar_controles()
		if vez_do_jogador:
			status_label.text = "Você começa esta mão!"
		else:
			status_label.text = "O bot começa esta mão! Clique em uma carta do bot ou peça truco."


func animar_distribuicao_baralho(areas_jogador: Array[Area2D], areas_bot_mao: Array[Area2D], id_atual: int) -> void:
	const QTD_CARTAS_MONTE := 8
	const ESCALA_CARTA := Vector2(0.45, 0.45)
	const ESCALA_ENTRADA := Vector2(0.25, 0.25)
	const OFFSET_ENTRADA := Vector2(0.0, -35.0)

	var tex_verso: Texture2D = load("res://sprites/cartas/Verso.png")
	var monte_baralho := Node2D.new()
	monte_baralho.position = POSICAO_BARALHO
	monte_baralho.z_index = 10
	container_rodada.add_child(monte_baralho)

	var cartas_monte: Array[Sprite2D] = []
	var posicoes_pilha: Array[Vector2] = []
	for k in range(QTD_CARTAS_MONTE):
		var pos_pilha := Vector2(-float(k) * 1.5, -float(k) * 2.5)
		var carta_monte := Sprite2D.new()
		carta_monte.texture = tex_verso
		carta_monte.position = pos_pilha + OFFSET_ENTRADA
		carta_monte.scale = ESCALA_ENTRADA
		carta_monte.modulate.a = 0.0
		monte_baralho.add_child(carta_monte)
		cartas_monte.append(carta_monte)
		posicoes_pilha.append(pos_pilha)

	var tween_entrada: Tween = monte_baralho.create_tween()
	tween_entrada.set_parallel(true)
	for k in range(QTD_CARTAS_MONTE):
		var carta_monte: Sprite2D = cartas_monte[k]
		var pos_pilha: Vector2 = posicoes_pilha[k]
		var atraso: float = float(k) * 0.03
		tween_entrada.tween_property(carta_monte, "position", pos_pilha, 0.22).set_delay(atraso).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween_entrada.tween_property(carta_monte, "scale", ESCALA_CARTA, 0.22).set_delay(atraso).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween_entrada.tween_property(carta_monte, "modulate:a", 1.0, 0.16).set_delay(atraso)

	await tween_entrada.finished
	if not is_inside_tree() or rodfim or id_atual != rodada_id:
		return

	var topo_monte: Vector2 = POSICAO_BARALHO + posicoes_pilha[QTD_CARTAS_MONTE - 1]
	var envios: Array[Dictionary] = []
	for i in range(3):
		if i < areas_bot_mao.size():
			envios.append({"area": areas_bot_mao[i], "revelar": not mao_de_ferro})
		if i < areas_jogador.size():
			envios.append({"area": areas_jogador[i], "revelar": not mao_de_ferro})

	var ultimo_tween: Tween = null
	for passo_idx in range(envios.size()):
		var envio: Dictionary = envios[passo_idx]
		var area: Area2D = envio["area"]
		var revelar: bool = envio["revelar"]
		var pos_destino: Vector2 = area.get_meta("pos_destino")

		area.position = topo_monte
		area.rotation = -0.14 if revelar else 0.14
		area.z_index = 11 + passo_idx

		var tween_carta: Tween = area.create_tween()
		tween_carta.tween_interval(float(passo_idx) * 0.11)
		tween_carta.tween_callback(func():
			if is_instance_valid(area):
				area.visible = true
		)
		tween_carta.tween_property(area, "position", pos_destino, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween_carta.parallel().tween_property(area, "rotation", 0.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween_carta.tween_callback(func():
			if is_instance_valid(area):
				area.z_index = 0
		)

		if revelar:
			var carta_dados: Carta = area.get_meta("carta")
			var sprite_carta := area.get_meta("sprite") as Sprite2D
			if sprite_carta != null and carta_dados != null:
				var tex_frente: Texture2D = load("res://sprites/cartas/" + carta_dados.num + "_" + carta_dados.naipe + ".png")
				tween_carta.tween_property(sprite_carta, "scale:x", 0.0, 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
				tween_carta.tween_callback(func():
					if is_instance_valid(sprite_carta):
						sprite_carta.texture = tex_frente
				)
				tween_carta.tween_property(sprite_carta, "scale:x", ESCALA_CARTA.x, 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

		ultimo_tween = tween_carta

	if ultimo_tween != null:
		await ultimo_tween.finished
	if not is_inside_tree() or rodfim or id_atual != rodada_id:
		return

	if not is_instance_valid(monte_baralho):
		return
	var tween_saida: Tween = monte_baralho.create_tween()
	tween_saida.set_parallel(true)
	for k in range(QTD_CARTAS_MONTE - 1, -1, -1):
		var ordem: int = (QTD_CARTAS_MONTE - 1) - k
		var carta_monte: Sprite2D = cartas_monte[k]
		var pos_pilha: Vector2 = posicoes_pilha[k]
		var atraso: float = float(ordem) * 0.025
		tween_saida.tween_property(carta_monte, "position", pos_pilha + OFFSET_ENTRADA, 0.20).set_delay(atraso).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween_saida.tween_property(carta_monte, "scale", ESCALA_ENTRADA, 0.20).set_delay(atraso).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween_saida.tween_property(carta_monte, "modulate:a", 0.0, 0.16).set_delay(atraso)

	await tween_saida.finished
	if is_instance_valid(monte_baralho):
		monte_baralho.queue_free()


func obter_posicao_carta_mesa(ordem_na_vaza: int) -> Vector2:
	var deslocamento_x: float = 0.0 if ordem_na_vaza == 1 else 35.0
	return Vector2(635.0 + float(vaza_atual) * 300.0 + deslocamento_x, 525.0)


func agendar_jogada_bot(atraso: float = 0.9, permitir_truco: bool = true) -> void:
	bot_pensando = true
	atualizar_controles()
	var id_atual: int = rodada_id
	await get_tree().create_timer(atraso).timeout
	if not is_inside_tree() or rodfim or id_atual != rodada_id:
		bot_pensando = false
		return
	bot_pensando = false
	BotTurno(permitir_truco)


func checar() -> int:
	var wel_sprite := Sprite2D.new()
	var resultado: int = 0

	if valor > valor2:
		W += 1
		resultado = 1
		wel_sprite.texture = load("res://sprites/PlaceHolders/Win.png")
	elif valor2 > valor:
		L += 1
		resultado = 2
		wel_sprite.texture = load("res://sprites/PlaceHolders/Loss.png")
	else:
		E += 1
		wel_sprite.texture = load("res://sprites/PlaceHolders/Emp.png")

	wel_sprite.position = Vector2(380 + (vaza_atual + 1) * 290, 690)

	if vaza_atual == 0 and primeiramao == 0:
		if W > 0:
			primeiramao = 1
		elif L > 0:
			primeiramao = 2

	container_rodada.add_child(wel_sprite)
	return resultado


func finalizar_vaza() -> void:
	var resultado: int = checar()
	var proximo_jogador: bool = jogador_comecou_vaza
	if resultado == 1:
		proximo_jogador = true
	elif resultado == 2:
		proximo_jogador = false

	vaza_atual += 1
	cartas_na_vaza = 0
	valor = 0
	valor2 = 0

	winner()
	if rodfim:
		return

	jogador_comecou_vaza = proximo_jogador
	vez_do_jogador = proximo_jogador
	atualizar_controles()

	if vez_do_jogador:
		status_label.text = "Você ganhou a rodada! Sua vez." if resultado == 1 else "Empate! Sua vez de começar."
	else:
		status_label.text = "Bot ganhou a rodada! Clique em uma carta do bot ou peça truco." if resultado == 2 else "Empate! Vez do bot — clique em uma carta do bot."


func winner() -> void:
	if W == 2:
		pponto += ponto
		atualizar_placar()
		bot_ai.registrar_fim_mao(true, false)
		status_label.text = "Você venceu a mão! +%d ponto(s)." % ponto
		rodfim = true
		cabo()
		return
	elif L == 2:
		bponto += ponto
		atualizar_placar()
		bot_ai.registrar_fim_mao(false, false)
		status_label.text = "Bot venceu a mão! +%d ponto(s)." % ponto
		rodfim = true
		cabo()
		return
	elif cartas_jogadas == 4 and E == 1:
		var jogador_venceu: bool = W > L
		if jogador_venceu:
			pponto += ponto
			status_label.text = "Você venceu a mão! +%d ponto(s)." % ponto
		else:
			bponto += ponto
			status_label.text = "Bot venceu a mão! +%d ponto(s)." % ponto
		atualizar_placar()
		bot_ai.registrar_fim_mao(jogador_venceu, false)
		rodfim = true
		cabo()
		return
	elif cartas_jogadas == 6:
		if W > L:
			pponto += ponto
			bot_ai.registrar_fim_mao(true, false)
			status_label.text = "Você venceu a mão! +%d ponto(s)." % ponto
		elif L > W:
			bponto += ponto
			bot_ai.registrar_fim_mao(false, false)
			status_label.text = "Bot venceu a mão! +%d ponto(s)." % ponto
		elif primeiramao == 1:
			pponto += ponto
			bot_ai.registrar_fim_mao(true, false)
			status_label.text = "Você venceu a mão! +%d ponto(s)." % ponto
		elif primeiramao == 2:
			bponto += ponto
			bot_ai.registrar_fim_mao(false, false)
			status_label.text = "Bot venceu a mão! +%d ponto(s)." % ponto
		else:
			status_label.text = "Mão empatada! Ninguém pontuou."
		atualizar_placar()
		rodfim = true
		cabo()
		return


func cabo() -> void:
	rodfim = true
	animando_distribuicao = false
	animando_jogada = false
	_resetar_tremor()
	truco_pendente_jogador = false
	nivel_truco_proposto = 0
	truco_pendente_bot = false
	nivel_truco_proposto_bot = 0
	bot_retomara_jogada_apos_truco = false
	decidindo_mao_de_onze = false
	decidindo_mao_de_onze_bot = false
	mao_de_ferro = false
	atualizar_controles()

	if pponto >= 12 or bponto >= 12:
		fim_de_partida = true
		menu_pausa_aberto = false
		if is_instance_valid(camada_pausa):
			camada_pausa.visible = false
		Globais.resetar_poderes()
		status_label.text = "Você venceu a partida!" if pponto >= 12 else "O bot venceu a partida!"
		atualizar_controles()
		mostrar_tela_fim_partida(pponto >= 12)
		return

	botaoproxrodada = TextureButton.new()
	botaoproxrodada.texture_normal = load("res://sprites/PlaceHolders/Butao.png")
	botaoproxrodada.texture_hover = load("res://sprites/PlaceHolders/Butao.png")
	botaoproxrodada.texture_pressed = load("res://sprites/PlaceHolders/Butao.png")
	botaoproxrodada.position = Vector2(1400, 500)
	botaoproxrodada.pressed.connect(proxrodada)

	add_child(botaoproxrodada)


func proxrodada() -> void:
	if not is_instance_valid(botaoproxrodada):
		return

	rodada_id += 1
	botaoproxrodada.disabled = true
	botaoproxrodada.queue_free()
	botaoproxrodada = null

	Globais.resetar_poderes()
	animando_poder = false
	animando_distribuicao = false
	animando_jogada = false
	_resetar_tremor()
	bot_pensando = false
	aguard_bot = false
	carta_troca = null
	area_troca = null
	status_label.text = ""

	W = 0
	E = 0
	L = 0
	primeiramao = 0
	cartas_jogadas = 0
	vaza_atual = 0
	cartas_na_vaza = 0
	valor = 0
	valor2 = 0
	truco = 0
	ponto = 1
	ultimo_a_trucar = 0
	truco_pendente_jogador = false
	nivel_truco_proposto = 0
	truco_pendente_bot = false
	nivel_truco_proposto_bot = 0
	bot_retomara_jogada_apos_truco = false
	decidindo_mao_de_onze = false
	decidindo_mao_de_onze_bot = false
	mao_de_ferro = false

	areas_bot.clear()
	cartas_bot.clear()
	sprites_bot.clear()
	for filho in container_rodada.get_children():
		filho.queue_free()

	rodfim = false
	jogador_comeca_mao = not jogador_comeca_mao
	atualizar_controles()
	turno()

#endregion


#region Ações de Jogo (Cartas, Bot e Truco)

func carta_clicada(
	_viewport: Node,
	event: InputEvent,
	_shape_idx: int,
	area: Area2D
) -> void:
	if rodfim or fim_de_partida or menu_pausa_aberto or animando_poder or animando_distribuicao or animando_jogada or bot_pensando or decidindo_mao_de_onze or decidindo_mao_de_onze_bot or truco_pendente_bot:
		return
	if not event is InputEventMouseButton:
		return
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if not vez_do_jogador:
		return
	if aguard_bot or Globais.arg_carta_bot or Globais.arg_revelar:
		return

	var carta: Carta = area.get_meta("carta")

	# Poder 1: aumentar valor da carta do jogador
	if Globais.arg_carta:
		var sprite_carta := area.get_meta("sprite") as Sprite2D
		if sprite_carta == null:
			return

		carta.valor += 1
		var tex_antigo: Texture2D = sprite_carta.texture

		Globais.arg_carta = false
		Globais.poder_us = true
		bot_ai.registrar_poder_jogador(Globais.poder_esc)
		animando_poder = true
		status_label.text = ""
		atualizar_controles()

		if carta.valor > 14:
			var tween := animar_poder_carta(area, sprite_carta, tex_antigo, null)
			tween.finished.connect(func():
				animando_poder = false
				atualizar_controles()
				if not is_instance_valid(area):
					return
				adicionar_indicador_poder(area, "res://sprites/GUI/BotaoPoder/Poder_1.png")
			)
		else:
			var caminho_novo: String = obter_caminho_sprite_por_valor(carta.valor, carta.naipe)
			var tex_novo: Texture2D = load(caminho_novo) if caminho_novo != "" else null
			var tween := animar_poder_carta(area, sprite_carta, tex_antigo, tex_novo)
			tween.finished.connect(func():
				animando_poder = false
				atualizar_controles()
			)
		return

	# Poder 2: selecionar carta do jogador para trocar com o bot
	if Globais.arg_troca:
		carta_troca = carta
		area_troca = area
		aguard_bot = true
		Globais.arg_troca = false
		status_label.text = "Escolha uma carta do bot para trocar (ou clique no poder para cancelar)"
		atualizar_controles()
		return

	# Jogada normal (se houver truco pendente do bot, jogar uma carta aceita automaticamente)
	if truco_pendente_jogador:
		truco = nivel_truco_proposto
		ponto = 3 * truco
		ultimo_a_trucar = 2
		truco_pendente_jogador = false
		nivel_truco_proposto = 0
		bot_retomara_jogada_apos_truco = false
		status_label.text = "Você aceitou! Rodada vale %d pontos." % ponto

	area.set_meta("na_mao", false)
	area.input_pickable = false
	if mao_de_ferro:
		var sprite_jogada := area.get_meta("sprite") as Sprite2D
		if sprite_jogada != null:
			sprite_jogada.texture = load("res://sprites/cartas/" + carta.num + "_" + carta.naipe + ".png")
	cartas_jogadas += 1
	cartas_na_vaza += 1
	area.z_index = cartas_na_vaza - 1
	valor = carta.valor
	bot_ai.registrar_carta_jogador(carta.valor)
	Globais.maoP.erase(carta)
	vez_do_jogador = false
	animando_jogada = true
	atualizar_controles()

	var id_atual: int = rodada_id
	var destino: Vector2 = obter_posicao_carta_mesa(cartas_na_vaza)
	await animar_carta_para_mesa(area, destino, id_atual)
	if not is_inside_tree() or rodfim or id_atual != rodada_id:
		animando_jogada = false
		return
	animando_jogada = false

	if cartas_na_vaza == 1:
		jogador_comecou_vaza = true
		status_label.text = "Vez do bot responder! Clique em uma carta do bot ou peça truco."
	else:
		finalizar_vaza()


func _on_carta_jogador_hover(area: Area2D, entrou: bool) -> void:
	if not is_instance_valid(area) or not area.get_meta("na_mao", false):
		return
	if entrou and (rodfim or fim_de_partida or menu_pausa_aberto or animando_distribuicao or animando_poder or animando_jogada):
		return

	var tween_anterior = area.get_meta("tween_hover", null)
	if tween_anterior is Tween and tween_anterior.is_valid():
		tween_anterior.kill()

	var y_base: float = area.get_meta("y_base", 850.0)
	var y_alvo: float = y_base - 24.0 if entrou else y_base
	var escala_alvo: Vector2 = Vector2(1.06, 1.06) if entrou else Vector2.ONE

	var tween: Tween = area.create_tween()
	tween.set_parallel(true)
	tween.tween_property(area, "position:y", y_alvo, 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(area, "scale", escala_alvo, 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	area.set_meta("tween_hover", tween)


func animar_carta_para_mesa(area: Area2D, destino: Vector2, _id_atual: int) -> void:
	if not is_instance_valid(area):
		return

	var tween_anterior = area.get_meta("tween_hover", null)
	if tween_anterior is Tween and tween_anterior.is_valid():
		tween_anterior.kill()
	area.set_meta("tween_hover", null)
	area.scale = Vector2.ONE

	var tween: Tween = area.create_tween()
	tween.tween_property(area, "position", destino, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var tween_escala: Tween = area.create_tween()
	tween_escala.tween_property(area, "scale", Vector2(1.08, 1.08), 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween_escala.tween_property(area, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	await tween.finished


func montar_estado_ia() -> Dictionary:
	return {
		"vaza_atual": vaza_atual,
		"cartas_na_vaza": cartas_na_vaza,
		"valor_mesa": valor,
		"valor_bot_mesa": valor2,
		"jogador_comecou_vaza": jogador_comecou_vaza,
		"W": W,
		"L": L,
		"E": E,
		"primeiramao": primeiramao,
		"truco": truco,
		"ultimo_a_trucar": ultimo_a_trucar,
		"pponto": pponto,
		"bponto": bponto,
		"ponto": ponto,
	}


func BotTurno(permitir_truco: bool = true) -> void:
	if cartas_bot.is_empty() or rodfim:
		return

	var estado: Dictionary = montar_estado_ia()
	if permitir_truco and bot_ai.decidir_pedir_truco(cartas_bot, estado):
		bot_pedir_truco(truco + 1)
		return

	var idx: int = bot_ai.escolher_indice_carta(cartas_bot, estado)
	jogar_carta_bot_por_indice(idx)


func jogar_carta_bot_por_indice(idx: int) -> void:
	if idx < 0 or idx >= cartas_bot.size() or rodfim:
		return

	var carta: Carta = cartas_bot[idx]
	var area2: Area2D = areas_bot[idx]
	var sprite2: Sprite2D = sprites_bot[idx]
	area2.input_pickable = false
	valor2 = carta.valor
	bot_ai.registrar_carta_bot(carta.valor)
	cartas_jogadas += 1
	cartas_na_vaza += 1
	sprite2.texture = load("res://sprites/cartas/" + carta.num + "_" + carta.naipe + ".png")

	if area2.get_meta("poder3_aplicado", false):
		adicionar_indicador_poder(area2, "res://sprites/GUI/BotaoPoder/Poder_3.png")

	area2.z_index = cartas_na_vaza - 1

	Globais.maoO.erase(carta)
	cartas_bot.remove_at(idx)
	areas_bot.remove_at(idx)
	sprites_bot.remove_at(idx)

	animando_jogada = true
	atualizar_controles()
	var id_atual: int = rodada_id
	var destino: Vector2 = obter_posicao_carta_mesa(cartas_na_vaza)
	await animar_carta_para_mesa(area2, destino, id_atual)
	if not is_inside_tree() or rodfim or id_atual != rodada_id:
		animando_jogada = false
		return
	animando_jogada = false

	if cartas_na_vaza == 1:
		jogador_comecou_vaza = false
		vez_do_jogador = true
		status_label.text = "Sua vez de responder!"
		atualizar_controles()
	else:
		finalizar_vaza()


func bot_carta_clicada(
	_viewport: Node,
	event: InputEvent,
	_shape_idx: int,
	area_bot: Area2D
) -> void:
	if rodfim or fim_de_partida or menu_pausa_aberto or animando_poder or animando_distribuicao or animando_jogada or decidindo_mao_de_onze or decidindo_mao_de_onze_bot:
		return
	if not event is InputEventMouseButton:
		return
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return

	# Modo teste: jogar carta do bot quando for a vez do bot
	if not vez_do_jogador:
		if truco_pendente_jogador:
			return
		if truco_pendente_bot:
			truco = nivel_truco_proposto_bot
			ponto = 3 * truco
			ultimo_a_trucar = 1
			truco_pendente_bot = false
			nivel_truco_proposto_bot = 0
			bot_retomara_jogada_apos_truco = false
		var idx_bot: int = areas_bot.find(area_bot)
		if idx_bot != -1:
			jogar_carta_bot_por_indice(idx_bot)
		return

	if bot_pensando or mao_de_ferro or truco_pendente_jogador or truco_pendente_bot:
		return
	if not aguard_bot and not Globais.arg_carta_bot and not Globais.arg_revelar:
		return

	var carta_bot: Carta = area_bot.get_meta("carta")

	# Poder 4: revelar carta do bot
	if Globais.arg_revelar:
		var indice_revelar: int = cartas_bot.find(carta_bot)
		if indice_revelar == -1:
			return
		sprites_bot[indice_revelar].texture = load("res://sprites/cartas/" + carta_bot.num + "_" + carta_bot.naipe + ".png")
		Globais.arg_revelar = false
		Globais.poder_us = true
		bot_ai.registrar_poder_jogador(Globais.poder_esc)
		status_label.text = ""
		atualizar_controles()
		return

	# Poder 3: diminuir valor da carta do bot
	if Globais.arg_carta_bot:
		if not cartas_bot.has(carta_bot):
			return
		var sprite_bot := area_bot.get_meta("sprite") as Sprite2D
		if sprite_bot == null:
			return

		carta_bot.valor = maxi(carta_bot.valor - 1, 0)
		area_bot.set_meta("poder3_aplicado", true)

		Globais.arg_carta_bot = false
		Globais.poder_us = true
		bot_ai.registrar_poder_jogador(Globais.poder_esc)
		animando_poder = true
		status_label.text = ""
		atualizar_controles()

		var tween := animar_poder_carta(area_bot, sprite_bot, sprite_bot.texture, null)
		tween.finished.connect(func():
			animando_poder = false
			atualizar_controles()
		)
		return

	# Poder 2: concluir troca de carta com o bot
	var indice_jogador: int = Globais.maoP.find(carta_troca)
	var indice_bot: int = cartas_bot.find(carta_bot)
	var indice_mao_bot: int = Globais.maoO.find(carta_bot)
	if indice_jogador == -1 or indice_bot == -1 or indice_mao_bot == -1:
		return

	var sprite_troca := area_troca.get_meta("sprite") as Sprite2D
	if sprite_troca == null:
		return

	Globais.maoP[indice_jogador] = carta_bot
	Globais.maoO[indice_mao_bot] = carta_troca
	cartas_bot[indice_bot] = carta_troca
	area_troca.set_meta("carta", carta_bot)
	area_bot.set_meta("carta", carta_troca)

	sprite_troca.texture = load("res://sprites/cartas/" + carta_bot.num + "_" + carta_bot.naipe + ".png")
	var tex_verso: Texture2D = load("res://sprites/cartas/Verso.png")
	if sprites_bot[indice_bot].texture != tex_verso:
		sprites_bot[indice_bot].texture = load("res://sprites/cartas/" + carta_troca.num + "_" + carta_troca.naipe + ".png")

	aguard_bot = false
	carta_troca = null
	area_troca = null
	Globais.poder_us = true
	bot_ai.registrar_poder_jogador(Globais.poder_esc)
	status_label.text = ""
	atualizar_controles()


func trucar() -> void:
	if not pode_jogador_trucar():
		return
	if truco_pendente_jogador:
		aumentar_truco_para_bot()
		return
	processar_pedido_truco_jogador(truco + 1)


func aumentar_truco_para_bot() -> void:
	if not truco_pendente_jogador or nivel_truco_proposto >= 4 or rodfim:
		return

	truco = nivel_truco_proposto
	ponto = 3 * truco
	truco_pendente_jogador = false
	nivel_truco_proposto = 0
	processar_pedido_truco_jogador(truco + 1)


func processar_pedido_truco_jogador(proximo_nivel: int) -> void:
	animar_tremor_truco(proximo_nivel)
	bot_ai.registrar_truco_jogador()
	truco_pendente_bot = true
	nivel_truco_proposto_bot = proximo_nivel
	status_label.text = "Você pediu %s! Escolha a resposta do bot." % obter_nome_nivel_truco(proximo_nivel)
	atualizar_controles()


func bot_trucar_manual() -> void:
	if not pode_bot_trucar():
		return

	if truco_pendente_bot:
		truco = nivel_truco_proposto_bot
		ponto = 3 * truco
		truco_pendente_bot = false
		var proximo: int = truco + 1
		nivel_truco_proposto_bot = 0
		truco_pendente_jogador = true
		nivel_truco_proposto = proximo
		animar_tremor_truco(proximo)
		status_label.text = _texto_pedido_truco_bot(proximo)
		atualizar_controles()
	else:
		bot_pedir_truco(truco + 1)


func bot_aceitar_truco_manual() -> void:
	if not truco_pendente_bot or rodfim or animando_poder or animando_distribuicao:
		return

	truco = nivel_truco_proposto_bot
	ponto = 3 * truco
	ultimo_a_trucar = 1
	truco_pendente_bot = false
	nivel_truco_proposto_bot = 0
	if bot_retomara_jogada_apos_truco:
		bot_retomara_jogada_apos_truco = false
		status_label.text = "Bot aceitou! Rodada vale %d pontos. Vez do bot jogar." % ponto
	else:
		status_label.text = "Bot aceitou! Rodada vale %d pontos. Sua vez!" % ponto
	atualizar_controles()


func bot_correr_truco_manual() -> void:
	if not truco_pendente_bot or rodfim or animando_poder or animando_distribuicao:
		return

	truco_pendente_bot = false
	nivel_truco_proposto_bot = 0
	bot_retomara_jogada_apos_truco = false
	pponto += ponto
	atualizar_placar()
	bot_ai.registrar_fim_mao(true, true)
	status_label.text = "Bot correu! Você ganhou %d ponto(s)." % ponto
	cabo()


func bot_pedir_truco(proximo_nivel: int) -> void:
	truco_pendente_jogador = true
	nivel_truco_proposto = proximo_nivel
	bot_retomara_jogada_apos_truco = true
	animar_tremor_truco(proximo_nivel)
	status_label.text = _texto_pedido_truco_bot(proximo_nivel)
	atualizar_controles()


func animar_tremor_truco(nivel: int) -> void:
	_resetar_tremor()

	var amplitude: float
	var passos: int
	match nivel:
		1:
			amplitude = 10.0
			passos = 10
		2:
			amplitude = 20.0
			passos = 14
		3:
			amplitude = 34.0
			passos = 18
		_:
			amplitude = 52.0
			passos = 24

	var duracao_passo: float = 0.032
	tween_tremor = create_tween()
	for i in range(passos):
		var fator: float = 1.0 - (float(i) / float(passos))
		var angulo: float = randf() * TAU
		var deslocamento := Vector2(cos(angulo), sin(angulo)) * (amplitude * fator)
		tween_tremor.tween_property(self, "position", deslocamento, duracao_passo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween_tremor.tween_property(self, "position", Vector2.ZERO, duracao_passo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _texto_pedido_truco_bot(nivel: int) -> String:
	var pode_aceitar_com_carta: bool = vez_do_jogador
	var sufixo: String
	if pode_aceitar_com_carta:
		sufixo = "Aceite (ou jogue uma carta), aumente ou corra!" if nivel < 4 else "Aceite (ou jogue uma carta) ou corra!"
	else:
		sufixo = "Aceite, aumente ou corra!" if nivel < 4 else "Aceite ou corra!"
	return "Bot pediu %s! Vale %d pontos. %s" % [obter_nome_nivel_truco(nivel), 3 * nivel, sufixo]


func aceitar_truco_bot() -> void:
	if not truco_pendente_jogador or rodfim or fim_de_partida or menu_pausa_aberto or bot_pensando or animando_poder or animando_distribuicao or animando_jogada or truco_pendente_bot or decidindo_mao_de_onze_bot:
		return

	truco = nivel_truco_proposto
	ponto = 3 * truco
	ultimo_a_trucar = 2
	truco_pendente_jogador = false
	nivel_truco_proposto = 0
	if bot_retomara_jogada_apos_truco:
		bot_retomara_jogada_apos_truco = false
		status_label.text = "Você aceitou! Rodada vale %d pontos. Vez do bot jogar." % ponto
	else:
		status_label.text = "Você aceitou! Rodada vale %d pontos." % ponto
	atualizar_controles()


func aceitar_mao_de_onze() -> void:
	if not decidindo_mao_de_onze or rodfim or fim_de_partida or menu_pausa_aberto or bot_pensando or animando_distribuicao or animando_jogada:
		return

	decidindo_mao_de_onze = false
	ponto = 3
	atualizar_controles()

	if vez_do_jogador:
		status_label.text = "Mão de Onze aceita (3 pts)! Você começa esta mão!"
	else:
		status_label.text = "Mão de Onze aceita (3 pts)! Vez do bot começar."


func correr_mao_de_onze() -> void:
	if not decidindo_mao_de_onze or rodfim or fim_de_partida or menu_pausa_aberto or bot_pensando or animando_distribuicao or animando_jogada:
		return

	decidindo_mao_de_onze = false
	ponto = 1
	bponto += 1
	atualizar_placar()
	bot_ai.registrar_fim_mao(false, true)
	status_label.text = "Você correu da Mão de Onze! Bot ganhou 1 ponto."
	cabo()


func processar_mao_de_onze_bot() -> void:
	decidindo_mao_de_onze_bot = true
	atualizar_controles()
	status_label.text = "Mão de Onze do bot! Escolha se o bot joga (3 pts) ou corre (1 pt)."


func bot_aceitar_mao_de_onze_manual() -> void:
	if not decidindo_mao_de_onze_bot or rodfim or animando_distribuicao:
		return

	decidindo_mao_de_onze_bot = false
	ponto = 3
	atualizar_controles()
	if vez_do_jogador:
		status_label.text = "Mão de Onze do bot (3 pts)! Ele aceitou jogar — sua vez!"
	else:
		status_label.text = "Mão de Onze do bot (3 pts)! Ele aceitou jogar — clique em uma carta do bot!"


func bot_correr_mao_de_onze_manual() -> void:
	if not decidindo_mao_de_onze_bot or rodfim or animando_distribuicao:
		return

	decidindo_mao_de_onze_bot = false
	ponto = 1
	pponto += 1
	atualizar_placar()
	bot_ai.registrar_fim_mao(true, true)
	status_label.text = "Bot correu da Mão de Onze! Você ganhou 1 ponto."
	cabo()


func correr() -> void:
	if not pode_jogador_correr():
		return

	Globais.cancelar_poder()
	aguard_bot = false
	carta_troca = null
	area_troca = null
	truco_pendente_jogador = false
	nivel_truco_proposto = 0
	truco_pendente_bot = false
	nivel_truco_proposto_bot = 0
	bot_retomara_jogada_apos_truco = false
	decidindo_mao_de_onze = false
	decidindo_mao_de_onze_bot = false
	mao_de_ferro = false

	bponto += ponto
	atualizar_placar()
	bot_ai.registrar_fim_mao(false, true)
	status_label.text = "Você correu! Bot ganhou %d ponto(s)." % ponto
	cabo()

#endregion


#region Poderes e Animações

func usar_poder() -> void:
	if rodfim or fim_de_partida or menu_pausa_aberto or animando_poder or animando_distribuicao or animando_jogada or bot_pensando or decidindo_mao_de_onze or decidindo_mao_de_onze_bot or mao_de_ferro or truco_pendente_jogador or truco_pendente_bot or not vez_do_jogador or Globais.poder_us:
		return
	if Globais.poder_esc in [2, 3, 4] and cartas_bot.is_empty():
		return

	if Globais.poder_ativo() or aguard_bot:
		Globais.cancelar_poder()
		aguard_bot = false
		carta_troca = null
		area_troca = null
		status_label.text = ""
		atualizar_controles()
		return

	Globais.poder()
	match Globais.poder_esc:
		1:
			status_label.text = "Escolha uma carta sua para aumentar +1 (ou clique no poder para cancelar)"
		2:
			status_label.text = "Escolha uma carta sua para trocar com o bot (ou clique no poder para cancelar)"
		3:
			status_label.text = "Escolha uma carta do bot para diminuir -1 (ou clique no poder para cancelar)"
		4:
			status_label.text = "Escolha uma carta do bot para revelar (ou clique no poder para cancelar)"
	atualizar_controles()


func atualizar_visual_botao_poder() -> void:
	if not is_instance_valid(BotaoPoder):
		return

	var sem_alvo_bot: bool = Globais.poder_esc in [2, 3, 4] and cartas_bot.is_empty()
	if Globais.poder_esc not in [1, 2, 3, 4] or rodfim or fim_de_partida or menu_pausa_aberto or animando_poder or animando_distribuicao or animando_jogada or Globais.poder_us or bot_pensando or decidindo_mao_de_onze or decidindo_mao_de_onze_bot or mao_de_ferro or truco_pendente_jogador or truco_pendente_bot or not vez_do_jogador or sem_alvo_bot:
		BotaoPoder.disabled = true
		BotaoPoder.modulate = Color(0.45, 0.45, 0.45, 0.6)
	elif Globais.poder_ativo() or aguard_bot:
		BotaoPoder.disabled = false
		BotaoPoder.modulate = Color(1.0, 0.9, 0.35, 1.0)
	else:
		BotaoPoder.disabled = false
		BotaoPoder.modulate = Color.WHITE


func adicionar_indicador_poder(area: Area2D, caminho_icone: String) -> void:
	var indicador := Sprite2D.new()
	if ResourceLoader.exists(caminho_icone):
		indicador.texture = load(caminho_icone)
	else:
		indicador.texture = load("res://sprites/PlaceHolders/Butao.png")

	var tex_size: Vector2 = indicador.texture.get_size()
	var largura_visivel: float = tex_size.x
	var img := indicador.texture.get_image()
	if img != null:
		if img.is_compressed():
			img.decompress()
		var used_rect: Rect2i = img.get_used_rect()
		if used_rect.size.x > 0:
			largura_visivel = float(used_rect.size.x)
			var centro_usado: Vector2 = Vector2(used_rect.position) + Vector2(used_rect.size) * 0.5
			indicador.offset = (tex_size * 0.5) - centro_usado

	if largura_visivel > 0.0:
		var fator: float = 34.0 / largura_visivel
		indicador.scale = Vector2(fator, fator)

	indicador.position = Vector2(-60, -30)
	indicador.z_index = 1
	area.add_child(indicador)


func animar_poder_carta(area: Area2D, sprite: Sprite2D, tex_antigo: Texture2D, tex_novo: Texture2D = null) -> Tween:
	var escala_normal: Vector2 = sprite.scale
	var escala_menor: Vector2 = escala_normal * 0.75
	var passo: float = 1.0 / 6.0
	var trocar_textura: bool = tex_novo != null and tex_novo != tex_antigo

	var tween: Tween = area.create_tween()
	for _i in range(3):
		tween.tween_callback(func():
			if not is_instance_valid(sprite):
				return
			sprite.scale = escala_menor
			if trocar_textura:
				sprite.texture = tex_antigo
		)
		tween.tween_interval(passo)
		tween.tween_callback(func():
			if not is_instance_valid(sprite):
				return
			sprite.scale = escala_normal
			if trocar_textura:
				sprite.texture = tex_novo
		)
		tween.tween_interval(passo)

	return tween


func obter_caminho_sprite_por_valor(valor_carta: int, naipe_base: String) -> String:
	var num_sprite: String = ""
	var naipe_sprite: String = naipe_base

	match valor_carta:
		1:
			num_sprite = "4"
			if naipe_sprite == "Paus":
				naipe_sprite = "Espadas"
		2:
			num_sprite = "5"
		3:
			num_sprite = "6"
		4:
			num_sprite = "7"
			if naipe_sprite == "Ouros" or naipe_sprite == "Copas":
				naipe_sprite = "Espadas"
		5:
			num_sprite = "Q"
		6:
			num_sprite = "J"
		7:
			num_sprite = "K"
		8:
			num_sprite = "As"
			if naipe_sprite == "Espadas":
				naipe_sprite = "Paus"
		9:
			num_sprite = "2"
		10:
			num_sprite = "3"
		11:
			num_sprite = "7"
			naipe_sprite = "Ouros"
		12:
			num_sprite = "As"
			naipe_sprite = "Espadas"
		13:
			num_sprite = "7"
			naipe_sprite = "Copas"
		14:
			num_sprite = "4"
			naipe_sprite = "Paus"
		_:
			return ""

	return "res://sprites/cartas/" + num_sprite + "_" + naipe_sprite + ".png"

#endregion
