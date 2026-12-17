extends Control

var overlay_como_jogar: ColorRect
var overlay_config: ColorRect
var slider_volume: HSlider
var label_volume: Label
var check_mudo: CheckButton
var slider_volume_sfx: HSlider
var label_volume_sfx: Label
var check_mudo_sfx: CheckButton
var check_tela_cheia: CheckButton
var _saindo: bool = false


func _ready() -> void:
	$Panel/Jogar.pressed.connect(jogar)
	$Panel/Sair.pressed.connect(sair)
	_aplicar_feedback_botao($Panel/Jogar)
	_aplicar_feedback_botao($Panel/Sair)

	criar_botoes_extras()
	criar_overlay_como_jogar()
	criar_overlay_config()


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

	var btn_como_jogar := _criar_botao_menu("Como Jogar", tex_como_jogar, -470.0, -130.0, -170.0, -30.0)
	btn_como_jogar.pressed.connect(func():
		Globais.tocar_sfx("menu_select")
		if is_instance_valid(overlay_config):
			overlay_config.visible = false
		if is_instance_valid(overlay_como_jogar):
			overlay_como_jogar.visible = true
	)
	$Panel.add_child(btn_como_jogar)

	var btn_config := _criar_botao_menu("Configurações", tex_config, 170.0, -130.0, 470.0, -30.0)
	btn_config.pressed.connect(abrir_config)
	$Panel.add_child(btn_config)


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
	vbox.add_theme_constant_override("separation", 16)
	painel.add_child(vbox)

	add_child(overlay)
	return {"overlay": overlay, "vbox": vbox}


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
	var vbox: VBoxContainer = modal["vbox"]

	var titulo := Label.new()
	titulo.text = "COMO JOGAR"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 32)
	titulo.add_theme_color_override("font_color", Color(0.95, 0.78, 0.3, 1.0))
	vbox.add_child(titulo)

	var corpo := Label.new()
	corpo.custom_minimum_size = Vector2(760, 0)
	corpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_theme_font_size_override("font_size", 20)
	corpo.add_theme_color_override("font_color", Color.WHITE)
	corpo.text = (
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
	vbox.add_child(corpo)

	var img_manilhas := TextureRect.new()
	img_manilhas.texture = load("res://sprites/GUI/manilhas.png")
	img_manilhas.custom_minimum_size = Vector2(250, 158)
	img_manilhas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	img_manilhas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img_manilhas.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img_manilhas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vbox.add_child(img_manilhas)

	var btn_fechar := Button.new()
	btn_fechar.text = "FECHAR"
	btn_fechar.custom_minimum_size = Vector2(220, 48)
	btn_fechar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_fechar.add_theme_font_size_override("font_size", 22)
	btn_fechar.add_theme_color_override("font_color", Color.WHITE)
	btn_fechar.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.58, 0.16, 0.16), Color(0.95, 0.35, 0.35)))
	btn_fechar.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.72, 0.22, 0.22), Color(0.95, 0.35, 0.35)))
	btn_fechar.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.45, 0.12, 0.12), Color(0.95, 0.35, 0.35)))
	btn_fechar.pressed.connect(func():
		Globais.tocar_sfx("menu_back")
		overlay_como_jogar.visible = false
	)
	vbox.add_child(btn_fechar)


func criar_overlay_config() -> void:
	var modal := _criar_painel_modal()
	overlay_config = modal["overlay"]
	var vbox: VBoxContainer = modal["vbox"]

	var titulo := Label.new()
	titulo.text = "CONFIGURAÇÕES"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 32)
	titulo.add_theme_color_override("font_color", Color(0.95, 0.78, 0.3, 1.0))
	vbox.add_child(titulo)

	var linha_vol := HBoxContainer.new()
	linha_vol.add_theme_constant_override("separation", 12)
	vbox.add_child(linha_vol)

	var lbl_vol_titulo := Label.new()
	lbl_vol_titulo.text = "Volume da Música:"
	lbl_vol_titulo.add_theme_font_size_override("font_size", 22)
	lbl_vol_titulo.add_theme_color_override("font_color", Color.WHITE)
	linha_vol.add_child(lbl_vol_titulo)

	slider_volume = HSlider.new()
	slider_volume.min_value = 0.0
	slider_volume.max_value = 1.0
	slider_volume.step = 0.05
	slider_volume.custom_minimum_size = Vector2(240, 28)
	slider_volume.value = Globais.volume_musica
	slider_volume.value_changed.connect(func(valor: float):
		Globais.volume_musica = valor
		_atualizar_label_volume()
	)
	linha_vol.add_child(slider_volume)

	label_volume = Label.new()
	label_volume.custom_minimum_size = Vector2(64, 0)
	label_volume.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label_volume.add_theme_font_size_override("font_size", 22)
	label_volume.add_theme_color_override("font_color", Color.WHITE)
	linha_vol.add_child(label_volume)
	_atualizar_label_volume()

	check_mudo = CheckButton.new()
	check_mudo.text = "Silenciar música"
	check_mudo.add_theme_font_size_override("font_size", 22)
	check_mudo.button_pressed = Globais.musica_mutada
	check_mudo.toggled.connect(func(ativado: bool):
		Globais.tocar_sfx("menu_select")
		Globais.musica_mutada = ativado
	)
	Globais.estilizar_switch(check_mudo)
	vbox.add_child(check_mudo)

	var linha_vol_sfx := HBoxContainer.new()
	linha_vol_sfx.add_theme_constant_override("separation", 12)
	vbox.add_child(linha_vol_sfx)

	var lbl_vol_sfx_titulo := Label.new()
	lbl_vol_sfx_titulo.text = "Volume dos Efeitos:"
	lbl_vol_sfx_titulo.add_theme_font_size_override("font_size", 22)
	lbl_vol_sfx_titulo.add_theme_color_override("font_color", Color.WHITE)
	linha_vol_sfx.add_child(lbl_vol_sfx_titulo)

	slider_volume_sfx = HSlider.new()
	slider_volume_sfx.min_value = 0.0
	slider_volume_sfx.max_value = 1.0
	slider_volume_sfx.step = 0.05
	slider_volume_sfx.custom_minimum_size = Vector2(240, 28)
	slider_volume_sfx.value = Globais.volume_sfx
	slider_volume_sfx.value_changed.connect(func(valor: float):
		Globais.volume_sfx = valor
		_atualizar_label_volume_sfx()
	)
	linha_vol_sfx.add_child(slider_volume_sfx)

	label_volume_sfx = Label.new()
	label_volume_sfx.custom_minimum_size = Vector2(64, 0)
	label_volume_sfx.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label_volume_sfx.add_theme_font_size_override("font_size", 22)
	label_volume_sfx.add_theme_color_override("font_color", Color.WHITE)
	linha_vol_sfx.add_child(label_volume_sfx)
	_atualizar_label_volume_sfx()

	check_mudo_sfx = CheckButton.new()
	check_mudo_sfx.text = "Silenciar efeitos"
	check_mudo_sfx.add_theme_font_size_override("font_size", 22)
	check_mudo_sfx.button_pressed = Globais.sfx_mutado
	check_mudo_sfx.toggled.connect(func(ativado: bool):
		Globais.sfx_mutado = ativado
		if not ativado:
			Globais.tocar_sfx("menu_select")
	)
	Globais.estilizar_switch(check_mudo_sfx)
	vbox.add_child(check_mudo_sfx)

	check_tela_cheia = CheckButton.new()
	check_tela_cheia.text = "Tela cheia"
	check_tela_cheia.add_theme_font_size_override("font_size", 22)
	check_tela_cheia.button_pressed = Globais.esta_em_tela_cheia()
	check_tela_cheia.toggled.connect(func(ativado: bool):
		Globais.tocar_sfx("menu_select")
		Globais.alternar_tela_cheia(ativado)
	)
	Globais.estilizar_switch(check_tela_cheia)
	vbox.add_child(check_tela_cheia)

	var btn_fechar := Button.new()
	btn_fechar.text = "FECHAR"
	btn_fechar.custom_minimum_size = Vector2(220, 48)
	btn_fechar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_fechar.add_theme_font_size_override("font_size", 22)
	btn_fechar.add_theme_color_override("font_color", Color.WHITE)
	btn_fechar.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.58, 0.16, 0.16), Color(0.95, 0.35, 0.35)))
	btn_fechar.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.72, 0.22, 0.22), Color(0.95, 0.35, 0.35)))
	btn_fechar.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.45, 0.12, 0.12), Color(0.95, 0.35, 0.35)))
	btn_fechar.pressed.connect(func():
		Globais.tocar_sfx("menu_back")
		overlay_config.visible = false
	)
	vbox.add_child(btn_fechar)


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
	var player := Globais.tocar_sfx("menu_back")
	var espera: float = 0.0
	if player != null and player.stream != null:
		espera = clampf(player.stream.get_length(), 0.05, 0.30)
	if espera > 0.0:
		await get_tree().create_timer(espera).timeout
	get_tree().quit()
