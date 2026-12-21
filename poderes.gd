extends Control

const DESCRICOES_PODERES := {
	1: "Aumentar Carta: Aumenta em +1 o valor de uma das suas cartas nesta mão",
	2: "Trocar Carta: Escolhe uma carta sua e troca por uma carta virada do bot.",
	3: "Enfraquecer Carta: Diminui em -1 o valor de uma carta do bot nesta mão.",
	4: "Espiar Carta: Revela uma das cartas viradas do bot antes de jogar.",
}

@onready var descricao_box: ColorRect = $DescricaoBox
@onready var descricao_texto: Label = $DescricaoBox/DescricaoTexto
@onready var panel_poderes: Panel = $Panel

var poder_selecionado: int = 0
var btn_confirmar: Button
var titulo_label: Label
var btn_voltar: TextureButton
var botoes_poder: Array[TextureButton] = []


func _ready() -> void:
	criar_cabecalho()
	criar_botao_confirmar()

	for i in range(1, 5):
		var botao := get_node("Panel/Poder" + str(i)) as TextureButton
		botao.texture_click_mask = Globais.criar_mascara_alpha(botao.texture_normal)
		botao.pressed.connect(func(): _on_poder_pressionado(i))
		botao.mouse_entered.connect(func():
			if not Globais.eh_dispositivo_touch():
				mostrar_descricao(i)
		)
		botao.mouse_exited.connect(func():
			if not Globais.eh_dispositivo_touch() and poder_selecionado == 0:
				esconder_descricao()
		)
		botoes_poder.append(botao)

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

	var tex_botao: Texture2D = load("res://sprites/PlaceHolders/Butao.png")
	btn_voltar = TextureButton.new()
	btn_voltar.texture_normal = tex_botao
	btn_voltar.texture_hover = tex_botao
	btn_voltar.texture_pressed = tex_botao
	btn_voltar.ignore_texture_size = true
	btn_voltar.stretch_mode = TextureButton.STRETCH_SCALE
	btn_voltar.position = Vector2(32.0, 24.0)
	btn_voltar.size = Vector2(180.0, 62.0)
	btn_voltar.pressed.connect(voltar_menu)

	var lbl_voltar := Label.new()
	lbl_voltar.text = "VOLTAR"
	lbl_voltar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl_voltar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_voltar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_voltar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_voltar.add_theme_font_size_override("font_size", 22)
	lbl_voltar.add_theme_color_override("font_color", Color.WHITE)
	btn_voltar.add_child(lbl_voltar)

	add_child(btn_voltar)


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

	if retrato:
		if is_instance_valid(titulo_label):
			titulo_label.offset_top = 110.0
			titulo_label.offset_bottom = 180.0
			titulo_label.add_theme_font_size_override("font_size", 46)

		if is_instance_valid(btn_voltar):
			btn_voltar.position = Vector2(28.0, 28.0)
			btn_voltar.size = Vector2(200.0, 72.0)

		if is_instance_valid(panel_poderes):
			panel_poderes.anchor_left = 0.06
			panel_poderes.anchor_top = 0.13
			panel_poderes.anchor_right = 0.94
			panel_poderes.anchor_bottom = 0.62

		for botao in botoes_poder:
			if is_instance_valid(botao):
				botao.offset_left = -170.0
				botao.offset_top = -170.0
				botao.offset_right = 170.0
				botao.offset_bottom = 170.0
				botao.pivot_offset = Vector2(170.0, 170.0)

		if is_instance_valid(descricao_box):
			descricao_box.anchor_left = 0.06
			descricao_box.anchor_top = 0.65
			descricao_box.anchor_right = 0.94
			descricao_box.anchor_bottom = 0.80
		if is_instance_valid(descricao_texto):
			descricao_texto.add_theme_font_size_override("font_size", 30)

		if is_instance_valid(btn_confirmar):
			btn_confirmar.anchor_left = 0.5
			btn_confirmar.anchor_right = 0.5
			btn_confirmar.anchor_top = 0.87
			btn_confirmar.anchor_bottom = 0.87
			btn_confirmar.offset_left = -260.0
			btn_confirmar.offset_top = -44.0
			btn_confirmar.offset_right = 260.0
			btn_confirmar.offset_bottom = 44.0
			btn_confirmar.add_theme_font_size_override("font_size", 28)
	else:
		if is_instance_valid(titulo_label):
			titulo_label.offset_top = 20.0
			titulo_label.offset_bottom = 86.0
			titulo_label.add_theme_font_size_override("font_size", 44)

		if is_instance_valid(btn_voltar):
			btn_voltar.position = Vector2(32.0, 24.0)
			btn_voltar.size = Vector2(180.0, 62.0)

		if is_instance_valid(panel_poderes):
			panel_poderes.anchor_left = 0.31
			panel_poderes.anchor_top = 0.1125
			panel_poderes.anchor_right = 0.69
			panel_poderes.anchor_bottom = 0.72 if Globais.eh_dispositivo_touch() else 0.775

		for botao in botoes_poder:
			if is_instance_valid(botao):
				botao.offset_left = -170.0
				botao.offset_top = -177.0
				botao.offset_right = 170.0
				botao.offset_bottom = 163.0
				botao.pivot_offset = Vector2(170.0, 170.0)

		if is_instance_valid(descricao_box):
			descricao_box.anchor_left = 0.2
			descricao_box.anchor_top = 0.74 if Globais.eh_dispositivo_touch() else 0.82
			descricao_box.anchor_right = 0.8
			descricao_box.anchor_bottom = 0.85 if Globais.eh_dispositivo_touch() else 0.94
		if is_instance_valid(descricao_texto):
			descricao_texto.add_theme_font_size_override("font_size", 26)

		if is_instance_valid(btn_confirmar):
			btn_confirmar.anchor_left = 0.5
			btn_confirmar.anchor_right = 0.5
			btn_confirmar.anchor_top = 0.92
			btn_confirmar.anchor_bottom = 0.92
			btn_confirmar.offset_left = -220.0
			btn_confirmar.offset_top = -34.0
			btn_confirmar.offset_right = 220.0
			btn_confirmar.offset_bottom = 34.0
			btn_confirmar.add_theme_font_size_override("font_size", 22)


func _on_poder_pressionado(numero: int) -> void:
	if not Globais.eh_dispositivo_touch():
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
			b.modulate = Color(1.12, 1.0, 0.45, 1.0)
			b.scale = Vector2(1.06, 1.06)
		else:
			b.modulate = Color(0.85, 0.85, 0.85, 0.9)
			b.scale = Vector2.ONE
	mostrar_descricao(numero)
	if is_instance_valid(btn_confirmar):
		btn_confirmar.visible = true


func voltar_menu() -> void:
	Globais.tocar_sfx("menu_back")
	get_tree().change_scene_to_file("res://menu.tscn")


func mostrar_descricao(numero: int) -> void:
	descricao_texto.text = DESCRICOES_PODERES.get(numero, "")
	descricao_box.visible = descricao_texto.text != ""


func esconder_descricao() -> void:
	descricao_box.visible = false
	descricao_texto.text = ""


func esc_poder(numero: int) -> void:
	Globais.tocar_sfx("jogo_iniciar")
	Globais.poder_esc = numero
	get_tree().change_scene_to_file("res://Main.tscn")
