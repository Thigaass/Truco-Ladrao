extends Control

const NOMES_PODERES := {
	1: "AUMENTAR +1",
	2: "TROCAR",
	3: "ENFRAQUECER -1",
	4: "ESPIAR",
}

const DESCRICOES_PODERES := {
	1: "Aumentar Carta: Aumenta em +1 o valor de uma das suas cartas nesta mão.",
	2: "Trocar Carta: Escolhe uma carta sua e troca por uma carta virada do bot.",
	3: "Enfraquecer Carta: Diminui em -1 o valor de uma carta do bot nesta mão.",
	4: "Espiar Carta: Revela uma das cartas viradas do bot antes de jogar.",
}

const DICA_MOBILE := "Toque em um poder para ver os detalhes e confirmar."

@onready var descricao_box: ColorRect = $DescricaoBox
@onready var descricao_texto: Label = $DescricaoBox/DescricaoTexto
@onready var panel_poderes: Panel = $Panel

var poder_selecionado: int = 0
var btn_confirmar: Button
var titulo_label: Label
var btn_voltar: Button
var botoes_poder: Array[TextureButton] = []
var badges_poder: Array[PanelContainer] = []
var labels_poder: Array[Label] = []
var fundo_descricao: Panel


func _ready() -> void:
	Globais.configurar_fundo_cenario($Fundo as TextureRect)
	criar_cabecalho()
	estilizar_descricao_box()
	criar_botao_confirmar()

	for i in range(1, 5):
		var botao := get_node("Panel/Poder" + str(i)) as TextureButton
		var tex_cortada: Texture2D = Globais.recortar_textura_centralizada(botao.texture_normal, 0.06)
		botao.texture_normal = tex_cortada
		botao.texture_hover = tex_cortada
		botao.texture_pressed = tex_cortada
		botao.texture_click_mask = null if Globais.eh_dispositivo_touch() else Globais.criar_mascara_alpha(tex_cortada)
		botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		botao.pressed.connect(func(): _on_poder_pressionado(i))
		botao.mouse_entered.connect(func():
			if not Globais.eh_modo_mobile():
				mostrar_descricao(i)
		)
		botao.mouse_exited.connect(func():
			if not Globais.eh_modo_mobile() and poder_selecionado == 0:
				esconder_descricao()
		)
		botoes_poder.append(botao)

		var badge := PanelContainer.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var estilo_badge := StyleBoxFlat.new()
		estilo_badge.bg_color = Color(0.08, 0.08, 0.12, 0.92)
		estilo_badge.border_color = Color(0.95, 0.78, 0.3, 0.9)
		estilo_badge.set_border_width_all(2)
		estilo_badge.set_corner_radius_all(8)
		estilo_badge.content_margin_left = 12.0
		estilo_badge.content_margin_right = 12.0
		estilo_badge.content_margin_top = 4.0
		estilo_badge.content_margin_bottom = 4.0
		badge.add_theme_stylebox_override("panel", estilo_badge)

		var lbl := Label.new()
		lbl.text = NOMES_PODERES.get(i, "")
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 22)
		lbl.add_theme_color_override("font_color", Color.WHITE)
		badge.add_child(lbl)

		panel_poderes.add_child(badge)
		badges_poder.append(badge)
		labels_poder.append(lbl)

	if Globais.eh_modo_mobile():
		mostrar_dica_mobile()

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
		get_viewport().set_input_as_handled()
		voltar_menu()


func criar_cabecalho() -> void:
	titulo_label = Label.new()
	titulo_label.text = "Escolha seu Poder"
	titulo_label.anchor_left = 0.0
	titulo_label.anchor_right = 1.0
	titulo_label.offset_top = 20.0
	titulo_label.offset_bottom = 86.0
	titulo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titulo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titulo_label.add_theme_font_size_override("font_size", 44)
	titulo_label.add_theme_color_override("font_color", Color.WHITE)
	titulo_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	titulo_label.add_theme_constant_override("outline_size", 6)
	add_child(titulo_label)

	btn_voltar = Button.new()
	btn_voltar.text = "VOLTAR"
	btn_voltar.position = Vector2(32.0, 24.0)
	btn_voltar.size = Vector2(180.0, 62.0)
	btn_voltar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_voltar.add_theme_font_size_override("font_size", 22)
	btn_voltar.add_theme_color_override("font_color", Color.WHITE)
	btn_voltar.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.12, 0.12, 0.16, 0.92), Color(0.95, 0.78, 0.3, 0.95)))
	btn_voltar.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.20, 0.20, 0.26, 0.95), Color(1.0, 0.85, 0.4, 1.0)))
	btn_voltar.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.08, 0.08, 0.12, 0.95), Color(0.95, 0.78, 0.3, 0.95)))
	btn_voltar.pressed.connect(voltar_menu)
	add_child(btn_voltar)


func estilizar_descricao_box() -> void:
	if not is_instance_valid(descricao_box):
		return
	descricao_box.color = Color(0, 0, 0, 0)
	fundo_descricao = Panel.new()
	fundo_descricao.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo_descricao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.08, 0.08, 0.11, 0.92)
	estilo.border_color = Color(0.95, 0.78, 0.3, 0.95)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(12)
	fundo_descricao.add_theme_stylebox_override("panel", estilo)
	descricao_box.add_child(fundo_descricao)
	descricao_box.move_child(fundo_descricao, 0)
	if is_instance_valid(descricao_texto):
		descricao_texto.add_theme_color_override("font_color", Color.WHITE)


func _criar_estilo_botao(cor_fundo: Color, cor_borda: Color) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor_fundo
	estilo.border_color = cor_borda
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(10)
	estilo.content_margin_left = 18.0
	estilo.content_margin_right = 18.0
	estilo.content_margin_top = 10.0
	estilo.content_margin_bottom = 10.0
	return estilo


func criar_botao_confirmar() -> void:
	btn_confirmar = Button.new()
	btn_confirmar.text = "JOGAR COM ESTE PODER"
	btn_confirmar.visible = false
	btn_confirmar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_confirmar.add_theme_font_size_override("font_size", 26)
	btn_confirmar.add_theme_color_override("font_color", Color.WHITE)
	btn_confirmar.add_theme_stylebox_override("normal", _criar_estilo_botao(Color(0.16, 0.52, 0.24), Color(0.32, 0.85, 0.42)))
	btn_confirmar.add_theme_stylebox_override("hover", _criar_estilo_botao(Color(0.22, 0.64, 0.31), Color(0.42, 0.95, 0.52)))
	btn_confirmar.add_theme_stylebox_override("pressed", _criar_estilo_botao(Color(0.12, 0.40, 0.18), Color(0.32, 0.85, 0.42)))
	btn_confirmar.pressed.connect(func():
		if poder_selecionado in [1, 2, 3, 4]:
			esc_poder(poder_selecionado)
	)
	add_child(btn_confirmar)


func reorganizar_layout() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var retrato: bool = Globais.eh_retrato()
	var is_touch: bool = Globais.eh_dispositivo_touch()

	if retrato:
		if is_instance_valid(btn_voltar):
			btn_voltar.position = Vector2(32.0, 32.0)
			btn_voltar.size = Vector2(248.0, 88.0)
			btn_voltar.add_theme_font_size_override("font_size", 34)

		if is_instance_valid(titulo_label):
			titulo_label.offset_top = 130.0
			titulo_label.offset_bottom = 208.0
			titulo_label.add_theme_font_size_override("font_size", 50)

		if is_instance_valid(panel_poderes):
			panel_poderes.anchor_left = 0.05
			panel_poderes.anchor_top = 0.13
			panel_poderes.anchor_right = 0.95
			panel_poderes.anchor_bottom = 0.60

		var panel_w: float = vp.x * 0.90
		var panel_h: float = vp.y * 0.47
		var btn_sz: float = minf(300.0, minf(panel_w * 0.42, panel_h * 0.38))
		var meia: float = btn_sz * 0.5
		var anchors_poder: Array[Vector2] = [
			Vector2(0.25, 0.23),
			Vector2(0.75, 0.23),
			Vector2(0.25, 0.72),
			Vector2(0.75, 0.72),
		]
		for i in range(botoes_poder.size()):
			var botao: TextureButton = botoes_poder[i]
			var anc: Vector2 = anchors_poder[i]
			if is_instance_valid(botao):
				botao.anchor_left = anc.x
				botao.anchor_right = anc.x
				botao.anchor_top = anc.y
				botao.anchor_bottom = anc.y
				botao.offset_left = -meia
				botao.offset_top = -meia - 12.0
				botao.offset_right = meia
				botao.offset_bottom = meia - 12.0
				botao.pivot_offset = Vector2(meia, meia)
			if i < labels_poder.size() and is_instance_valid(labels_poder[i]):
				labels_poder[i].add_theme_font_size_override("font_size", 30)
			if i < badges_poder.size() and is_instance_valid(badges_poder[i]):
				var badge: PanelContainer = badges_poder[i]
				badge.reset_size()
				var btam: Vector2 = badge.get_combined_minimum_size()
				badge.anchor_left = anc.x
				badge.anchor_right = anc.x
				badge.anchor_top = anc.y
				badge.anchor_bottom = anc.y
				badge.offset_left = -btam.x * 0.5
				badge.offset_right = btam.x * 0.5
				badge.offset_top = meia + 2.0
				badge.offset_bottom = meia + 2.0 + btam.y

		if is_instance_valid(descricao_box):
			descricao_box.anchor_left = 0.05
			descricao_box.anchor_top = 0.63
			descricao_box.anchor_right = 0.95
			descricao_box.anchor_bottom = 0.79
		if is_instance_valid(descricao_texto):
			descricao_texto.add_theme_font_size_override("font_size", 38)

		if is_instance_valid(btn_confirmar):
			var larg_conf: float = minf(640.0, vp.x - 96.0)
			btn_confirmar.anchor_left = 0.5
			btn_confirmar.anchor_right = 0.5
			btn_confirmar.anchor_top = 0.87
			btn_confirmar.anchor_bottom = 0.87
			btn_confirmar.offset_left = -larg_conf * 0.5
			btn_confirmar.offset_top = -54.0
			btn_confirmar.offset_right = larg_conf * 0.5
			btn_confirmar.offset_bottom = 54.0
			btn_confirmar.add_theme_font_size_override("font_size", 36)
	else:
		if is_instance_valid(btn_voltar):
			btn_voltar.position = Vector2(32.0, 24.0)
			btn_voltar.size = Vector2(200.0, 68.0) if is_touch else Vector2(180.0, 62.0)
			btn_voltar.add_theme_font_size_override("font_size", 24 if is_touch else 22)

		if is_instance_valid(titulo_label):
			titulo_label.offset_top = 20.0
			titulo_label.offset_bottom = 86.0
			titulo_label.add_theme_font_size_override("font_size", 44)

		if is_instance_valid(panel_poderes):
			panel_poderes.anchor_left = 0.28
			panel_poderes.anchor_top = 0.11
			panel_poderes.anchor_right = 0.72
			panel_poderes.anchor_bottom = 0.72 if is_touch else 0.775

		var panel_w_l: float = vp.x * 0.44
		var panel_h_l: float = vp.y * (0.61 if is_touch else 0.665)
		var btn_sz_l: float = minf(260.0 if is_touch else 270.0, minf(panel_w_l * 0.42, panel_h_l * 0.38))
		var meia_l: float = btn_sz_l * 0.5
		var anchors_l: Array[Vector2] = [
			Vector2(0.25, 0.22),
			Vector2(0.75, 0.22),
			Vector2(0.25, 0.72),
			Vector2(0.75, 0.72),
		]
		for i in range(botoes_poder.size()):
			var botao_l: TextureButton = botoes_poder[i]
			var anc_l: Vector2 = anchors_l[i]
			if is_instance_valid(botao_l):
				botao_l.anchor_left = anc_l.x
				botao_l.anchor_right = anc_l.x
				botao_l.anchor_top = anc_l.y
				botao_l.anchor_bottom = anc_l.y
				botao_l.offset_left = -meia_l
				botao_l.offset_top = -meia_l - 8.0
				botao_l.offset_right = meia_l
				botao_l.offset_bottom = meia_l - 8.0
				botao_l.pivot_offset = Vector2(meia_l, meia_l)
			if i < labels_poder.size() and is_instance_valid(labels_poder[i]):
				labels_poder[i].add_theme_font_size_override("font_size", 22 if is_touch else 20)
			if i < badges_poder.size() and is_instance_valid(badges_poder[i]):
				var badge_l: PanelContainer = badges_poder[i]
				badge_l.reset_size()
				var btam_l: Vector2 = badge_l.get_combined_minimum_size()
				badge_l.anchor_left = anc_l.x
				badge_l.anchor_right = anc_l.x
				badge_l.anchor_top = anc_l.y
				badge_l.anchor_bottom = anc_l.y
				badge_l.offset_left = -btam_l.x * 0.5
				badge_l.offset_right = btam_l.x * 0.5
				badge_l.offset_top = meia_l + 4.0
				badge_l.offset_bottom = meia_l + 4.0 + btam_l.y

		if is_instance_valid(descricao_box):
			descricao_box.anchor_left = 0.2
			descricao_box.anchor_top = 0.74 if is_touch else 0.82
			descricao_box.anchor_right = 0.8
			descricao_box.anchor_bottom = 0.85 if is_touch else 0.94
		if is_instance_valid(descricao_texto):
			descricao_texto.add_theme_font_size_override("font_size", 28 if is_touch else 26)

		if is_instance_valid(btn_confirmar):
			btn_confirmar.anchor_left = 0.5
			btn_confirmar.anchor_right = 0.5
			btn_confirmar.anchor_top = 0.92
			btn_confirmar.anchor_bottom = 0.92
			btn_confirmar.offset_left = -240.0 if is_touch else -220.0
			btn_confirmar.offset_top = -38.0 if is_touch else -34.0
			btn_confirmar.offset_right = 240.0 if is_touch else 220.0
			btn_confirmar.offset_bottom = 38.0 if is_touch else 34.0
			btn_confirmar.add_theme_font_size_override("font_size", 26 if is_touch else 22)

	if poder_selecionado == 0 and Globais.eh_modo_mobile():
		mostrar_dica_mobile()


func _on_poder_pressionado(numero: int) -> void:
	if not Globais.eh_modo_mobile():
		esc_poder(numero)
		return

	if poder_selecionado == numero:
		esc_poder(numero)
		return

	poder_selecionado = numero
	Globais.tocar_sfx("menu_select")
	for i in range(botoes_poder.size()):
		var b: TextureButton = botoes_poder[i]
		if not is_instance_valid(b):
			continue
		if i + 1 == numero:
			b.modulate = Color(1.16, 1.04, 0.50, 1.0)
			b.scale = Vector2(1.08, 1.08)
		else:
			b.modulate = Color(0.78, 0.78, 0.78, 0.85)
			b.scale = Vector2.ONE
		if i < badges_poder.size() and is_instance_valid(badges_poder[i]):
			var est = badges_poder[i].get_theme_stylebox("panel") as StyleBoxFlat
			if est != null:
				est.border_color = Color(1.0, 0.90, 0.35, 1.0) if (i + 1 == numero) else Color(0.55, 0.48, 0.25, 0.75)
	mostrar_descricao(numero)
	if is_instance_valid(btn_confirmar):
		btn_confirmar.visible = true


func voltar_menu() -> void:
	Globais.tocar_sfx("menu_back")
	get_tree().change_scene_to_file("res://menu.tscn")


func mostrar_dica_mobile() -> void:
	if not is_instance_valid(descricao_texto) or not is_instance_valid(descricao_box):
		return
	descricao_texto.text = DICA_MOBILE
	descricao_box.visible = true


func mostrar_descricao(numero: int) -> void:
	descricao_texto.text = DESCRICOES_PODERES.get(numero, "")
	descricao_box.visible = descricao_texto.text != ""


func esconder_descricao() -> void:
	if Globais.eh_modo_mobile():
		mostrar_dica_mobile()
		return
	descricao_box.visible = false
	descricao_texto.text = ""


func esc_poder(numero: int) -> void:
	Globais.tocar_sfx("jogo_iniciar")
	Globais.poder_esc = numero
	get_tree().change_scene_to_file("res://Main.tscn")
