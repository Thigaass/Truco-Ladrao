class_name BotAI
extends RefCounted

enum EstiloMao {
	EQUILIBRADO,
	AGRESSIVO,
	CAUTELOSO,
	MALANDRO,
}

# Memória da partida (persiste entre mãos)
var jogador_trucos_pedidos: int = 0
var jogador_blefes_detectados: int = 0
var jogador_maos_fortes_com_truco: int = 0
var suspeita_blefe_base: float = 0.0

# Estado da mão atual
var estilo_mao: int = EstiloMao.EQUILIBRADO
var bot_blefando_nesta_mao: bool = false
var jogador_trucou_nesta_mao: bool = false
var cartas_jogador_vistas: Array[int] = []
var cartas_bot_vistas: Array[int] = []
var poder_jogador_usado: int = 0


func iniciar_nova_mao() -> void:
	bot_blefando_nesta_mao = false
	jogador_trucou_nesta_mao = false
	cartas_jogador_vistas.clear()
	cartas_bot_vistas.clear()
	poder_jogador_usado = 0

	var sorteio: float = randf()
	if sorteio < 0.45:
		estilo_mao = EstiloMao.EQUILIBRADO
	elif sorteio < 0.70:
		estilo_mao = EstiloMao.AGRESSIVO
	elif sorteio < 0.85:
		estilo_mao = EstiloMao.CAUTELOSO
	else:
		estilo_mao = EstiloMao.MALANDRO


func registrar_carta_jogador(valor_carta: int) -> void:
	cartas_jogador_vistas.append(valor_carta)


func registrar_carta_bot(valor_carta: int) -> void:
	cartas_bot_vistas.append(valor_carta)


func registrar_truco_jogador() -> void:
	jogador_trucou_nesta_mao = true
	jogador_trucos_pedidos += 1


func registrar_poder_jogador(poder: int) -> void:
	poder_jogador_usado = poder


func registrar_fim_mao(jogador_venceu: bool, foi_fuga: bool) -> void:
	if jogador_trucou_nesta_mao and not foi_fuga and not cartas_jogador_vistas.is_empty():
		var max_v: int = 0
		for v in cartas_jogador_vistas:
			max_v = maxi(max_v, v)

		if not jogador_venceu and max_v <= 8:
			jogador_blefes_detectados += 1
		elif max_v >= 10:
			jogador_maos_fortes_com_truco += 1

		suspeita_blefe_base = clampf(
			(float(jogador_blefes_detectados) * 0.16) - (float(jogador_maos_fortes_com_truco) * 0.07),
			-0.25,
			0.45
		)


func escolher_indice_carta(cartas_bot: Array[Carta], estado: Dictionary) -> int:
	if cartas_bot.size() <= 1:
		return 0

	var vaza_atual: int = estado.get("vaza_atual", 0)
	var cartas_na_vaza: int = estado.get("cartas_na_vaza", 0)
	var valor_mesa: int = estado.get("valor_mesa", 0)
	var w_count: int = estado.get("W", 0)
	var l_count: int = estado.get("L", 0)
	var e_count: int = estado.get("E", 0)

	var indices_ordenados: Array[int] = _ordenar_indices_por_valor(cartas_bot)
	var idx_min: int = indices_ordenados[0]
	var idx_max: int = indices_ordenados[indices_ordenados.size() - 1]

	# Bot respondendo à carta já jogada pelo jogador
	if cartas_na_vaza == 1:
		var melhor_ganhadora: int = -1
		var melhor_empate: int = -1

		for idx in indices_ordenados:
			var v: int = cartas_bot[idx].valor
			if v > valor_mesa and melhor_ganhadora == -1:
				melhor_ganhadora = idx
			elif v == valor_mesa and melhor_empate == -1:
				melhor_empate = idx

		# Bot já venceu 1 vaza: vencer ou empatar fecha a mão imediatamente
		if l_count == 1:
			for idx in indices_ordenados:
				if cartas_bot[idx].valor >= valor_mesa:
					return idx
			return idx_min

		# 1ª vaza empatada: quem ganhar leva a mão
		if e_count == 1:
			if melhor_ganhadora != -1:
				return melhor_ganhadora
			if vaza_atual == 1 and melhor_empate != -1:
				var melhor_restante: int = _maior_valor_excluindo(cartas_bot, melhor_empate)
				if melhor_restante >= 8 or randf() < 0.75:
					return melhor_empate
			return idx_min

		# Jogador já venceu 1 vaza: empatar não serve, precisa superar
		if w_count == 1:
			if melhor_ganhadora != -1:
				return melhor_ganhadora
			return idx_min

		# 1ª vaza (0 x 0)
		if vaza_atual == 0:
			# Armadilha de melar a 1ª se tiver manilha forte na mão
			if melhor_empate != -1:
				var maior_outro: int = _maior_valor_excluindo(cartas_bot, melhor_empate)
				if maior_outro >= 12 and randf() < 0.75:
					return melhor_empate

			# Evitar queimar Zap/Copas em carta média/fraca se o resto for fraco
			if melhor_ganhadora != -1 and cartas_bot[melhor_ganhadora].valor >= 13 and valor_mesa <= 10:
				var maior_outro_sem_ganhadora: int = _maior_valor_excluindo(cartas_bot, melhor_ganhadora)
				if maior_outro_sem_ganhadora <= 7:
					var chance_guardar: float = 0.40 if estilo_mao in [EstiloMao.MALANDRO, EstiloMao.EQUILIBRADO] else 0.15
					if randf() < chance_guardar:
						return idx_min

			if melhor_ganhadora != -1:
				return melhor_ganhadora
			if melhor_empate != -1 and _maior_valor_excluindo(cartas_bot, melhor_empate) >= 9:
				return melhor_empate
			return idx_min

		if melhor_ganhadora != -1:
			return melhor_ganhadora
		return idx_min

	# Bot começando a vaza
	if e_count == 1:
		return idx_max

	if vaza_atual == 0 and indices_ordenados.size() == 3:
		var idx_mid: int = indices_ordenados[1]
		var val_mid: int = cartas_bot[idx_mid].valor
		var val_max: int = cartas_bot[idx_max].valor

		# Mão com duas cartas fortes: geralmente sai com a do meio e guarda a maior
		if val_mid >= 9 and val_max >= 11:
			if estilo_mao == EstiloMao.MALANDRO and randf() < 0.25:
				return idx_min
			return idx_mid

		# Uma manilha e resto fraco: alterna entre garantir a 1ª ou chamar o blefe com a menor
		if val_max >= 11 and val_mid <= 7:
			if randf() < 0.55:
				return idx_max
			return idx_min

		# Mão média/fraca
		var r: float = randf()
		if r < 0.40:
			return idx_max
		if r < 0.65:
			return idx_mid
		return idx_min

	if vaza_atual == 1 and indices_ordenados.size() == 2:
		var val_min: int = cartas_bot[idx_min].valor
		var val_max_2: int = cartas_bot[idx_max].valor

		if l_count == 1:
			if val_max_2 >= 12 and val_min <= 7 and (estilo_mao == EstiloMao.MALANDRO or randf() < 0.30):
				return idx_min
			return idx_max

		if w_count == 1:
			if val_min >= 10 and val_max_2 >= 10:
				return idx_min
			return idx_max

	return idx_max


func _coletar_valores_bot(cartas_bot: Array[Carta], estado: Dictionary) -> Array[int]:
	var valores: Array[int] = []
	for carta in cartas_bot:
		valores.append(carta.valor)

	var cartas_na_vaza: int = estado.get("cartas_na_vaza", 0)
	var jogador_comecou_vaza: bool = estado.get("jogador_comecou_vaza", true)
	var valor_bot_mesa: int = estado.get("valor_bot_mesa", 0)
	if cartas_na_vaza == 1 and not jogador_comecou_vaza and valor_bot_mesa > 0:
		valores.append(valor_bot_mesa)
	return valores


func _maior_valor(valores: Array[int]) -> int:
	var maior: int = 0
	for v in valores:
		maior = maxi(maior, v)
	return maior


func _contar_cartas_imbativeis(valores_bot: Array[int]) -> int:
	var vistas: Array[int] = []
	vistas.append_array(cartas_jogador_vistas)
	vistas.append_array(cartas_bot_vistas)
	vistas.append_array(valores_bot)

	var max_nao_vista: int = 10
	for manilha in [14, 13, 12, 11]:
		if not vistas.has(manilha):
			max_nao_vista = manilha
			break

	if poder_jogador_usado == 1:
		max_nao_vista += 1

	var imbativeis: int = 0
	for v in valores_bot:
		if v > max_nao_vista:
			imbativeis += 1
	return imbativeis


func _eh_vitoria_imediata(maior_bruto: int, estado: Dictionary) -> bool:
	var cartas_na_vaza: int = estado.get("cartas_na_vaza", 0)
	var jogador_comecou_vaza: bool = estado.get("jogador_comecou_vaza", true)
	if cartas_na_vaza != 1 or not jogador_comecou_vaza:
		return false

	var vaza_atual: int = estado.get("vaza_atual", 0)
	var valor_mesa: int = estado.get("valor_mesa", 0)
	var w_count: int = estado.get("W", 0)
	var l_count: int = estado.get("L", 0)
	var e_count: int = estado.get("E", 0)
	var primeiramao: int = estado.get("primeiramao", 0)

	return (
		(l_count == 1 and w_count == 0 and maior_bruto >= valor_mesa)
		or (e_count == 1 and maior_bruto > valor_mesa)
		or (vaza_atual == 2 and (maior_bruto > valor_mesa or (maior_bruto == valor_mesa and primeiramao == 2)))
	)


func _tem_vitoria_garantida(cartas_bot: Array[Carta], estado: Dictionary) -> bool:
	var valores: Array[int] = _coletar_valores_bot(cartas_bot, estado)
	if valores.is_empty():
		return false

	var maior_bruto: int = _maior_valor(valores)
	if _eh_vitoria_imediata(maior_bruto, estado):
		return true

	var vaza_atual: int = estado.get("vaza_atual", 0)
	var l_count: int = estado.get("L", 0)
	var e_count: int = estado.get("E", 0)
	var imbativeis: int = _contar_cartas_imbativeis(valores)

	if imbativeis >= 2:
		return true
	if imbativeis >= 1 and (l_count == 1 or e_count >= 1 or vaza_atual == 2):
		return true
	return false


func avaliar_forca_mao(cartas_bot: Array[Carta], estado: Dictionary) -> float:
	var valores: Array[int] = _coletar_valores_bot(cartas_bot, estado)
	if valores.is_empty():
		return 0.0

	var cartas_na_vaza: int = estado.get("cartas_na_vaza", 0)
	var jogador_comecou_vaza: bool = estado.get("jogador_comecou_vaza", true)
	var vaza_atual: int = estado.get("vaza_atual", 0)
	var valor_mesa: int = estado.get("valor_mesa", 0)
	var w_count: int = estado.get("W", 0)
	var l_count: int = estado.get("L", 0)
	var e_count: int = estado.get("E", 0)
	var primeiramao: int = estado.get("primeiramao", 0)

	var maior_bruto: int = _maior_valor(valores)

	# Checagem matemática imediata ou vitória garantida pelas cartas restantes
	if _tem_vitoria_garantida(cartas_bot, estado):
		return 0.98

	if cartas_na_vaza == 1 and jogador_comecou_vaza:
		var derrota_imediata: bool = (
			(w_count == 1 and l_count == 0 and maior_bruto <= valor_mesa)
			or (e_count == 1 and maior_bruto < valor_mesa)
			or (vaza_atual == 2 and (maior_bruto < valor_mesa or (maior_bruto == valor_mesa and primeiramao == 1)))
		)
		if derrota_imediata:
			return 0.02

	# Considera manilhas altas já vistas na mesa (ex: se o Zap já saiu, Copas sobe de valor efetivo)
	var vistas: Array[int] = []
	vistas.append_array(cartas_jogador_vistas)
	vistas.append_array(cartas_bot_vistas)
	var zap_saiu: bool = vistas.has(14)
	var copas_saiu: bool = vistas.has(13)
	var espadilha_saiu: bool = vistas.has(12)

	var valores_ajustados: Array[float] = []
	for v in valores:
		var efetivo: float = float(v)
		if v == 13 and zap_saiu:
			efetivo += 0.8
		elif v == 12 and zap_saiu and copas_saiu:
			efetivo += 0.9
		elif v == 11 and zap_saiu and copas_saiu and espadilha_saiu:
			efetivo += 1.0
		valores_ajustados.append(clampf(efetivo, 1.0, 14.5))

	valores_ajustados.sort()
	valores_ajustados.reverse()

	var forca_base: float = 0.0
	if e_count == 1 or valores_ajustados.size() == 1:
		forca_base = clampf((valores_ajustados[0] - 1.0) / 13.0, 0.0, 1.0)
	elif valores_ajustados.size() == 2:
		var norm1: float = clampf((valores_ajustados[0] - 1.0) / 13.0, 0.0, 1.0)
		var norm2: float = clampf((valores_ajustados[1] - 1.0) / 13.0, 0.0, 1.0)
		forca_base = norm1 * 0.65 + norm2 * 0.35
	else:
		var n1: float = clampf((valores_ajustados[0] - 1.0) / 13.0, 0.0, 1.0)
		var n2: float = clampf((valores_ajustados[1] - 1.0) / 13.0, 0.0, 1.0)
		var n3: float = clampf((valores_ajustados[2] - 1.0) / 13.0, 0.0, 1.0)
		forca_base = n1 * 0.50 + n2 * 0.35 + n3 * 0.15

	if l_count == 1 and w_count == 0:
		forca_base += 0.22
	elif w_count == 1 and l_count == 0:
		forca_base -= 0.20

	if vaza_atual == 2:
		if primeiramao == 2:
			forca_base += 0.08
		elif primeiramao == 1:
			forca_base -= 0.08

	if poder_jogador_usado in [1, 3, 4]:
		forca_base -= 0.05

	return clampf(forca_base, 0.0, 1.0)


func calcular_suspeita_blefe(estado: Dictionary) -> float:
	var suspeita: float = suspeita_blefe_base
	var l_count: int = estado.get("L", 0)
	var pponto: int = estado.get("pponto", 0)
	var bponto: int = estado.get("bponto", 0)

	if l_count == 1 and not cartas_jogador_vistas.is_empty():
		var ultima_jogador: int = cartas_jogador_vistas[cartas_jogador_vistas.size() - 1]
		if ultima_jogador <= 6:
			suspeita += 0.16

	if bponto >= 9 and pponto <= 6:
		suspeita += 0.10

	var jogador_mostrou_manilha: bool = false
	for v in cartas_jogador_vistas:
		if v >= 11:
			jogador_mostrou_manilha = true
			break

	if jogador_mostrou_manilha or poder_jogador_usado == 1:
		suspeita -= 0.12

	suspeita += randf_range(-0.08, 0.08)
	return clampf(suspeita, -0.25, 0.55)


func decidir_pedir_truco(cartas_bot: Array[Carta], estado: Dictionary) -> bool:
	var truco: int = estado.get("truco", 0)
	var ultimo_a_trucar: int = estado.get("ultimo_a_trucar", 0)
	var pponto: int = estado.get("pponto", 0)
	var bponto: int = estado.get("bponto", 0)
	var cartas_na_vaza: int = estado.get("cartas_na_vaza", 0)
	var jogador_comecou_vaza: bool = estado.get("jogador_comecou_vaza", true)
	var valor_mesa: int = estado.get("valor_mesa", 0)
	var vaza_atual: int = estado.get("vaza_atual", 0)
	var l_count: int = estado.get("L", 0)

	if truco >= 4 or ultimo_a_trucar == 2 or pponto >= 11 or bponto >= 11:
		return false

	var proximo_nivel: int = truco + 1
	var blefe_ultimo_turno_carta_fraca: bool = (
		vaza_atual == 2
		and cartas_na_vaza == 1
		and jogador_comecou_vaza
		and valor_mesa > 0
		and valor_mesa <= 7
	)

	var forca: float = avaliar_forca_mao(cartas_bot, estado)
	if forca <= 0.05:
		if blefe_ultimo_turno_carta_fraca and proximo_nivel <= 2:
			var chance_blefe_final: float = 0.20
			match estilo_mao:
				EstiloMao.CAUTELOSO:
					chance_blefe_final = 0.10
				EstiloMao.AGRESSIVO:
					chance_blefe_final = 0.28
				EstiloMao.MALANDRO:
					chance_blefe_final = 0.34
			if valor_mesa <= 5:
				chance_blefe_final += 0.06
			if proximo_nivel == 2:
				chance_blefe_final -= 0.10
			if randf() < maxf(chance_blefe_final, 0.0):
				bot_blefando_nesta_mao = true
				return true

		if truco == 0 and vaza_atual == 2 and estilo_mao in [EstiloMao.MALANDRO, EstiloMao.AGRESSIVO]:
			if randf() < 0.10:
				bot_blefando_nesta_mao = true
				return true
		return false

	var valores: Array[int] = _coletar_valores_bot(cartas_bot, estado)
	var maior_bruto: int = _maior_valor(valores)

	if _tem_vitoria_garantida(cartas_bot, estado):
		if vaza_atual == 0 and not _eh_vitoria_imediata(maior_bruto, estado):
			return randf() < 0.85
		return true

	# Mão praticamente ganha: pede com alta frequência para pressionar o jogador
	if forca >= 0.95:
		return randf() < (0.85 if vaza_atual == 0 else 0.92)

	var limiares: Array[float] = [0.66, 0.76, 0.85, 0.91]
	var limiar: float = limiares[clampi(proximo_nivel - 1, 0, 3)]

	match estilo_mao:
		EstiloMao.AGRESSIVO:
			limiar -= 0.05
		EstiloMao.CAUTELOSO:
			limiar += 0.06
		EstiloMao.MALANDRO:
			limiar -= 0.02

	if forca >= limiar:
		var margem: float = clampf((forca - limiar) / 0.25, 0.0, 1.0)
		var base_chance: float = 0.62 if proximo_nivel == 1 else 0.68
		var chance_valor: float = clampf(base_chance + margem * 0.28, 0.62, 0.94)
		if forca >= 0.72 and maior_bruto >= 14 and vaza_atual == 0 and proximo_nivel == 1:
			chance_valor = maxf(chance_valor, 0.82)
		if randf() < chance_valor:
			return true

	# Blefe ocasional para deixar a partida divertida e imprevisível
	if forca < 0.48 and proximo_nivel <= 2:
		var chance_blefe: float = 0.13
		match estilo_mao:
			EstiloMao.CAUTELOSO:
				chance_blefe = 0.06
			EstiloMao.AGRESSIVO:
				chance_blefe = 0.20
			EstiloMao.MALANDRO:
				chance_blefe = 0.24

		if l_count == 1 or bot_blefando_nesta_mao:
			chance_blefe += 0.08
		if blefe_ultimo_turno_carta_fraca:
			chance_blefe += 0.10
		if proximo_nivel == 2:
			chance_blefe -= 0.08

		if randf() < maxf(chance_blefe, 0.0):
			bot_blefando_nesta_mao = true
			return true

	return false


func decidir_resposta_truco(cartas_bot: Array[Carta], estado: Dictionary, proximo_nivel: int) -> String:
	var pponto: int = estado.get("pponto", 0)
	var ponto: int = estado.get("ponto", 1)
	var perderia_se_correr: bool = (pponto + ponto) >= 12

	var forca: float = avaliar_forca_mao(cartas_bot, estado)
	var suspeita: float = calcular_suspeita_blefe(estado)

	if forca <= 0.05 and not perderia_se_correr:
		if proximo_nivel == 1 and estilo_mao == EstiloMao.MALANDRO and randf() < 0.06:
			bot_blefando_nesta_mao = true
			return "aumentar"
		return "correr"

	var forca_efetiva: float = forca + suspeita * 0.45 + randf_range(-0.07, 0.07)
	if estilo_mao == EstiloMao.AGRESSIVO:
		forca_efetiva += 0.05
	elif estilo_mao == EstiloMao.CAUTELOSO:
		forca_efetiva -= 0.05

	var limiares_aceitar: Array[float] = [0.42, 0.55, 0.67, 0.77]
	var limiares_aumentar: Array[float] = [0.73, 0.83, 0.90, 2.0]
	var idx_lvl: int = clampi(proximo_nivel - 1, 0, 3)

	if _tem_vitoria_garantida(cartas_bot, estado):
		return "aumentar" if proximo_nivel < 4 else "aceitar"

	if proximo_nivel < 4:
		if forca_efetiva >= limiares_aumentar[idx_lvl] and randf() < 0.65:
			return "aumentar"

		if suspeita >= 0.20 and proximo_nivel <= 2:
			var chance_contra_blefe: float = 0.04 if estilo_mao == EstiloMao.CAUTELOSO else 0.12
			if randf() < chance_contra_blefe:
				bot_blefando_nesta_mao = true
				return "aumentar"

	if forca_efetiva >= limiares_aceitar[idx_lvl] or perderia_se_correr:
		return "aceitar"

	return "correr"


func decidir_mao_de_onze(cartas_bot: Array[Carta], estado: Dictionary) -> bool:
	var forca: float = avaliar_forca_mao(cartas_bot, estado)
	var pponto: int = estado.get("pponto", 0)
	var limiar: float = 0.48

	match estilo_mao:
		EstiloMao.AGRESSIVO:
			limiar -= 0.06
		EstiloMao.CAUTELOSO:
			limiar += 0.07
		EstiloMao.MALANDRO:
			limiar -= 0.02

	if pponto >= 9:
		limiar += 0.05
	elif pponto <= 6:
		limiar -= 0.04

	var forca_efetiva: float = forca + randf_range(-0.04, 0.04)
	return forca_efetiva >= limiar


func _ordenar_indices_por_valor(cartas_bot: Array[Carta]) -> Array[int]:
	var indices: Array[int] = []
	for i in range(cartas_bot.size()):
		indices.append(i)
	indices.sort_custom(func(a: int, b: int) -> bool:
		return cartas_bot[a].valor < cartas_bot[b].valor
	)
	return indices


func _maior_valor_excluindo(cartas_bot: Array[Carta], indice_excluido: int) -> int:
	var maior: int = 0
	for i in range(cartas_bot.size()):
		if i != indice_excluido:
			maior = maxi(maior, cartas_bot[i].valor)
	return maior
