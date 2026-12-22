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
var _tex_switch_on_grande: ImageTexture
var _tex_switch_off_grande: ImageTexture
var _tex_slider_grabber: ImageTexture
var _tex_slider_grabber_grande: ImageTexture
var _cache_texturas_cortadas: Dictionary = {}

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


func eh_modo_mobile() -> bool:
	return eh_retrato() or eh_dispositivo_touch()


func configurar_fundo_cenario(fundo: TextureRect) -> void:
	if fundo == null:
		return
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fundo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func recortar_textura_centralizada(textura: Texture2D, margem_ratio: float = 0.08) -> Texture2D:
	if textura == null:
		return null
	var chave: String = ""
	if textura.resource_path != "":
		chave = "%s|%.3f" % [textura.resource_path, margem_ratio]
		if _cache_texturas_cortadas.has(chave):
			return _cache_texturas_cortadas[chave]
	var img := textura.get_image()
	if img == null:
		return textura
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var usado: Rect2i = img.get_used_rect()
	if usado.size.x <= 0 or usado.size.y <= 0:
		return textura
	var maior_lado: int = maxi(usado.size.x, usado.size.y)
	var lado: int = maxi(1, ceili(float(maior_lado) * (1.0 + maxf(margem_ratio, 0.0) * 2.0)))
	var destino := Image.create_empty(lado, lado, false, Image.FORMAT_RGBA8)
	var offset := Vector2i(
		floori((lado - usado.size.x) * 0.5),
		floori((lado - usado.size.y) * 0.5)
	)
	destino.blit_rect(img, usado, offset)
	var resultado := ImageTexture.create_from_image(destino)
	if chave != "":
		_cache_texturas_cortadas[chave] = resultado
	return resultado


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


func _criar_textura_switch(ligado: bool, largura: int = 54, altura: int = 28) -> ImageTexture:
	var img := Image.create_empty(largura, altura, false, Image.FORMAT_RGBA8)
	var raio: float = altura * 0.5
	var ax: float = raio
	var bx: float = largura - raio
	var cy: float = altura * 0.5
	var knob_x: float = bx if ligado else ax
	var knob_r: float = maxf(raio - (6.0 if altura >= 40 else 4.0), 4.0)
	var espessura_borda: float = 2.6 if altura >= 40 else 2.0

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

			var t_borda: float = clampf(dist_capsula + espessura_borda, 0.0, 1.0)
			var cor: Color = cor_fundo.lerp(cor_borda, t_borda)
			cor.a = alpha_capsula

			var dist_knob: float = Vector2(px - knob_x, py - cy).length() - knob_r
			var alpha_knob: float = clampf(0.5 - dist_knob, 0.0, 1.0)
			if alpha_knob > 0.0:
				cor = cor.lerp(cor_bolinha, alpha_knob)
				cor.a = maxf(cor.a, alpha_knob)

			img.set_pixel(x, y, cor)

	return ImageTexture.create_from_image(img)


func estilizar_switch(switch_btn: CheckButton, grande: bool = false) -> void:
	if switch_btn == null:
		return

	var tex_on: ImageTexture
	var tex_off: ImageTexture
	if grande:
		if _tex_switch_on_grande == null:
			_tex_switch_on_grande = _criar_textura_switch(true, 88, 46)
		if _tex_switch_off_grande == null:
			_tex_switch_off_grande = _criar_textura_switch(false, 88, 46)
		tex_on = _tex_switch_on_grande
		tex_off = _tex_switch_off_grande
	else:
		if _tex_switch_on == null:
			_tex_switch_on = _criar_textura_switch(true, 54, 28)
		if _tex_switch_off == null:
			_tex_switch_off = _criar_textura_switch(false, 54, 28)
		tex_on = _tex_switch_on
		tex_off = _tex_switch_off

	switch_btn.add_theme_icon_override("checked", tex_on)
	switch_btn.add_theme_icon_override("unchecked", tex_off)
	switch_btn.add_theme_icon_override("checked_mirrored", tex_on)
	switch_btn.add_theme_icon_override("unchecked_mirrored", tex_off)

	switch_btn.add_theme_color_override("font_color", Color.WHITE)
	switch_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	switch_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	switch_btn.add_theme_color_override("font_hover_pressed_color", Color.WHITE)

	var pad_h: float = 18.0 if grande else 14.0
	var pad_v: float = 12.0 if grande else 8.0
	var raio_borda: int = 10 if grande else 8

	var estilo_normal := StyleBoxFlat.new()
	estilo_normal.bg_color = Color(0.14, 0.14, 0.19, 0.95)
	estilo_normal.border_color = Color(0.38, 0.40, 0.48, 0.85)
	estilo_normal.set_border_width_all(2 if grande else 1)
	estilo_normal.set_corner_radius_all(raio_borda)
	estilo_normal.content_margin_left = pad_h
	estilo_normal.content_margin_right = pad_h
	estilo_normal.content_margin_top = pad_v
	estilo_normal.content_margin_bottom = pad_v

	var estilo_hover := StyleBoxFlat.new()
	estilo_hover.bg_color = Color(0.20, 0.20, 0.27, 0.98)
	estilo_hover.border_color = Color(0.95, 0.78, 0.3, 0.95)
	estilo_hover.set_border_width_all(2 if grande else 1)
	estilo_hover.set_corner_radius_all(raio_borda)
	estilo_hover.content_margin_left = pad_h
	estilo_hover.content_margin_right = pad_h
	estilo_hover.content_margin_top = pad_v
	estilo_hover.content_margin_bottom = pad_v

	switch_btn.add_theme_stylebox_override("normal", estilo_normal)
	switch_btn.add_theme_stylebox_override("pressed", estilo_normal)
	switch_btn.add_theme_stylebox_override("hover", estilo_hover)
	switch_btn.add_theme_stylebox_override("hover_pressed", estilo_hover)
	switch_btn.add_theme_stylebox_override("focus", estilo_hover)


func _criar_textura_grabber(diametro: int) -> ImageTexture:
	var img := Image.create_empty(diametro, diametro, false, Image.FORMAT_RGBA8)
	var centro: float = diametro * 0.5
	var raio: float = centro - 0.5
	var esp_borda: float = maxf(diametro * 0.12, 2.5)
	var cor_miolo := Color(0.98, 0.96, 0.90, 1.0)
	var cor_borda := Color(0.95, 0.78, 0.3, 1.0)

	for y in range(diametro):
		var py: float = y + 0.5
		for x in range(diametro):
			var px: float = x + 0.5
			var dist: float = Vector2(px - centro, py - centro).length() - raio
			var alpha: float = clampf(0.5 - dist, 0.0, 1.0)
			if alpha <= 0.0:
				continue
			var t_borda: float = clampf(dist + esp_borda, 0.0, 1.0)
			var cor: Color = cor_miolo.lerp(cor_borda, t_borda)
			cor.a = alpha
			img.set_pixel(x, y, cor)

	return ImageTexture.create_from_image(img)


func estilizar_slider(slider: HSlider, grande: bool = false) -> void:
	if slider == null:
		return

	var tex_grabber: ImageTexture
	if grande:
		if _tex_slider_grabber_grande == null:
			_tex_slider_grabber_grande = _criar_textura_grabber(40)
		tex_grabber = _tex_slider_grabber_grande
	else:
		if _tex_slider_grabber == null:
			_tex_slider_grabber = _criar_textura_grabber(22)
		tex_grabber = _tex_slider_grabber

	slider.add_theme_icon_override("grabber", tex_grabber)
	slider.add_theme_icon_override("grabber_highlight", tex_grabber)

	var half_track: float = 7.0 if grande else 4.0
	var raio: int = 8 if grande else 5

	var trilho := StyleBoxFlat.new()
	trilho.bg_color = Color(0.16, 0.16, 0.22, 0.98)
	trilho.border_color = Color(0.45, 0.42, 0.32, 0.75)
	trilho.set_border_width_all(1)
	trilho.set_corner_radius_all(raio)
	trilho.content_margin_top = half_track
	trilho.content_margin_bottom = half_track

	var preenchido := StyleBoxFlat.new()
	preenchido.bg_color = Color(0.95, 0.78, 0.3, 0.95)
	preenchido.set_corner_radius_all(raio)
	preenchido.content_margin_top = half_track
	preenchido.content_margin_bottom = half_track

	var preenchido_hl := StyleBoxFlat.new()
	preenchido_hl.bg_color = Color(1.0, 0.86, 0.42, 1.0)
	preenchido_hl.set_corner_radius_all(raio)
	preenchido_hl.content_margin_top = half_track
	preenchido_hl.content_margin_bottom = half_track

	slider.add_theme_stylebox_override("slider", trilho)
	slider.add_theme_stylebox_override("grabber_area", preenchido)
	slider.add_theme_stylebox_override("grabber_area_highlight", preenchido_hl)
	slider.custom_minimum_size.y = 48.0 if grande else 28.0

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

	textura = recortar_textura_centralizada(textura, 0.06)
	botao.texture_normal = textura
	botao.texture_hover = textura
	botao.texture_pressed = textura
	botao.texture_disabled = textura
	botao.texture_click_mask = null if eh_dispositivo_touch() else criar_mascara_alpha(textura)

	botao.ignore_texture_size = true
	botao.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	botao.custom_minimum_size = Vector2(180, 180)
	botao.size = Vector2(180, 180)
	botao.scale = Vector2.ONE

#endregion
