extends Node

signal orientacao_mudou(retrato: bool)

# Cartas e mãos
var baralho: Array[Carta] = []
var maoP: Array[Carta] = []
var maoO: Array[Carta] = []

# Estado da partida
var jogador_comeca_proxima_partida: bool = true
var _ultimo_retrato: int = -1

# Configurações de áudio e vídeo
var volume_musica: float = 0.5
var musica_mutada: bool = false
var volume_sfx: float = 0.8
var sfx_mutado: bool = false
var _tex_switch_on: ImageTexture
var _tex_switch_off: ImageTexture

const QTD_PLAYERS_SFX: int = 8
const SFX_PATHS := {
	"jogo_iniciar": ["res://sprites/Sons/SFX/Ui/Jogo_Iniciar.wav"],
	"menu_select": ["res://sprites/Sons/SFX/Ui/Menu_select.wav"],
	"menu_back": ["res://sprites/Sons/SFX/Ui/Menu_back.wav"],
	"vitoria": ["res://sprites/Sons/SFX/Ui/Vitoria.wav"],
	"derrota": ["res://sprites/Sons/SFX/Ui/Derrota.wav"],
	"vitoria_round": ["res://sprites/Sons/SFX/Ui/Vitoria_Round2.wav"],
	"derrota_round": ["res://sprites/Sons/SFX/Ui/Derrota_Round.wav"],
	"empate_round": [
		"res://sprites/Sons/SFX/Ui/Empate_Round.wav",
		"res://sprites/Sons/SFX/Ui/Amarrou.wav",
	],
	"carta_jogar": [
		"res://sprites/Sons/SFX/Cartas/Jogar_1.wav",
		"res://sprites/Sons/SFX/Cartas/Jogar_2.wav",
		"res://sprites/Sons/SFX/Cartas/Jogar_3.wav",
	],
	"carta_entregar": [
		"res://sprites/Sons/SFX/Cartas/Entregar_1.wav",
		"res://sprites/Sons/SFX/Cartas/Entregar_2.wav",
		"res://sprites/Sons/SFX/Cartas/Entregar_3.wav",
	],
	"poder_aumentar": ["res://sprites/Sons/SFX/Poderes/Poder_Aumentar.wav"],
	"poder_diminuir": ["res://sprites/Sons/SFX/Poderes/Poder_Diminuir.wav"],
	"poder_ver_carta": ["res://sprites/Sons/SFX/Poderes/Poder_VerCarta.wav"],
	"poder_trocar_negativo": ["res://sprites/Sons/SFX/Poderes/Poder_CartaTrocar.wav"],
	"poder_trocar_positivo": ["res://sprites/Sons/SFX/Poderes/Poder_CartaTroca(positivo).wav"],
	"trovao": ["res://sprites/Sons/SFX/Extras/Trovao.wav"],
	"som_pato": ["res://sprites/Sons/SFX/Extras/Som_Pato.wav"],
	"vamo_marreco": ["res://sprites/Sons/SFX/Extras/VamoMarreco.wav"],
	"truco": [
		"res://sprites/Sons/SFX/Truco/Truco_Davi+Eco.wav",
		"res://sprites/Sons/SFX/Truco/Truco_Forte+eco.wav",
		"res://sprites/Sons/SFX/Truco/Truco_forte.wav",
		"res://sprites/Sons/SFX/Truco/Truco_forte2.wav",
		"res://sprites/Sons/SFX/Truco/Truco_fraco.wav",
		"res://sprites/Sons/SFX/Truco/Truco_fraco2.wav",
		"res://sprites/Sons/SFX/Truco/Truco_gg+eco.wav",
		"res://sprites/Sons/SFX/Truco/Truco_medio.wav",
	],
	"seis": [
		"res://sprites/Sons/SFX/Truco/Seis_Forte.wav",
		"res://sprites/Sons/SFX/Truco/Seis_Longo.wav",
		"res://sprites/Sons/SFX/Truco/Seis_Rapido.wav",
	],
	"nove": ["res://sprites/Sons/SFX/Truco/Nove.wav"],
	"doze": [
		"res://sprites/Sons/SFX/Truco/Doze.wav",
		"res://sprites/Sons/SFX/Truco/Doze+Marreco.wav",
	],
}
const SFX_START_OFFSETS := {
	"res://sprites/Sons/SFX/Extras/Trovao.wav": 0.85,
}

var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_indice_pool: int = 0
var _sfx_cache: Dictionary = {}
var _sfx_ultimo_indice: Dictionary = {}
var _sfx_stream_offsets: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for _i in range(QTD_PLAYERS_SFX):
		var player := AudioStreamPlayer.new()
		add_child(player)
		_sfx_players.append(player)

	for chave in SFX_PATHS:
		var streams: Array = []
		for caminho in SFX_PATHS[chave]:
			if ResourceLoader.exists(caminho):
				var stream := load(caminho)
				if stream != null:
					streams.append(stream)
					if SFX_START_OFFSETS.has(caminho):
						_sfx_stream_offsets[stream] = SFX_START_OFFSETS[caminho]
		if not streams.is_empty():
			_sfx_cache[chave] = streams

	get_viewport().size_changed.connect(atualizar_escala_viewport)
	atualizar_escala_viewport()


func tocar_sfx(nome: String, variacao_pitch: float = 0.0, volume_offset_db: float = 0.0, inicio_seg: float = -1.0) -> AudioStreamPlayer:
	if sfx_mutado or volume_sfx <= 0.001 or _sfx_players.is_empty():
		return null

	var streams: Array = _sfx_cache.get(nome, [])
	if streams.is_empty():
		return null

	var idx: int = 0
	if streams.size() > 1:
		var ultimo: int = _sfx_ultimo_indice.get(nome, -1)
		idx = randi_range(0, streams.size() - 1)
		if idx == ultimo:
			idx = (idx + 1) % streams.size()
		_sfx_ultimo_indice[nome] = idx

	var player: AudioStreamPlayer = null
	for p in _sfx_players:
		if not p.playing:
			player = p
			break
	if player == null:
		player = _sfx_players[_sfx_indice_pool]
		_sfx_indice_pool = (_sfx_indice_pool + 1) % _sfx_players.size()

	var offset: float = inicio_seg if inicio_seg >= 0.0 else float(_sfx_stream_offsets.get(streams[idx], 0.0))
	player.stream = streams[idx]
	player.volume_db = linear_to_db(clampf(volume_sfx, 0.001, 1.0)) + volume_offset_db
	player.pitch_scale = 1.0 + randf_range(-variacao_pitch, variacao_pitch) if variacao_pitch > 0.0 else 1.0
	player.set_meta("inicio_seg", offset)
	player.play(offset)
	return player


func aplicar_volume_musica(player: AudioStreamPlayer) -> void:
	if player == null:
		return
	if musica_mutada or volume_musica <= 0.001:
		player.volume_db = -80.0
	else:
		player.volume_db = -24.0 + linear_to_db(clampf(volume_musica, 0.001, 1.0))


func esta_em_tela_cheia() -> bool:
	var modo := DisplayServer.window_get_mode()
	return modo == DisplayServer.WINDOW_MODE_FULLSCREEN or modo == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func alternar_tela_cheia(ativar: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if ativar else DisplayServer.WINDOW_MODE_WINDOWED)


func eh_web() -> bool:
	return OS.has_feature("web")


func eh_dispositivo_touch() -> bool:
	return DisplayServer.is_touchscreen_available()


func eh_retrato() -> bool:
	var tamanho: Vector2i = DisplayServer.window_get_size()
	if tamanho.x <= 0 or tamanho.y <= 0:
		if get_tree() != null and get_tree().root != null:
			tamanho = get_tree().root.size
	return tamanho.y > tamanho.x


func atualizar_escala_viewport() -> void:
	if get_tree() == null or get_tree().root == null:
		return
	var retrato: bool = eh_retrato()
	var codigo: int = 1 if retrato else 0
	if codigo == _ultimo_retrato:
		return
	_ultimo_retrato = codigo
	get_tree().root.content_scale_size = Vector2i(1080, 1920) if retrato else Vector2i(1920, 1080)
	orientacao_mudou.emit.call_deferred(retrato)


func _criar_textura_switch(ligado: bool) -> ImageTexture:
	var largura: int = 54
	var altura: int = 28
	var img := Image.create_empty(largura, altura, false, Image.FORMAT_RGBA8)
	var raio: float = altura * 0.5
	var ax: float = raio
	var bx: float = largura - raio
	var cy: float = altura * 0.5
	var knob_x: float = bx if ligado else ax
	var knob_r: float = raio - 4.0

	var cor_fundo: Color = Color(0.18, 0.68, 0.32, 1.0) if ligado else Color(0.28, 0.30, 0.36, 1.0)
	var cor_borda: Color = Color(0.45, 0.95, 0.55, 1.0) if ligado else Color(0.75, 0.78, 0.85, 1.0)
	var cor_bolinha: Color = Color(1.0, 1.0, 1.0, 1.0)

	for y in range(altura):
		var py: float = y + 0.5
		for x in range(largura):
			var px: float = x + 0.5
			var cx: float = clampf(px, ax, bx)
			var dist_capsula: float = Vector2(px - cx, py - cy).length() - (raio - 0.5)
			var alpha_capsula: float = clampf(0.5 - dist_capsula, 0.0, 1.0)
			if alpha_capsula <= 0.0:
				continue

			var t_borda: float = clampf(dist_capsula + 2.0, 0.0, 1.0)
			var cor: Color = cor_fundo.lerp(cor_borda, t_borda)
			cor.a = alpha_capsula

			var dist_knob: float = Vector2(px - knob_x, py - cy).length() - knob_r
			var alpha_knob: float = clampf(0.5 - dist_knob, 0.0, 1.0)
			if alpha_knob > 0.0:
				cor = cor.lerp(cor_bolinha, alpha_knob)
				cor.a = maxf(cor.a, alpha_knob)

			img.set_pixel(x, y, cor)

	return ImageTexture.create_from_image(img)


func estilizar_switch(switch_btn: CheckButton) -> void:
	if switch_btn == null:
		return

	if _tex_switch_on == null:
		_tex_switch_on = _criar_textura_switch(true)
	if _tex_switch_off == null:
		_tex_switch_off = _criar_textura_switch(false)

	switch_btn.add_theme_icon_override("checked", _tex_switch_on)
	switch_btn.add_theme_icon_override("unchecked", _tex_switch_off)
	switch_btn.add_theme_icon_override("checked_mirrored", _tex_switch_on)
	switch_btn.add_theme_icon_override("unchecked_mirrored", _tex_switch_off)

	switch_btn.add_theme_color_override("font_color", Color.WHITE)
	switch_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	switch_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	switch_btn.add_theme_color_override("font_hover_pressed_color", Color.WHITE)

	var estilo_normal := StyleBoxFlat.new()
	estilo_normal.bg_color = Color(0.14, 0.14, 0.19, 0.95)
	estilo_normal.border_color = Color(0.38, 0.40, 0.48, 0.85)
	estilo_normal.set_border_width_all(1)
	estilo_normal.set_corner_radius_all(8)
	estilo_normal.content_margin_left = 14.0
	estilo_normal.content_margin_right = 14.0
	estilo_normal.content_margin_top = 8.0
	estilo_normal.content_margin_bottom = 8.0

	var estilo_hover := StyleBoxFlat.new()
	estilo_hover.bg_color = Color(0.20, 0.20, 0.27, 0.98)
	estilo_hover.border_color = Color(0.95, 0.78, 0.3, 0.95)
	estilo_hover.set_border_width_all(1)
	estilo_hover.set_corner_radius_all(8)
	estilo_hover.content_margin_left = 14.0
	estilo_hover.content_margin_right = 14.0
	estilo_hover.content_margin_top = 8.0
	estilo_hover.content_margin_bottom = 8.0

	switch_btn.add_theme_stylebox_override("normal", estilo_normal)
	switch_btn.add_theme_stylebox_override("pressed", estilo_normal)
	switch_btn.add_theme_stylebox_override("hover", estilo_hover)
	switch_btn.add_theme_stylebox_override("hover_pressed", estilo_hover)
	switch_btn.add_theme_stylebox_override("focus", estilo_hover)

# Estado dos poderes
var poder_esc: int = 0
var poder_us: bool = false
var arg_carta: bool = false
var arg_troca: bool = false
var arg_carta_bot: bool = false
var arg_revelar: bool = false


#region Cartas e Baralho

func distribuir() -> void:
	if baralho.size() < 6:
		push_error("Baralho incompleto para distribuir cartas.")
		return

	for carta in baralho:
		carta.valor = carta.valor_base

	baralho.shuffle()
	maoP = baralho.slice(0, 3)
	maoO = baralho.slice(3, 6)

#endregion


#region Poderes

func poder() -> void:
	if poder_us or poder_ativo():
		return

	match poder_esc:
		1:
			arg_carta = true
		2:
			arg_troca = true
		3:
			arg_carta_bot = true
		4:
			arg_revelar = true


func poder_ativo() -> bool:
	return arg_carta or arg_troca or arg_carta_bot or arg_revelar


func cancelar_poder() -> void:
	arg_carta = false
	arg_troca = false
	arg_carta_bot = false
	arg_revelar = false


func resetar_poderes() -> void:
	poder_us = false
	cancelar_poder()


func criar_mascara_alpha(textura: Texture2D) -> BitMap:
	if textura == null:
		return null
	var img := textura.get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	var mascara := BitMap.new()
	mascara.create_from_image_alpha(img)
	return mascara


func sprite_poder(botao: TextureButton) -> void:
	var caminho := "res://sprites/GUI/BotaoPoder/Poder_" + str(poder_esc) + ".png"
	var textura: Texture2D
	if ResourceLoader.exists(caminho):
		textura = load(caminho)
	else:
		textura = load("res://sprites/PlaceHolders/Butao.png")

	botao.texture_normal = textura
	botao.texture_hover = textura
	botao.texture_pressed = textura
	botao.texture_disabled = textura
	botao.texture_click_mask = criar_mascara_alpha(textura)

	botao.ignore_texture_size = true
	botao.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	botao.custom_minimum_size = Vector2(180, 180)
	botao.size = Vector2(180, 180)
	botao.scale = Vector2.ONE

#endregion
