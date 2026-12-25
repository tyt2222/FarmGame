class_name HeartScenes
extends Node
## As cenas especiais da amizade: com coracoes bastantes, a pessoa convida, a tela escurece e os dois aparecem num lugar da ilha.
## Cada cena acontece uma vez (Chat.scenes); o que se responde vale PRIZE pontos ou metade. O convite esta em Chat._invite.

const PRIZE := 4
## quem -> cenas, da menor para a maior: coracoes, place (Routines.PLACES, ao ar livre; :1 e o segundo da lista), back: a que distancia a camera abre, from/to: horas em que ela convida,
## say: o que se diz ("*" no comeco: e o jogador), ask: a resposta do jogador e o que a pessoa diz depois de cada uma, end.
const ALL := {
	"Marina Cole": [{"hearts": 1, "from": 6.0, "to": 18.0, "place": "pesca_na_praia", "invite": "Ei. Tem um lugar que eu não mostro para ninguém. Quer ver?",
		"say": ["Aqui. Foi nesta praia que eu peguei o meu *primeiro peixe*. Eu tinha seis anos.", "*Era grande?", "Era uma sardinha. Do tamanho do meu dedo.", "Contei para todo mundo que era um robalo. Conto até hoje."],
		"ask": [["Seu segredo está a salvo.", "...Obrigada. Viu? Você nem riu. Quer dizer, riu um pouco."], ["A Lorraine já sabia!", "ELA CONTOU?! ...Tá bom. Essa eu mereci."]],
		"end": "Da próxima vez a gente pesca aqui. E eu *ganho*, só para avisar."}],
	"Toby Wren": [{"hearts": 1, "from": 20.0, "to": 23.5, "place": "praia_do_leste:1", "invite": "O mar está calmo hoje. Vem ver uma coisa comigo na praia do leste?",
		"say": ["Olhe bem lá no fundo, onde o mar acaba.", "Meu avô dizia que tem outro *farol* ali. De uma ilha que ninguém achou.", "*E você acredita?", "Toda noite eu acendo a minha luz e fico esperando ele responder."],
		"ask": [["Um dia a gente vai até lá.", "A gente? ...Gostei dessa palavra. Vou separar um mapa."], ["Vai ver ele responde e você pisca.", "Ha! Então preciso de alguém para olhar enquanto eu pisco."]],
		"end": "Sabe, o farol é silencioso demais. Hoje o silêncio ficou *bom*."}],
	"Dra. Helen Moss": [{"hearts": 1, "from": 8.0, "to": 18.0, "place": "praia_do_oeste:1", "invite": "Tenho uma pesquisa em andamento na praia. Aceita ser minha *assistente*?",
		"say": ["Silêncio... Olhe para a água, bem ali na beirada.", "Todo ano os filhotes de peixe passam por aqui. Eu conto um por um.", "*Um por um?", "No ano passado foram dois mil e quatorze. Perdi a conta uma vez. Por causa de um espirro."],
		"ask": [["Eu conto com você este ano.", "Mesmo? Eu trago os cadernos! E chá. E... lenços."], ["E se eu espirrar?", "Aí começamos de novo. Eu não me importaria."]],
		"end": "Vim para cá ficar um verão. Faz *seis anos*. Esta ilha faz isso com a gente."}],
	"Rook": [{"hearts": 1, "from": 7.0, "to": 18.0, "place": "praia_do_leste", "invite": "Você sabe guardar segredo? Então vem. É na praia do leste.",
		"say": ["Lá fora, depois das pedras, tem um navio dormindo no fundo.", "Na primeira vez que desci, achei uma xícara. Inteirinha, sem um arranhão.", "*E você trouxe?", "Deixei lá. Alguém tomava café nela todo dia. Achei que era de casa."],
		"ask": [["Fez bem. Tem coisa que é do mar.", "É... Quase ninguém entende isso. Você entendeu de primeira."], ["E qual era o café?", "Ha! Frio. Muito frio. E bem salgado."]],
		"end": "Lá embaixo eu nunca tive medo. Difícil mesmo é *conversar*. Mas com você sai fácil."}],
	"Lia Hart": [{"hearts": 1, "from": 8.0, "to": 18.0, "place": "conchas", "back": 2.9, "invite": "Preciso de uma opinião sincera. Vem comigo até a praia?",
		"say": ["Faz um mês que eu tento pintar *este* mar. Já joguei fora onze telas.", "*Onze?", "Quando acerto o azul, ele já mudou. Parece que faz de propósito!", "No continente eu pintava prédios. Prédio pelo menos fica parado."],
		"ask": [["Então pinte ele mudando.", "Mudando... Espera. *Espera!* Doze telas. A décima segunda vai ser essa!"], ["Eu gosto das onze.", "Você nem viu! ...Mas acho que é a coisa mais gentil que já me disseram."]],
		"end": "Fica mais um pouquinho? Eu enxergo melhor as cores quando tem *companhia*."}],
}

static var later := {}         # nome -> dia em que o jogador disse "agora nao"

var world


## A cena que esta pessoa tem para mostrar, ou {}.
static func waiting(name: String) -> Dictionary:
	for s: Dictionary in ALL.get(name, []):
		if int(s.hearts) > int(Chat.scenes.get(name, 0)):
			return s if Affection.hearts(name) >= int(s.hearts) else {}
	return {}


## E ela convida agora? So ao ar livre, sem chuva e na hora certa.
func ready(name: String) -> bool:
	var s := waiting(name)
	return not s.is_empty() and Story.step == Story.FREE and world.houses.inside == "" and not world.on_ship and world.weather.rain < 0.1 and DayNight.hour >= s.from and DayNight.hour < s.to and int(later.get(name, -1)) != DayNight.day


func play(name: String) -> void:
	var s := waiting(name)
	var story: Story = world.story
	var p: Player = world.player
	var running: bool = world.day.running
	story._take()
	await story._dark(true, 0.5)
	var crowd: Villagers = world.villagers
	var spot: Dictionary = Routines.PLACES[str(s.place).get_slice(":", 0)]
	var at: Vector2 = spot.list[int(str(s.place).get_slice(":", 1)) if ":" in s.place else 0] if spot.has("list") else spot.pos
	var out: Vector2 = (spot.look - at).normalized()
	var side := out.orthogonal() * 1.25
	if not crowd._clear(at + side) and crowd._clear(at - side):
		side = -side
	var here := Vector3(at.x, crowd.floor_at(at.x, at.y), at.y)
	var there := Vector3(at.x + side.x, crowd.floor_at(at.x + side.x, at.y + side.y), at.y + side.y)
	var sea := Vector3(out.x, 0, out.y)
	for other: String in crowd.all:      # ninguem no meio da cena
		var o: Villager = crowd.all[other]
		if other != name and o.position.distance_to((here + there) * 0.5) < 2.2:
			o.aside = true
	var v := story._call(name, here, atan2(out.x, out.y))
	p.global_position = there + Vector3.UP * 0.05
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	p.look.rotation.y = atan2(out.x, out.y)
	p.face(there + sea * 3.0)
	var mid := (here + there) * 0.5
	# de tras dos dois, ate onde nada tampa
	var back: float = s.get("back", 5.0)
	var ray := PhysicsRayQueryParameters3D.create(mid + Vector3.UP * 1.3, mid - sea * 5.6 + Vector3.UP * 2.7, 1, [p.get_rid()])
	var hit := story.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		back = clampf(mid.distance_to(hit.position) - 0.9, 2.2, back)
	story._look(func() -> Vector3: return mid - sea * back + Vector3.UP * minf(2.7, back * 0.65), func() -> Vector3: return mid + sea * 3.0 + Vector3.UP * 0.7, 0.0, 46.0)
	await story._wait(0.5)
	await story._dark(false, 0.8)
	await story._wait(0.7)
	await _say(name, v, s.say[0])
	v.heed = p
	p.face(here)
	story._two(there, here)
	for text: String in s.say.slice(1):
		await _say(name, v, text)
	var choices: Choices = world.chat.choices
	var k: int = await choices.ask(s.ask.map(func(a: Array) -> Dictionary: return {"text": a[0]}))
	k = maxi(k, 0)
	await _say(name, v, s.ask[k][1])
	Chat.scenes[name] = int(s.hearts)
	world.chat._warm(name, PRIZE)
	v.heed = null
	p.face(there + sea * 3.0)
	story._look(func() -> Vector3: return mid - sea * back + Vector3.UP * 2.2, func() -> Vector3: return mid + sea * 3.0 + Vector3.UP * 1.0, 2.2, 42.0)
	await _say(name, v, s.end)
	await story._look_back()
	story._give()
	world.day.running = running
	crowd.free_again(name)
	for other: String in crowd.all:
		(crowd.all[other] as Villager).aside = false
	SaveGame.store(world)


func _say(name: String, v: Villager, text: String) -> void:
	var story: Story = world.story
	if text.begins_with("*") and text.count("*") % 2 == 1:
		await story._me(text.substr(1))
		return
	var d: Dictionary = Lines.ALL[name]
	await story.speech.say(func() -> Vector3: return story._head(v.look), d.nome, text, Color(str(d.tint)), 0.0, v.look)
