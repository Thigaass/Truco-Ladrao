extends Control

var btn_como_jogar: TextureButton
var btn_config: TextureButton
var overlay_como_jogar: ColorRect
var overlay_config: ColorRect
var titulo_como_jogar: Label
var corpo_como_jogar: Label
var img_manilhas_como_jogar: TextureRect
var btn_fechar_como_jogar: Button
var titulo_config: Label
var lbl_vol_musica_titulo: Label
var lbl_vol_sfx_titulo: Label
var btn_fechar_config: Button
var scroll_como_jogar: ScrollContainer
var scroll_config: ScrollContainer
var vbox_como_jogar: VBoxContainer
var vbox_config: VBoxContainer
var painel_como_jogar: PanelContainer
var painel_config: PanelContainer
var slider_volume: HSlider
var label_volume: Label
var check_mudo: CheckButton
var slider_volume_sfx: HSlider
var label_volume_sfx: Label
var check_mudo_sfx: CheckButton
var check_tela_cheia: CheckButton
var _saindo: bool = false


func _ready() -> void:
	Globais.configurar_fundo_cenario($Fundo as TextureRect)
	$Panel/Jogar.pressed.connect(jogar)
	$Panel/Sair.pressed.connect(sair)
	_aplicar_feedback_botao($Panel/Jogar)
	_aplicar_feedback_botao($Panel/Sair)

	if Globais.eh_web():
		$Panel/Sair.visible = false

	criar_botoes_extras()
	criar_overlay_como_jogar()
	criar_overlay_config()

	get_viewport().size_changed.connect(reorganizar_layout)
	Globais.orientacao_mudou.connect(_on_orientacao_mudou)
	reorganizar_layout()


func _exit_tree() -> void:
	if Globais.orientacao_mudou.is_connected(_on_orientacao_mudou):
		Globais.orientacao_mudou.disconnect(_on_orientacao_mudou)


func _on_orientacao_mudou(_retrato: bool) -> void:
	reorganizar_layout()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if is_instance_valid(overlay_como_jogar) and overlay_como_jogar.visible:
			Globais.tocar_sfx("menu_back")
			overlay_como_jogar.visible = false
			get_viewport().set_input_as_handled()
		elif is_instance_valid(overlay_config) and overlay_config.visible:
			Globais.tocar_sfx("menu_back")
			overlay_config.visible = false
			get_viewport().set_input_as_handled()


func criar_botoes_extras() -> void:
	var tex_como_jogar: Texture2D = load("res://sprites/GUI/BotaoMenu/BotaoComoJogar.png")
	var tex_config: Texture2D = load("res://sprites/GUI/BotaoMenu/BotaoConfig.png")

	btn_como_jogar = _criar_botao_menu("Como Jogar", tex_como_jogar, -470.0, -130.0, -170.0, -30.0)
	btn_como_jogar.pressed.connect(func():
		Globais.tocar_sfx("menu_select")
		if is_instance_valid(overlay_config):
			overlay_config.visible = false
		if is_instance_valid(overlay_como_jogar):
			overlay_como_jogar.visible = true
	)
	$Panel.add_child(btn_como_jogar)

	btn_config = _criar_botao_menu("Configurações", tex_config, 170.0, -130.0, 470.0, -30.0)
	btn_config.pressed.connect(abrir_config)
	$Panel.add_child(btn_config)


func reorganizar_layout() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var retrato: bool = Globais.eh_retrato()
	var is_touch: bool = Globais.eh_dispositivo_touch()
	var modo_mobile: bool = retrato or is_touch
	var titulo := $Panel/Titulo as TextureRect
	var btn_jogar := $Panel/Jogar as TextureButton
	var btn_sair := $Panel/Sair as TextureButton
	var mostrar_sair: bool = not Globais.eh_web()

	if retrato:
		var larg_titulo: float = minf(920.0, vp.x - 80.0)
		var alt_titulo: float = minf(larg_titulo * (332.0 / 548.0), vp.y * 0.28)
		var meia_larg_titulo: float = larg_titulo * 0.5
		var meia_alt_titulo: float = alt_titulo * 0.5
		var cy_titulo: float = clampf(vp.y * 0.25, meia_alt_titulo + 48.0, vp.y * 0.30)
		if is_instance_valid(titulo):
			titulo.anchor_top = 0.0
			titulo.anchor_bottom = 0.0
			titulo.offset_left = -meia_larg_titulo
			titulo.offset_top = cy_titulo - meia_alt_titulo
			titulo.offset_right = meia_larg_titulo
			titulo.offset_bottom = cy_titulo + meia_alt_titulo

		var titulo_bottom: float = cy_titulo + meia_alt_titulo
		var botoes_info: Array[Dictionary] = [
			{"btn": btn_jogar, "w": minf(540.0, vp.x - 120.0), "h": 160.0},
			{"btn": btn_como_jogar, "w": minf(480.0, vp.x - 160.0), "h": 140.0},
			{"btn": btn_config, "w": minf(480.0, vp.x - 160.0), "h": 140.0},
		]
		if mostrar_sair:
			botoes_info.append({"btn": btn_sair, "w": minf(440.0, vp.x - 200.0), "h": 120.0})
		elif is_instance_valid(btn_sair):
			btn_sair.visible = false

		var y_inicio: float = maxf(titulo_bottom + 72.0, vp.y * 0.54)
		var y_fim: float = vp.y - 64.0
		var alt_total_btns: float = 0.0
		for info in botoes_info:
			alt_total_btns += float(info["h"])
		var qtd_gaps: int = maxi(1, botoes_info.size() - 1)
		var espaco_disp: float = maxf(0.0, y_fim - y_inicio - alt_total_btns)
		var gap: float = clampf(espaco_disp / float(qtd_gaps), 18.0, 48.0)
		var bloco_h: float = alt_total_btns + gap * float(botoes_info.size() - 1)
		var y_cursor: float = y_inicio + maxf(0.0, (y_fim - y_inicio - bloco_h) * 0.35)
		if y_cursor + bloco_h > y_fim:
			y_cursor = maxf(titulo_bottom + 24.0, y_fim - bloco_h)

		for info in botoes_info:
			var b: TextureButton = info["btn"]
			var bw: float = float(info["w"])
			var bh: float = float(info["h"])
			if is_instance_valid(b):
				b.visible = true
				b.anchor_top = 0.0
				b.anchor_bottom = 0.0
				b.offset_left = -bw * 0.5
				b.offset_top = y_cursor
				b.offset_right = bw * 0.5
				b.offset_bottom = y_cursor + bh
			y_cursor += bh + gap
	else:
		if is_instance_valid(titulo):
			titulo.anchor_top = 0.43
			titulo.anchor_bottom = 0.43
			titulo.offset_left = -430.0
			titulo.offset_top = -200.0
			titulo.offset_right = 430.0
			titulo.offset_bottom = 200.0

		if is_touch:
			if is_instance_valid(btn_jogar):
				btn_jogar.anchor_top = 0.9
				btn_jogar.anchor_bottom = 0.9
				btn_jogar.offset_left = -170.0
				btn_jogar.offset_top = -148.0
				btn_jogar.offset_right = 170.0
				btn_jogar.offset_bottom = -36.0

			if is_instance_valid(btn_como_jogar):
				btn_como_jogar.anchor_top = 0.9
				btn_como_jogar.anchor_bottom = 0.9
				btn_como_jogar.offset_left = -520.0
				btn_como_jogar.offset_top = -148.0
				btn_como_jogar.offset_right = -180.0
				btn_como_jogar.offset_bottom = -36.0

			if is_instance_valid(btn_config):
				btn_config.anchor_top = 0.9
				btn_config.anchor_bottom = 0.9
				btn_config.offset_left = 180.0
				btn_config.offset_top = -148.0
				btn_config.offset_right = 520.0
				btn_config.offset_bottom = -36.0

			if is_instance_valid(btn_sair):
				btn_sair.visible = mostrar_sair
				btn_sair.anchor_top = 0.9
				btn_sair.anchor_bottom = 0.9
				btn_sair.offset_left = -160.0
				btn_sair.offset_top = -20.0
				btn_sair.offset_right = 160.0
				btn_sair.offset_bottom = 84.0
		else:
			if is_instance_valid(btn_jogar):
				btn_jogar.anchor_top = 0.9
				btn_jogar.anchor_bottom = 0.9
				btn_jogar.offset_left = -150.0
				btn_jogar.offset_top = -130.0
				btn_jogar.offset_right = 150.0
				btn_jogar.offset_bottom = -30.0

			if is_instance_valid(btn_como_jogar):
				btn_como_jogar.anchor_top = 0.9
				btn_como_jogar.anchor_bottom = 0.9
				btn_como_jogar.offset_left = -470.0
				btn_como_jogar.offset_top = -130.0
				btn_como_jogar.offset_right = -170.0
				btn_como_jogar.offset_bottom = -30.0

			if is_instance_valid(btn_config):
				btn_config.anchor_top = 0.9
				btn_config.anchor_bottom = 0.9
				btn_config.offset_left = 170.0
				btn_config.offset_top = -130.0
				btn_config.offset_right = 470.0
				btn_config.offset_bottom = -30.0

			if is_instance_valid(btn_sair):
				btn_sair.visible = mostrar_sair
				btn_sair.anchor_top = 0.9
				btn_sair.anchor_bottom = 0.9
				btn_sair.offset_left = -150.0
				btn_sair.offset_top = -14.0
				btn_sair.offset_right = 150.0
				btn_sair.offset_bottom = 86.0

	var larg_modal: float = minf(920.0, maxf(vp.x - 88.0, 320.0)) if retrato else minf(780.0, maxf(vp.x - 140.0, 320.0))
	var alt_max_scroll: float = maxf(vp.y - (120.0 if retrato else 140.0), 260.0)
	var f_titulo: int = 48 if retrato else (36 if is_touch else 32)
	var f_corpo: int = 36 if retrato else (24 if is_touch else 20)
	var f_ctrl: int = 36 if retrato else (26 if is_touch else 22)
	var f_fechar: int = 36 if retrato else (26 if is_touch else 22)
	var tam_fechar: Vector2 = Vector2(360.0, 92.0) if retrato else (Vector2(260.0, 64.0) if is_touch else Vector2(220.0, 48.0))

	if is_instance_valid(titulo_como_jogar):
		titulo_como_jogar.add_theme_font_size_override("font_size", f_titulo)
	if is_instance_valid(corpo_como_jogar):
		corpo_como_jogar.custom_minimum_size = Vector2(larg_modal - 24.0, 0.0)
		corpo_como_jogar.add_theme_font_size_override("font_size", f_corpo)
	if is_instance_valid(img_manilhas_como_jogar):
		var w_man: float = minf(560.0 if retrato else 360.0, larg_modal - 40.0)
		img_manilhas_como_jogar.custom_minimum_size = Vector2(w_man, w_man * (79.0 / 125.0))
	if is_instance_valid(btn_fechar_como_jogar):
		btn_fechar_como_jogar.custom_minimum_size = tam_fechar
		btn_fechar_como_jogar.add_theme_font_size_override("font_size", f_fechar)
	if is_instance_valid(scroll_como_jogar):
		var alt_cj: float = 1480.0 if retrato else 820.0
		if is_instance_valid(vbox_como_jogar):
			var min_cj: float = vbox_como_jogar.get_combined_minimum_size().y + 12.0
			if min_cj > 12.0:
				alt_cj = maxf(min_cj, 360.0)
		scroll_como_jogar.custom_minimum_size = Vector2(larg_modal, minf(alt_max_scroll, alt_cj))

	var larg_config: float = minf(900.0, maxf(vp.x - 88.0, 320.0)) if retrato else minf(680.0, maxf(vp.x - 140.0, 320.0))
	if is_instance_valid(titulo_config):
		titulo_config.add_theme_font_size_override("font_size", f_titulo)
	if is_instance_valid(lbl_vol_musica_titulo):
		lbl_vol_musica_titulo.add_theme_font_size_override("font_size", f_ctrl)
	if is_instance_valid(label_volume):
		label_volume.add_theme_font_size_override("font_size", f_ctrl)
	if is_instance_valid(lbl_vol_sfx_titulo):
		lbl_vol_sfx_titulo.add_theme_font_size_override("font_size", f_ctrl)
	if is_instance_valid(label_volume_sfx):
		label_volume_sfx.add_theme_font_size_override("font_size", f_ctrl)
	if is_instance_valid(slider_volume):
		Globais.estilizar_slider(slider_volume, modo_mobile)
	if is_instance_valid(slider_volume_sfx):
		Globais.estilizar_slider(slider_volume_sfx, modo_mobile)
	if is_instance_valid(check_mudo):
		check_mudo.add_theme_font_size_override("font_size", f_ctrl)
		Globais.estilizar_switch(check_mudo, modo_mobile)
	if is_instance_valid(check_mudo_sfx):
		check_mudo_sfx.add_theme_font_size_override("font_size", f_ctrl)
		Globais.estilizar_switch(check_mudo_sfx, modo_mobile)
	if is_instance_valid(check_tela_cheia):
		check_tela_cheia.add_theme_font_size_override("font_size", f_ctrl)
		Globais.estilizar_switch(check_tela_cheia, modo_mobile)
	if is_instance_valid(btn_fechar_config):
		btn_fechar_config.custom_minimum_size = tam_fechar
		btn_fechar_config.add_theme_font_size_override("font_size", f_fechar)
	if is_instance_valid(scroll_config):
		var alt_cfg: float = 1120.0 if retrato else 680.0
		if is_instance_valid(vbox_config):
			var min_cfg: float = vbox_config.get_combined_minimum_size().y + 12.0
			if min_cfg > 12.0:
				alt_cfg = maxf(min_cfg, 320.0)
		scroll_config.custom_minimum_size = Vector2(larg_config, minf(alt_max_scroll, alt_cfg))

	if is_instance_valid(painel_como_jogar):
		painel_como_jogar.reset_size()
	if is_instance_valid(painel_config):
		painel_config.reset_size()


func _criar_botao_menu(
	texto: String,
	textura: Texture2D,
	left: float,
	top: float,
	right: float,
	bottom: float
) -> TextureButton:
	var btn := TextureButton.new()
	btn.anchor_left = 0.5
	btn.anchor_top = 0.9
	btn.anchor_right = 0.5
	btn.anchor_bottom = 0.9
	btn.offset_left = left
	btn.offset_top = top
	btn.offset_right = right
	btn.offset_bottom = bottom
	btn.grow_horizontal = Control.GROW_DIRECTION_BOTH
	btn.grow_vertical = Control.GROW_DIRECTION_BOTH
	btn.texture_normal = textura
	btn.texture_hover = textura
	btn.texture_pressed = textura
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.tooltip_text = texto
	_aplicar_feedback_botao(btn)
	return btn


func _aplicar_feedback_botao(btn: TextureButton) -> void:
	if btn == null:
		return
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.mouse_entered.connect(func():
		btn.self_modulate = Color(1.18, 1.18, 1.18, 1.0)
	)
	btn.mouse_exited.connect(func():
		btn.self_modulate = Color.WHITE
	)
	btn.button_down.connect(func():
		btn.self_modulate = Color(0.82, 0.82, 0.82, 1.0)
	)
	btn.button_up.connect(func():
		btn.self_modulate = Color(1.18, 1.18, 1.18, 1.0) if btn.is_hovered() else Color.WHITE
	)


func _criar_painel_modal() -> Dictionary:
	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.72)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	overlay.z_index = 20

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(centro)

	var painel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.08, 0.08, 0.1, 0.96)
	estilo.border_color = Color(0.95, 0.78, 0.3, 0.95)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(12)
	estilo.content_margin_left = 26.0
	estilo.content_margin_right = 26.0
	estilo.content_margin_top = 24.0
	estilo.content_margin_bottom = 24.0
	painel.add_theme_stylebox_override("panel", estilo)
	centro.add_child(painel)

	overlay.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if not painel.get_global_rect().has_point(event.position):
				Globais.tocar_sfx("menu_back")
				overlay.visible = false
	)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	painel.add_child(scroll)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 18)
	scroll.add_child(vbox)

	add_child(overlay)
	return {"overlay": overlay, "painel": painel, "scroll": scroll, "vbox": vbox}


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


func criar_overlay_como_jogar() -> void:
	var modal := _criar_painel_modal()
	overlay_como_jogar = modal["overlay"]
	painel_como_jogar = modal["painel"]
	scroll_como_jogar = modal["scroll"]
	vbox_como_jogar = modal["vbox"]
	var vbox: VBoxContainer = vbox_como_jogar

	titulo_como_jogar = Label.new()
	titulo_como_jogar.text = "COMO JOGAR"
	titulo_como_jogar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_como_jogar.add_theme_font_size_override("font_size", 32)
	titulo_como_jogar.add_theme_color_override("font_color", Color(0.95, 0.78, 0.3, 1.0))
	vbox.add_child(titulo_como_jogar)

	corpo_como_jogar = Label.new()
	corpo_como_jogar.custom_minimum_size = Vector2(760, 0)
	corpo_como_jogar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo_como_jogar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo_como_jogar.add_theme_font_size_override("font_size", 20)
	corpo_como_jogar.add_theme_color_override("font_color", Color.WHITE)
	corpo_como_jogar.text = (
		"• Objetivo: vença a partida chegando primeiro a 12 pontos (melhor de 3 vazas por mão).\n"
		+ "• Ordem das cartas comuns: 3 > 2 > Ás > K > J > Q > 7 > 6 > 5 > 4.\n"
		+ "• Truco: aumente a aposta para 3, 6, 9 ou 12 pontos. Quando o bot trucar, você pode ACEITAR, aumentar ou RECUSAR.\n"
		+ "• Mão de Onze (11 pts): decida se joga valendo 3 pontos ou corre entregando 1 ponto (Truco desativado).\n"
		+ "• Mão de Ferro (11 × 11): cartas viradas às escuras, sem Truco e sem poderes.\n\n"
		+ "Poderes (1 uso por mão):\n"
		+ "• Poder 1 (Aumentar): soma +1 ao valor de uma carta sua.\n"
		+ "• Poder 2 (Trocar): troca uma carta sua com uma carta do bot.\n"
		+ "• Poder 3 (Enfraquecer): diminui -1 no valor de uma carta do bot.\n"
		+ "• Poder 4 (Espiar): revela uma carta virada do bot."
	)
	vbox.add_child(corpo_como_jogar)

	img_manilhas_como_jogar = TextureRect.new()
	img_manilhas_como_jogar.texture = load("res://sprites/GUI/manilhas.png")
	img_manilhas_como_jogar.custom_minimum_size = Vector2(360, 228)
	img_manilhas_como_jogar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	img_manilhas_como_jogar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img_manilhas_como_jogar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img_manilhas_como_jogar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vbox.add_child(img_manilhas_como_jogar)

	btn_fechar_como_jogar = Button.new()
	btn_fechar_como_jogar.text = "FECHAR"
	btn_fechar_como_jogar.custom_minimum_size = Vector2(220, 48)
	btn_fechar_como_jogar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_fechar_como_jogar.add_theme_font_size_override("font_size", 22)
	btn_fechar_como_jogar.add_theme_color_override("font_color", Color.WHITE)
	btn_fechar_como_jogar.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.58, 0.16, 0.16), Color(0.95, 0.35, 0.35)))
	btn_fechar_como_jogar.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.72, 0.22, 0.22), Color(0.95, 0.35, 0.35)))
	btn_fechar_como_jogar.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.45, 0.12, 0.12), Color(0.95, 0.35, 0.35)))
	btn_fechar_como_jogar.pressed.connect(func():
		Globais.tocar_sfx("menu_back")
		overlay_como_jogar.visible = false
	)
	vbox.add_child(btn_fechar_como_jogar)


func criar_overlay_config() -> void:
	var modal := _criar_painel_modal()
	overlay_config = modal["overlay"]
	painel_config = modal["painel"]
	scroll_config = modal["scroll"]
	vbox_config = modal["vbox"]
	var vbox: VBoxContainer = vbox_config

	titulo_config = Label.new()
	titulo_config.text = "CONFIGURAÇÕES"
	titulo_config.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_config.add_theme_font_size_override("font_size", 32)
	titulo_config.add_theme_color_override("font_color", Color(0.95, 0.78, 0.3, 1.0))
	vbox.add_child(titulo_config)

	var bloco_musica := VBoxContainer.new()
	bloco_musica.add_theme_constant_override("separation", 8)
	vbox.add_child(bloco_musica)

	var linha_vol := HBoxContainer.new()
	linha_vol.add_theme_constant_override("separation", 12)
	bloco_musica.add_child(linha_vol)

	lbl_vol_musica_titulo = Label.new()
	lbl_vol_musica_titulo.text = "Volume da Música"
	lbl_vol_musica_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_vol_musica_titulo.add_theme_font_size_override("font_size", 22)
	lbl_vol_musica_titulo.add_theme_color_override("font_color", Color.WHITE)
	linha_vol.add_child(lbl_vol_musica_titulo)

	label_volume = Label.new()
	label_volume.custom_minimum_size = Vector2(78, 0)
	label_volume.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label_volume.add_theme_font_size_override("font_size", 22)
	label_volume.add_theme_color_override("font_color", Color(0.95, 0.78, 0.3, 1.0))
	linha_vol.add_child(label_volume)
	_atualizar_label_volume()

	slider_volume = HSlider.new()
	slider_volume.min_value = 0.0
	slider_volume.max_value = 1.0
	slider_volume.step = 0.05
	slider_volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider_volume.value = Globais.volume_musica
	slider_volume.value_changed.connect(func(valor: float):
		Globais.volume_musica = valor
		_atualizar_label_volume()
	)
	Globais.estilizar_slider(slider_volume, Globais.eh_modo_mobile())
	bloco_musica.add_child(slider_volume)

	check_mudo = CheckButton.new()
	check_mudo.text = "Silenciar música"
	check_mudo.add_theme_font_size_override("font_size", 22)
	check_mudo.button_pressed = Globais.musica_mutada
	check_mudo.toggled.connect(func(ativado: bool):
		Globais.tocar_sfx("menu_select")
		Globais.musica_mutada = ativado
	)
	Globais.estilizar_switch(check_mudo, Globais.eh_modo_mobile())
	vbox.add_child(check_mudo)

	var bloco_sfx := VBoxContainer.new()
	bloco_sfx.add_theme_constant_override("separation", 8)
	vbox.add_child(bloco_sfx)

	var linha_vol_sfx := HBoxContainer.new()
	linha_vol_sfx.add_theme_constant_override("separation", 12)
	bloco_sfx.add_child(linha_vol_sfx)

	lbl_vol_sfx_titulo = Label.new()
	lbl_vol_sfx_titulo.text = "Volume dos Efeitos"
	lbl_vol_sfx_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_vol_sfx_titulo.add_theme_font_size_override("font_size", 22)
	lbl_vol_sfx_titulo.add_theme_color_override("font_color", Color.WHITE)
	linha_vol_sfx.add_child(lbl_vol_sfx_titulo)

	label_volume_sfx = Label.new()
	label_volume_sfx.custom_minimum_size = Vector2(78, 0)
	label_volume_sfx.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label_volume_sfx.add_theme_font_size_override("font_size", 22)
	label_volume_sfx.add_theme_color_override("font_color", Color(0.95, 0.78, 0.3, 1.0))
	linha_vol_sfx.add_child(label_volume_sfx)
	_atualizar_label_volume_sfx()

	slider_volume_sfx = HSlider.new()
	slider_volume_sfx.min_value = 0.0
	slider_volume_sfx.max_value = 1.0
	slider_volume_sfx.step = 0.05
	slider_volume_sfx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider_volume_sfx.value = Globais.volume_sfx
	slider_volume_sfx.value_changed.connect(func(valor: float):
		Globais.volume_sfx = valor
		_atualizar_label_volume_sfx()
	)
	Globais.estilizar_slider(slider_volume_sfx, Globais.eh_modo_mobile())
	bloco_sfx.add_child(slider_volume_sfx)

	check_mudo_sfx = CheckButton.new()
	check_mudo_sfx.text = "Silenciar efeitos"
	check_mudo_sfx.add_theme_font_size_override("font_size", 22)
	check_mudo_sfx.button_pressed = Globais.sfx_mutado
	check_mudo_sfx.toggled.connect(func(ativado: bool):
		Globais.sfx_mutado = ativado
		if not ativado:
			Globais.tocar_sfx("menu_select")
	)
	Globais.estilizar_switch(check_mudo_sfx, Globais.eh_modo_mobile())
	vbox.add_child(check_mudo_sfx)

	check_tela_cheia = CheckButton.new()
	check_tela_cheia.text = "Tela cheia"
	check_tela_cheia.add_theme_font_size_override("font_size", 22)
	check_tela_cheia.button_pressed = Globais.esta_em_tela_cheia()
	check_tela_cheia.toggled.connect(func(ativado: bool):
		Globais.tocar_sfx("menu_select")
		Globais.alternar_tela_cheia(ativado)
	)
	Globais.estilizar_switch(check_tela_cheia, Globais.eh_modo_mobile())
	vbox.add_child(check_tela_cheia)

	btn_fechar_config = Button.new()
	btn_fechar_config.text = "FECHAR"
	btn_fechar_config.custom_minimum_size = Vector2(220, 48)
	btn_fechar_config.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_fechar_config.add_theme_font_size_override("font_size", 22)
	btn_fechar_config.add_theme_color_override("font_color", Color.WHITE)
	btn_fechar_config.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.58, 0.16, 0.16), Color(0.95, 0.35, 0.35)))
	btn_fechar_config.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.72, 0.22, 0.22), Color(0.95, 0.35, 0.35)))
	btn_fechar_config.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.45, 0.12, 0.12), Color(0.95, 0.35, 0.35)))
	btn_fechar_config.pressed.connect(func():
		Globais.tocar_sfx("menu_back")
		overlay_config.visible = false
	)
	vbox.add_child(btn_fechar_config)


func _atualizar_label_volume() -> void:
	if is_instance_valid(label_volume):
		label_volume.text = "%d%%" % int(round(Globais.volume_musica * 100.0))


func _atualizar_label_volume_sfx() -> void:
	if is_instance_valid(label_volume_sfx):
		label_volume_sfx.text = "%d%%" % int(round(Globais.volume_sfx * 100.0))


func abrir_config() -> void:
	Globais.tocar_sfx("menu_select")
	if is_instance_valid(overlay_como_jogar):
		overlay_como_jogar.visible = false
	if is_instance_valid(slider_volume):
		slider_volume.value = Globais.volume_musica
	_atualizar_label_volume()
	if is_instance_valid(check_mudo):
		check_mudo.set_pressed_no_signal(Globais.musica_mutada)
	if is_instance_valid(slider_volume_sfx):
		slider_volume_sfx.value = Globais.volume_sfx
	_atualizar_label_volume_sfx()
	if is_instance_valid(check_mudo_sfx):
		check_mudo_sfx.set_pressed_no_signal(Globais.sfx_mutado)
	if is_instance_valid(check_tela_cheia):
		check_tela_cheia.set_pressed_no_signal(Globais.esta_em_tela_cheia())
	if is_instance_valid(overlay_config):
		overlay_config.visible = true


func jogar() -> void:
	Globais.tocar_sfx("jogo_iniciar")
	get_tree().change_scene_to_file("res://poderes.tscn")


func sair() -> void:
	if _saindo:
		return
	_saindo = true
	var player = Globais.tocar_sfx("menu_back")
	var espera: float = 0.0
	if player != null and player.stream != null:
		espera = clampf(player.stream.get_length(), 0.05, 0.30)
	if espera > 0.0:
		await get_tree().create_timer(espera).timeout
	get_tree().quit()
