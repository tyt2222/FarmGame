class_name Routines
## O dia de cada morador. "dias" tem uma letra por dia, de segunda a domingo, e cada letra e uma lista de [hora de sair, lugar].
## O dia comeca as 5h: quem dorme depois da meia-noite usa horas acima de 24. De "dorme" ate "acorda" fica na cama. Quem mora
## numa casa sai pela porta dela; os lugares estao em PLACES e "banco:2" e o lugar 2 da lista "banco".

const DAYS := ["segunda", "terça", "quarta", "quinta", "sexta", "sábado", "domingo"]
const DAWN := 5.0

## Onde se fica: "casa" (espaco da casa; "at" sem "chao" e na varanda), "dentro" (sala de alguem), "pier" (espaco do pier) ou "pos"
## (x, z no mundo). Com varios lugares, quem chega fica no pedido (banco:2) ou no primeiro livre. look: para onde olha, no mesmo espaco. act: animacao ou trabalho (Villager.TOOLS). seat: altura do assento.
const PLACES := {
	# trabalho
	"estaleiro": {"oficio": "carpinteiro"},
	"peixaria": {"oficio": "peixeira"},
	"forja": {"casa": "otto", "at": Vector3(-0.72, 0, -0.72), "look": Vector3(-1.42, 0, -0.72), "act": "martelar"},
	"defumadouro": {"casa": "tess", "chao": true, "at": Vector3(3.42, 0, -1.55), "look": Vector3(3.7, 0, -2.27), "act": "mexer"},
	"salinas": {"casa": "bea", "chao": true, "at": Vector3(6.0, 0, 2.15), "look": Vector3(7.45, 0, 2.15), "act": "rodo"},
	"balcao_da_taverna": {"dentro": "jo", "at": [Vector3(2.85, 0, -2.3)], "look": Vector3(0, 0, -2.3), "act": "parado"},
	"tenda": {"pos": Vector2(4.6, 41.4), "look": Vector2(1.5, 39.0), "act": "parado"},
	"consultorio": {"dentro": "helen", "act": "parado"},
	"prefeitura": {"dentro": "abel", "act": "maos_na_cintura"},
	"altar": {"dentro": "ignatius", "at": [Vector3(1.35, 0, -4.7)], "look": Vector3(0, 0, -1.0), "act": "parado"},
	"ajudar_no_estaleiro": {"obra": Vector3(1.7, 0, 4.7), "look": Vector3(0, 0, 1.0), "act": "rodo"},
	"farol": {"pos": Vector2(38.6, 29.6), "look": Vector2(34.0, 24.0), "act": "rodo"},
	"costura": {"casa": "barlow", "at": Vector3(1.0, 0, -0.75), "look": Vector3(1.0, 0, 3.0), "act": "costurar"},
	"renda": {"casa": "cecily", "at": Vector3(0.9, 0, -0.75), "look": Vector3(0.9, 0, 3.0), "act": "costurar"},
	"varrer_a_capela": {"casa": "ignatius", "at": Vector3(1.3, 0, -0.7), "look": Vector3(1.0, 0, 3.0), "act": "rodo"},
	"consertar_o_pier": {"pier": Vector3(-0.55, 0, 5.4), "look": Vector3(-3.0, 0, 5.4), "act": "martelar"},
	# praca
	"banco": {"bancos": true, "seat": 0.465, "act": "sentado"},
	"fonte": {"list": [Vector2(3.4, 1.2), Vector2(-1.1, 0.9), Vector2(0.3, -2.4), Vector2(2.4, -2.2), Vector2(-0.2, 2.2)], "look": Vector2(1.2, 0.0), "act": "maos_na_cintura"},
	"conversa": {"list": [Vector2(-0.3, 12.4), Vector2(-0.3, 13.6), Vector2(6.3, 19.9), Vector2(7.4, 19.9), Vector2(-11.0, -8.4), Vector2(-12.0, -7.8)], "pares": true, "act": "parado"},
	"fregues": {"casa": "lorraine", "chao": true, "at": [Vector3(2.1, 0, 1.15), Vector3(3.0, 0, 1.3), Vector3(2.2, 0, 2.0), Vector3(3.2, 0, 2.2)], "look": Vector3(1.8, 0, -0.7), "act": "parado"},
	"fregues_da_forja": {"casa": "otto", "chao": true, "at": Vector3(0.2, 0, 1.6), "look": Vector3(-1.4, 0, -0.7), "act": "parado"},
	"fregues_da_tenda": {"list": [Vector2(3.4, 39.6), Vector2(4.5, 39.4)], "look": Vector2(4.6, 41.4), "act": "parado"},
	"horta": {"pos": Vector2(-4.2, 14.3), "look": Vector2(-5.0, 13.4), "act": "rodo"},
	"varal": {"pos": Vector2(-4.2, 16.6), "look": Vector2(-5.4, 16.6), "act": "costurar"},
	"horta_da_cecily": {"pos": Vector2(11.6, 10.4), "look": Vector2(10.8, 9.0), "act": "rodo"},
	"brincar": {"list": [Vector2(-1.4, 7.4), Vector2(3.6, 4.4), Vector2(-9.0, 26.5)], "look": Vector2(1.2, 0.0), "act": "acenar"},
	# mar
	"pesca_no_pier": {"pier": Vector3(-1.6, 0, 10.15), "look": Vector3(-1.6, 0, 14.0), "act": "pescar"},
	"pesca_no_pier_2": {"pier": Vector3(-2.7, 0, 8.7), "look": Vector3(-7.0, 0, 8.7), "act": "pescar"},
	"ver_o_mar": {"pier": [Vector3(0.6, 0, 7.2), Vector3(0.6, 0, 9.2)], "look": Vector3(6.0, 0, 9.0), "act": "maos_na_cintura"},
	"pesca_na_praia": {"pos": Vector2(-24.4, 30.4), "look": Vector2(-30.0, 39.0), "act": "pescar"},
	"conchas": {"list": [Vector2(-3.6, 41.6), Vector2(12.6, 36.4), Vector2(-1.8, 42.2)], "look": Vector2(4.0, 60.0), "act": "parado"},
	"praia_do_oeste": {"list": [Vector2(-37.6, 9.4), Vector2(-38.0, 3.0)], "look": Vector2(-60.0, 6.0), "act": "maos_na_cintura"},
	"praia_do_leste": {"list": [Vector2(36.2, 4.0), Vector2(33.0, 9.6), Vector2(35.0, 6.8)], "look": Vector2(60.0, 6.0), "act": "maos_na_cintura"},
	"mirante": {"pos": Vector2(25.4, 22.2), "look": Vector2(41.0, 32.0), "act": "maos_na_cintura"},
	# dentro
	"missa": {"dentro": "ignatius", "at": [Vector3(-1.2, 0, -1.45), Vector3(1.2, 0, -1.45), Vector3(-2.1, 0, -1.45), Vector3(2.1, 0, -1.45), Vector3(-1.2, 0, -2.4), Vector3(1.2, 0, -2.4),
		Vector3(-2.1, 0, -2.4), Vector3(2.1, 0, -2.4), Vector3(-1.2, 0, -3.35), Vector3(1.2, 0, -3.35), Vector3(-2.1, 0, -3.35), Vector3(2.1, 0, -3.35)], "look": Vector3(0, 0, -30.0), "seat": 0.45, "act": "sentado"},
	"balcao": {"dentro": "jo", "at": [Vector3(1.6, 0, -1.48), Vector3(1.6, 0, -2.12), Vector3(1.6, 0, -2.76), Vector3(1.6, 0, -3.4)], "look": Vector3(30.0, 0, -2.4), "seat": 0.66, "act": "sentado"},
	"taverna": {"dentro": "jo", "act": "parado"},
}

const ALL := {
	"Ben Hale": {"mora": "ben", "acorda": 6.0, "dorme": 21.8, "dias": "UUUUUSD",
		"U": [[7.4, "estaleiro"], [12.0, "ver_o_mar"], [13.0, "estaleiro"], [17.0, "casa"], [18.6, "balcao:0"], [20.7, "casa"]],
		"S": [[7.4, "estaleiro"], [12.0, "casa"], [14.5, "fregues_da_forja"], [16.0, "banco:0"], [18.4, "balcao:0"], [20.7, "casa"]],
		"D": [[9.2, "missa:0"], [11.2, "banco:0"], [13.0, "casa"], [15.0, "pesca_no_pier_2"], [18.0, "casa"]]},
	"Lorraine Pike": {"mora": "lorraine", "acorda": 6.0, "dorme": 22.0, "dias": "UUUUUSD",
		"U": [[7.0, "peixaria"], [17.0, "casa"], [18.5, "fonte:0"], [19.5, "taverna"], [21.3, "casa"]],
		"S": [[7.0, "peixaria"], [13.0, "casa"], [15.0, "ver_o_mar"], [17.5, "casa"], [19.5, "taverna"], [21.3, "casa"]],
		"D": [[9.5, "missa:1"], [11.2, "conversa:0"], [13.0, "casa"], [16.0, "banco:2"], [18.0, "casa"]]},
	"Toby Wren": {"mora": "toby", "acorda": 10.0, "dorme": 26.5, "dias": "UUUUUSU",
		"U": [[11.0, "farol"], [14.0, "casa"], [15.5, "mirante"], [17.3, "farol"], [22.0, "casa"]],
		"S": [[11.0, "farol"], [14.0, "fonte:1"], [15.6, "banco:4"], [17.2, "farol"], [22.0, "casa"]]},
	"Marina Cole": {"mora": "marina", "acorda": 5.5, "dorme": 22.5, "dias": "UUVUVSD",
		"U": [[6.0, "pesca_na_praia"], [10.5, "fregues"], [12.0, "casa"], [14.5, "pesca_no_pier_2"], [18.0, "balcao:1"], [20.8, "casa"]],
		"V": [[6.0, "pesca_no_pier_2"], [11.0, "fregues"], [12.5, "casa"], [15.0, "pesca_na_praia"], [18.5, "casa"]],
		"S": [[7.0, "pesca_na_praia"], [11.0, "casa"], [14.0, "praia_do_oeste:0"], [17.5, "fonte:2"], [18.8, "balcao:1"], [21.2, "casa"]],
		"D": [[8.5, "pesca_na_praia"], [13.0, "casa"], [16.0, "fonte:2"], [18.0, "casa"]]},
	"Grandpa Jonah": {"mora": "jonah", "acorda": 5.4, "dorme": 21.0, "passo": 0.95, "dias": "UUUUUSD",
		"U": [[5.8, "pesca_no_pier"], [11.0, "banco:3"], [13.0, "casa"], [15.5, "praia_do_oeste:0"], [18.0, "casa"]],
		"S": [[5.8, "pesca_no_pier"], [12.0, "banco:3"], [16.0, "taverna"], [18.6, "casa"]],
		"D": [[8.4, "missa:2"], [11.2, "banco:3"], [14.0, "casa"]]},
	"Nina Barlow": {"mora": "barlow", "acorda": 7.0, "dorme": 20.5, "dias": "UVUVUSD",
		"U": [[8.0, "conchas:0"], [10.5, "brincar:0"], [12.0, "casa"], [14.5, "conchas:1"], [16.5, "brincar:1"], [18.0, "casa"]],
		"V": [[8.5, "brincar:2"], [10.5, "conchas:2"], [12.0, "casa"], [14.0, "fregues"], [15.0, "brincar:0"], [17.5, "casa"]],
		"S": [[9.0, "conchas:0"], [12.0, "casa"], [14.0, "brincar:1"], [18.0, "casa"]],
		"D": [[9.4, "missa:4"], [11.2, "brincar:1"], [13.0, "casa"], [15.0, "conchas:0"], [17.5, "casa"]]},
	"Ross Barlow": {"mora": "barlow", "acorda": 6.0, "dorme": 21.3, "dias": "UUUUUSD",
		"U": [[7.0, "consertar_o_pier"], [12.0, "casa"], [13.5, "consertar_o_pier"], [17.0, "casa"], [18.7, "balcao:2"], [20.4, "casa"]],
		"S": [[8.5, "horta"], [12.0, "casa"], [14.0, "conversa:2"], [16.0, "casa"], [18.7, "balcao:2"], [20.4, "casa"]],
		"D": [[9.4, "missa:5"], [11.2, "banco:5"], [13.0, "casa"], [15.0, "ver_o_mar"], [17.5, "casa"]]},
	"Clara Barlow": {"mora": "barlow", "acorda": 6.0, "dorme": 21.3, "dias": "UVUVUSD",
		"U": [[8.0, "varal"], [9.5, "costura"], [12.0, "casa"], [13.5, "costura"], [17.0, "horta"], [18.3, "casa"]],
		"V": [[8.0, "horta"], [9.3, "fregues"], [10.4, "costura"], [12.0, "casa"], [14.0, "costura"], [17.5, "casa"]],
		"S": [[8.0, "varal"], [10.0, "fregues"], [11.2, "conversa:3"], [12.0, "casa"], [14.0, "conversa:3"], [16.0, "casa"]],
		"D": [[9.4, "missa:6"], [11.2, "conversa:1"], [13.0, "casa"], [16.0, "banco:1"], [18.0, "casa"]]},
	"Jo Marsh": {"mora": "jo", "acorda": 8.5, "dorme": 25.5, "dias": "FUUUUUU",
		"F": [[10.0, "fregues"], [11.0, "banco:2"], [13.0, "casa"], [15.0, "praia_do_leste:0"], [18.5, "casa"]],
		"U": [[9.5, "fonte:3"], [11.0, "balcao_da_taverna"], [24.5, "casa"]]},
	"Gaspard Vane": {"mora": "", "acorda": 8.0, "dorme": 19.0, "dias": "--T--T-", "-": [],
		"T": [[8.0, "tenda"], [18.0, "barco_dele"]]},
	"Father Ignatius": {"mora": "ignatius", "acorda": 5.6, "dorme": 21.0, "dias": "UUUUUSD",
		"U": [[7.0, "varrer_a_capela"], [9.0, "altar"], [12.0, "casa"], [14.0, "conversa:4"], [15.5, "fonte:4"], [17.0, "altar"], [19.0, "casa"]],
		"S": [[8.0, "varrer_a_capela"], [10.0, "fregues"], [11.0, "banco:1"], [13.0, "casa"], [15.0, "altar"], [18.0, "casa"]],
		"D": [[8.0, "altar"], [11.3, "fonte:4"], [13.0, "casa"]]},
	"Tess Smokewell": {"mora": "tess", "acorda": 6.0, "dorme": 22.2, "dias": "FUUUUUD",
		"F": [[10.0, "praia_do_leste:1"], [12.0, "casa"], [14.5, "fonte:1"], [16.0, "banco:4"], [18.0, "casa"]],
		"U": [[7.5, "defumadouro"], [12.0, "casa"], [13.0, "defumadouro"], [17.0, "casa"], [19.0, "taverna"], [21.0, "casa"]],
		"D": [[10.0, "praia_do_leste:1"], [13.0, "casa"], [15.5, "fonte:3"], [18.0, "casa"]]},
	"Otto Brandt": {"mora": "otto", "acorda": 6.0, "dorme": 21.6, "dias": "UUUUUSD",
		"U": [[7.5, "forja"], [12.0, "casa"], [13.0, "forja"], [17.0, "casa"], [18.4, "balcao:3"], [20.6, "casa"]],
		"S": [[9.0, "fregues"], [10.5, "banco:4"], [12.5, "casa"], [15.0, "praia_do_oeste:1"], [18.2, "balcao:3"], [20.6, "casa"]],
		"D": [[9.0, "missa:3"], [11.2, "banco:4"], [13.0, "casa"]]},
	"Dra. Helen Moss": {"mora": "helen", "acorda": 6.8, "dorme": 23.4, "dias": "UVUVUSD",
		"U": [[8.0, "consultorio"], [12.0, "fonte:0"], [13.2, "consultorio"], [17.0, "praia_do_leste:0"], [19.0, "casa"]],
		"V": [[7.5, "praia_do_leste:0"], [10.0, "consultorio"], [17.5, "taverna"], [20.0, "casa"]],
		"S": [[8.5, "praia_do_leste:0"], [12.0, "fregues"], [13.2, "casa"], [16.0, "banco:5"], [18.0, "taverna"], [20.5, "casa"]],
		"D": [[9.4, "missa:7"], [11.2, "fonte:0"], [13.0, "casa"], [15.0, "praia_do_leste:0"], [18.0, "casa"]]},
	"Jake Fenwick": {"mora": "cecily", "acorda": 7.0, "dorme": 22.3, "dias": "UUUUUSD",
		"U": [[7.8, "ajudar_no_estaleiro"], [12.0, "casa"], [13.4, "ajudar_no_estaleiro"], [16.6, "ver_o_mar"], [18.5, "casa"]],
		"S": [[9.5, "ajudar_no_estaleiro"], [12.0, "fregues_da_tenda"], [13.5, "casa"], [15.5, "ver_o_mar"], [18.5, "casa"]],
		"D": [[9.4, "missa:8"], [11.2, "conversa:2"], [13.0, "casa"], [15.0, "conchas:1"], [18.0, "casa"]]},
	"Granny Cecily": {"mora": "cecily", "acorda": 6.0, "dorme": 21.0, "passo": 0.9, "dias": "UVUVUSD",
		"U": [[8.0, "horta_da_cecily"], [9.5, "renda"], [12.0, "casa"], [14.0, "renda"], [17.0, "casa"]],
		"V": [[8.0, "renda"], [10.0, "fregues"], [11.2, "banco:2"], [12.5, "casa"], [14.5, "renda"], [17.0, "casa"]],
		"S": [[8.5, "horta_da_cecily"], [10.5, "casa"], [14.0, "renda"], [17.0, "casa"]],
		"D": [[9.1, "missa:9"], [11.2, "banco:2"], [13.0, "casa"], [15.0, "renda"], [17.0, "casa"]]},
	"Rook": {"mora": "rook", "acorda": 7.5, "dorme": 23.8, "dias": "UUVUUSD",
		"U": [[8.5, "praia_do_oeste:1"], [12.0, "casa"], [14.0, "praia_do_oeste:1"], [18.0, "casa"], [19.0, "taverna"], [22.2, "casa"]],
		"V": [[8.5, "praia_do_oeste:1"], [11.5, "fregues_da_tenda"], [13.0, "ver_o_mar"], [15.5, "casa"]],
		"S": [[10.0, "praia_do_oeste:1"], [13.0, "fregues_da_tenda"], [15.0, "casa"], [18.5, "taverna"], [22.2, "casa"]],
		"D": [[11.0, "ver_o_mar"], [14.0, "casa"], [16.0, "praia_do_oeste:1"], [19.0, "casa"]]},
	"Lia Hart": {"mora": "lia", "acorda": 8.0, "dorme": 24.8, "dias": "UVUVUSD",
		"U": [[9.5, "mirante"], [13.0, "casa"], [16.0, "fonte:3"], [17.5, "casa"], [20.0, "taverna"], [22.5, "casa"]],
		"V": [[9.5, "conversa:5"], [11.0, "fregues"], [12.0, "casa"], [15.0, "praia_do_oeste:0"], [18.5, "casa"]],
		"S": [[10.0, "banco:1"], [12.5, "casa"], [14.5, "mirante"], [18.0, "taverna"], [22.0, "casa"]],
		"D": [[10.5, "mirante"], [14.0, "casa"], [17.0, "fonte:1"], [18.5, "casa"]]},
	"Mayor Abel Thorne": {"mora": "abel", "acorda": 6.8, "dorme": 23.0, "dias": "UVUVUSD",
		"U": [[8.0, "fonte:1"], [9.0, "prefeitura"], [12.0, "banco:1"], [13.2, "prefeitura"], [17.0, "conversa:0"], [18.5, "taverna"], [20.5, "casa"]],
		"V": [[8.0, "ver_o_mar"], [10.0, "prefeitura"], [15.0, "conversa:5"], [16.5, "prefeitura"], [18.5, "casa"]],
		"S": [[9.0, "fonte:1"], [10.5, "fregues"], [11.6, "casa"], [16.0, "conversa:1"], [17.5, "taverna"], [20.5, "casa"]],
		"D": [[9.5, "missa:10"], [11.2, "conversa:3"], [13.0, "casa"], [16.0, "banco:0"], [18.0, "casa"]]},
	"Bea Salter": {"mora": "bea", "acorda": 5.6, "dorme": 20.8, "dias": "UUUUUSD",
		"U": [[6.5, "salinas"], [11.5, "casa"], [13.0, "salinas"], [16.0, "casa"], [17.5, "praia_do_leste:1"], [19.0, "casa"]],
		"S": [[6.5, "salinas"], [11.0, "casa"], [13.5, "fonte:2"], [15.0, "banco:3"], [17.0, "casa"]],
		"D": [[9.0, "missa:11"], [11.2, "banco:1"], [13.0, "casa"], [16.0, "praia_do_leste:1"], [18.0, "casa"]]},
}

## Venda ou oficio de cada um: em que lugar atende.
const SHOPS := {"Ben Hale": "estaleiro", "Lorraine Pike": "peixaria", "Jo Marsh": "balcao_da_taverna", "Gaspard Vane": "tenda",
	"Tess Smokewell": "defumadouro", "Otto Brandt": "forja", "Bea Salter": "salinas"}


## Onde a pessoa deve estar: {place, before (o lugar de antes) e since (horas desde que saiu de la)}.
static func now(name: String, day: int, hour: float) -> Dictionary:
	if hour < DAWN:
		day -= 1
		hour += 24.0
	var who: Dictionary = ALL[name]
	var bed := "cama" if who.mora != "" else "barco_dele"
	var today: Array = [[DAWN - 24.0, bed]]
	var plan: Array = who[who.dias[posmod(day, 7)]]
	if not plan.is_empty():
		if who.mora != "":
			today.append([who.acorda, "casa"])
		today.append_array(plan)
		today.append([who.dorme, bed])
	var i := today.size() - 1
	while hour < today[i][0]:
		i -= 1
	return {"place": today[i][1], "before": today[maxi(i - 1, 0)][1], "since": hour - today[i][0]}


## A venda esta aberta: quem atende ja deve ter chegado (meia hora depois de sair de casa) e ainda nao foi embora.
static func open(name: String, day: int, hour: float) -> bool:
	var n := now(name, day, hour)
	return SHOPS.get(name, "") == n.place and n.since >= 0.5
