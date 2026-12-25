class_name Free
extends RefCounted
## O jogador esta livre? A resposta e uma so para tudo que ouve teclas: porta, assento, conversa, quadro, leme, mapa.
## Tela ou cena nova entra em busy_screen(); jeito novo de o corpo estar ocupado, em busy_body().


## Alguma tela, conversa ou cena esta com a vez. A mochila nao conta: ela se fecha sozinha quando outra coisa comeca.
static func busy_screen(world) -> bool:
	return world.menu != null or world.story.scene or world.chat.talking or world.board.reading or world.decorate.on or world.chart.open or world.bench.visible


## O corpo esta ocupado: sentado, no barco, no leme, pescando ou passando por uma porta.
static func busy_body(world) -> bool:
	var p: Player = world.player
	return p.busy or p.boat != null or p.ship != null or p.standing or p.seated or p.rooted or p.acting or world.houses.moving or world.lighthouse.moving or world.skipper._busy or world.fishing.busy()


static func now(world) -> bool:
	return not busy_screen(world) and not busy_body(world)
