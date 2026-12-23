class_name Lines
## O que cada morador diz no dia a dia, fora das cenas. nome: como aparece no balao; com: depois de "conversar com"; tint: a cor do nome.
## Falas: geral, chuva, noite e amizade (de quem ja conversou bastante). Entre *asteriscos* sai destacado. O jogador nunca tem genero.

const FRIEND := 5              # conversas (uma por dia) para ouvir as falas de amizade

const ALL := {
	"Ben Hale": {"nome": "Ben", "com": "o Ben", "tint": "#a2553a",
		"geral": ["Madeira boa canta quando a gente bate. A ruim só reclama.", "Leve o barco com calma. Motor velho gosta de carinho.", "O Jake ajuda bem, quando não está olhando para o horizonte.",
			"Casco enferrujado não é casco morto. É casco com história."],
		"chuva": ["Chuva no galpão é bom para pensar e ruim para a cola.", "Se for sair com esse tempo, *não vá longe*. Lá fora o mar vira outro."],
		"noite": ["Uma sopa da Jo e cama. Amanhã a madeira não se corta sozinha."],
		"amizade": ["Você cuida bem daquele barco. O antigo dono ia gostar de ver."]},
	"Lorraine Pike": {"nome": "Lorraine", "com": "a Lorraine", "tint": "#35688f",
		"geral": ["Peixe fresco tem o olho brilhando. Gente também!", "O *atum* só aparece longe da ilha. E paga muito bem!", "Quanto mais pesado, mais eu pago. Simples assim.",
			"A Marina diz que o maior robalo foi dela. Eu pesei. Não foi."],
		"chuva": ["Com chuva o peixe morde melhor. O freguês é que some!"],
		"noite": ["Hoje escamei tanto peixe que vou sonhar com nadadeira."],
		"amizade": ["Quando você entra, eu já deixo a balança pronta!"]},
	"Toby Wren": {"nome": "Toby", "com": "o Toby", "tint": "#8a5a2c",
		"geral": ["Do alto do farol dá para ver o mar mudar de cor três vezes por dia.", "Se se perder lá fora, olhe a *bússola*: a casinha aponta para o píer.", "Meu avô dizia que cada onda traz um recado. Quase sempre é \"molhei seu sapato\"."],
		"chuva": ["Em noite de chuva eu fico contando os segundos entre o raio e o trovão.", "As tempestades de verdade ficam em *alto-mar*. Daqui eu só vejo os clarões."],
		"noite": ["A noite é a melhor parte do trabalho. Silêncio, chá e estrelas."],
		"amizade": ["Suba no farol quando quiser. A vista fica melhor com companhia."]},
	"Marina Cole": {"nome": "Marina", "com": "a Marina", "tint": "#b04338",
		"geral": ["Já pescou algum hoje? Eu já perdi a conta. Só dizendo.", "Quando a linha fica *vermelha*, solta! Todo mundo aprende perdendo uma.", "Jogue a boia bem no círculo de bolhas. Fora dele é só banho de anzol.",
			"Um dia desses a gente aposta quem pega o maior. Vá treinando!"],
		"chuva": ["Chuva? Ótimo. Menos gente no meu canto do píer."],
		"noite": ["Amanhã às seis já estou na praia. E você?"],
		"amizade": ["Tá, eu admito: você pesca bem. Não conte para ninguém."]},
	"Grandpa Jonah": {"nome": "Vovô Jonah", "com": "o vovô Jonah", "tint": "#4c6a5a",
		"geral": ["O segredo é não ter pressa. O peixe sente a pressa pela linha.", "Atrás da ilha tem bolha todo dia. Peixe também tem costume.", "Já pesquei um atum do tamanho desta barba. Quando ela era menor.",
			"*Robalo* briga até o fim. Dê linha, puxe, dê linha."],
		"chuva": ["Meu joelho avisou da chuva ontem. Ele nunca erra."],
		"noite": ["Velho dorme cedo. Peixe também."],
		"amizade": ["Senta aqui um pouco. Conversa boa também é pescaria."]},
	"Nina Barlow": {"nome": "Nina", "com": "a Nina", "tint": "#3b8a9c",
		"geral": ["Achei uma concha que parece uma orelha! Eu falo nela e ela escuta.", "Você mora num *barco*? De verdade? Eu queria morar num barco!", "Os caranguejos andam de lado porque têm vergonha.", "Já tenho quarenta e duas conchas. Quarenta e três com a quebrada."],
		"chuva": ["A mamãe disse para eu não pular na lama. Mas ela não disse nada da areia!"],
		"noite": ["Se eu fechar um olho só, conta como dormir?"],
		"amizade": ["Guardei uma concha para você. É a segunda mais bonita!"]},
	"Ross Barlow": {"nome": "Ross", "com": "o Ross", "tint": "#7a5232",
		"geral": ["Troco uma tábua e outra solta. A ponte tem senso de humor.", "Se ouvir um rangido no píer, me avise. Ou finja que não ouviu.", "A Nina enche os meus bolsos de concha. Eu só descubro quando sento."],
		"chuva": ["Tábua molhada escorrega. Vá devagar na ponte, hein?"],
		"noite": ["Fim de expediente! Agora só martelo garfo."],
		"amizade": ["Gente boa se conhece pelo passo na ponte. O seu é bom."]},
	"Clara Barlow": {"nome": "Clara", "com": "a Clara", "tint": "#4f7f6c",
		"geral": ["Uma vela bem costurada vale por dois remadores.", "Se rasgar a rede ou a manga, traga aqui. Eu dou um jeito.", "Você viu a Nina? Saiu com o balde e voltou sem o sapato."],
		"chuva": ["E a roupa no varal... Todo dia de chuva é a mesma história."],
		"noite": ["À noite eu só costuro no pensamento. A luz não ajuda."],
		"amizade": ["Estou bordando um peixinho num pano. Adivinhe para quem é."]},
	"Jo Marsh": {"nome": "Jo", "com": "a Jo", "tint": "#8a4a72",
		"geral": ["Senta, respira, come. Nessa ordem.", "Todo segredo desta ilha passa pelo meu balcão. Eu só não conto... quase nada.", "O ensopado de hoje é de peixe. O de ontem também. O de amanhã é surpresa: peixe."],
		"chuva": ["Dia de chuva é dia de casa cheia. Benza essa nuvem!"],
		"noite": ["Hoje tem música! O pé bate sozinho, pode deixar."],
		"amizade": ["Para você eu guardo sempre a mesa perto do fogo."]},
	"Gaspard Vane": {"nome": "Gaspard", "com": "o Gaspard", "tint": "#6d4a82",
		"geral": ["Raridades, curiosidades e uma ou outra mentira bem contada.", "Vim de três ilhas daqui. Ou quatro. O mapa era meu, então não confio.", "Ainda estou arrumando a mercadoria. Volte *outro dia* e traga moedas."],
		"chuva": ["Chuva é péssima para tapetes voadores. Ainda bem que o meu não voa."],
		"noite": ["O mar à noite é um bom sócio: não faz perguntas."],
		"amizade": ["Freguês assim eu não encontro em ilha nenhuma. E olha que procurei."]},
	"Father Ignatius": {"nome": "Padre Ignatius", "com": "o padre Ignatius", "tint": "#56506a",
		"geral": ["O sino é velho, mas acerta a hora duas vezes por dia. Três, com sorte.", "Domingo a capela enche. Metade vem rezar, metade vem saber das novidades.", "O mar ensina paciência. A vassoura também."],
		"chuva": ["A chuva lava o telhado de graça. É uma bênção com goteira."],
		"noite": ["Vá em paz e olhe os degraus. Os dois ajudam."],
		"amizade": ["Quando você chegou, a vila ficou um pouco mais inteira."]},
	"Tess Smokewell": {"nome": "Tess", "com": "a Tess", "tint": "#a85c26",
		"geral": ["Fumaça boa é a de macieira. Fica doce no peixe e no cabelo.", "Peixe defumado dura o inverno inteiro. Se a Jo não achar antes.", "Sabe por que eu nunca me perco? É só seguir o cheiro."],
		"chuva": ["Com chuva a fumaça fica baixa. Desculpe pelos olhos!"],
		"noite": ["Apaguei o fogo, mas o cheiro vem comigo para a cama."],
		"amizade": ["Separei uma posta para você. Não é resto, é carinho."]},
	"Otto Brandt": {"nome": "Otto", "com": "o Otto", "tint": "#8a4028",
		"geral": ["Ferro é que nem gente. Esquenta, apanha e sai melhor.", "Anzol torto pega peixe torto.", "...Hm? Desculpe. O martelo deixa a gente meio surdo.", "Fiz a âncora do seu barco faz vinte anos. Ainda segura."],
		"chuva": ["Chuva na forja faz *tssss*. Eu gosto."],
		"noite": ["Braço cansado, caneca cheia. Bom dia de trabalho."],
		"amizade": ["Falo pouco. Com você, falo mais. Repare nisso."]},
	"Dra. Helen Moss": {"nome": "Dra. Helen", "com": "a Dra. Helen", "tint": "#2f7778",
		"geral": ["O *baiacu* incha quando se assusta. Eu entendo o lado dele.", "Se achar um peixe diferente, me conte tudo: cor, tamanho e humor.", "Beba água, durma bem e não brinque com água-viva. Consulta de graça."],
		"chuva": ["Os peixes sobem quando chove. A água fica cheia de oxigênio!"],
		"noite": ["Vou só anotar mais uma coisa no caderno... Foi o que eu disse há duas horas."],
		"amizade": ["Batizei um peixinho do aquário com o seu nome. É o mais curioso."]},
	"Jake Fenwick": {"nome": "Jake", "com": "o Jake", "tint": "#3f7f5c",
		"geral": ["Como é lá *fora*? Dá para ver outra ilha?", "Um dia eu vou ter um barco igual ao seu. Só que azul.", "O Ben diz que eu bato prego como quem espanta mosca.", "A vovó acha que eu vou embora amanhã. Eu nem terminei a mala!"],
		"chuva": ["O Ben me mandou varrer a água da chuva. Para onde, ele não disse."],
		"noite": ["Do sótão dá para ver o farol e um monte de estrela."],
		"amizade": ["Quando você for longe, me conta tudo depois? Tudo mesmo!"]},
	"Granny Cecily": {"nome": "Vovó Cecily", "com": "a vovó Cecily", "tint": "#7a5f98",
		"geral": ["Dizem que há um *sino afundado* a leste. Toca quando a maré vira.", "Cada ponto da renda é um dia. Esta toalha já tem um verão inteiro.", "O Jake come por três e pensa por nenhum. Um amor de menino."],
		"chuva": ["Quando chove assim, a minha avó cobria os espelhos. Eu cubro o bolo."],
		"noite": ["Vá dormir, criatura. O mar continua aí amanhã."],
		"amizade": ["Você já é da família. E família leva casaco quando esfria!"]},
	"Rook": {"nome": "Rook", "com": "o Rook", "tint": "#2f6f86",
		"geral": ["Lá embaixo tudo fica quieto. Dá até para ouvir o próprio susto.", "Tem um navio inteiro no fundo, a oeste. Com louça e tudo.", "Prendo a respiração por três minutos. Quatro, se tiver alguém olhando."],
		"chuva": ["Já estou molhado mesmo. Chuva é só mais mar, caindo."],
		"noite": ["À noite a água brilha se você mexer a mão. Experimente."],
		"amizade": ["Um dia te mostro o que eu achei lá embaixo. É segredo, hein?"]},
	"Lia Hart": {"nome": "Lia", "com": "a Lia", "tint": "#a5564a",
		"geral": ["Vim pintar por uma semana. Isso foi há três anos.", "O azul daqui não existe em tubo de tinta nenhum.", "Fique assim! Não, não se mexa... Ah, passou uma gaivota.", "O farol já posou para mim onze vezes. Nunca reclamou."],
		"chuva": ["A chuva borra tudo de um jeito que eu levaria o dia inteiro para pintar."],
		"noite": ["De noite eu pinto de memória. Por isso a lua sai sempre grande."],
		"amizade": ["Pintei você no píer. Ficou de costas, mas dá para saber quem é."]},
	"Mayor Abel Thorne": {"nome": "Prefeito Abel", "com": "o prefeito Abel", "tint": "#3b5f94",
		"geral": ["A *festa do mar* vem aí e eu ainda não achei as bandeirinhas!", "Já se acostumou com a vila? Qualquer coisa, a prefeitura é a casa da bandeira.", "Um porto movimentado é uma vila feliz. Anotei isso num discurso.", "Os pedidos da vila ficam no *quadro* aqui na frente do casarão. Dê uma olhada!"],
		"chuva": ["Chuva no dia da festa, não. Eu já mandei uma carta para o céu."],
		"noite": ["Boa hora para revisar o discurso. São só quatorze páginas."],
		"amizade": ["Trazer você para cá foi a melhor carta que eu já escrevi."]},
	"Bea Salter": {"nome": "Bea", "com": "a Bea", "tint": "#4a78ad",
		"geral": ["Sal é só mar com paciência.", "Sol forte, vento fraco: dia de sal bom.", "Prove o ar. Se estiver salgado, está tudo certo.", "Meu chapéu já voou três vezes hoje. Ele quer ver o mundo."],
		"chuva": ["Lá se vai o sal da semana... Tudo bem, o mar faz mais."],
		"noite": ["Salina dorme com a gente. Amanhã às seis e meia, rodo na mão!"],
		"amizade": ["Fiz um saquinho de sal fino para você. Do cristal mais branquinho."]},
}

## Quem pede peixe de vez em quando e a fala. %s: o que pede ("3 sardinhas", "um robalo").
const ASKS := {
	"Jo Marsh": "Hoje o ensopado pede *%s*. Se trouxer, eu pago *melhor que a Lorraine*!",
	"Tess Smokewell": "Sobrou lenha boa e faltou peixe. Me arruma *%s*? Pago bem!",
	"Dra. Helen Moss": "Preciso de *%s* para a minha pesquisa. Eu pago acima do preço!",
	"Granny Cecily": "Que vontade de comer *%s*... Se trouxer, tenho umas moedinhas a mais.",
	"Clara Barlow": "Queria assar *%s* para a família. Pago um pouco mais, se trouxer!",
	"Mayor Abel Thorne": "Um jantar importante e me falta *%s*! Traga e a prefeitura agradece em moedas.",
	"Father Ignatius": "A sopa de domingo ficaria ótima com *%s*. Junto umas moedas a mais, claro.",
	"Bea Salter": "Tenho sal para curar *%s*, só falta o peixe! Pago mais que o preço.",
	"Toby Wren": "Noite longa no farol pede *%s* na brasa. Me traz? Pago bem!",
	"Otto Brandt": "Com fome eu não acerto o martelo. Troco *%s* por um bom punhado de moedas!",
	"Lia Hart": "Quero pintar *%s* antes que vire jantar. Se trouxer, pago mais que a peixaria!",
}
const WANTED := ["sardinha", "sardinha", "cavala", "cavala", "pargo", "pargo", "robalo", "robalo", "baiacu", "garoupa", "atum", "dourado"]      # os grandes, so de vez em quando
const EXTRA := 1.7             # quanto o pedido paga a mais que a peixaria, por peixes medios
const LEAST := 1.2             # e, com peixes grandes, no minimo isto acima do que eles valem la


static func greeting() -> String:
	return "Bom dia!" if DayNight.hour >= 5.0 and DayNight.hour < 12.0 else "Boa tarde!" if DayNight.hour >= 12.0 and DayNight.hour < 18.0 else "Boa noite!"


## A proxima fala: primeiro as do momento (chuva, noite, amizade), depois as outras, sem repetir ate acabarem. said: as ja ditas.
static func pick(who: String, rain: bool, bond: int, said: Array) -> String:
	var mine: Dictionary = ALL[who]
	var groups := []
	if rain:
		groups.append(mine.chuva)
	if DayNight.hour >= 18.5 or DayNight.hour < 5.0:
		groups.append(mine.noite)
	if bond >= FRIEND:
		groups.append(mine.amizade)
	groups.append(mine.geral)
	for round in 2:
		for g: Array in groups:
			var left := g.filter(func(l: String) -> bool: return not l in said)
			if not left.is_empty():
				var line: String = left.pick_random()
				said.append(line)
				return line
		var last: String = said[-1]      # ja disse tudo: recomeca, menos pela ultima
		said.clear()
		said.append(last)
	return mine.geral[0]


## Os pedidos do dia: tres moradores, cada um um peixe, sempre os mesmos para o mesmo dia. {quem: {id, n: quantos}}
static func asks(day: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("pedidos %d" % day)
	var out := {}
	var fish := []
	while out.size() < 3:
		var who: String = ASKS.keys()[rng.randi() % ASKS.size()]
		var id: String = WANTED[rng.randi() % WANTED.size()]
		if out.has(who) or id in fish:
			continue
		fish.append(id)
		out[who] = {"id": id, "n": 1 if id in ["atum", "dourado", "garoupa"] else rng.randi_range(2, 4) if id in ["sardinha", "cavala"] else rng.randi_range(1, 2)}
	return out


## "3 sardinhas", "um robalo".
static func wish(ask: Dictionary) -> String:
	var name := str(Bag.kind(ask.id).name).to_lower()
	if ask.n == 1:
		return ("uma " if name.ends_with("a") else "um ") + name
	return "%d %s" % [ask.n, name.trim_suffix("m") + "ns" if name.ends_with("m") else name + "s"]


## As moedas prometidas no quadro.
static func reward(ask: Dictionary) -> int:
	var f := Bag.kind(ask.id)
	var kg: float = f.fat * pow((f.cm[0] + f.cm[1]) * 0.005, 3.0)
	return ceili(ask.n * Bag.price(ask.id, kg) * EXTRA / 5.0) * 5
