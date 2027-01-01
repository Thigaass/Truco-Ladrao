extends Node2D

# Nós da cena
@onready var baralho_node: Node2D = $Baralho
@onready var musica: AudioStreamPlayer = $Musica

# Containers e elementos de interface
var container_rodada: Node2D
var BotaoTruco: TextureButton
var BotaoPoder: TextureButton
var label_truco: Label
var label_poder: Label
var painel_dica_truco: PanelContainer
var label_dica_truco: Label
var tween_pulso_truco: Tween = null
var _truco_pulsando: bool = false
var botaoproxrodada: Button
var painel_truco_bot: PanelContainer
var label_titulo_truco_bot: Label
var botao_aceitar_truco: Button
var botao_recusar_truco: Button
var painel_mao_de_onze: PanelContainer
var label_titulo_mao_de_onze: Label
var botao_jogar_onze: Button
var botao_correr_onze: Button
var painel_dica_carta: PanelContainer
var label_dica_carta: Label
var placar_sprite: Sprite2D
var placar_player: Sprite2D
var placar_bot: Sprite2D
var painel_valor_mao: PanelContainer
var label_valor_mao: Label
var placa_manilhas: TextureRect
var btn_manilhas_toggle: Button
var overlay_manilhas_retrato: ColorRect
var painel_manilhas_modal: PanelContainer
var titulo_manilhas_modal: Label
var img_manilhas_modal: TextureRect
var btn_fechar_manilhas_modal: Button
var botao_pausa: Button
var camada_pausa: CanvasLayer
var scroll_pausa: ScrollContainer
var vbox_pausa: VBoxContainer
var painel_pausa: PanelContainer
var titulo_pausa: Label
var lbl_vol_pausa_titulo: Label
var slider_volume_pausa: HSlider
var label_volume_pausa: Label
var check_mudo_pausa: CheckButton
var lbl_vol_sfx_pausa_titulo: Label
var slider_volume_sfx_pausa: HSlider
var label_volume_sfx_pausa: Label
var check_mudo_sfx_pausa: CheckButton
var check_tela_cheia_pausa: CheckButton
var btn_continuar_pausa: Button
var btn_reiniciar_pausa: Button
var btn_trocar_poder_pausa: Button
var btn_menu_pausa: Button
var camada_fim_partida: CanvasLayer
var painel_fim_partida: PanelContainer
var label_titulo_fim: Label
var label_placar_fim: Label
var btn_jogar_novamente_fim: Button
var btn_trocar_poder_fim: Button
var btn_menu_fim: Button
var painel_status: Panel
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
var bot_retomara_jogada_apos_truco: bool = false
var decidindo_mao_de_onze: bool = false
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
var animando_truco: bool = false
var _efeito_truco_id: int = 0
var menu_pausa_aberto: bool = false
var fim_de_partida: bool = false
var tween_tremor: Tween = null
const TEMPO_AVISO_OCIOSO: float = 60.0
var _tempo_ocioso_jogador: float = 0.0

# Cartas do jogador e do bot na mesa
var areas_jogador_mao: Array[Area2D] = []
var carta_selecionada_area: Area2D = null
var areas_bot: Array[Area2D] = []
var cartas_bot: Array[Carta] = []
var sprites_bot: Array[Sprite2D] = []

# Estado de troca (poder 2)
var aguard_bot: bool = false
var carta_troca: Carta
var area_troca: Area2D


#region Ciclo de Vida

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	container_rodada.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(container_rodada)

	baralho_node.criarBaralho()
	criar_botao()
	criar_placar()
	criar_valor_mao()
	criar_guia_manilhas()
	criar_status_label()
	criar_dica_carta()
	criar_menu_pausa()
	criar_tela_fim_partida()
	Globais.orientacao_mudou.connect(_on_orientacao_mudou)
	reorganizar_layout()
	atualizar_controles()
	turno()


func _on_orientacao_mudou(_retrato: bool) -> void:
	reorganizar_layout()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if is_instance_valid(overlay_manilhas_retrato) and overlay_manilhas_retrato.visible:
			Globais.tocar_sfx("menu_back")
			overlay_manilhas_retrato.visible = false
			get_viewport().set_input_as_handled()
			return
		if not fim_de_partida:
			get_viewport().set_input_as_handled()
			alternar_pausa(true)
			return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if Globais.eh_dispositivo_touch() and is_instance_valid(carta_selecionada_area):
			if not _ponto_esta_em_carta_jogador(event.position):
				_limpar_selecao_carta()


func _ponto_esta_em_carta_jogador(pos_tela: Vector2) -> bool:
	for area in areas_jogador_mao:
		if not is_instance_valid(area) or not area.visible or not area.get_meta("na_mao", false):
			continue
		var colisao := area.get_meta("colisao", null) as CollisionShape2D
		if colisao == null or not (colisao.shape is RectangleShape2D):
			continue
		var tam: Vector2 = (colisao.shape as RectangleShape2D).size
		var rect_local := Rect2(-tam * 0.5, tam)
		var pos_local: Vector2 = area.to_local(pos_tela)
		if rect_local.has_point(pos_local):
			return true
	return false


func _exit_tree() -> void:
	if Globais.orientacao_mudou.is_connected(_on_orientacao_mudou):
		Globais.orientacao_mudou.disconnect(_on_orientacao_mudou)
	_parar_pulso_truco()
	_resetar_tremor()
	if get_tree() != null:
		get_tree().paused = false
	if is_instance_valid(musica):
		musica.stop()


func _process(delta: float) -> void:
	if menu_pausa_aberto or (get_tree() != null and get_tree().paused):
		return
	var esperando_jogador: bool = (
		not rodfim
		and not fim_de_partida
		and not animando_distribuicao
		and not animando_jogada
		and not animando_poder
		and not animando_truco
		and not bot_pensando
		and (vez_do_jogador or truco_pendente_jogador or decidindo_mao_de_onze)
	)
	if not esperando_jogador:
		_tempo_ocioso_jogador = 0.0
		return
	_tempo_ocioso_jogador += delta
	if _tempo_ocioso_jogador >= TEMPO_AVISO_OCIOSO:
		_tempo_ocioso_jogador = 0.0
		Globais.tocar_sfx("vamo_marreco")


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
	Globais.configurar_fundo_cenario(fundo)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(fundo)


func _obter_layout() -> Dictionary:
	var vp: Vector2 = get_viewport_rect().size
	var retrato: bool = Globais.eh_retrato()
	var is_touch: bool = Globais.eh_dispositivo_touch()
	var cx: float = vp.x * 0.5
	if retrato:
		var play_top: float = 380.0
		var action_bar_h: float = 268.0
		var play_bottom: float = vp.y - action_bar_h

		var esc_bot_v: float = 0.48
		var bh: float = 512.0 * esc_bot_v
		var bw: float = 356.0 * esc_bot_v
		var y_bot: float = play_top + bh * 0.5 + 10.0
		var esp_bot: float = minf(260.0, (vp.x - bw - 80.0) * 0.5)

		var esc_pl_v: float = 0.68
		var plh: float = 512.0 * esc_pl_v
		var plw: float = 356.0 * esc_pl_v
		var y_jogador: float = play_bottom - plh * 0.5 - 14.0
		var esp_mao: float = minf(310.0, (vp.x - plw - 64.0) * 0.5)

		var bot_bottom: float = y_bot + bh * 0.5
		var player_top: float = y_jogador - plh * 0.5 - 36.0
		var mid_avail: float = maxf(player_top - bot_bottom, 220.0)
		var sc_m: float = clampf(minf(0.50, (mid_avail - 140.0) / 512.0), 0.30, 0.50)
		var mh: float = 512.0 * sc_m
		var mw: float = 356.0 * sc_m
		var mesa_dx: float = 46.0
		var mesa_dy: float = 34.0
		var esc_wel_v: float = 1.2
		var wel_sz: float = 67.0 * esc_wel_v
		var block_h: float = mh + mesa_dy + 16.0 + wel_sz
		var block_top: float = bot_bottom + (mid_avail - block_h) * 0.5
		var y_mesa: float = block_top + (mh + mesa_dy) * 0.5
		var y_wel: float = block_top + mh + mesa_dy + 16.0 + wel_sz * 0.5
		var mesa_esp: float = minf(320.0, (vp.x - (mw + mesa_dx) - 56.0) * 0.5)

		var pos_placar := Vector2(vp.x - 188.0, 108.0)
		return {
			"retrato": true,
			"touch": is_touch,
			"vp": vp,
			"cx": cx,
			"pos_baralho": Vector2(cx, y_mesa),
			"escala_jogador": Vector2(esc_pl_v, esc_pl_v),
			"escala_bot": Vector2(esc_bot_v, esc_bot_v),
			"escala_mesa": Vector2(sc_m, sc_m),
			"escala_wel": Vector2(esc_wel_v, esc_wel_v),
			"pos_jogador_x_base": cx - esp_mao,
			"esp_mao": esp_mao,
			"y_jogador": y_jogador,
			"pos_bot_x_base": cx - esp_bot,
			"esp_bot": esp_bot,
			"y_bot": y_bot,
			"mesa_x_base": cx - mesa_esp,
			"mesa_esp": mesa_esp,
			"mesa_dx": mesa_dx,
			"mesa_dy": mesa_dy,
			"y_mesa": y_mesa,
			"wel_x_base": cx - mesa_esp,
			"wel_esp": mesa_esp,
			"y_wel": y_wel,
			"pos_truco": Vector2(cx - 250.0, play_bottom + 14.0),
			"size_truco": Vector2(164.0, 164.0),
			"pos_poder": Vector2(cx + 86.0, play_bottom + 14.0),
			"size_poder": Vector2(164.0, 164.0),
			"font_acao_lbl": 30,
			"pos_prox": Vector2(cx - 250.0, play_bottom + 56.0),
			"size_prox": Vector2(500.0, 116.0),
			"font_prox": 36,
			"pos_placar": pos_placar,
			"escala_placar": Vector2(1.15, 1.15),
			"pos_valor_x": pos_placar.x,
			"pos_valor_y": 200.0,
			"font_valor": 30,
			"pos_pausa": Vector2(28.0, 28.0),
			"size_pausa": Vector2(240.0, 88.0),
			"font_pausa": 34,
			"pos_manilhas_btn": Vector2(28.0, 128.0),
			"size_manilhas_btn": Vector2(240.0, 84.0),
			"font_manilhas_btn": 32,
			"pos_status": Vector2(28.0, 268.0),
			"size_status": Vector2(maxf(vp.x - 56.0, 320.0), 100.0),
			"font_status": 34,
			"y_painel_decisao": play_top + 16.0,
		}

	var esc_bot_l: float = 0.42
	var esc_pl_l: float = 0.50 if is_touch else 0.46
	var esp_mao_l: float = 215.0 if is_touch else 190.0
	var y_bot_l: float = 208.0
	var y_jogador_l: float = vp.y - (512.0 * esc_pl_l) * 0.5 - 32.0
	var y_mesa_l: float = 472.0 if vp.y <= 1120.0 else (y_bot_l + y_jogador_l) * 0.48
	var btn_sz_l: float = 152.0 if is_touch else 136.0
	var gap_btns_l: float = 84.0
	var right_start_l: float = minf(
		cx + esp_mao_l + (356.0 * esc_pl_l) * 0.5 + 40.0,
		vp.x - (btn_sz_l * 2.0 + gap_btns_l) - 28.0
	)
	var btn_y_l: float = vp.y - btn_sz_l - 64.0
	var pausa_w_l: float = 180.0 if is_touch else 140.0
	var pausa_h_l: float = 72.0 if is_touch else 50.0
	var status_left_l: float = maxf(24.0 + pausa_w_l + 24.0, cx - 560.0)
	var status_w_l: float = minf(maxf(vp.x - status_left_l * 2.0, 420.0), 1120.0)
	return {
		"retrato": false,
		"touch": is_touch,
		"vp": vp,
		"cx": cx,
		"pos_baralho": Vector2(cx, y_mesa_l),
		"escala_jogador": Vector2(esc_pl_l, esc_pl_l),
		"escala_bot": Vector2(esc_bot_l, esc_bot_l),
		"escala_mesa": Vector2(0.42, 0.42),
		"escala_wel": Vector2.ONE,
		"pos_jogador_x_base": cx - esp_mao_l,
		"esp_mao": esp_mao_l,
		"y_jogador": y_jogador_l,
		"pos_bot_x_base": cx - 176.0,
		"esp_bot": 176.0,
		"y_bot": y_bot_l,
		"mesa_x_base": cx - 285.0,
		"mesa_esp": 285.0,
		"mesa_dx": 42.0,
		"mesa_dy": 28.0,
		"y_mesa": y_mesa_l,
		"wel_x_base": cx - 285.0,
		"wel_esp": 285.0,
		"y_wel": y_mesa_l + 174.0,
		"pos_truco": Vector2(right_start_l, btn_y_l),
		"size_truco": Vector2(btn_sz_l, btn_sz_l),
		"pos_poder": Vector2(right_start_l + btn_sz_l + gap_btns_l, btn_y_l),
		"size_poder": Vector2(btn_sz_l, btn_sz_l),
		"font_acao_lbl": 20,
		"pos_prox": Vector2(minf(cx + 460.0, vp.x - 284.0), y_mesa_l - 52.0),
		"size_prox": Vector2(260.0, 104.0),
		"font_prox": 22,
		"pos_placar": Vector2(270.0, 240.0),
		"escala_placar": Vector2(1.65, 1.65),
		"pos_valor_x": 270.0,
		"pos_valor_y": 376.0,
		"font_valor": 22,
		"pos_pausa": Vector2(24.0, 20.0),
		"size_pausa": Vector2(pausa_w_l, pausa_h_l),
		"font_pausa": 26 if is_touch else 20,
		"pos_manilhas_btn": Vector2(24.0, 104.0),
		"size_manilhas_btn": Vector2(180.0, 60.0),
		"font_manilhas_btn": 22,
		"pos_status": Vector2(cx - status_w_l * 0.5, 16.0),
		"size_status": Vector2(status_w_l, 76.0),
		"font_status": 26 if is_touch else 24,
		"y_painel_decisao": 250.0,
	}


func criar_guia_manilhas() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 5
	add_child(camada)

	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(raiz)

	var tex_manilhas: Texture2D = load("res://sprites/GUI/manilhas.png")

	placa_manilhas = TextureRect.new()
	placa_manilhas.texture = tex_manilhas
	placa_manilhas.anchor_left = 0.0
	placa_manilhas.anchor_top = 1.0
	placa_manilhas.anchor_right = 0.0
	placa_manilhas.anchor_bottom = 1.0
	placa_manilhas.offset_left = 24.0
	placa_manilhas.offset_top = -261.0
	placa_manilhas.offset_right = 399.0
	placa_manilhas.offset_bottom = -24.0
	placa_manilhas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	placa_manilhas.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	placa_manilhas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	placa_manilhas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(placa_manilhas)

	btn_manilhas_toggle = Button.new()
	btn_manilhas_toggle.text = "MANILHAS"
	btn_manilhas_toggle.position = Vector2(28.0, 114.0)
	btn_manilhas_toggle.size = Vector2(170.0, 54.0)
	btn_manilhas_toggle.visible = false
	btn_manilhas_toggle.add_theme_font_size_override("font_size", 22)
	btn_manilhas_toggle.add_theme_color_override("font_color", Color.WHITE)
	btn_manilhas_toggle.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.12, 0.12, 0.16, 0.92), Color(0.95, 0.78, 0.3, 0.95)))
	btn_manilhas_toggle.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.20, 0.20, 0.26, 0.95), Color(1.0, 0.85, 0.4, 1.0)))
	btn_manilhas_toggle.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.08, 0.08, 0.12, 0.95), Color(0.95, 0.78, 0.3, 0.95)))
	btn_manilhas_toggle.pressed.connect(func():
		Globais.tocar_sfx("menu_select")
		if is_instance_valid(overlay_manilhas_retrato):
			overlay_manilhas_retrato.visible = not overlay_manilhas_retrato.visible
	)
	raiz.add_child(btn_manilhas_toggle)

	overlay_manilhas_retrato = ColorRect.new()
	overlay_manilhas_retrato.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_manilhas_retrato.color = Color(0, 0, 0, 0.72)
	overlay_manilhas_retrato.visible = false
	overlay_manilhas_retrato.mouse_filter = Control.MOUSE_FILTER_STOP
	raiz.add_child(overlay_manilhas_retrato)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_manilhas_retrato.add_child(centro)

	painel_manilhas_modal = PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.08, 0.08, 0.1, 0.96)
	estilo.border_color = Color(0.95, 0.78, 0.3, 0.95)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(12)
	estilo.content_margin_left = 24.0
	estilo.content_margin_right = 24.0
	estilo.content_margin_top = 20.0
	estilo.content_margin_bottom = 20.0
	painel_manilhas_modal.add_theme_stylebox_override("panel", estilo)
	centro.add_child(painel_manilhas_modal)

	overlay_manilhas_retrato.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if not painel_manilhas_modal.get_global_rect().has_point(event.position):
				Globais.tocar_sfx("menu_back")
				overlay_manilhas_retrato.visible = false
	)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	painel_manilhas_modal.add_child(vbox)

	titulo_manilhas_modal = Label.new()
	titulo_manilhas_modal.text = "ORDEM DAS MANILHAS"
	titulo_manilhas_modal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_manilhas_modal.add_theme_font_size_override("font_size", 38)
	titulo_manilhas_modal.add_theme_color_override("font_color", Color(0.95, 0.78, 0.3, 1.0))
	vbox.add_child(titulo_manilhas_modal)

	img_manilhas_modal = TextureRect.new()
	img_manilhas_modal.texture = tex_manilhas
	img_manilhas_modal.custom_minimum_size = Vector2(620, 392)
	img_manilhas_modal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	img_manilhas_modal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img_manilhas_modal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img_manilhas_modal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vbox.add_child(img_manilhas_modal)

	btn_fechar_manilhas_modal = Button.new()
	btn_fechar_manilhas_modal.text = "FECHAR"
	btn_fechar_manilhas_modal.custom_minimum_size = Vector2(340, 92)
	btn_fechar_manilhas_modal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_fechar_manilhas_modal.add_theme_font_size_override("font_size", 32)
	btn_fechar_manilhas_modal.add_theme_color_override("font_color", Color.WHITE)
	btn_fechar_manilhas_modal.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.58, 0.16, 0.16), Color(0.95, 0.35, 0.35)))
	btn_fechar_manilhas_modal.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.72, 0.22, 0.22), Color(0.95, 0.35, 0.35)))
	btn_fechar_manilhas_modal.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.45, 0.12, 0.12), Color(0.95, 0.35, 0.35)))
	btn_fechar_manilhas_modal.pressed.connect(func():
		Globais.tocar_sfx("menu_back")
		overlay_manilhas_retrato.visible = false
	)
	vbox.add_child(btn_fechar_manilhas_modal)


func _criar_label_acao() -> Label:
	var lbl := Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	lbl.add_theme_constant_override("outline_size", 5)
	return lbl


func criar_botao() -> void:
	BotaoTruco = TextureButton.new()
	BotaoPoder = TextureButton.new()

	BotaoTruco.ignore_texture_size = true
	BotaoTruco.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	BotaoTruco.custom_minimum_size = Vector2(164, 164)
	BotaoTruco.size = Vector2(164, 164)
	BotaoTruco.scale = Vector2.ONE
	BotaoTruco.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	Globais.sprite_poder(BotaoPoder)
	BotaoPoder.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	label_truco = _criar_label_acao()
	label_poder = _criar_label_acao()

	painel_dica_truco = PanelContainer.new()
	painel_dica_truco.visible = false
	painel_dica_truco.z_index = 14
	painel_dica_truco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo_dica_truco := StyleBoxFlat.new()
	estilo_dica_truco.bg_color = Color(0.32, 0.19, 0.03, 0.96)
	estilo_dica_truco.border_color = Color(1.0, 0.86, 0.30, 1.0)
	estilo_dica_truco.set_border_width_all(2)
	estilo_dica_truco.set_corner_radius_all(10)
	estilo_dica_truco.content_margin_left = 14.0
	estilo_dica_truco.content_margin_right = 14.0
	estilo_dica_truco.content_margin_top = 5.0
	estilo_dica_truco.content_margin_bottom = 5.0
	painel_dica_truco.add_theme_stylebox_override("panel", estilo_dica_truco)

	label_dica_truco = Label.new()
	label_dica_truco.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_dica_truco.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label_dica_truco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label_dica_truco.add_theme_color_override("font_color", Color(1.0, 0.94, 0.65, 1.0))
	label_dica_truco.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label_dica_truco.add_theme_constant_override("outline_size", 4)
	painel_dica_truco.add_child(label_dica_truco)

	add_child(BotaoTruco)
	add_child(BotaoPoder)
	add_child(label_truco)
	add_child(label_poder)
	add_child(painel_dica_truco)

	criar_painel_truco_bot()
	criar_painel_mao_de_onze()

	posicionar_botoes()
	get_viewport().size_changed.connect(reorganizar_layout)

	BotaoTruco.pressed.connect(trucar)
	BotaoPoder.pressed.connect(usar_poder)

	atualizar_controles()


func criar_painel_truco_bot() -> void:
	painel_truco_bot = PanelContainer.new()
	painel_truco_bot.visible = false
	painel_truco_bot.z_index = 16

	var estilo_painel := StyleBoxFlat.new()
	estilo_painel.bg_color = Color(0.08, 0.08, 0.11, 0.95)
	estilo_painel.border_color = Color(0.95, 0.38, 0.35, 0.98)
	estilo_painel.set_border_width_all(3)
	estilo_painel.set_corner_radius_all(14)
	estilo_painel.content_margin_left = 20.0
	estilo_painel.content_margin_right = 20.0
	estilo_painel.content_margin_top = 16.0
	estilo_painel.content_margin_bottom = 16.0
	painel_truco_bot.add_theme_stylebox_override("panel", estilo_painel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	painel_truco_bot.add_child(vbox)

	label_titulo_truco_bot = Label.new()
	label_titulo_truco_bot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_titulo_truco_bot.add_theme_font_size_override("font_size", 30)
	label_titulo_truco_bot.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
	vbox.add_child(label_titulo_truco_bot)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 16)
	vbox.add_child(hbox)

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
	painel_mao_de_onze.z_index = 16

	var estilo_painel := StyleBoxFlat.new()
	estilo_painel.bg_color = Color(0.08, 0.08, 0.11, 0.95)
	estilo_painel.border_color = Color(0.95, 0.78, 0.3, 0.98)
	estilo_painel.set_border_width_all(3)
	estilo_painel.set_corner_radius_all(14)
	estilo_painel.content_margin_left = 20.0
	estilo_painel.content_margin_right = 20.0
	estilo_painel.content_margin_top = 16.0
	estilo_painel.content_margin_bottom = 16.0
	painel_mao_de_onze.add_theme_stylebox_override("panel", estilo_painel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	painel_mao_de_onze.add_child(vbox)

	label_titulo_mao_de_onze = Label.new()
	label_titulo_mao_de_onze.text = "MÃO DE ONZE!"
	label_titulo_mao_de_onze.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_titulo_mao_de_onze.add_theme_font_size_override("font_size", 30)
	label_titulo_mao_de_onze.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
	vbox.add_child(label_titulo_mao_de_onze)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 16)
	vbox.add_child(hbox)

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

	var layout: Dictionary = _obter_layout()
	var tamanho_viewport: Vector2 = layout["vp"]
	var retrato: bool = layout["retrato"]
	var is_touch: bool = layout["touch"]
	var y_painel: float = layout["y_painel_decisao"]

	var pos_truco: Vector2 = layout["pos_truco"]
	var size_truco: Vector2 = layout["size_truco"]
	var pos_poder: Vector2 = layout["pos_poder"]
	var size_poder: Vector2 = layout["size_poder"]
	var font_lbl: int = int(layout["font_acao_lbl"])

	BotaoTruco.position = pos_truco
	BotaoTruco.size = size_truco
	BotaoTruco.custom_minimum_size = size_truco
	BotaoTruco.pivot_offset = size_truco * 0.5
	BotaoPoder.position = pos_poder
	BotaoPoder.size = size_poder
	BotaoPoder.custom_minimum_size = size_poder
	_posicionar_dica_truco()

	if is_instance_valid(label_truco):
		var lbl_w_t: float = (size_truco.x + 60.0) if retrato else minf(size_truco.x + 64.0, 212.0)
		label_truco.position = Vector2(pos_truco.x + size_truco.x * 0.5 - lbl_w_t * 0.5, pos_truco.y + size_truco.y + 4.0)
		label_truco.size = Vector2(lbl_w_t, 40.0 if retrato else 34.0)
		label_truco.add_theme_font_size_override("font_size", font_lbl)
	if is_instance_valid(label_poder):
		var lbl_w_p: float = (size_poder.x + 76.0) if retrato else minf(size_poder.x + 64.0, 212.0)
		label_poder.position = Vector2(pos_poder.x + size_poder.x * 0.5 - lbl_w_p * 0.5, pos_poder.y + size_poder.y + 4.0)
		label_poder.size = Vector2(lbl_w_p, 40.0 if retrato else 34.0)
		label_poder.add_theme_font_size_override("font_size", font_lbl)

	var larg_btn_painel: float = minf(420.0, (tamanho_viewport.x - 160.0) * 0.5) if retrato else (270.0 if is_touch else 240.0)
	var alt_btn_painel: float = 104.0 if retrato else (64.0 if is_touch else 56.0)
	var font_btn_painel: int = 32 if retrato else (24 if is_touch else 22)
	var font_titulo_painel: int = 38 if retrato else (28 if is_touch else 26)

	if is_instance_valid(label_titulo_truco_bot):
		label_titulo_truco_bot.add_theme_font_size_override("font_size", font_titulo_painel)
	if is_instance_valid(botao_aceitar_truco):
		botao_aceitar_truco.custom_minimum_size = Vector2(larg_btn_painel, alt_btn_painel)
		botao_aceitar_truco.add_theme_font_size_override("font_size", font_btn_painel)
	if is_instance_valid(botao_recusar_truco):
		botao_recusar_truco.custom_minimum_size = Vector2(larg_btn_painel, alt_btn_painel)
		botao_recusar_truco.add_theme_font_size_override("font_size", font_btn_painel)

	if is_instance_valid(label_titulo_mao_de_onze):
		label_titulo_mao_de_onze.add_theme_font_size_override("font_size", font_titulo_painel)
	var larg_btn_onze: float = minf(420.0, (tamanho_viewport.x - 160.0) * 0.5) if retrato else (250.0 if is_touch else 220.0)
	if is_instance_valid(botao_jogar_onze):
		botao_jogar_onze.custom_minimum_size = Vector2(larg_btn_onze, alt_btn_painel)
		botao_jogar_onze.add_theme_font_size_override("font_size", font_btn_painel)
	if is_instance_valid(botao_correr_onze):
		botao_correr_onze.custom_minimum_size = Vector2(larg_btn_onze, alt_btn_painel)
		botao_correr_onze.add_theme_font_size_override("font_size", font_btn_painel)

	if is_instance_valid(painel_truco_bot):
		painel_truco_bot.reset_size()
		var tamanho_truco: Vector2 = painel_truco_bot.get_combined_minimum_size()
		painel_truco_bot.size = tamanho_truco
		painel_truco_bot.position = Vector2((tamanho_viewport.x - tamanho_truco.x) * 0.5, y_painel)
	if is_instance_valid(painel_mao_de_onze):
		painel_mao_de_onze.reset_size()
		var tamanho_onze: Vector2 = painel_mao_de_onze.get_combined_minimum_size()
		painel_mao_de_onze.size = tamanho_onze
		painel_mao_de_onze.position = Vector2((tamanho_viewport.x - tamanho_onze.x) * 0.5, y_painel)


func reorganizar_layout() -> void:
	var layout: Dictionary = _obter_layout()
	var vp: Vector2 = layout["vp"]
	var retrato: bool = layout["retrato"]
	var is_touch: bool = layout["touch"]
	var modo_mobile: bool = retrato or is_touch

	_limpar_selecao_carta()
	_parar_pulso_truco()
	posicionar_botoes()

	if is_instance_valid(placar_sprite):
		placar_sprite.position = layout["pos_placar"]
		placar_sprite.scale = layout["escala_placar"]

	if is_instance_valid(label_valor_mao):
		label_valor_mao.add_theme_font_size_override("font_size", int(layout["font_valor"]))
	if is_instance_valid(painel_valor_mao):
		painel_valor_mao.reset_size()
		var tam_val: Vector2 = painel_valor_mao.get_combined_minimum_size()
		painel_valor_mao.size = tam_val
		var vx: float = clampf(float(layout["pos_valor_x"]) - tam_val.x * 0.5, 20.0, maxf(20.0, vp.x - tam_val.x - 20.0))
		painel_valor_mao.position = Vector2(vx, float(layout["pos_valor_y"]))

	if is_instance_valid(botao_pausa):
		botao_pausa.position = layout["pos_pausa"]
		botao_pausa.size = layout["size_pausa"]
		botao_pausa.add_theme_font_size_override("font_size", int(layout["font_pausa"]))

	if is_instance_valid(painel_status):
		painel_status.position = layout["pos_status"]
		painel_status.size = layout["size_status"]
	if is_instance_valid(status_label):
		status_label.add_theme_font_size_override("font_size", int(layout["font_status"]))

	if is_instance_valid(botaoproxrodada):
		botaoproxrodada.size = layout["size_prox"]
		botaoproxrodada.position = layout["pos_prox"]
		botaoproxrodada.add_theme_font_size_override("font_size", int(layout["font_prox"]))

	if is_instance_valid(placa_manilhas):
		placa_manilhas.visible = not retrato
	if is_instance_valid(btn_manilhas_toggle):
		btn_manilhas_toggle.visible = retrato
		btn_manilhas_toggle.position = layout["pos_manilhas_btn"]
		btn_manilhas_toggle.size = layout["size_manilhas_btn"]
		btn_manilhas_toggle.add_theme_font_size_override("font_size", int(layout["font_manilhas_btn"]))
	if is_instance_valid(overlay_manilhas_retrato) and not retrato:
		overlay_manilhas_retrato.visible = false

	# Atualizar modais responsivos
	var f_titulo_m: int = 48 if retrato else (36 if is_touch else 34)
	var f_ctrl_m: int = 36 if retrato else (26 if is_touch else 20)
	var f_btn_m: int = 34 if retrato else (26 if is_touch else 22)
	var tam_btn_m: Vector2 = Vector2(minf(540.0, vp.x - 140.0), 92.0) if retrato else (Vector2(380.0, 66.0) if is_touch else Vector2(300.0, 48.0))

	if is_instance_valid(titulo_manilhas_modal):
		titulo_manilhas_modal.add_theme_font_size_override("font_size", f_titulo_m)
	if is_instance_valid(img_manilhas_modal):
		var w_man: float = minf(840.0, vp.x - 100.0) if retrato else 620.0
		img_manilhas_modal.custom_minimum_size = Vector2(w_man, w_man * (79.0 / 125.0))
	if is_instance_valid(btn_fechar_manilhas_modal):
		btn_fechar_manilhas_modal.custom_minimum_size = Vector2(340.0, 92.0) if retrato else Vector2(240.0, 58.0)
		btn_fechar_manilhas_modal.add_theme_font_size_override("font_size", f_btn_m)

	var larg_pausa: float = minf(880.0, maxf(vp.x - 96.0, 320.0)) if retrato else minf(640.0, maxf(vp.x - 140.0, 320.0))
	var alt_max_pausa: float = maxf(vp.y - (120.0 if retrato else 140.0), 260.0)
	if is_instance_valid(titulo_pausa):
		titulo_pausa.add_theme_font_size_override("font_size", f_titulo_m)
	if is_instance_valid(lbl_vol_pausa_titulo):
		lbl_vol_pausa_titulo.add_theme_font_size_override("font_size", f_ctrl_m)
	if is_instance_valid(label_volume_pausa):
		label_volume_pausa.add_theme_font_size_override("font_size", f_ctrl_m)
	if is_instance_valid(lbl_vol_sfx_pausa_titulo):
		lbl_vol_sfx_pausa_titulo.add_theme_font_size_override("font_size", f_ctrl_m)
	if is_instance_valid(label_volume_sfx_pausa):
		label_volume_sfx_pausa.add_theme_font_size_override("font_size", f_ctrl_m)
	if is_instance_valid(slider_volume_pausa):
		Globais.estilizar_slider(slider_volume_pausa, modo_mobile)
	if is_instance_valid(slider_volume_sfx_pausa):
		Globais.estilizar_slider(slider_volume_sfx_pausa, modo_mobile)
	if is_instance_valid(check_mudo_pausa):
		check_mudo_pausa.add_theme_font_size_override("font_size", f_ctrl_m)
		Globais.estilizar_switch(check_mudo_pausa, modo_mobile)
	if is_instance_valid(check_mudo_sfx_pausa):
		check_mudo_sfx_pausa.add_theme_font_size_override("font_size", f_ctrl_m)
		Globais.estilizar_switch(check_mudo_sfx_pausa, modo_mobile)
	if is_instance_valid(check_tela_cheia_pausa):
		check_tela_cheia_pausa.add_theme_font_size_override("font_size", f_ctrl_m)
		Globais.estilizar_switch(check_tela_cheia_pausa, modo_mobile)
	for b_pausa in [btn_continuar_pausa, btn_reiniciar_pausa, btn_trocar_poder_pausa, btn_menu_pausa]:
		if is_instance_valid(b_pausa):
			b_pausa.custom_minimum_size = tam_btn_m
			b_pausa.add_theme_font_size_override("font_size", f_btn_m)
	if is_instance_valid(scroll_pausa):
		var alt_conteudo_pausa: float = 780.0
		if is_instance_valid(vbox_pausa):
			var min_h: float = vbox_pausa.get_combined_minimum_size().y + 12.0
			if min_h > 12.0:
				alt_conteudo_pausa = min_h
		scroll_pausa.custom_minimum_size = Vector2(larg_pausa, minf(alt_max_pausa, alt_conteudo_pausa))
	if is_instance_valid(painel_pausa):
		painel_pausa.reset_size()

	var f_titulo_fim: int = 50 if retrato else (42 if is_touch else 38)
	var f_placar_fim: int = 32 if retrato else (28 if is_touch else 24)
	var tam_btn_fim: Vector2 = Vector2(minf(540.0, vp.x - 140.0), 96.0) if retrato else (Vector2(380.0, 68.0) if is_touch else Vector2(320.0, 52.0))
	if is_instance_valid(label_titulo_fim):
		label_titulo_fim.add_theme_font_size_override("font_size", f_titulo_fim)
	if is_instance_valid(label_placar_fim):
		label_placar_fim.add_theme_font_size_override("font_size", f_placar_fim)
	for b_fim in [btn_jogar_novamente_fim, btn_trocar_poder_fim, btn_menu_fim]:
		if is_instance_valid(b_fim):
			b_fim.custom_minimum_size = tam_btn_fim
			b_fim.add_theme_font_size_override("font_size", f_btn_m)
	if is_instance_valid(painel_fim_partida):
		painel_fim_partida.reset_size()

	if is_instance_valid(container_rodada):
		var esc_wel: Vector2 = layout["escala_wel"]
		var mesa_dx_v: float = float(layout["mesa_dx"])
		var mesa_dy_v: float = float(layout["mesa_dy"])
		for filho in container_rodada.get_children():
			if filho is Sprite2D and filho.has_meta("wel_vaza_idx"):
				var idx_wel: int = int(filho.get_meta("wel_vaza_idx"))
				filho.position = Vector2(float(layout["wel_x_base"]) + float(idx_wel) * float(layout["wel_esp"]), float(layout["y_wel"]))
				filho.scale = esc_wel
				continue

			if not (filho is Area2D):
				continue

			var area := filho as Area2D
			var sprite_filho := area.get_meta("sprite", null) as Sprite2D
			var colisao_filho := area.get_meta("colisao", null) as CollisionShape2D

			if area.get_meta("na_mesa", false):
				var vaza_idx: int = int(area.get_meta("vaza_idx", 0))
				var ordem_vaza: int = int(area.get_meta("ordem_vaza", 1))
				var sinal_ordem: float = -0.5 if ordem_vaza == 1 else 0.5
				var pos_mesa := Vector2(
					float(layout["mesa_x_base"]) + float(vaza_idx) * float(layout["mesa_esp"]) + mesa_dx_v * sinal_ordem,
					float(layout["y_mesa"]) + mesa_dy_v * sinal_ordem
				)
				var esc_mesa: Vector2 = layout["escala_mesa"]
				area.position = pos_mesa
				area.scale = Vector2.ONE
				if sprite_filho != null:
					sprite_filho.scale = esc_mesa
					if colisao_filho != null and colisao_filho.shape is RectangleShape2D and sprite_filho.texture != null:
						(colisao_filho.shape as RectangleShape2D).size = sprite_filho.texture.get_size() * esc_mesa
			elif area.has_meta("slot_idx"):
				var slot_idx: int = int(area.get_meta("slot_idx", 0))
				var eh_bot: bool = bool(area.get_meta("eh_bot", false))
				var pos_alvo: Vector2
				var esc_alvo: Vector2
				if eh_bot:
					pos_alvo = Vector2(float(layout["pos_bot_x_base"]) + float(slot_idx) * float(layout["esp_bot"]), float(layout["y_bot"]))
					esc_alvo = layout["escala_bot"]
				else:
					pos_alvo = Vector2(float(layout["pos_jogador_x_base"]) + float(slot_idx) * float(layout["esp_mao"]), float(layout["y_jogador"]))
					esc_alvo = layout["escala_jogador"]
					area.set_meta("y_base", pos_alvo.y)
				area.set_meta("pos_destino", pos_alvo)
				if not animando_distribuicao:
					area.position = pos_alvo
					area.scale = Vector2.ONE
				if sprite_filho != null:
					sprite_filho.scale = esc_alvo
					if colisao_filho != null and colisao_filho.shape is RectangleShape2D and sprite_filho.texture != null:
						(colisao_filho.shape as RectangleShape2D).size = sprite_filho.texture.get_size() * esc_alvo

			if area.has_meta("indicador_poder"):
				var ind := area.get_meta("indicador_poder", null) as Sprite2D
				if is_instance_valid(ind):
					_posicionar_indicador_poder(area, ind)

	atualizar_controles()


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
	if decidindo_mao_de_onze or mao_de_ferro or pponto >= 11 or bponto >= 11:
		return false
	if truco_pendente_jogador:
		return nivel_truco_proposto < 4
	if animando_truco:
		return false
	return vez_do_jogador and truco < 4 and ultimo_a_trucar != 1


func pode_jogador_correr() -> bool:
	if rodfim or fim_de_partida or menu_pausa_aberto or animando_poder or animando_distribuicao or animando_jogada or bot_pensando or decidindo_mao_de_onze:
		return false
	return truco_pendente_jogador


func atualizar_controles() -> void:
	var ocultar_barra_acao: bool = Globais.eh_retrato() and rodfim and not fim_de_partida
	if is_instance_valid(BotaoTruco):
		BotaoTruco.visible = not ocultar_barra_acao
	if is_instance_valid(BotaoPoder):
		BotaoPoder.visible = not ocultar_barra_acao
	if is_instance_valid(label_truco):
		label_truco.visible = not ocultar_barra_acao
	if is_instance_valid(label_poder):
		label_poder.visible = not ocultar_barra_acao

	atualizar_botao_truco()
	atualizar_visual_botao_poder()
	atualizar_painel_truco_bot()
	atualizar_painel_mao_de_onze()
	atualizar_valor_mao()
	_atualizar_estilo_status()
	_atualizar_destaque_alvos_poder()


func _atualizar_estilo_status() -> void:
	if not is_instance_valid(painel_status):
		return
	var tem_texto: bool = is_instance_valid(status_label) and status_label.text.strip_edges() != ""
	painel_status.visible = tem_texto
	if not tem_texto:
		return
	var estilo := painel_status.get_theme_stylebox("panel") as StyleBoxFlat
	if estilo == null:
		return
	if truco_pendente_jogador:
		estilo.border_color = Color(0.95, 0.35, 0.32, 0.98)
	elif Globais.poder_ativo() or aguard_bot:
		estilo.border_color = Color(1.0, 0.82, 0.25, 0.98)
	elif bot_pensando or (not vez_do_jogador and not rodfim and not decidindo_mao_de_onze):
		estilo.border_color = Color(0.50, 0.52, 0.62, 0.85)
	elif decidindo_mao_de_onze:
		estilo.border_color = Color(0.95, 0.78, 0.3, 0.98)
	else:
		estilo.border_color = Color(0.36, 0.88, 0.46, 0.95)


func _atualizar_destaque_alvos_poder() -> void:
	var destacar_jogador: bool = (not rodfim and not animando_distribuicao and not animando_poder and not animando_jogada and vez_do_jogador and (Globais.arg_carta or Globais.arg_troca))
	var destacar_bot: bool = (not rodfim and not animando_distribuicao and not animando_poder and not animando_jogada and vez_do_jogador and (aguard_bot or Globais.arg_carta_bot or Globais.arg_revelar))
	var cor_alvo := Color(1.18, 1.10, 0.68, 1.0)

	for area_p in areas_jogador_mao:
		if not is_instance_valid(area_p) or not area_p.get_meta("na_mao", false):
			continue
		var sprite_p := area_p.get_meta("sprite", null) as Sprite2D
		if sprite_p == null:
			continue
		var eh_troca_selecionada: bool = (aguard_bot and area_p == area_troca)
		if destacar_jogador or eh_troca_selecionada or area_p == carta_selecionada_area:
			sprite_p.modulate = cor_alvo
		else:
			sprite_p.modulate = Color.WHITE

	for area_b in areas_bot:
		if not is_instance_valid(area_b):
			continue
		var sprite_b := area_b.get_meta("sprite", null) as Sprite2D
		if sprite_b == null:
			continue
		sprite_b.modulate = cor_alvo if destacar_bot else Color.WHITE


func atualizar_painel_truco_bot() -> void:
	if not is_instance_valid(painel_truco_bot):
		return

	painel_truco_bot.visible = truco_pendente_jogador and not rodfim
	if not painel_truco_bot.visible:
		return

	var valor_proposto: int = 3 * nivel_truco_proposto
	if is_instance_valid(label_titulo_truco_bot):
		label_titulo_truco_bot.text = "BOT PEDIU %s! (%d pts)" % [obter_nome_nivel_truco(nivel_truco_proposto), valor_proposto]
	botao_aceitar_truco.text = "ACEITAR (%d pts)" % valor_proposto
	botao_recusar_truco.text = "RECUSAR (%d %s)" % [ponto, "pt" if ponto == 1 else "pts"]

	painel_truco_bot.reset_size()
	var tamanho: Vector2 = painel_truco_bot.get_combined_minimum_size()
	painel_truco_bot.size = tamanho
	var layout_t: Dictionary = _obter_layout()
	painel_truco_bot.position = Vector2((get_viewport_rect().size.x - tamanho.x) * 0.5, float(layout_t["y_painel_decisao"]))


func atualizar_painel_mao_de_onze() -> void:
	if not is_instance_valid(painel_mao_de_onze):
		return

	painel_mao_de_onze.visible = decidindo_mao_de_onze and not rodfim
	if not painel_mao_de_onze.visible:
		return

	painel_mao_de_onze.reset_size()
	var tamanho: Vector2 = painel_mao_de_onze.get_combined_minimum_size()
	painel_mao_de_onze.size = tamanho
	var layout_o: Dictionary = _obter_layout()
	painel_mao_de_onze.position = Vector2((get_viewport_rect().size.x - tamanho.x) * 0.5, float(layout_o["y_painel_decisao"]))


func _centralizar_textura(textura: Texture2D) -> Texture2D:
	return Globais.recortar_textura_centralizada(textura, 0.06)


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
				tex_normal = load("res://sprites/GUI/BotaoTruco/Botao12AntesdeApertar.png")
				tex_pressed = load("res://sprites/GUI/BotaoTruco/Botao12Apertado.png")

		tex_normal = Globais.recortar_textura_centralizada(tex_normal, 0.06)
		tex_pressed = Globais.recortar_textura_centralizada(tex_pressed, 0.06)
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
	BotaoTruco.texture_disabled = dados["normal"]
	BotaoTruco.texture_click_mask = null if Globais.eh_dispositivo_touch() else dados["mask"]

	BotaoTruco.disabled = not pode_jogador_trucar()
	BotaoTruco.modulate = Color.WHITE if not BotaoTruco.disabled else Color(0.6, 0.6, 0.6, 0.85)

	if is_instance_valid(label_truco):
		if mao_de_ferro or pponto >= 11 or bponto >= 11:
			label_truco.text = "BLOQUEADO"
			label_truco.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8, 0.85))
		elif nivel_exibido >= 4:
			label_truco.text = "DOZE (12)"
			label_truco.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 0.85))
		else:
			var proximo: int = nivel_exibido + 1
			label_truco.text = "%s (%d)" % [obter_nome_nivel_truco(proximo), 3 * proximo]
			label_truco.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0) if not BotaoTruco.disabled else Color(0.75, 0.75, 0.8, 0.8))

	_atualizar_indicador_aumentar_truco()


func _posicionar_dica_truco() -> void:
	if not is_instance_valid(painel_dica_truco) or not is_instance_valid(BotaoTruco):
		return
	var layout: Dictionary = _obter_layout()
	var vp: Vector2 = layout["vp"]
	var pos_truco: Vector2 = layout["pos_truco"]
	var size_truco: Vector2 = layout["size_truco"]
	painel_dica_truco.reset_size()
	var tam: Vector2 = painel_dica_truco.get_combined_minimum_size()
	painel_dica_truco.size = tam
	var dx: float = clampf(pos_truco.x + size_truco.x * 0.5 - tam.x * 0.5, 16.0, maxf(16.0, vp.x - tam.x - 16.0))
	var y_base: float = maxf(16.0, pos_truco.y - tam.y - 12.0)
	painel_dica_truco.set_meta("y_base", y_base)
	painel_dica_truco.position = Vector2(dx, y_base)


func _parar_pulso_truco() -> void:
	if tween_pulso_truco != null and tween_pulso_truco.is_valid():
		tween_pulso_truco.kill()
	tween_pulso_truco = null
	_truco_pulsando = false
	if is_instance_valid(BotaoTruco):
		BotaoTruco.scale = Vector2.ONE
	if is_instance_valid(painel_dica_truco):
		painel_dica_truco.visible = false


func _atualizar_indicador_aumentar_truco() -> void:
	var mostrar: bool = (
		truco_pendente_jogador
		and pode_jogador_trucar()
		and nivel_truco_proposto < 4
		and is_instance_valid(BotaoTruco)
		and BotaoTruco.visible
		and not menu_pausa_aberto
	)
	if not mostrar:
		_parar_pulso_truco()
		return

	var proximo: int = nivel_truco_proposto + 1
	var nome_prox: String = obter_nome_nivel_truco(proximo)
	if is_instance_valid(label_dica_truco):
		label_dica_truco.text = "▲ PEDIR %s" % nome_prox
		label_dica_truco.add_theme_font_size_override("font_size", 26 if Globais.eh_retrato() else 20)
	if is_instance_valid(label_truco):
		label_truco.text = "▲ %s (%d)" % [nome_prox, 3 * proximo]
		label_truco.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35, 1.0))

	if is_instance_valid(painel_dica_truco):
		if not _truco_pulsando:
			_posicionar_dica_truco()
		painel_dica_truco.visible = true

	if _truco_pulsando:
		return

	var y_base: float = float(painel_dica_truco.get_meta("y_base", painel_dica_truco.position.y)) if is_instance_valid(painel_dica_truco) else 0.0
	BotaoTruco.pivot_offset = BotaoTruco.size * 0.5
	tween_pulso_truco = create_tween().set_loops()
	tween_pulso_truco.set_parallel(true)
	tween_pulso_truco.tween_property(BotaoTruco, "scale", Vector2(1.12, 1.12), 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween_pulso_truco.tween_property(BotaoTruco, "modulate", Color(1.22, 1.12, 0.72, 1.0), 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if is_instance_valid(painel_dica_truco):
		tween_pulso_truco.tween_property(painel_dica_truco, "position:y", y_base - 8.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween_pulso_truco.chain().set_parallel(true)
	tween_pulso_truco.tween_property(BotaoTruco, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween_pulso_truco.tween_property(BotaoTruco, "modulate", Color.WHITE, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if is_instance_valid(painel_dica_truco):
		tween_pulso_truco.tween_property(painel_dica_truco, "position:y", y_base, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_truco_pulsando = true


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


func _definir_status(texto: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = texto
	_atualizar_estilo_status()


func criar_status_label() -> void:
	painel_status = Panel.new()
	painel_status.visible = false
	painel_status.position = Vector2(260, 16)
	painel_status.size = Vector2(1120, 76)
	painel_status.z_index = 6
	painel_status.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.07, 0.07, 0.10, 0.88)
	estilo.border_color = Color(0.95, 0.78, 0.3, 0.92)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(12)
	painel_status.add_theme_stylebox_override("panel", estilo)

	status_label = Label.new()
	status_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	status_label.offset_left = 18.0
	status_label.offset_right = -18.0
	status_label.offset_top = 6.0
	status_label.offset_bottom = -6.0
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_label.add_theme_font_size_override("font_size", 24)
	status_label.add_theme_color_override("font_color", Color.WHITE)
	status_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	status_label.add_theme_constant_override("outline_size", 4)
	painel_status.add_child(status_label)
	add_child(painel_status)


func criar_dica_carta() -> void:
	painel_dica_carta = PanelContainer.new()
	painel_dica_carta.visible = false
	painel_dica_carta.z_index = 14
	painel_dica_carta.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.10, 0.36, 0.16, 0.95)
	estilo.border_color = Color(0.45, 0.95, 0.55, 1.0)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 12.0
	estilo.content_margin_right = 12.0
	estilo.content_margin_top = 4.0
	estilo.content_margin_bottom = 4.0
	painel_dica_carta.add_theme_stylebox_override("panel", estilo)

	label_dica_carta = Label.new()
	label_dica_carta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_dica_carta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label_dica_carta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label_dica_carta.add_theme_font_size_override("font_size", 22)
	label_dica_carta.add_theme_color_override("font_color", Color.WHITE)
	painel_dica_carta.add_child(label_dica_carta)
	add_child(painel_dica_carta)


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

	var estilo = painel_valor_mao.get_theme_stylebox("panel") as StyleBoxFlat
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
	var layout_v: Dictionary = _obter_layout()
	var vp_v: Vector2 = layout_v["vp"]
	var vx_v: float = clampf(float(layout_v["pos_valor_x"]) - tamanho.x * 0.5, 20.0, maxf(20.0, vp_v.x - tamanho.x - 20.0))
	painel_valor_mao.position = Vector2(vx_v, float(layout_v["pos_valor_y"]))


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
	botao_pausa.pressed.connect(alternar_pausa.bind(false))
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
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(centro)

	painel_pausa = PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.08, 0.08, 0.1, 0.96)
	estilo.border_color = Color(0.95, 0.78, 0.3, 0.95)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(12)
	estilo.content_margin_left = 26.0
	estilo.content_margin_right = 26.0
	estilo.content_margin_top = 24.0
	estilo.content_margin_bottom = 24.0
	painel_pausa.add_theme_stylebox_override("panel", estilo)
	centro.add_child(painel_pausa)

	scroll_pausa = ScrollContainer.new()
	scroll_pausa.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_pausa.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	painel_pausa.add_child(scroll_pausa)

	vbox_pausa = VBoxContainer.new()
	vbox_pausa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_pausa.add_theme_constant_override("separation", 16)
	scroll_pausa.add_child(vbox_pausa)
	var vbox: VBoxContainer = vbox_pausa

	titulo_pausa = Label.new()
	titulo_pausa.text = "PAUSA"
	titulo_pausa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_pausa.add_theme_font_size_override("font_size", 34)
	titulo_pausa.add_theme_color_override("font_color", Color(0.95, 0.78, 0.3, 1.0))
	vbox.add_child(titulo_pausa)

	var bloco_vol := VBoxContainer.new()
	bloco_vol.add_theme_constant_override("separation", 8)
	vbox.add_child(bloco_vol)

	var linha_vol := HBoxContainer.new()
	linha_vol.add_theme_constant_override("separation", 12)
	bloco_vol.add_child(linha_vol)

	lbl_vol_pausa_titulo = Label.new()
	lbl_vol_pausa_titulo.text = "Volume da Música"
	lbl_vol_pausa_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_vol_pausa_titulo.add_theme_font_size_override("font_size", 20)
	lbl_vol_pausa_titulo.add_theme_color_override("font_color", Color.WHITE)
	linha_vol.add_child(lbl_vol_pausa_titulo)

	label_volume_pausa = Label.new()
	label_volume_pausa.custom_minimum_size = Vector2(78, 0)
	label_volume_pausa.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label_volume_pausa.add_theme_font_size_override("font_size", 20)
	label_volume_pausa.add_theme_color_override("font_color", Color(0.95, 0.78, 0.3, 1.0))
	linha_vol.add_child(label_volume_pausa)
	_atualizar_label_volume_pausa()

	slider_volume_pausa = HSlider.new()
	slider_volume_pausa.min_value = 0.0
	slider_volume_pausa.max_value = 1.0
	slider_volume_pausa.step = 0.05
	slider_volume_pausa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider_volume_pausa.value = Globais.volume_musica
	slider_volume_pausa.value_changed.connect(func(v: float):
		Globais.volume_musica = v
		Globais.aplicar_volume_musica(musica)
		_atualizar_label_volume_pausa()
	)
	Globais.estilizar_slider(slider_volume_pausa, Globais.eh_modo_mobile())
	bloco_vol.add_child(slider_volume_pausa)

	check_mudo_pausa = CheckButton.new()
	check_mudo_pausa.text = "Silenciar música"
	check_mudo_pausa.add_theme_font_size_override("font_size", 20)
	check_mudo_pausa.button_pressed = Globais.musica_mutada
	check_mudo_pausa.toggled.connect(func(ativado: bool):
		Globais.tocar_sfx("menu_select")
		Globais.musica_mutada = ativado
		Globais.aplicar_volume_musica(musica)
	)
	Globais.estilizar_switch(check_mudo_pausa, Globais.eh_modo_mobile())
	vbox.add_child(check_mudo_pausa)

	var bloco_vol_sfx := VBoxContainer.new()
	bloco_vol_sfx.add_theme_constant_override("separation", 8)
	vbox.add_child(bloco_vol_sfx)

	var linha_vol_sfx := HBoxContainer.new()
	linha_vol_sfx.add_theme_constant_override("separation", 12)
	bloco_vol_sfx.add_child(linha_vol_sfx)

	lbl_vol_sfx_pausa_titulo = Label.new()
	lbl_vol_sfx_pausa_titulo.text = "Volume dos Efeitos"
	lbl_vol_sfx_pausa_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_vol_sfx_pausa_titulo.add_theme_font_size_override("font_size", 20)
	lbl_vol_sfx_pausa_titulo.add_theme_color_override("font_color", Color.WHITE)
	linha_vol_sfx.add_child(lbl_vol_sfx_pausa_titulo)

	label_volume_sfx_pausa = Label.new()
	label_volume_sfx_pausa.custom_minimum_size = Vector2(78, 0)
	label_volume_sfx_pausa.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label_volume_sfx_pausa.add_theme_font_size_override("font_size", 20)
	label_volume_sfx_pausa.add_theme_color_override("font_color", Color(0.95, 0.78, 0.3, 1.0))
	linha_vol_sfx.add_child(label_volume_sfx_pausa)
	_atualizar_label_volume_sfx_pausa()

	slider_volume_sfx_pausa = HSlider.new()
	slider_volume_sfx_pausa.min_value = 0.0
	slider_volume_sfx_pausa.max_value = 1.0
	slider_volume_sfx_pausa.step = 0.05
	slider_volume_sfx_pausa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider_volume_sfx_pausa.value = Globais.volume_sfx
	slider_volume_sfx_pausa.value_changed.connect(func(v: float):
		Globais.volume_sfx = v
		_atualizar_label_volume_sfx_pausa()
	)
	Globais.estilizar_slider(slider_volume_sfx_pausa, Globais.eh_modo_mobile())
	bloco_vol_sfx.add_child(slider_volume_sfx_pausa)

	check_mudo_sfx_pausa = CheckButton.new()
	check_mudo_sfx_pausa.text = "Silenciar efeitos"
	check_mudo_sfx_pausa.add_theme_font_size_override("font_size", 20)
	check_mudo_sfx_pausa.button_pressed = Globais.sfx_mutado
	check_mudo_sfx_pausa.toggled.connect(func(ativado: bool):
		Globais.sfx_mutado = ativado
		if not ativado:
			Globais.tocar_sfx("menu_select")
	)
	Globais.estilizar_switch(check_mudo_sfx_pausa, Globais.eh_modo_mobile())
	vbox.add_child(check_mudo_sfx_pausa)

	check_tela_cheia_pausa = CheckButton.new()
	check_tela_cheia_pausa.text = "Tela cheia"
	check_tela_cheia_pausa.add_theme_font_size_override("font_size", 20)
	check_tela_cheia_pausa.button_pressed = Globais.esta_em_tela_cheia()
	check_tela_cheia_pausa.toggled.connect(func(ativado: bool):
		Globais.tocar_sfx("menu_select")
		Globais.alternar_tela_cheia(ativado)
	)
	Globais.estilizar_switch(check_tela_cheia_pausa, Globais.eh_modo_mobile())
	vbox.add_child(check_tela_cheia_pausa)

	btn_continuar_pausa = Button.new()
	btn_continuar_pausa.text = "CONTINUAR"
	btn_continuar_pausa.custom_minimum_size = Vector2(300, 48)
	btn_continuar_pausa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_continuar_pausa.add_theme_font_size_override("font_size", 22)
	btn_continuar_pausa.add_theme_color_override("font_color", Color.WHITE)
	btn_continuar_pausa.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.16, 0.52, 0.24), Color(0.32, 0.85, 0.42)))
	btn_continuar_pausa.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.22, 0.64, 0.31), Color(0.42, 0.95, 0.52)))
	btn_continuar_pausa.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.12, 0.40, 0.18), Color(0.32, 0.85, 0.42)))
	btn_continuar_pausa.pressed.connect(alternar_pausa.bind(false))
	vbox.add_child(btn_continuar_pausa)

	btn_reiniciar_pausa = Button.new()
	btn_reiniciar_pausa.text = "REINICIAR PARTIDA"
	btn_reiniciar_pausa.custom_minimum_size = Vector2(300, 48)
	btn_reiniciar_pausa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_reiniciar_pausa.add_theme_font_size_override("font_size", 20)
	btn_reiniciar_pausa.add_theme_color_override("font_color", Color.WHITE)
	btn_reiniciar_pausa.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.22, 0.32, 0.52), Color(0.45, 0.65, 0.95)))
	btn_reiniciar_pausa.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.28, 0.40, 0.65), Color(0.55, 0.75, 1.0)))
	btn_reiniciar_pausa.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.16, 0.24, 0.40), Color(0.45, 0.65, 0.95)))
	btn_reiniciar_pausa.pressed.connect(func():
		Globais.tocar_sfx("jogo_iniciar")
		get_tree().paused = false
		get_tree().reload_current_scene()
	)
	vbox.add_child(btn_reiniciar_pausa)

	btn_trocar_poder_pausa = Button.new()
	btn_trocar_poder_pausa.text = "TROCAR PODER"
	btn_trocar_poder_pausa.custom_minimum_size = Vector2(300, 48)
	btn_trocar_poder_pausa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_trocar_poder_pausa.add_theme_font_size_override("font_size", 20)
	btn_trocar_poder_pausa.add_theme_color_override("font_color", Color.WHITE)
	btn_trocar_poder_pausa.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.55, 0.38, 0.12), Color(0.95, 0.72, 0.25)))
	btn_trocar_poder_pausa.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.68, 0.48, 0.16), Color(1.0, 0.82, 0.35)))
	btn_trocar_poder_pausa.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.42, 0.28, 0.08), Color(0.95, 0.72, 0.25)))
	btn_trocar_poder_pausa.pressed.connect(func():
		Globais.tocar_sfx("menu_select")
		Globais.resetar_poderes()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://poderes.tscn")
	)
	vbox.add_child(btn_trocar_poder_pausa)

	btn_menu_pausa = Button.new()
	btn_menu_pausa.text = "MENU PRINCIPAL"
	btn_menu_pausa.custom_minimum_size = Vector2(300, 48)
	btn_menu_pausa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_menu_pausa.add_theme_font_size_override("font_size", 20)
	btn_menu_pausa.add_theme_color_override("font_color", Color.WHITE)
	btn_menu_pausa.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.58, 0.16, 0.16), Color(0.95, 0.35, 0.35)))
	btn_menu_pausa.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.72, 0.22, 0.22), Color(0.95, 0.35, 0.35)))
	btn_menu_pausa.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.45, 0.12, 0.12), Color(0.95, 0.35, 0.35)))
	btn_menu_pausa.pressed.connect(func():
		Globais.tocar_sfx("menu_back")
		Globais.resetar_poderes()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://menu.tscn")
	)
	vbox.add_child(btn_menu_pausa)


func _atualizar_label_volume_pausa() -> void:
	if is_instance_valid(label_volume_pausa):
		label_volume_pausa.text = "%d%%" % int(round(Globais.volume_musica * 100.0))


func _atualizar_label_volume_sfx_pausa() -> void:
	if is_instance_valid(label_volume_sfx_pausa):
		label_volume_sfx_pausa.text = "%d%%" % int(round(Globais.volume_sfx * 100.0))


func alternar_pausa(fechando_com_back: bool = false) -> void:
	if fim_de_partida or not is_instance_valid(camada_pausa):
		return

	menu_pausa_aberto = not menu_pausa_aberto
	get_tree().paused = menu_pausa_aberto
	if menu_pausa_aberto:
		_limpar_selecao_carta()
		Globais.tocar_sfx("menu_select")
		if is_instance_valid(slider_volume_pausa):
			slider_volume_pausa.value = Globais.volume_musica
		_atualizar_label_volume_pausa()
		if is_instance_valid(check_mudo_pausa):
			check_mudo_pausa.set_pressed_no_signal(Globais.musica_mutada)
		if is_instance_valid(slider_volume_sfx_pausa):
			slider_volume_sfx_pausa.value = Globais.volume_sfx
		_atualizar_label_volume_sfx_pausa()
		if is_instance_valid(check_mudo_sfx_pausa):
			check_mudo_sfx_pausa.set_pressed_no_signal(Globais.sfx_mutado)
		if is_instance_valid(check_tela_cheia_pausa):
			check_tela_cheia_pausa.set_pressed_no_signal(Globais.esta_em_tela_cheia())
		camada_pausa.visible = true
	else:
		Globais.tocar_sfx("menu_back" if fechando_com_back else "menu_select")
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

	painel_fim_partida = PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.08, 0.08, 0.1, 0.96)
	estilo.border_color = Color(0.95, 0.78, 0.3, 0.95)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(14)
	estilo.content_margin_left = 34.0
	estilo.content_margin_right = 34.0
	estilo.content_margin_top = 28.0
	estilo.content_margin_bottom = 28.0
	painel_fim_partida.add_theme_stylebox_override("panel", estilo)
	centro.add_child(painel_fim_partida)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	painel_fim_partida.add_child(vbox)

	label_titulo_fim = Label.new()
	label_titulo_fim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_titulo_fim.add_theme_font_size_override("font_size", 38)
	vbox.add_child(label_titulo_fim)

	label_placar_fim = Label.new()
	label_placar_fim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_placar_fim.add_theme_font_size_override("font_size", 24)
	label_placar_fim.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(label_placar_fim)

	btn_jogar_novamente_fim = Button.new()
	btn_jogar_novamente_fim.text = "JOGAR NOVAMENTE"
	btn_jogar_novamente_fim.custom_minimum_size = Vector2(320, 52)
	btn_jogar_novamente_fim.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_jogar_novamente_fim.add_theme_font_size_override("font_size", 22)
	btn_jogar_novamente_fim.add_theme_color_override("font_color", Color.WHITE)
	btn_jogar_novamente_fim.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.16, 0.52, 0.24), Color(0.32, 0.85, 0.42)))
	btn_jogar_novamente_fim.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.22, 0.64, 0.31), Color(0.42, 0.95, 0.52)))
	btn_jogar_novamente_fim.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.12, 0.40, 0.18), Color(0.32, 0.85, 0.42)))
	btn_jogar_novamente_fim.pressed.connect(func():
		Globais.tocar_sfx("jogo_iniciar")
		get_tree().reload_current_scene()
	)
	vbox.add_child(btn_jogar_novamente_fim)

	btn_trocar_poder_fim = Button.new()
	btn_trocar_poder_fim.text = "TROCAR PODER"
	btn_trocar_poder_fim.custom_minimum_size = Vector2(320, 52)
	btn_trocar_poder_fim.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_trocar_poder_fim.add_theme_font_size_override("font_size", 22)
	btn_trocar_poder_fim.add_theme_color_override("font_color", Color.WHITE)
	btn_trocar_poder_fim.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.55, 0.38, 0.12), Color(0.95, 0.72, 0.25)))
	btn_trocar_poder_fim.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.68, 0.48, 0.16), Color(1.0, 0.82, 0.35)))
	btn_trocar_poder_fim.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.42, 0.28, 0.08), Color(0.95, 0.72, 0.25)))
	btn_trocar_poder_fim.pressed.connect(func():
		Globais.tocar_sfx("menu_select")
		Globais.resetar_poderes()
		get_tree().change_scene_to_file("res://poderes.tscn")
	)
	vbox.add_child(btn_trocar_poder_fim)

	btn_menu_fim = Button.new()
	btn_menu_fim.text = "MENU PRINCIPAL"
	btn_menu_fim.custom_minimum_size = Vector2(320, 52)
	btn_menu_fim.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_menu_fim.add_theme_font_size_override("font_size", 22)
	btn_menu_fim.add_theme_color_override("font_color", Color.WHITE)
	btn_menu_fim.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.58, 0.16, 0.16), Color(0.95, 0.35, 0.35)))
	btn_menu_fim.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.72, 0.22, 0.22), Color(0.95, 0.35, 0.35)))
	btn_menu_fim.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.45, 0.12, 0.12), Color(0.95, 0.35, 0.35)))
	btn_menu_fim.pressed.connect(func():
		Globais.tocar_sfx("menu_back")
		Globais.resetar_poderes()
		get_tree().change_scene_to_file("res://menu.tscn")
	)
	vbox.add_child(btn_menu_fim)


func mostrar_tela_fim_partida(jogador_venceu: bool) -> void:
	if not is_instance_valid(camada_fim_partida):
		return

	if jogador_venceu:
		Globais.tocar_sfx("vitoria")
		label_titulo_fim.text = "VOCÊ VENCEU!"
		label_titulo_fim.add_theme_color_override("font_color", Color(0.42, 0.95, 0.52, 1.0))
	else:
		Globais.tocar_sfx("derrota")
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
	_efeito_truco_id += 1
	animando_truco = false
	truco_pendente_jogador = false
	nivel_truco_proposto = 0
	bot_retomara_jogada_apos_truco = false
	decidindo_mao_de_onze = false
	mao_de_ferro = (pponto == 11 and bponto == 11)
	jogador_comecou_vaza = jogador_comeca_mao
	vez_do_jogador = jogador_comeca_mao

	var layout: Dictionary = _obter_layout()
	var pos_baralho: Vector2 = layout["pos_baralho"]
	var escala_jogador: Vector2 = layout["escala_jogador"]
	var escala_bot: Vector2 = layout["escala_bot"]

	var tex_verso: Texture2D = load("res://sprites/cartas/Verso.png")
	areas_jogador_mao.clear()
	_limpar_selecao_carta()
	var areas_jogador: Array[Area2D] = []

	# Cartas do jogador
	for i in range(3):
		var carta = Globais.maoP[i]
		var area := Area2D.new()
		area.input_pickable = true
		area.collision_layer = 1
		area.visible = false

		var sprite := Sprite2D.new()
		sprite.scale = escala_jogador
		sprite.texture = tex_verso
		area.add_child(sprite)

		var colisao := CollisionShape2D.new()
		var forma := RectangleShape2D.new()
		forma.size = tex_verso.get_size() * sprite.scale
		colisao.shape = forma
		area.add_child(colisao)

		var pos_destino_p := Vector2(float(layout["pos_jogador_x_base"]) + float(i) * float(layout["esp_mao"]), float(layout["y_jogador"]))
		area.position = pos_baralho
		area.set_meta("slot_idx", i)
		area.set_meta("eh_bot", false)
		area.set_meta("na_mesa", false)
		area.set_meta("pos_destino", pos_destino_p)
		area.set_meta("na_mao", true)
		area.set_meta("y_base", pos_destino_p.y)
		area.set_meta("carta", carta)
		area.set_meta("sprite", sprite)
		area.set_meta("colisao", colisao)
		area.input_event.connect(carta_clicada.bind(area))
		area.mouse_entered.connect(_on_carta_jogador_hover.bind(area, true))
		area.mouse_exited.connect(_on_carta_jogador_hover.bind(area, false))
		container_rodada.add_child(area)
		areas_jogador.append(area)
		areas_jogador_mao.append(area)

	# Cartas do bot
	for j in range(3):
		var carta2 = Globais.maoO[j]
		var area2 := Area2D.new()
		area2.input_pickable = true
		area2.collision_layer = 1
		area2.visible = false

		var sprite2 := Sprite2D.new()
		sprite2.scale = escala_bot
		sprite2.texture = tex_verso
		area2.add_child(sprite2)

		var colisao2 := CollisionShape2D.new()
		var forma2 := RectangleShape2D.new()
		forma2.size = tex_verso.get_size() * sprite2.scale
		colisao2.shape = forma2
		area2.add_child(colisao2)

		var pos_destino_b := Vector2(float(layout["pos_bot_x_base"]) + float(j) * float(layout["esp_bot"]), float(layout["y_bot"]))
		area2.set_meta("slot_idx", j)
		area2.set_meta("eh_bot", true)
		area2.set_meta("na_mesa", false)
		area2.set_meta("pos_destino", pos_destino_b)
		area2.set_meta("carta", carta2)
		area2.set_meta("sprite", sprite2)
		area2.set_meta("colisao", colisao2)
		area2.input_event.connect(bot_carta_clicada.bind(area2))
		area2.position = pos_baralho
		container_rodada.add_child(area2)

		areas_bot.append(area2)
		cartas_bot.append(carta2)
		sprites_bot.append(sprite2)

	animando_distribuicao = true
	atualizar_controles()
	_definir_status("Distribuindo cartas...")
	await animar_distribuicao_baralho(areas_jogador, areas_bot, id_atual)
	if not is_inside_tree() or rodfim or id_atual != rodada_id:
		animando_distribuicao = false
		return
	animando_distribuicao = false
	reorganizar_layout()

	if mao_de_ferro:
		Globais.tocar_sfx("trovao")
		ponto = 1
		atualizar_controles()
		if vez_do_jogador:
			_definir_status("Mão de Ferro (11x11)! Cartas às escuras — você começa!")
		else:
			_definir_status("Mão de Ferro (11x11)! Cartas às escuras — o bot começa!")
			agendar_jogada_bot(1.1, false)
	elif pponto == 11 and bponto < 11:
		decidindo_mao_de_onze = true
		atualizar_controles()
		_definir_status("Mão de Onze! Veja suas cartas: jogue (3 pts) ou corra (1 pt).")
	elif bponto == 11 and pponto < 11:
		processar_mao_de_onze_bot()
	else:
		atualizar_controles()
		if vez_do_jogador:
			_definir_status("Você começa esta mão!")
		else:
			_definir_status("O bot começa esta mão!")
			agendar_jogada_bot(1.1)


func animar_distribuicao_baralho(areas_jogador: Array[Area2D], areas_bot_mao: Array[Area2D], id_atual: int) -> void:
	const QTD_CARTAS_MONTE := 8
	const OFFSET_ENTRADA := Vector2(0.0, -35.0)

	var layout_d: Dictionary = _obter_layout()
	var pos_baralho: Vector2 = layout_d["pos_baralho"]
	var escala_carta: Vector2 = layout_d["escala_mesa"]
	var escala_jogador: Vector2 = layout_d["escala_jogador"]
	var escala_entrada: Vector2 = escala_carta * 0.56

	var tex_verso: Texture2D = load("res://sprites/cartas/Verso.png")
	var monte_baralho := Node2D.new()
	monte_baralho.position = pos_baralho
	monte_baralho.z_index = 10
	container_rodada.add_child(monte_baralho)

	var cartas_monte: Array[Sprite2D] = []
	var posicoes_pilha: Array[Vector2] = []
	for k in range(QTD_CARTAS_MONTE):
		var pos_pilha := Vector2(-float(k) * 1.5, -float(k) * 2.5)
		var carta_monte := Sprite2D.new()
		carta_monte.texture = tex_verso
		carta_monte.position = pos_pilha + OFFSET_ENTRADA
		carta_monte.scale = escala_entrada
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
		tween_entrada.tween_property(carta_monte, "scale", escala_carta, 0.22).set_delay(atraso).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween_entrada.tween_property(carta_monte, "modulate:a", 1.0, 0.16).set_delay(atraso)

	await tween_entrada.finished
	if not is_inside_tree() or rodfim or id_atual != rodada_id:
		return

	var topo_monte: Vector2 = pos_baralho + posicoes_pilha[QTD_CARTAS_MONTE - 1]
	var envios: Array[Dictionary] = []
	for i in range(3):
		if i < areas_bot_mao.size():
			envios.append({"area": areas_bot_mao[i], "revelar": false})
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
				Globais.tocar_sfx("carta_entregar", 0.04)
		)
		tween_carta.tween_property(area, "position", pos_destino, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween_carta.parallel().tween_property(area, "rotation", 0.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween_carta.tween_callback(func():
			if is_instance_valid(area):
				area.z_index = 0
		)

		if revelar:
			var carta_dados: Carta = area.get_meta("carta")
			var sprite_carta = area.get_meta("sprite") as Sprite2D
			if sprite_carta != null and carta_dados != null:
				var tex_frente: Texture2D = load("res://sprites/cartas/" + carta_dados.num + "_" + carta_dados.naipe + ".png")
				tween_carta.tween_property(sprite_carta, "scale:x", 0.0, 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
				tween_carta.tween_callback(func():
					if is_instance_valid(sprite_carta):
						sprite_carta.texture = tex_frente
				)
				tween_carta.tween_property(sprite_carta, "scale:x", escala_jogador.x, 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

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
		tween_saida.tween_property(carta_monte, "scale", escala_entrada, 0.20).set_delay(atraso).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween_saida.tween_property(carta_monte, "modulate:a", 0.0, 0.16).set_delay(atraso)

	await tween_saida.finished
	if is_instance_valid(monte_baralho):
		monte_baralho.queue_free()


func obter_posicao_carta_mesa(ordem_na_vaza: int) -> Vector2:
	var layout: Dictionary = _obter_layout()
	var sinal: float = -0.5 if ordem_na_vaza == 1 else 0.5
	return Vector2(
		float(layout["mesa_x_base"]) + float(vaza_atual) * float(layout["mesa_esp"]) + float(layout["mesa_dx"]) * sinal,
		float(layout["y_mesa"]) + float(layout["mesa_dy"]) * sinal
	)


func agendar_jogada_bot(atraso: float = 0.9, permitir_truco: bool = true) -> void:
	bot_pensando = true
	atualizar_controles()
	var id_atual: int = rodada_id
	await get_tree().create_timer(atraso, false).timeout
	if not is_inside_tree() or rodfim or id_atual != rodada_id:
		if id_atual == rodada_id:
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

	var layout_w: Dictionary = _obter_layout()
	wel_sprite.position = Vector2(float(layout_w["wel_x_base"]) + float(vaza_atual) * float(layout_w["wel_esp"]), float(layout_w["y_wel"]))
	wel_sprite.scale = layout_w["escala_wel"]
	wel_sprite.set_meta("wel_vaza_idx", vaza_atual)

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

	if resultado == 1:
		Globais.tocar_sfx("vitoria_round")
	elif resultado == 2:
		Globais.tocar_sfx("derrota_round")
	else:
		Globais.tocar_sfx("empate_round")

	jogador_comecou_vaza = proximo_jogador
	vez_do_jogador = proximo_jogador
	atualizar_controles()

	if vez_do_jogador:
		_definir_status("Você ganhou a rodada! Sua vez." if resultado == 1 else "Empate! Sua vez de começar.")
	else:
		_definir_status("Bot ganhou a rodada! Vez do bot..." if resultado == 2 else "Empate! Vez do bot...")
		agendar_jogada_bot(1.1)


func winner() -> void:
	if W == 2:
		pponto += ponto
		atualizar_placar()
		if pponto < 12:
			Globais.tocar_sfx("vitoria_round")
		bot_ai.registrar_fim_mao(true, false)
		_definir_status("Você venceu a mão! +%d ponto(s)." % ponto)
		rodfim = true
		cabo()
		return
	elif L == 2:
		bponto += ponto
		atualizar_placar()
		if bponto < 12:
			Globais.tocar_sfx("derrota_round")
		bot_ai.registrar_fim_mao(false, false)
		_definir_status("Bot venceu a mão! +%d ponto(s)." % ponto)
		rodfim = true
		cabo()
		return
	elif cartas_jogadas == 4 and E == 1:
		var jogador_venceu: bool = W > L
		if jogador_venceu:
			pponto += ponto
			if pponto < 12:
				Globais.tocar_sfx("vitoria_round")
			_definir_status("Você venceu a mão! +%d ponto(s)." % ponto)
		else:
			bponto += ponto
			if bponto < 12:
				Globais.tocar_sfx("derrota_round")
			_definir_status("Bot venceu a mão! +%d ponto(s)." % ponto)
		atualizar_placar()
		bot_ai.registrar_fim_mao(jogador_venceu, false)
		rodfim = true
		cabo()
		return
	elif cartas_jogadas == 6:
		if W > L:
			pponto += ponto
			if pponto < 12:
				Globais.tocar_sfx("vitoria_round")
			bot_ai.registrar_fim_mao(true, false)
			_definir_status("Você venceu a mão! +%d ponto(s)." % ponto)
		elif L > W:
			bponto += ponto
			if bponto < 12:
				Globais.tocar_sfx("derrota_round")
			bot_ai.registrar_fim_mao(false, false)
			_definir_status("Bot venceu a mão! +%d ponto(s)." % ponto)
		elif primeiramao == 1:
			pponto += ponto
			if pponto < 12:
				Globais.tocar_sfx("vitoria_round")
			bot_ai.registrar_fim_mao(true, false)
			_definir_status("Você venceu a mão! +%d ponto(s)." % ponto)
		elif primeiramao == 2:
			bponto += ponto
			if bponto < 12:
				Globais.tocar_sfx("derrota_round")
			bot_ai.registrar_fim_mao(false, false)
			_definir_status("Bot venceu a mão! +%d ponto(s)." % ponto)
		else:
			Globais.tocar_sfx("empate_round")
			_definir_status("Mão empatada! Ninguém pontuou.")
		atualizar_placar()
		rodfim = true
		cabo()
		return


func cabo() -> void:
	rodfim = true
	_limpar_selecao_carta()
	_parar_pulso_truco()
	animando_distribuicao = false
	animando_jogada = false
	_efeito_truco_id += 1
	animando_truco = false
	_resetar_tremor()
	truco_pendente_jogador = false
	nivel_truco_proposto = 0
	bot_retomara_jogada_apos_truco = false
	decidindo_mao_de_onze = false
	mao_de_ferro = false
	atualizar_controles()

	if pponto >= 12 or bponto >= 12:
		fim_de_partida = true
		menu_pausa_aberto = false
		get_tree().paused = false
		if is_instance_valid(camada_pausa):
			camada_pausa.visible = false
		Globais.resetar_poderes()
		_definir_status("Você venceu a partida!" if pponto >= 12 else "O bot venceu a partida!")
		atualizar_controles()
		mostrar_tela_fim_partida(pponto >= 12)
		return

	var tex_seta: Texture2D = load("res://sprites/GUI/SetaProxRodada.png")
	botaoproxrodada = Button.new()
	botaoproxrodada.text = "PRÓXIMA MÃO"
	botaoproxrodada.icon = tex_seta
	botaoproxrodada.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	botaoproxrodada.expand_icon = true
	botaoproxrodada.add_theme_constant_override("h_separation", 18)
	botaoproxrodada.z_index = 12
	botaoproxrodada.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	botaoproxrodada.add_theme_color_override("font_color", Color.WHITE)
	botaoproxrodada.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.14, 0.44, 0.24, 0.96), Color(0.95, 0.78, 0.3, 0.98)))
	botaoproxrodada.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.20, 0.56, 0.30, 0.98), Color(1.0, 0.88, 0.42, 1.0)))
	botaoproxrodada.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.10, 0.32, 0.18, 0.98), Color(0.95, 0.78, 0.3, 0.98)))
	var layout_p: Dictionary = _obter_layout()
	botaoproxrodada.size = layout_p["size_prox"]
	botaoproxrodada.position = layout_p["pos_prox"]
	botaoproxrodada.add_theme_font_size_override("font_size", int(layout_p["font_prox"]))
	botaoproxrodada.tooltip_text = "Próxima mão"
	botaoproxrodada.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	botaoproxrodada.pressed.connect(proxrodada)

	add_child(botaoproxrodada)


func proxrodada() -> void:
	if not is_instance_valid(botaoproxrodada):
		return

	Globais.tocar_sfx("menu_select")
	rodada_id += 1
	botaoproxrodada.disabled = true
	botaoproxrodada.queue_free()
	botaoproxrodada = null

	Globais.resetar_poderes()
	_limpar_selecao_carta()
	_parar_pulso_truco()
	animando_poder = false
	animando_distribuicao = false
	animando_jogada = false
	_efeito_truco_id += 1
	animando_truco = false
	_resetar_tremor()
	bot_pensando = false
	aguard_bot = false
	_tempo_ocioso_jogador = 0.0
	carta_troca = null
	area_troca = null
	_definir_status("")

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
	bot_retomara_jogada_apos_truco = false
	decidindo_mao_de_onze = false
	mao_de_ferro = false

	areas_jogador_mao.clear()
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
	if rodfim or fim_de_partida or menu_pausa_aberto or animando_poder or animando_distribuicao or animando_jogada or animando_truco or bot_pensando or decidindo_mao_de_onze:
		return
	if not event is InputEventMouseButton:
		return
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if not vez_do_jogador:
		return
	if aguard_bot or Globais.arg_carta_bot or Globais.arg_revelar:
		return

	_tempo_ocioso_jogador = 0.0
	var carta: Carta = area.get_meta("carta")

	# Poder 1: aumentar valor da carta do jogador
	if Globais.arg_carta:
		_limpar_selecao_carta()
		var sprite_carta = area.get_meta("sprite") as Sprite2D
		if sprite_carta == null:
			return

		carta.valor += 1
		var tex_antigo: Texture2D = sprite_carta.texture

		Globais.arg_carta = false
		Globais.poder_us = true
		bot_ai.registrar_poder_jogador(Globais.poder_esc)
		animando_poder = true
		_definir_status("")
		atualizar_controles()

		var id_atual_poder: int = rodada_id
		if carta.valor > 14:
			Globais.tocar_sfx("poder_aumentar")
			var tween := animar_poder_carta(area, sprite_carta, tex_antigo, null)
			tween.finished.connect(func():
				if not is_inside_tree() or id_atual_poder != rodada_id:
					return
				animando_poder = false
				atualizar_controles()
				if not is_instance_valid(area):
					return
				adicionar_indicador_poder(area, "res://sprites/GUI/BotaoPoder/Poder_1.png")
			)
		else:
			Globais.tocar_sfx("poder_aumentar")
			var caminho_novo: String = obter_caminho_sprite_por_valor(carta.valor, carta.naipe)
			var tex_novo: Texture2D = load(caminho_novo) if caminho_novo != "" else null
			var tween := animar_poder_carta(area, sprite_carta, tex_antigo, tex_novo)
			tween.finished.connect(func():
				if not is_inside_tree() or id_atual_poder != rodada_id:
					return
				animando_poder = false
				atualizar_controles()
			)
		return

	# Poder 2: selecionar carta do jogador para trocar com o bot
	if Globais.arg_troca:
		_limpar_selecao_carta()
		carta_troca = carta
		area_troca = area
		aguard_bot = true
		Globais.arg_troca = false
		_definir_status("Toque em uma carta do bot p/ trocar (ou poder p/ cancelar).")
		atualizar_controles()
		return

	# Em dispositivos touch: 1º toque seleciona/eleva, 2º toque na mesma carta joga
	if Globais.eh_dispositivo_touch():
		if carta_selecionada_area != area:
			_selecionar_carta_jogador(area)
			return
		_limpar_selecao_carta()

	# Jogada normal (se houver truco pendente do bot, jogar uma carta aceita automaticamente)
	var aceitou_truco_ao_jogar: bool = false
	if truco_pendente_jogador:
		truco = nivel_truco_proposto
		ponto = 3 * truco
		ultimo_a_trucar = 2
		truco_pendente_jogador = false
		nivel_truco_proposto = 0
		bot_retomara_jogada_apos_truco = false
		aceitou_truco_ao_jogar = true
		_definir_status("Você aceitou! Rodada vale %d pontos." % ponto)

	area.set_meta("na_mao", false)
	area.set_meta("na_mesa", true)
	area.set_meta("vaza_idx", vaza_atual)
	area.set_meta("ordem_vaza", cartas_na_vaza + 1)
	area.input_pickable = false
	if mao_de_ferro:
		var sprite_jogada = area.get_meta("sprite") as Sprite2D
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
		if id_atual == rodada_id:
			animando_jogada = false
		return
	animando_jogada = false

	if cartas_na_vaza == 1:
		jogador_comecou_vaza = true
		agendar_jogada_bot(0.9, not aceitou_truco_ao_jogar)
	else:
		finalizar_vaza()


func _selecionar_carta_jogador(area: Area2D) -> void:
	if not is_instance_valid(area) or not area.get_meta("na_mao", false):
		return
	if is_instance_valid(carta_selecionada_area) and carta_selecionada_area != area:
		_restaurar_visual_carta(carta_selecionada_area)

	carta_selecionada_area = area
	Globais.tocar_sfx("menu_select", 0.0, -8.0)

	if area.has_meta("tween_hover"):
		var tween_anterior = area.get_meta("tween_hover")
		if tween_anterior is Tween and tween_anterior.is_valid():
			tween_anterior.kill()

	var y_base: float = float(area.get_meta("y_base", _obter_layout()["y_jogador"]))
	var y_alvo: float = y_base - 36.0
	area.z_index = 5
	var tween: Tween = area.create_tween()
	tween.set_parallel(true)
	tween.tween_property(area, "position:y", y_alvo, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(area, "scale", Vector2(1.08, 1.08), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	area.set_meta("tween_hover", tween)

	if is_instance_valid(painel_dica_carta) and is_instance_valid(label_dica_carta):
		label_dica_carta.text = "TOQUE P/ ACEITAR" if truco_pendente_jogador else "TOQUE P/ JOGAR"
		label_dica_carta.add_theme_font_size_override("font_size", 28 if Globais.eh_retrato() else 20)
		painel_dica_carta.reset_size()
		var tam_dica: Vector2 = painel_dica_carta.get_combined_minimum_size()
		painel_dica_carta.size = tam_dica
		var sprite_a := area.get_meta("sprite", null) as Sprite2D
		var half_h: float = 120.0
		if sprite_a != null and sprite_a.texture != null:
			half_h = (sprite_a.texture.get_size().y * sprite_a.scale.y * 1.08) * 0.5
		var vp: Vector2 = get_viewport_rect().size
		var dx: float = clampf(area.position.x - tam_dica.x * 0.5, 16.0, maxf(16.0, vp.x - tam_dica.x - 16.0))
		painel_dica_carta.position = Vector2(dx, maxf(16.0, y_alvo - half_h - tam_dica.y - 8.0))
		painel_dica_carta.visible = true

	_atualizar_destaque_alvos_poder()


func _restaurar_visual_carta(area: Area2D) -> void:
	if not is_instance_valid(area) or not area.get_meta("na_mao", false):
		return
	if area.has_meta("tween_hover"):
		var tween_anterior = area.get_meta("tween_hover")
		if tween_anterior is Tween and tween_anterior.is_valid():
			tween_anterior.kill()
	var y_base: float = float(area.get_meta("y_base", _obter_layout()["y_jogador"]))
	area.z_index = 0
	var tween: Tween = area.create_tween()
	tween.set_parallel(true)
	tween.tween_property(area, "position:y", y_base, 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(area, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	area.set_meta("tween_hover", tween)


func _limpar_selecao_carta() -> void:
	var anterior: Area2D = carta_selecionada_area
	carta_selecionada_area = null
	if is_instance_valid(painel_dica_carta):
		painel_dica_carta.visible = false
	if is_instance_valid(anterior) and anterior.get_meta("na_mao", false):
		_restaurar_visual_carta(anterior)
	_atualizar_destaque_alvos_poder()


func _on_carta_jogador_hover(area: Area2D, entrou: bool) -> void:
	if Globais.eh_dispositivo_touch():
		return
	if not is_instance_valid(area) or not area.get_meta("na_mao", false):
		return
	if entrou and (rodfim or fim_de_partida or menu_pausa_aberto or animando_distribuicao or animando_poder or animando_jogada):
		return

	if area.has_meta("tween_hover"):
		var tween_anterior = area.get_meta("tween_hover")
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

	Globais.tocar_sfx("carta_jogar", 0.04)

	if area.has_meta("tween_hover"):
		var tween_anterior = area.get_meta("tween_hover")
		if tween_anterior is Tween and tween_anterior.is_valid():
			tween_anterior.kill()
		area.remove_meta("tween_hover")
	area.scale = Vector2.ONE

	var tween: Tween = area.create_tween()
	tween.tween_property(area, "position", destino, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var sprite_area := area.get_meta("sprite", null) as Sprite2D
	var esc_mesa: Vector2 = _obter_layout()["escala_mesa"]
	if sprite_area != null:
		tween.parallel().tween_property(sprite_area, "scale", esc_mesa, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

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
	var carta: Carta = cartas_bot[idx]
	var area2: Area2D = areas_bot[idx]
	var sprite2: Sprite2D = sprites_bot[idx]
	area2.set_meta("na_mesa", true)
	area2.set_meta("vaza_idx", vaza_atual)
	area2.set_meta("ordem_vaza", cartas_na_vaza + 1)
	area2.input_pickable = false
	valor2 = carta.valor
	bot_ai.registrar_carta_bot(carta.valor)
	cartas_jogadas += 1
	cartas_na_vaza += 1
	sprite2.texture = load(_obter_caminho_sprite_carta_area(area2, carta))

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
		if id_atual == rodada_id:
			animando_jogada = false
		return
	animando_jogada = false

	if cartas_na_vaza == 1:
		jogador_comecou_vaza = false
		vez_do_jogador = true
		_definir_status("Sua vez de responder!")
		atualizar_controles()
	else:
		finalizar_vaza()


func bot_carta_clicada(
	_viewport: Node,
	event: InputEvent,
	_shape_idx: int,
	area_bot: Area2D
) -> void:
	if rodfim or fim_de_partida or menu_pausa_aberto or animando_poder or animando_distribuicao or animando_jogada or animando_truco or bot_pensando or decidindo_mao_de_onze or mao_de_ferro or truco_pendente_jogador or not vez_do_jogador:
		return
	if not aguard_bot and not Globais.arg_carta_bot and not Globais.arg_revelar:
		return
	if not event is InputEventMouseButton:
		return
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return

	_tempo_ocioso_jogador = 0.0
	var carta_bot: Carta = area_bot.get_meta("carta")

	# Poder 4: revelar carta do bot
	if Globais.arg_revelar:
		var indice_revelar: int = cartas_bot.find(carta_bot)
		if indice_revelar == -1:
			return
		sprites_bot[indice_revelar].texture = load(_obter_caminho_sprite_carta_area(area_bot, carta_bot))
		Globais.tocar_sfx("poder_ver_carta")
		Globais.arg_revelar = false
		Globais.poder_us = true
		bot_ai.registrar_poder_jogador(Globais.poder_esc)
		_definir_status("")
		atualizar_controles()
		return

	# Poder 3: diminuir valor da carta do bot
	if Globais.arg_carta_bot:
		if not cartas_bot.has(carta_bot):
			return
		var sprite_bot = area_bot.get_meta("sprite") as Sprite2D
		if sprite_bot == null:
			return

		carta_bot.valor = maxi(carta_bot.valor - 1, 0)
		var caminho_novo_bot: String = obter_caminho_sprite_por_valor(carta_bot.valor, carta_bot.naipe)
		if caminho_novo_bot != "":
			area_bot.set_meta("caminho_sprite_atual", caminho_novo_bot)

		Globais.arg_carta_bot = false
		Globais.poder_us = true
		bot_ai.registrar_poder_jogador(Globais.poder_esc)
		animando_poder = true
		_definir_status("")
		atualizar_controles()

		Globais.tocar_sfx("poder_diminuir")
		var id_atual_poder3: int = rodada_id
		var tween := animar_poder_carta(area_bot, sprite_bot, sprite_bot.texture, null)
		tween.finished.connect(func():
			if not is_inside_tree() or id_atual_poder3 != rodada_id:
				return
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

	var sprite_troca = area_troca.get_meta("sprite") as Sprite2D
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

	var recebeu_carta_melhor: bool = carta_bot.valor > carta_troca.valor

	aguard_bot = false
	carta_troca = null
	area_troca = null
	Globais.poder_us = true
	if recebeu_carta_melhor:
		Globais.tocar_sfx("poder_trocar_positivo")
	else:
		Globais.tocar_sfx("poder_trocar_negativo")
	bot_ai.registrar_poder_jogador(Globais.poder_esc)
	_definir_status("")
	atualizar_controles()


func trucar() -> void:
	if not pode_jogador_trucar():
		return
	_limpar_selecao_carta()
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
	var id_atual: int = rodada_id
	bot_ai.registrar_truco_jogador()
	bot_pensando = true
	_definir_status("Você pediu %s! Bot pensando..." % obter_nome_nivel_truco(proximo_nivel))
	atualizar_controles()

	await executar_efeito_truco(proximo_nivel, id_atual)
	if not is_inside_tree() or rodfim or id_atual != rodada_id:
		if id_atual == rodada_id:
			bot_pensando = false
		return

	await get_tree().create_timer(randf_range(0.25, 0.55), false).timeout
	if not is_inside_tree() or rodfim or id_atual != rodada_id:
		if id_atual == rodada_id:
			bot_pensando = false
		return
	bot_pensando = false

	var decisao: String = bot_ai.decidir_resposta_truco(cartas_bot, montar_estado_ia(), proximo_nivel)
	if decisao == "aumentar" and proximo_nivel >= 4:
		decisao = "aceitar"

	match decisao:
		"correr":
			pponto += ponto
			atualizar_placar()
			if pponto < 12:
				Globais.tocar_sfx("vitoria_round")
			bot_ai.registrar_fim_mao(true, true)
			_definir_status("Bot correu! Você ganhou %d ponto(s)." % ponto)
			cabo()
		"aceitar":
			truco = proximo_nivel
			ponto = 3 * truco
			ultimo_a_trucar = 1
			_definir_status("Bot aceitou! Rodada vale %d pontos." % ponto)
			atualizar_controles()
			if bot_retomara_jogada_apos_truco:
				bot_retomara_jogada_apos_truco = false
				agendar_jogada_bot(0.75, false)
		"aumentar":
			truco = proximo_nivel
			ponto = 3 * truco
			truco_pendente_jogador = true
			nivel_truco_proposto = proximo_nivel + 1
			_definir_status(_texto_pedido_truco_bot(nivel_truco_proposto))
			executar_efeito_truco(nivel_truco_proposto, id_atual)


func bot_pedir_truco(proximo_nivel: int) -> void:
	truco_pendente_jogador = true
	nivel_truco_proposto = proximo_nivel
	bot_retomara_jogada_apos_truco = true
	_definir_status(_texto_pedido_truco_bot(proximo_nivel))
	executar_efeito_truco(proximo_nivel, rodada_id)


func tocar_sfx_truco(nivel: int) -> float:
	var chave_voz: String
	match nivel:
		1:
			chave_voz = "truco"
		2:
			chave_voz = "seis"
		3:
			chave_voz = "nove"
		_:
			chave_voz = "doze"

	var player_voz: AudioStreamPlayer = Globais.tocar_sfx(chave_voz)
	var player_trovao: AudioStreamPlayer = Globais.tocar_sfx("trovao", 0.0, -4.0)

	var dur_voz: float = 0.0
	if player_voz != null and player_voz.stream != null:
		var inicio_voz: float = float(player_voz.get_meta("inicio_seg", 0.0))
		dur_voz = maxf(player_voz.stream.get_length() - inicio_voz, 0.0) / maxf(player_voz.pitch_scale, 0.01)

	var dur_trovao: float = 0.0
	if player_trovao != null and player_trovao.stream != null:
		var inicio_trovao: float = float(player_trovao.get_meta("inicio_seg", 0.0))
		dur_trovao = maxf(player_trovao.stream.get_length() - inicio_trovao, 0.0) / maxf(player_trovao.pitch_scale, 0.01)

	return maxf(dur_voz, dur_trovao)


func executar_efeito_truco(nivel: int, id_rodada: int) -> void:
	_efeito_truco_id += 1
	var meu_efeito_id: int = _efeito_truco_id
	animando_truco = true
	atualizar_controles()

	var dur_tremor: float = animar_tremor_truco(nivel)
	var dur_sfx: float = tocar_sfx_truco(nivel)
	var duracao_total: float = maxf(dur_tremor, dur_sfx)

	if duracao_total > 0.0:
		await get_tree().create_timer(duracao_total, false).timeout

	if not is_inside_tree() or meu_efeito_id != _efeito_truco_id or id_rodada != rodada_id:
		return

	animando_truco = false
	atualizar_controles()


func animar_tremor_truco(nivel: int) -> float:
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
	tween_tremor.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	for i in range(passos):
		var fator: float = 1.0 - (float(i) / float(passos))
		var angulo: float = randf() * TAU
		var deslocamento := Vector2(cos(angulo), sin(angulo)) * (amplitude * fator)
		tween_tremor.tween_property(self, "position", deslocamento, duracao_passo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween_tremor.tween_property(self, "position", Vector2.ZERO, duracao_passo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return float(passos + 1) * duracao_passo


func _texto_pedido_truco_bot(nivel: int) -> String:
	var sufixo: String = "Aceite, aumente ou corra!" if nivel < 4 else "Aceite ou corra!"
	return "Bot pediu %s (%d pts)! %s" % [obter_nome_nivel_truco(nivel), 3 * nivel, sufixo]


func aceitar_truco_bot() -> void:
	if not truco_pendente_jogador or rodfim or fim_de_partida or menu_pausa_aberto or bot_pensando or animando_poder or animando_distribuicao or animando_jogada:
		return

	_tempo_ocioso_jogador = 0.0
	_limpar_selecao_carta()
	Globais.tocar_sfx("menu_select")
	truco = nivel_truco_proposto
	ponto = 3 * truco
	ultimo_a_trucar = 2
	truco_pendente_jogador = false
	nivel_truco_proposto = 0
	_definir_status("Você aceitou! Rodada vale %d pontos." % ponto)
	atualizar_controles()

	if bot_retomara_jogada_apos_truco:
		bot_retomara_jogada_apos_truco = false
		agendar_jogada_bot(0.75, false)


func aceitar_mao_de_onze() -> void:
	if not decidindo_mao_de_onze or rodfim or fim_de_partida or menu_pausa_aberto or bot_pensando or animando_distribuicao or animando_jogada:
		return

	_tempo_ocioso_jogador = 0.0
	Globais.tocar_sfx("menu_select")
	decidindo_mao_de_onze = false
	ponto = 3
	atualizar_controles()

	if vez_do_jogador:
		_definir_status("Mão de Onze aceita (3 pts)! Você começa esta mão!")
	else:
		_definir_status("Mão de Onze aceita (3 pts)! O bot começa esta mão!")
		agendar_jogada_bot(1.0, false)


func correr_mao_de_onze() -> void:
	if not decidindo_mao_de_onze or rodfim or fim_de_partida or menu_pausa_aberto or bot_pensando or animando_distribuicao or animando_jogada:
		return

	decidindo_mao_de_onze = false
	ponto = 1
	bponto += 1
	atualizar_placar()
	if bponto < 12:
		Globais.tocar_sfx("derrota_round")
	bot_ai.registrar_fim_mao(false, true)
	_definir_status("Você correu da Mão de Onze! Bot ganhou 1 ponto.")
	cabo()


func processar_mao_de_onze_bot() -> void:
	bot_pensando = true
	atualizar_controles()
	_definir_status("Mão de Onze do bot! Bot avaliando as cartas...")

	var id_atual: int = rodada_id
	await get_tree().create_timer(randf_range(0.9, 1.3), false).timeout
	if not is_inside_tree() or rodfim or id_atual != rodada_id:
		if id_atual == rodada_id:
			bot_pensando = false
		return
	bot_pensando = false

	var jogar: bool = bot_ai.decidir_mao_de_onze(cartas_bot, montar_estado_ia())
	if jogar:
		ponto = 3
		atualizar_controles()
		if vez_do_jogador:
			_definir_status("Mão de Onze do bot (3 pts)! Ele aceitou jogar — sua vez!")
		else:
			_definir_status("Mão de Onze do bot (3 pts)! Ele aceitou jogar — o bot começa!")
			agendar_jogada_bot(1.0, false)
	else:
		ponto = 1
		pponto += 1
		atualizar_placar()
		if pponto < 12:
			Globais.tocar_sfx("vitoria_round")
		bot_ai.registrar_fim_mao(true, true)
		_definir_status("Bot correu da Mão de Onze! Você ganhou 1 ponto.")
		cabo()


func revelar_cartas_bot() -> void:
	var tex_verso: Texture2D = load("res://sprites/cartas/Verso.png")
	for i in range(cartas_bot.size()):
		if i < areas_bot.size() and is_instance_valid(areas_bot[i]):
			areas_bot[i].input_pickable = false
		if i >= sprites_bot.size() or not is_instance_valid(sprites_bot[i]):
			continue

		var sprite_bot = sprites_bot[i]
		if sprite_bot.texture != tex_verso:
			continue

		var carta_bot = cartas_bot[i]
		var area_bot_atual: Area2D = areas_bot[i] if i < areas_bot.size() else null
		var tex_frente: Texture2D = load(_obter_caminho_sprite_carta_area(area_bot_atual, carta_bot))
		var escala_x: float = sprite_bot.scale.x
		var tween_virar = sprite_bot.create_tween()
		tween_virar.tween_property(sprite_bot, "scale:x", 0.0, 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween_virar.tween_callback(func():
			if is_instance_valid(sprite_bot):
				sprite_bot.texture = tex_frente
		)
		tween_virar.tween_property(sprite_bot, "scale:x", escala_x, 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func bot_perderia_mao(bot_lidera_se_vaza_vazia: bool) -> bool:
	var vals_p: Array[int] = []
	for carta in Globais.maoP:
		vals_p.append(carta.valor)

	var vals_b: Array[int] = []
	for carta in cartas_bot:
		vals_b.append(carta.valor)

	var vez_p: bool = (not jogador_comecou_vaza) if cartas_na_vaza == 1 else (not bot_lidera_se_vaza_vazia)
	return _simular_mao(vals_p, vals_b, W, L, E, primeiramao, cartas_na_vaza, valor, valor2, vez_p) > 0


func _simular_mao(
	vals_p: Array[int],
	vals_b: Array[int],
	w_p: int,
	l_p: int,
	e_p: int,
	prim: int,
	na_vaza: int,
	val_p: int,
	val_b: int,
	vez_p: bool
) -> int:
	if na_vaza == 0:
		if w_p >= 2:
			return 1
		if l_p >= 2:
			return -1
		var vazas: int = w_p + l_p + e_p
		if vazas == 2 and e_p == 1:
			return 1 if w_p > l_p else -1
		if vazas >= 3:
			if w_p > l_p:
				return 1
			if l_p > w_p:
				return -1
			if prim == 1:
				return 1
			if prim == 2:
				return -1
			return 0
		if vals_p.is_empty() and vals_b.is_empty():
			return 0

	if vez_p:
		if vals_p.is_empty():
			return 0
		var melhor: int = -1
		for i in range(vals_p.size()):
			var vp: int = vals_p[i]
			var prox_p: Array[int] = vals_p.duplicate()
			prox_p.remove_at(i)

			var res: int
			if na_vaza == 0:
				res = _simular_mao(prox_p, vals_b, w_p, l_p, e_p, prim, 1, vp, 0, false)
			else:
				var vazas: int = w_p + l_p + e_p
				var nw: int = w_p
				var nl: int = l_p
				var ne: int = e_p
				var nprim: int = prim
				var nvez: bool
				if vp > val_b:
					nw += 1
					if vazas == 0 and prim == 0:
						nprim = 1
					nvez = true
				elif val_b > vp:
					nl += 1
					if vazas == 0 and prim == 0:
						nprim = 2
					nvez = false
				else:
					ne += 1
					nvez = false
				res = _simular_mao(prox_p, vals_b, nw, nl, ne, nprim, 0, 0, 0, nvez)

			if res > melhor:
				melhor = res
			if melhor == 1:
				break
		return melhor
	else:
		if vals_b.is_empty():
			return 0
		var melhor: int = 1
		for i in range(vals_b.size()):
			var vb: int = vals_b[i]
			var prox_b: Array[int] = vals_b.duplicate()
			prox_b.remove_at(i)

			var res: int
			if na_vaza == 0:
				res = _simular_mao(vals_p, prox_b, w_p, l_p, e_p, prim, 1, 0, vb, true)
			else:
				var vazas: int = w_p + l_p + e_p
				var nw: int = w_p
				var nl: int = l_p
				var ne: int = e_p
				var nprim: int = prim
				var nvez: bool
				if val_p > vb:
					nw += 1
					if vazas == 0 and prim == 0:
						nprim = 1
					nvez = true
				elif vb > val_p:
					nl += 1
					if vazas == 0 and prim == 0:
						nprim = 2
					nvez = false
				else:
					ne += 1
					nvez = true
				res = _simular_mao(vals_p, prox_b, nw, nl, ne, nprim, 0, 0, 0, nvez)

			if res < melhor:
				melhor = res
			if melhor == -1:
				break
		return melhor


func correr() -> void:
	if not pode_jogador_correr():
		return

	var bot_lidera: bool = bot_retomara_jogada_apos_truco
	var caiu_no_blefe: bool = bot_perderia_mao(bot_lidera)

	rodfim = true
	_limpar_selecao_carta()
	Globais.cancelar_poder()
	aguard_bot = false
	carta_troca = null
	area_troca = null
	truco_pendente_jogador = false
	nivel_truco_proposto = 0
	bot_retomara_jogada_apos_truco = false
	decidindo_mao_de_onze = false
	mao_de_ferro = false

	bponto += ponto
	atualizar_placar()
	bot_ai.registrar_fim_mao(false, true)
	atualizar_controles()
	revelar_cartas_bot()

	if caiu_no_blefe:
		Globais.tocar_sfx("som_pato")
		_definir_status("Você caiu no blefe! Bot ganhou %d ponto(s)." % ponto)
	else:
		if bponto < 12:
			Globais.tocar_sfx("derrota_round")
		_definir_status("Você correu! Bot ganhou %d ponto(s)." % ponto)

	if bponto >= 12:
		var id_atual: int = rodada_id
		await get_tree().create_timer(1.2, false).timeout
		if not is_inside_tree() or id_atual != rodada_id:
			return

	cabo()

#endregion


#region Poderes e Animações

func usar_poder() -> void:
	if rodfim or fim_de_partida or menu_pausa_aberto or animando_poder or animando_distribuicao or animando_jogada or bot_pensando or decidindo_mao_de_onze or mao_de_ferro or truco_pendente_jogador or not vez_do_jogador or Globais.poder_us:
		return
	if Globais.poder_esc in [2, 3, 4] and cartas_bot.is_empty():
		return

	_tempo_ocioso_jogador = 0.0
	_limpar_selecao_carta()
	if Globais.poder_ativo() or aguard_bot:
		Globais.tocar_sfx("menu_back")
		Globais.cancelar_poder()
		aguard_bot = false
		carta_troca = null
		area_troca = null
		_definir_status("")
		atualizar_controles()
		return

	Globais.tocar_sfx("menu_select")
	Globais.poder()
	match Globais.poder_esc:
		1:
			_definir_status("Toque em uma carta sua (+1) ou no poder p/ cancelar.")
		2:
			_definir_status("Toque em uma carta sua p/ trocar (ou poder p/ cancelar).")
		3:
			_definir_status("Toque em uma carta do bot (-1) ou no poder p/ cancelar.")
		4:
			_definir_status("Toque em uma carta do bot p/ espiar (ou poder p/ cancelar).")
	atualizar_controles()


func atualizar_visual_botao_poder() -> void:
	if not is_instance_valid(BotaoPoder):
		return

	var sem_alvo_bot: bool = Globais.poder_esc in [2, 3, 4] and cartas_bot.is_empty()
	var ativo: bool = Globais.poder_ativo() or aguard_bot
	if Globais.poder_esc not in [1, 2, 3, 4] or rodfim or fim_de_partida or menu_pausa_aberto or animando_poder or animando_distribuicao or animando_jogada or Globais.poder_us or bot_pensando or decidindo_mao_de_onze or mao_de_ferro or truco_pendente_jogador or not vez_do_jogador or sem_alvo_bot:
		BotaoPoder.disabled = true
		BotaoPoder.modulate = Color(0.45, 0.45, 0.45, 0.6)
	elif ativo:
		BotaoPoder.disabled = false
		BotaoPoder.modulate = Color(1.0, 0.9, 0.35, 1.0)
	else:
		BotaoPoder.disabled = false
		BotaoPoder.modulate = Color.WHITE

	if is_instance_valid(label_poder):
		if Globais.poder_us:
			label_poder.text = "USADO"
			label_poder.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8, 0.8))
		elif ativo:
			label_poder.text = "CANCELAR"
			label_poder.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32, 1.0))
		else:
			var nome_poder: String = "PODER"
			match Globais.poder_esc:
				1: nome_poder = "AUMENTAR +1"
				2: nome_poder = "TROCAR"
				3: nome_poder = "DIMINUIR -1"
				4: nome_poder = "ESPIAR"
			label_poder.text = nome_poder
			label_poder.add_theme_color_override("font_color", Color.WHITE if not BotaoPoder.disabled else Color(0.75, 0.75, 0.8, 0.8))


func _posicionar_indicador_poder(area: Area2D, indicador: Sprite2D) -> void:
	if not is_instance_valid(area) or not is_instance_valid(indicador) or indicador.texture == null:
		return
	var sprite_carta := area.get_meta("sprite", null) as Sprite2D
	var card_size := Vector2(180.0, 260.0)
	if sprite_carta != null and sprite_carta.texture != null:
		card_size = sprite_carta.texture.get_size() * sprite_carta.scale
	var largura_visivel: float = float(indicador.get_meta("largura_visivel", indicador.texture.get_size().x))
	if largura_visivel > 0.0:
		var alvo_diam: float = clampf(card_size.x * 0.30, 36.0, 74.0)
		var fator: float = alvo_diam / largura_visivel
		indicador.scale = Vector2(fator, fator)
	indicador.position = Vector2.ZERO


func adicionar_indicador_poder(area: Area2D, caminho_icone: String) -> void:
	var indicador := Sprite2D.new()
	if ResourceLoader.exists(caminho_icone):
		indicador.texture = load(caminho_icone)
	else:
		indicador.texture = load("res://sprites/PlaceHolders/Butao.png")

	var tex_size: Vector2 = indicador.texture.get_size()
	var largura_visivel: float = tex_size.x
	var img = indicador.texture.get_image()
	if img != null:
		if img.is_compressed():
			img.decompress()
		var used_rect: Rect2i = img.get_used_rect()
		if used_rect.size.x > 0:
			largura_visivel = float(used_rect.size.x)
			var centro_usado: Vector2 = Vector2(used_rect.position) + Vector2(used_rect.size) * 0.5
			indicador.offset = (tex_size * 0.5) - centro_usado

	indicador.set_meta("largura_visivel", largura_visivel)
	indicador.z_index = 2
	area.add_child(indicador)
	area.set_meta("indicador_poder", indicador)
	_posicionar_indicador_poder(area, indicador)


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


func _obter_caminho_sprite_carta_area(area: Area2D, carta: Carta) -> String:
	if is_instance_valid(area) and area.has_meta("caminho_sprite_atual"):
		var caminho_custom: String = str(area.get_meta("caminho_sprite_atual"))
		if caminho_custom != "":
			return caminho_custom
	return "res://sprites/cartas/" + carta.num + "_" + carta.naipe + ".png"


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
