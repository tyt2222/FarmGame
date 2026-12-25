class_name Lesson
extends Node
## A aula de pesca do vovo Jonah: ele espera no pier, chama quem sai do barco e comenta cada passo enquanto o jogador pesca de verdade.
## Quem ja sabe diz que sabe, ou vai embora no meio, e a aula acaba.

const WHO := "Grandpa Jonah"
const LEAVE := 16.0            # foi embora: ja sabe
const CALL := 16.0             # de onde ele chama
const SAY := {
	"pegar": "Pegue a *vara*, primeiro.",
	"jogar": "Está vendo as *bolhas* ali? É onde os peixes nadam. Mire no meio e jogue a boia.",
	"fora": "Quase! Recolha e jogue *dentro* das bolhas.",
	"esperar": "Agora é esperar. Beliscão não conta: só puxe quando a boia *afundar*.",
	"fisgar": "Agora! *Puxe*!",
	"puxar": "Isso! Segure para puxar. Linha *vermelha*? Solte um pouco!",
}
const GOALS := {"pegar": "Pegue a vara (tecla 1 ou Q)", "jogar": "Clique no meio das bolhas para jogar a boia", "fora": "Clique para recolher e jogue de novo nas bolhas",
	"esperar": "Espere a boia afundar", "fisgar": "Clique!", "puxar": "Segure o clique para puxar e solte com a linha vermelha"}

var world
var on := false
var _shoal := {}
var _step := ""
var _call := 2.5


func _ready() -> void:
	world.fishing.landed.connect(func(_id: String, _kg: float) -> void:
		if on:
			_well_done())


func _process(delta: float) -> void:
	if Story.step != Story.FREE or Chat.taught:
		return
	world.villagers.plans[WHO] = "pesca_no_pier"
	if world.story.scene or world.houses.inside != "" or world.chat.talking or not world.villagers.ready_to_walk:
		return
	var far: float = world.player.global_position.distance_to(_body().global_position)
	if on:
		if far > LEAVE:
			finish()
		else:
			_teach()
	elif far < CALL and far > Chat.REACH:
		_call -= delta
		if _call <= 0.0:
			_call = 11.0
			_say(["Ei, você aí do barco! Chegue mais!", "Aqui, no píer! Venha cá um instante."].pick_random(), 3.5)


func begin() -> void:
	if on:
		return
	on = true
	_step = ""
	world.fishing.lesson = true
	_shoal = world.spots.teach(_water())


func finish() -> void:
	on = false
	Chat.taught = true
	Chat.task = {}
	world.fishing.lesson = false
	world.villagers.plans.erase(WHO)
	if not _shoal.is_empty():
		_shoal.life = 25.0
		_shoal.fish = 2
		_shoal = {}
	SaveGame.store(world)


func _well_done() -> void:
	finish()
	await _say("Olha só! Leva jeito para a coisa. O *antigo pescador* ia gostar de ver.", 4.5)
	await get_tree().create_timer(4.7).timeout
	if not world.story.scene and not world.chat.talking:
		_say("O que pescar, leve para a *Lorraine*, na peixaria. Ela compra tudo.", 5.0)


## Em que ponto da pescaria ele esta; cada um e comentado uma vez.
func _teach() -> void:
	var f: Fishing = world.fishing
	var now := _step
	match f.state:
		Fishing.S.AWAY, Fishing.S.RISING, Fishing.S.SITTING: now = "pegar"
		Fishing.S.READY, Fishing.S.CHARGE: now = "jogar"
		Fishing.S.WAIT: now = "fora" if f._spot.is_empty() else "esperar"
		Fishing.S.BITE: now = "fisgar"
		Fishing.S.FIGHT: now = "puxar"
		Fishing.S.LAND, Fishing.S.SHOW: now = ""
	if now == _step:
		return
	_step = now
	Chat.task = {"who": WHO, "goal": GOALS.get(now, "")}
	if now in ["jogar", "fora"] and not _shoal.is_empty():
		Chat.task.at = Vector3(_shoal.pos.x, 1.0, _shoal.pos.y)
	if now != "":
		_say(SAY[now], 2.0 if now == "fisgar" else 5.5)


func _say(text: String, seconds: float) -> void:
	var body := _body()
	var d: Dictionary = Lines.ALL[WHO]
	world.story.speech.say(func() -> Vector3: return world.story._head(body), d.nome, text, Color(str(d.tint)), seconds, body)


func _body() -> ModularCharacter:
	return world.story._body(WHO)


## Perto dele, ao alcance de um arremesso, na agua funda e longe do barco.
func _water() -> Vector2:
	var me: Vector3 = _body().global_position
	var out: Vector3 = _body().global_basis.z
	var best := Vector2(me.x + out.x * 6.0, me.z + out.z * 6.0)
	var most := -INF
	for far: float in [5.0, 6.0, 7.0]:
		for turn: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.0, -1.0]:
			var d := out.rotated(Vector3.UP, turn) * far
			var p := Vector2(me.x + d.x, me.z + d.z)
			if not world.spots._open_water(p) or world._shore(p.x, p.y) < 4.0:
				continue
			var good: float = minf(world._shore(p.x, p.y), FishSpots.SURF + 1.0) - absf(turn) - absf(far - 6.0) * 0.5
			if p.distance_to(Vector2(world.ship.position.x, world.ship.position.z)) < 6.0:
				good -= 5.0
			if good > most:
				most = good
				best = p
	return best
