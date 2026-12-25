class_name Affection
extends RefCounted
## A amizade com cada morador, em coracoes: BASE, e mais 2 especiais com quem da para casar. Nunca diminui. Os pontos ficam em Chat.bonds; quem os
## da e Chat._warm (conversa, presente, pedido, favor). O que cada um adora ganhar esta em LOVES; a aba e ui/friends.gd.

const BASE := 3
const HEART := 12              # pontos por coracao
const TALK := 1                # uma vez por dia
const GIFT := 1                # um presente por dia
const LOVED := 3               # se for do que a pessoa adora
const RARE := 5                # ou um peixe raro
const ASK := 3                 # pedido do quadro
const FAVOR := 5
const TASTES := 1              # coracoes para descobrir o que a pessoa adora
const CLOSE := 1               # e para ouvir as falas de amizade
## quem -> [especies que adora, o que diz ao ganhar uma]
const LOVES := {
	"Ben Hale": [["robalo", "cavala"], "Rapaz, isso na brasa do estaleiro... Hoje eu janto feito rei!"],
	"Lorraine Pike": [["espada", "garoupa"], "Para mim? Eu vendo peixe o dia todo e ninguém nunca me *deu* um!"],
	"Toby Wren": [["cavala", "moreia"], "Vai render uma história e uma janta lá no alto do farol!"],
	"Marina Cole": [["espada", "atum"], "Uau. Quer dizer... nada mau. *Nada mau mesmo*."],
	"Grandpa Jonah": [["robalo", "garoupa"], "Ah, este aqui eu conheço de longa data. Bom de briga e bom de panela."],
	"Nina Barlow": [["palhaco", "cirurgiao"], "Ele é *colorido*! Vou chamar de Capitão!"],
	"Ross Barlow": [["pargo", "atum"], "Dá para a família toda. Você é gente boa."],
	"Clara Barlow": [["cirurgiao", "sardinha"], "Que azul bonito... Já sei a cor do próximo vestido!"],
	"Jo Marsh": [["garoupa", "pargo"], "Isso vira o prato do dia! E o primeiro é seu."],
	"Gaspard Vane": [["baiacu", "moreia"], "Magnífico! Esquisito e raro, como tudo que é bom."],
	"Father Ignatius": [["sardinha", "pargo"], "Simples e generoso. Como deve ser. Obrigado."],
	"Tess Smokewell": [["cavala", "dourado"], "Olha a gordura disto! Vai direto para a fumaça boa."],
	"Otto Brandt": [["atum", "espada"], "...Hm! *Forte*. Gostei."],
	"Dra. Helen Moss": [["baiacu", "palhaco"], "Que exemplar! Olhe só estas nadadeiras!"],
	"Jake Fenwick": [["dourado", "espada"], "Esse veio de *longe*, não veio? Conta como é lá!"],
	"Granny Cecily": [["sardinha", "robalo"], "Ora, meu bem! Meu marido me trazia destes toda sexta."],
	"Rook": [["moreia", "garoupa"], "Já encarei uma destas lá embaixo. Ela venceu."],
	"Lia Hart": [["palhaco", "dourado"], "Fica parado aí um minuto... Preciso pintar *essas cores*!"],
	"Mayor Abel Thorne": [["dourado", "pargo"], "Um presente à altura do cargo! E do estômago."],
	"Bea Salter": [["sardinha", "cavala"], "Com o meu sal, isto fica uma perfeição!"],
}
const THANKS := ["Para mim? Que gentileza!", "Olha só, um presente! Já sei o que vou jantar.", "Não precisava! Mas que bom que trouxe.", "Fresquinho! Isso alegra o meu dia."]
const WONDER := ["Isso é... um *raro*? E você está dando para mim?!", "Nunca vi um destes de perto! Vou lembrar disso *para sempre*."]


static func most(name: String) -> int:
	return BASE + 2 if weds(name) else BASE


## Da para casar com esta pessoa?
static func weds(name: String) -> bool:
	return Residents.ALL[name].tipo == "casavel"


static func points(name: String) -> int:
	return mini(int(Chat.bonds.get(name, 0)), most(name) * HEART)


static func hearts(name: String) -> int:
	return points(name) / HEART


## Soma e devolve se encheu mais um coracao.
static func gain(name: String, n: int) -> bool:
	var before := hearts(name)
	Chat.bonds[name] = mini(points(name) + n, most(name) * HEART)
	return hearts(name) > before


static func worth(name: String, id: String) -> int:
	return RARE if Fishing.rare(id) != "" else LOVED if id in LOVES[name][0] else GIFT


static func thanks(name: String, id: String) -> String:
	return WONDER.pick_random() if Fishing.rare(id) != "" else str(LOVES[name][1]) if id in LOVES[name][0] else THANKS.pick_random()


## Ja se conhecem: conversaram, ou a historia os apresentou.
static func knows(name: String) -> bool:
	var at: int = {"Mayor Abel Thorne": 1, "Ben Hale": 2, "Jo Marsh": 3, "Jake Fenwick": 4}.get(name, 99)
	return Chat.met.has(name) or Story.STEPS.find(Story.step) >= at


# ------------------------------------------------------------------ desenho
const RED := Color("#e0564a")
const PINK := Color("#f08bb0")        # os dois ultimos, de quem da para casar
static var _shape := PackedVector2Array()


## O contorno de um coracao gordinho, de ponta redonda, com 1 de largura: dois circulos que descem ate um pequeno.
static func _outline() -> PackedVector2Array:
	if _shape.is_empty():
		var side := Vector2(0.235, -0.13)
		var big := 0.265
		var tip := Vector2(0, 0.31)
		var small := 0.12
		var turn := (tip - side).angle() - acos((big - small) / side.distance_to(tip))      # onde o lado encosta nos dois
		var cleft := -PI + acos(side.x / big)
		var half := PackedVector2Array()
		for k in 15:
			half.append(side + Vector2.from_angle(lerpf(cleft, turn, k / 14.0)) * big)
		for k in 5:
			half.append(tip + Vector2.from_angle(lerpf(turn, PI * 0.5, k / 5.0)) * small)
		_shape = half.duplicate()
		for k in range(half.size() - 1, 0, -1):
			_shape.append(Vector2(-half[k].x, half[k].y))
	return _shape


static func _fill(ci: CanvasItem, pts: PackedVector2Array, color: Color) -> void:
	ci.draw_colored_polygon(pts, color)
	pts.append(pts[0])
	ci.draw_polyline(pts, color, 1.0, true)      # alisa a borda


## Um coracao de largura w; full: de 0 a 1, quanto dele esta cheio, de baixo para cima.
static func heart(ci: CanvasItem, at: Vector2, w: float, full: float, ink: Color) -> void:
	if w < 3.0:      # nascendo: pequeno demais para desenhar
		return
	var a := ink.a
	_fill(ci, Transform2D(0.0, Vector2(w, w), 0.0, at) * _outline(), Color(Color("#1a100d"), a))
	var inner := Transform2D(0.0, Vector2(w, w) * 0.80, 0.0, at) * _outline()
	_fill(ci, inner.duplicate(), Color(ink.darkened(0.72).lerp(Color("#5a463a"), 0.55), a))
	if full >= 1.0:
		_fill(ci, inner, ink)
	elif full > 0.0:
		var top := at.y + w * (0.345 - 0.66 * full)
		var box := PackedVector2Array([Vector2(at.x - w, top), Vector2(at.x + w, top), Vector2(at.x + w, at.y + w), Vector2(at.x - w, at.y + w)])
		for part in Geometry2D.intersect_polygons(inner, box):
			if part.size() > 2:
				ci.draw_colored_polygon(part, ink)
	if full >= 1.0 and w >= 9.0:      # um brilho
		ci.draw_circle(at + Vector2(-0.23, -0.17) * w, w * 0.075, Color(1, 1, 1, 0.55 * a), true, -1.0, true)


## Os coracoes desta pessoa, centrados em mid.
static func row(ci: CanvasItem, mid: Vector2, w: float, name: String) -> void:
	var step := w * 1.12
	var gap := w * 0.35
	var x := mid.x - ((most(name) - 1) * step + (gap if weds(name) else 0.0)) * 0.5
	for i in most(name):
		heart(ci, Vector2(x + i * step + (gap if i >= BASE else 0.0), mid.y), w, float(points(name) - i * HEART) / HEART, PINK if i >= BASE else RED)
