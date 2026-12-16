extends Control

const DESCRICOES_PODERES := {
	1: "Aumentar Carta: Aumenta em +1 o valor de uma das suas cartas nesta mão",
	2: "Trocar Carta: Escolhe uma carta sua e troca por uma carta virada do bot.",
	3: "Enfraquecer Carta: Diminui em -1 o valor de uma carta do bot nesta mão.",
	4: "Espiar Carta: Revela uma das cartas viradas do bot antes de jogar.",
}

@onready var descricao_box: ColorRect = $DescricaoBox
@onready var descricao_texto: Label = $DescricaoBox/DescricaoTexto


func _ready() -> void:
	criar_cabecalho()

	for i in range(1, 5):
		var botao := get_node("Panel/Poder" + str(i)) as TextureButton
		botao.texture_click_mask = Globais.criar_mascara_alpha(botao.texture_normal)
		botao.pressed.connect(func(): esc_poder(i))
		botao.mouse_entered.connect(func(): mostrar_descricao(i))
		botao.mouse_exited.connect(esconder_descricao)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		voltar_menu()


func criar_cabecalho() -> void:
	var titulo := Label.new()
	titulo.text = "Escolha seu Poder"
	titulo.anchor_left = 0.0
	titulo.anchor_right = 1.0
	titulo.offset_top = 20.0
	titulo.offset_bottom = 86.0
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titulo.add_theme_font_size_override("font_size", 44)
	titulo.add_theme_color_override("font_color", Color.WHITE)
	titulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	titulo.add_theme_constant_override("outline_size", 6)
	add_child(titulo)

	var tex_botao: Texture2D = load("res://sprites/PlaceHolders/Butao.png")
	var btn_voltar := TextureButton.new()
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
