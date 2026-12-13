extends Node

# Cartas e mãos
var baralho: Array[Carta] = []
var maoP: Array[Carta] = []
var maoO: Array[Carta] = []

# Estado da partida
var jogador_comeca_proxima_partida: bool = true

# Configurações de áudio e vídeo
var volume_musica: float = 0.5
var musica_mutada: bool = false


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
	botao.custom_minimum_size = Vector2(244, 244)
	botao.size = Vector2(244, 244)
	botao.scale = Vector2.ONE

#endregion
