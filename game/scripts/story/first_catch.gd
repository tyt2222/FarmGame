class_name FirstCatch
extends Node
## O favor do vovo Jonah: ele espera no pier, chama quem sai do barco, pede NEED peixes, paga e deixa os peixes com o jogador.
## A conversa esta em Chat._favor; o objetivo, em Quests.

const WHO := "Grandpa Jonah"
const NEED := 3
const PAY := 40
const CALL := 16.0             # de onde ele chama

var world
var _call := 2.5


func _process(delta: float) -> void:
	if Story.step != Story.FREE or Chat.paid:
		return
	world.villagers.plans[WHO] = "pesca_no_pier"
	if Chat.asked or world.story.scene or world.houses.inside != "" or world.chat.talking or not world.villagers.ready_to_walk:
		return
	var body: ModularCharacter = world.story._body(WHO)
	var far: float = world.player.global_position.distance_to(body.global_position)
	if far > CALL or far < Chat.REACH:
		return
	_call -= delta
	if _call <= 0.0:
		_call = 11.0
		var d: Dictionary = Lines.ALL[WHO]
		world.story.speech.say(func() -> Vector3: return world.story._head(body), d.nome, ["Ei, você aí do barco! Chegue mais!", "Aqui, no píer! Venha cá um instante."].pick_random(), Color(str(d.tint)), 3.5, body)


## Entregou: ele volta para a rotina.
func finish() -> void:
	Chat.paid = true
	world.chat._warm(WHO, Affection.FAVOR)
	world.villagers.plans.erase(WHO)
	Bag.coins += PAY
	world.chat._pay(PAY)
