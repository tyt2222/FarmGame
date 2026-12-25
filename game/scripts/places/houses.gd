class_name Houses
extends Node3D
## Casas dos moradores (ver docs/npcs.md): palafitas na beira, com as estacas da frente na agua rasa. O modelo vem de
## tools/build_houses.py; a origem de cada casa e o meio da frente do piso, com o mar em +Z.
## Por dentro e outra dimensao, maior que a casa por fora (como em Harvest Moon): E na porta escurece a tela e leva para
## a sala, que fica no alto (AWAY), cercada de escuro.

const SHALLOW := -0.25             # a frente do piso fica onde o fundo chega a essa altura
const ABOVE := 0.55                # folga do piso sobre a areia mais alta embaixo dele
const STEP := Vector2(0.27, 0.2)   # pisada e espelho da escada (do lado +X, saindo da varanda)
const STAIR := Vector3(0.2, 0.95, 6.0)  # de z a z (no modelo, y) e degraus
const AWAY := Vector3(0, 60, 0)    # onde fica o interior, em relacao a casa
const FADE := 0.35
const UPSTAIRS := "_sotao"        # sala de cima: <nome>_sotao, em HOMES[nome].attic; subir ou descer a escada leva de uma a outra
## Cada casa: direcao a partir do meio da ilha (graus, 90 = sul), piso (meia largura, fundo), corpo (meia largura,
## parede da frente, do fundo), sala de dentro (meia largura, fundo, altura), tom da madeira e do telhado, luzes e
## moveis de dentro ([meio, tamanho]), coisas da varanda com colisao e o trofeu na parede (ou nada).
const HOMES := {
	"marina": {
		"dir": 140.0, "deck": Vector2(2.2, 4.4), "body": Vector3(1.85, 1.45, 4.3), "room": Vector3(2.8, 5.0, 2.6),
		"wood": Color(1.10, 1.04, 0.96), "roof_moss": 0.40,
		"lights": [[Vector3(1.2, 1.9, -2.5), 1.5, 5.5], [Vector3(2.2, 0.6, -3.9), 0.8, 2.6], [Vector3(-1.6, 1.9, -3.8), 0.55, 4.0]],
		"inside": [[Vector3(-2.04, 0.4, -3.945), Vector3(1.4, 0.8, 2.0)], [Vector3(-2.04, 0.26, -2.6), Vector3(0.84, 0.52, 0.5)],
			[Vector3(1.2, 0.4, -2.3), Vector3(0.9, 0.8, 0.75)], [Vector3(1.2, 0.25, -1.58), Vector3(0.5, 0.5, 0.3)],
			[Vector3(1.2, 0.25, -3.02), Vector3(0.5, 0.5, 0.3)], [Vector3(2.3, 0.4, -4.5), Vector3(0.7, 0.8, 0.6)],
			[Vector3(2.3, 0.15, -0.5), Vector3(0.7, 0.3, 0.7)]],
		"porch": [[Vector3(-1.45, 0.15, -0.6), Vector3(0.57, 0.3, 0.42)], [Vector3(1.6, 0.2, -1.23), Vector3(0.34, 0.4, 0.34)]],
		"trophy": Vector3(0.6, 1.5, -4.91),
	},
	"jonah": {
		"dir": 165.0, "deck": Vector2(1.95, 3.9), "body": Vector3(1.6, 1.25, 3.8), "room": Vector3(2.6, 4.6, 2.5),
		"wood": Color(0.92, 0.88, 0.82), "roof_moss": 0.65,
		"lights": [[Vector3(-0.6, 2.0, -2.8), 1.1, 6.5], [Vector3(1.0, 1.9, -1.6), 0.6, 5.0], [Vector3(0, 1.9, -0.8), 0.4, 4.0]],
		"inside": [[Vector3(1.87, 0.4, -3.57), Vector3(1.4, 0.8, 2.0)], [Vector3(-2.1, 0.4, -4.1), Vector3(0.7, 0.8, 0.6)],
			[Vector3(-1.7, 0.4, -2.85), Vector3(0.6, 0.8, 0.8)], [Vector3(0.6, 0.4, -2.0), Vector3(1.0, 0.8, 1.0)],
			[Vector3(2.15, 0.26, -2.1), Vector3(0.55, 0.52, 0.8)]],
		"porch": [[Vector3(-1.05, 0.22, -0.93), Vector3(0.96, 0.44, 0.36)], [Vector3(-1.45, 0.33, -0.42), Vector3(0.62, 0.66, 0.46)], [Vector3(-1.73, 0.2, -1.02), Vector3(0.34, 0.4, 0.34)]],
		"trophy": null,
	},
	"rook": {
		"dir": 180.0, "deck": Vector2(2.1, 4.2), "body": Vector3(1.7, 1.35, 4.0), "room": Vector3(2.7, 4.8, 2.6),
		"wood": Color(0.98, 0.95, 0.92), "roof_moss": 0.30,
		"lights": [[Vector3(-0.2, 2.0, -2.6), 1.54, 6.5], [Vector3(1.0, 1.7, -1.3), 0.84, 5.0], [Vector3(0, 1.9, -0.8), 0.56, 4.0]],
		"inside": [[Vector3(-2.05, 1.0, -1.5), Vector3(0.16, 2.0, 0.16)], [Vector3(-2.05, 0.5, -3.15), Vector3(0.8, 1.0, 2.4)],
			[Vector3(2.53, 0.85, -1.8), Vector3(0.36, 1.7, 1.65)], [Vector3(2.15, 0.25, -4.35), Vector3(0.85, 0.5, 0.55)],
			[Vector3(0.7, 0.4, -2.3), Vector3(1.05, 0.8, 0.65)], [Vector3(0.7, 0.25, -1.6), Vector3(0.4, 0.5, 0.4)]],
		"porch": [[Vector3(-1.5, 0.4, -0.5), Vector3(0.57, 0.8, 0.42)],
			[Vector3(-1.1, 0.5, -1.2), Vector3(0.6, 1.0, 0.2)], [Vector3(-1.84, 0.2, -1.1), Vector3(0.34, 0.4, 0.34)]],
		"trophy": null,
	},
	# casa de familia no chao: pos e o meio da frente da varanda, face a direcao da frente (graus, 0 = leste);
	# o chao embaixo e aplainado (flat: de x a x e de fundo a fundo, no modelo) e o piso fica base acima dele
	"barlow": {
		"kind": "ground", "pos": Vector2(-9.5, 18.0), "face": 90.0, "base": 0.45, "flat": Rect2(-3.3, -1.7, 9.6, 9.0), "path": false,
		"deck": Vector2(2.5, 6.4), "body": Vector3(2.5, 1.7, 6.4), "room": Vector3(3.6, 6.4, 2.7),
		"wood": Color(1.0, 0.97, 0.92), "roof_moss": 0.35, "walls": Color(1.0, 0.97, 0.9),
		"lights": [[Vector3(-0.8, 2.1, -1.8), 1.0, 7.0], [Vector3(2.3, 1.9, -1.3), 0.6, 5.0], [Vector3(-0.6, 2.0, -5.0), 0.9, 6.0],
			[Vector3(0, 1.9, -0.8), 0.4, 4.0]],
		"inside": [[Vector3(-1.15, 0.65, -3.5), Vector3(4.9, 1.3, 0.16)], [Vector3(2.95, 0.65, -3.5), Vector3(1.3, 1.3, 0.16)],
			[Vector3(-3.1, 0.4, -3.05), Vector3(0.7, 0.8, 0.6)], [Vector3(-3.36, 0.95, -0.9), Vector3(0.45, 1.9, 0.85)],
			[Vector3(-0.6, 0.4, -2.0), Vector3(1.0, 0.8, 1.4)], [Vector3(-1.4, 0.25, -2.0), Vector3(0.45, 0.5, 0.45)],
			[Vector3(0.2, 0.25, -2.0), Vector3(0.45, 0.5, 0.45)], [Vector3(-0.6, 0.25, -2.9), Vector3(0.45, 0.5, 0.45)],
			[Vector3(3.15, 0.4, -0.95), Vector3(0.6, 0.8, 0.85)], [Vector3(3.41, 0.5, -2.78), Vector3(0.38, 1.0, 0.86)],
			[Vector3(3.2, 0.2, -0.32), Vector3(0.45, 0.4, 0.45)], [Vector3(-2.72, 0.45, -5.32), Vector3(1.7, 0.9, 2.1)],
			[Vector3(-1.1, 0.26, -6.08), Vector3(0.84, 0.52, 0.5)], [Vector3(3.07, 0.35, -5.52), Vector3(1.0, 0.7, 1.7)],
			[Vector3(0, 1.3, -6.1), Vector3(0.55, 2.6, 0.5)]],
		"porch": [[Vector3(-1.8, 0.4, -0.9), Vector3(0.75, 0.8, 0.5)], [Vector3(-1.8, 0.25, -0.4), Vector3(0.36, 0.5, 0.36)],
			[Vector3(1.45, 0.25, -1.4), Vector3(1.0, 0.5, 0.32)], [Vector3(1.15, 0.15, -0.35), Vector3(0.28, 0.3, 0.28)],
			[Vector3(2.2, 0.6, -1.52), Vector3(0.4, 1.2, 0.2)]],
		"trophy": null,
	},
	# Granny Cecily e Jake: do outro lado da trilha, virada para ela
	"cecily": {
		"kind": "ground", "pos": Vector2(12.3, 17.4), "face": 90.0, "base": 0.45, "flat": Rect2(-3.7, -2.4, 7.4, 8.7), "path": false,
		"deck": Vector2(2.6, 5.6), "body": Vector3(2.6, 1.55, 5.6), "room": Vector3(3.6, 6.2, 2.7),
		"wood": Color(1.0, 0.97, 0.92), "roof_moss": 0.30, "walls": Color(1.0, 0.95, 0.87),
		"lights": [[Vector3(-2.7, 0.8, -2.2), 1.2, 5.5], [Vector3(2.2, 2.1, -1.6), 0.8, 6.0], [Vector3(-2.2, 2.1, -4.2), 0.7, 4.5],
			[Vector3(1.9, 1.9, -4.4), 0.6, 5.0], [Vector3(0, 1.9, -0.8), 0.4, 4.0]],
		"inside": [[Vector3(-2.7, 1.35, -5.68), Vector3(1.82, 2.7, 1.06)], [Vector3(-1.32, 1.6, -5.17), Vector3(0.94, 3.2, 0.08)],
			[Vector3(-0.375, 1.3, -5.17), Vector3(0.95, 2.6, 0.08)], [Vector3(0.6, 0.9, -5.17), Vector3(1.0, 1.8, 0.08)],
			[Vector3(-3.42, 0.9, -4.2), Vector3(0.36, 1.8, 1.25)], [Vector3(-2.15, 0.5, -4.35), Vector3(0.95, 1.0, 0.3)],
			[Vector3(-3.3, 1.3, -2.2), Vector3(0.65, 2.6, 1.5)], [Vector3(-1.75, 0.5, -1.95), Vector3(0.6, 1.0, 0.55)],
			[Vector3(-1.95, 0.15, -2.95), Vector3(0.42, 0.3, 0.42)], [Vector3(-0.55, 0.5, -3.3), Vector3(0.95, 1.1, 0.3)],
			[Vector3(2.45, 0.4, -1.5), Vector3(0.95, 0.8, 0.95)], [Vector3(2.45, 0.4, -0.65), Vector3(0.45, 0.8, 0.45)],
			[Vector3(2.45, 0.4, -2.35), Vector3(0.45, 0.8, 0.45)], [Vector3(2.95, 0.45, -3.95), Vector3(1.2, 0.9, 2.0)],
			[Vector3(3.25, 0.3, -5.35), Vector3(0.48, 0.6, 0.48)], [Vector3(1.35, 0.9, -0.22), Vector3(1.0, 1.8, 0.44)]],
		"ramp": [Vector3(-1.79, 2.7, -5.67), 3.29, 1.0, 2.7],   # escada, descendo para +X: alto, comprimento, largura, altura
		"attic": {
			"room": Vector3(3.0, 5.4, 2.6), "hole": Rect2(-1.5, 3.3, 2.6, 1.0),   # vao da escada no piso (x, fundo)
			"ramp": [Vector3(-1.5, 0.0, -3.8), 2.6, 1.0, 2.135],
			"arrive": [Vector3(-2.0, 0.05, -3.8), Vector3.LEFT], "leave": [Vector3(0.1, 1.2, -5.67), Vector3.RIGHT],
			"lights": [[Vector3(0, 2.1, -1.6), 1.1, 7.0], [Vector3(2.0, 1.7, -3.6), 0.6, 4.5], [Vector3(-2.0, 1.8, -3.6), 0.7, 4.5]],
			"inside": [[Vector3(-0.2, 0.5, -3.26), Vector3(2.7, 1.0, 0.1)], [Vector3(-0.2, 0.5, -4.34), Vector3(2.7, 1.0, 0.1)],
				[Vector3(1.14, 0.5, -3.8), Vector3(0.1, 1.0, 1.1)], [Vector3(0, 0.4, -0.31), Vector3(1.4, 0.8, 0.6)],
				[Vector3(0.05, 0.25, -0.95), Vector3(0.4, 0.5, 0.4)], [Vector3(-1.9, 0.5, -0.15), Vector3(2.2, 1.0, 0.3)],
				[Vector3(1.95, 0.35, -0.4), Vector3(2.1, 0.7, 0.8)], [Vector3(0, 0.5, -5.25), Vector3(6.0, 1.0, 0.3)],
				[Vector3(-2.15, 0.5, -1.35), Vector3(0.4, 1.0, 0.4)], [Vector3(2.42, 0.45, -3.95), Vector3(1.05, 0.9, 2.0)],
				[Vector3(-2.45, 0.25, -4.75), Vector3(0.65, 0.5, 0.25)], [Vector3(-2.87, 0.5, -3.0), Vector3(0.26, 1.1, 1.4)]],
			"trophy": null,
		},
		"porch": [[Vector3(-1.75, 0.5, -0.82), Vector3(0.6, 1.0, 0.65)], [Vector3(-1.1, 0.35, -1.12), Vector3(0.36, 0.7, 0.36)],
			[Vector3(-2.35, 0.2, -1.18), Vector3(0.36, 0.4, 0.36)], [Vector3(1.62, 0.25, -1.25), Vector3(1.04, 0.5, 0.32)],
			[Vector3(2.94, 1.0, -4.4), Vector3(0.65, 4.0, 1.12)], [Vector3(3.1, -0.2, -2.6), Vector3(0.5, 0.7, 2.0)],
			[Vector3(3.05, -0.2, -5.35), Vector3(0.5, 0.6, 0.5)],
			[Vector3(-1.0, 0.6, 1.98), Vector3(0.1, 2.3, 0.62)], [Vector3(1.0, 0.6, 1.98), Vector3(0.1, 2.3, 0.62)],
			[Vector3(-1.95, -0.3, 0.32), Vector3(1.7, 0.4, 0.74)], [Vector3(1.95, -0.3, 0.32), Vector3(1.7, 0.4, 0.74)]],
		"trophy": null,
	},
	"ben": {
		"kind": "ground", "pos": Vector2(4.4, 36.2), "face": 180.0, "base": 0.45, "flat": Rect2(-2.9, -1.5, 8.0, 6.9),
		"deck": Vector2(1.8, 5.2), "body": Vector3(1.8, 1.4, 5.2), "room": Vector3(3.1, 5.6, 2.7),
		"wood": Color(1.04, 1.0, 0.94), "roof_moss": 0.35,
		"lights": [[Vector3(-1.9, 2.1, -1.9), 1.0, 6.0], [Vector3(1.4, 2.1, -2.5), 0.8, 6.0], [Vector3(2.0, 1.4, -4.6), 0.9, 4.5],
			[Vector3(-1.6, 1.9, -4.4), 0.6, 4.5], [Vector3(0, 1.9, -0.8), 0.4, 4.0]],
		"inside": [[Vector3(-2.7, 0.45, -1.85), Vector3(0.75, 0.9, 2.1)], [Vector3(-1.98, 0.25, -1.9), Vector3(0.38, 0.5, 0.38)],
			[Vector3(1.45, 0.4, -2.55), Vector3(0.95, 0.8, 1.25)], [Vector3(0.73, 0.4, -2.55), Vector3(0.45, 0.8, 0.45)],
			[Vector3(2.17, 0.4, -2.55), Vector3(0.45, 0.8, 0.45)], [Vector3(-2.44, 0.45, -4.55), Vector3(1.2, 0.9, 2.0)],
			[Vector3(-2.48, 0.25, -3.24), Vector3(0.84, 0.5, 0.44)], [Vector3(2.55, 0.6, -5.1), Vector3(0.7, 1.2, 0.65)],
			[Vector3(1.92, 0.2, -5.32), Vector3(0.55, 0.4, 0.5)], [Vector3(2.86, 0.55, -3.75), Vector3(0.45, 1.1, 1.2)]],
		"porch": [[Vector3(3.25, 0.6, -4.9), Vector3(3.0, 3.0, 0.16)], [Vector3(4.72, 0.6, -3.3), Vector3(0.16, 3.0, 3.3)],   # oficina
			[Vector3(1.93, 0.6, -1.7), Vector3(0.18, 3.0, 0.18)], [Vector3(3.3, 0.0, -4.52), Vector3(2.45, 1.0, 0.62)],
			[Vector3(3.3, 0.0, -2.9), Vector3(0.75, 1.0, 1.95)], [Vector3(-2.3, -0.2, -3.22), Vector3(0.65, 0.7, 2.9)],
			[Vector3(-1.15, 0.4, -1.24), Vector3(0.55, 0.8, 0.25)], [Vector3(1.35, 0.15, -0.55), Vector3(0.4, 0.3, 0.4)]],
		"trophy": null,
	},
	"lia": {
		"kind": "ground", "pos": Vector2(-19.0, -2.0), "face": 20.0, "base": 0.45, "flat": Rect2(-3.0, -1.7, 8.6, 8.4), "path": false,
		"deck": Vector2(2.3, 5.7), "body": Vector3(2.3, 1.5, 5.7), "room": Vector3(3.6, 6.0, 2.8),
		"annex": Rect2(2.3, 0.0, 2.5, 3.4),   # terraco junto da varanda (x, fundo)
		"wood": Color(1.2, 1.17, 1.1), "roof_moss": 0.15, "walls": Color(1.0, 0.98, 0.94),
		"lights": [[Vector3(0.6, 2.4, -3.0), 1.3, 7.5], [Vector3(0.6, 1.8, -5.2), 0.8, 5.0], [Vector3(-2.4, 2.1, -2.2), 0.8, 5.0],
			[Vector3(2.5, 2.0, -2.0), 0.6, 5.0], [Vector3(0, 1.9, -0.8), 0.4, 4.0]],
		"inside": [[Vector3(0.78, 0.6, -3.85), Vector3(0.85, 1.2, 0.6)], [Vector3(0.48, 0.25, -2.76), Vector3(0.36, 0.5, 0.36)],
			[Vector3(1.75, 0.4, -3.2), Vector3(0.76, 0.8, 0.44)], [Vector3(-2.92, 0.45, -4.92), Vector3(1.24, 0.9, 2.05)],
			[Vector3(-1.96, 0.8, -4.9), Vector3(0.22, 1.6, 1.65)], [Vector3(3.26, 0.6, -3.15), Vector3(0.6, 1.2, 1.7)],
			[Vector3(3.4, 0.4, -1.35), Vector3(0.4, 0.8, 1.0)], [Vector3(3.1, 0.6, -5.5), Vector3(0.6, 1.2, 0.55)],
			[Vector3(-3.02, 0.45, -1.3), Vector3(0.85, 0.9, 0.96)]],
		"porch": [[Vector3(3.55, 0.5, -0.06), Vector3(2.5, 1.0, 0.1)], [Vector3(4.74, 0.5, -1.7), Vector3(0.1, 1.0, 3.4)],   # terraco
			[Vector3(3.55, 0.5, -3.34), Vector3(2.5, 1.0, 0.1)], [Vector3(2.66, 1.1, -3.34), Vector3(0.12, 2.2, 0.12)],
			[Vector3(4.0, 0.6, -2.4), Vector3(0.6, 1.2, 0.6)], [Vector3(3.27, 0.25, -1.7), Vector3(0.36, 0.5, 0.36)],
			[Vector3(4.35, 0.4, -0.95), Vector3(0.4, 0.8, 0.72)], [Vector3(-1.95, 0.2, -0.38), Vector3(0.32, 0.4, 0.32)],
			[Vector3(2.7, 0.2, -2.95), Vector3(0.32, 0.4, 0.32)], [Vector3(-1.45, 0.25, -1.28), Vector3(0.6, 0.5, 0.25)],
			[Vector3(1.35, 0.3, -1.28), Vector3(0.48, 0.6, 0.25)]],
		"trophy": null,
	},
	"toby": {   # na ilhota do farol, do lado do mar aberto, virada para a ilha como a torre
		"kind": "ground", "pos": Vector2(43.4, 25.2), "face": 218.0, "base": 0.45, "flat": Rect2(-3.0, -1.5, 5.8, 7.0), "path": false,
		"deck": Vector2(2.3, 4.9), "body": Vector3(2.3, 1.5, 4.9), "room": Vector3(3.2, 5.4, 2.7),
		"wood": Color(1.0, 0.96, 0.9), "roof_moss": 0.35, "walls": Color(1.02, 1.0, 0.96), "inner": ["props", Color(1.0, 0.95, 0.86)],
		"lights": [[Vector3(-2.4, 0.8, -2.5), 1.2, 5.5], [Vector3(1.8, 2.1, -1.6), 0.8, 6.0], [Vector3(1.6, 2.0, -4.2), 0.7, 5.0],
			[Vector3(-1.9, 1.9, -4.4), 0.6, 4.5], [Vector3(0, 1.9, -0.8), 0.4, 4.0]],
		"inside": [[Vector3(-2.9, 1.3, -2.5), Vector3(0.65, 2.6, 1.6)], [Vector3(-1.2, 0.5, -2.4), Vector3(0.6, 1.0, 0.6)],
			[Vector3(-2.45, 0.8, -4.7), Vector3(0.8, 1.6, 0.8)], [Vector3(2.84, 0.4, -1.57), Vector3(0.66, 0.8, 1.5)],
			[Vector3(2.22, 0.25, -1.55), Vector3(0.36, 0.5, 0.36)], [Vector3(2.52, 0.45, -4.35), Vector3(1.26, 0.9, 2.0)],
			[Vector3(2.52, 0.25, -3.02), Vector3(0.88, 0.5, 0.46)]],
		"porch": [[Vector3(1.45, 0.6, -0.68), Vector3(0.45, 1.2, 0.45)], [Vector3(1.4, 0.25, -1.28), Vector3(1.08, 0.5, 0.3)],
			[Vector3(-1.98, 0.2, -0.42), Vector3(0.32, 0.4, 0.32)]],
		"trophy": null,
	},
	"bea": {   # na praia larga do leste, com as salinas do lado do mar; o caminho dela esta em MEADOW_TRAILS, no world.gd
		"kind": "ground", "pos": Vector2(33.5, -5.5), "face": 90.0, "base": 0.45, "flat": Rect2(-3.6, -7.0, 12.2, 11.8), "path": false,
		"deck": Vector2(3.0, 4.3), "body": Vector3(3.0, 1.3, 4.3), "room": Vector3(3.6, 5.0, 2.5),
		"wood": Color(1.1, 1.04, 0.96), "roof_moss": 0.12, "walls": Color(1.04, 1.02, 0.98), "inner": ["props", Color(1.0, 0.96, 0.88)],
		"lights": [[Vector3(-1.9, 1.1, -3.4), 1.1, 5.0], [Vector3(0.2, 2.1, -2.0), 0.9, 6.5], [Vector3(2.4, 1.9, -3.6), 0.7, 5.0],
			[Vector3(0, 1.9, -0.8), 0.4, 4.0]],
		"inside": [[Vector3(-2.82, 0.8, -4.22), Vector3(1.5, 1.6, 1.5)], [Vector3(-1.7, 0.2, -4.7), Vector3(0.6, 0.4, 0.5)],
			[Vector3(-0.35, 0.4, -2.55), Vector3(2.1, 0.8, 0.8)], [Vector3(-0.7, 0.25, -1.88), Vector3(0.36, 0.5, 0.36)],
			[Vector3(0.35, 0.25, -3.2), Vector3(0.36, 0.5, 0.36)], [Vector3(-1.97, 0.25, -2.58), Vector3(0.4, 0.5, 0.86)],
			[Vector3(-3.45, 0.8, -2.52), Vector3(0.3, 1.6, 1.6)], [Vector3(2.92, 0.45, -3.95), Vector3(1.26, 0.9, 2.0)],
			[Vector3(2.92, 0.25, -2.62), Vector3(0.88, 0.5, 0.46)], [Vector3(3.3, 0.45, -1.35), Vector3(0.56, 0.9, 1.02)]],
		"fire_in": [[Vector3(-2.82, 0.88, -3.68), 0.3]],
		"porch": [[Vector3(7.45, -0.2, 5.15), Vector3(1.9, 0.7, 2.2)], [Vector3(7.45, -0.2, 2.15), Vector3(1.9, 0.7, 2.2)], [Vector3(7.45, -0.2, -0.85), Vector3(1.9, 0.7, 2.2)],   # tanques
			[Vector3(4.2, 0.0, 2.5), Vector3(2.1, 1.2, 2.1)], [Vector3(3.8, 0.0, 5.85), Vector3(1.8, 1.0, 1.8)], [Vector3(4.95, 0.0, -2.8), Vector3(1.5, 1.0, 1.6)],   # montes de sal
			[Vector3(1.75, -0.1, 4.3), Vector3(0.75, 0.8, 1.3)],
			[Vector3(-2.18, 0.25, -0.84), Vector3(0.8, 0.5, 0.7)], [Vector3(1.65, 0.25, -1.02), Vector3(1.1, 0.5, 0.3)],
			[Vector3(-1.2, 0.2, -0.38), Vector3(0.32, 0.4, 0.32)], [Vector3(2.55, 0.2, -0.36), Vector3(0.32, 0.4, 0.32)]],
		"trophy": null,
	},
	"tess": {   # na beira da grama com a praia do leste; o caminho dela esta em MEADOW_TRAILS. smoke: [de onde sai, tamanho]
		"kind": "ground", "pos": Vector2(24.0, 17.0), "face": 90.0, "base": 0.45, "flat": Rect2(-3.3, -1.5, 8.0, 7.2), "path": false,
		"deck": Vector2(2.0, 5.0), "body": Vector3(2.0, 1.4, 5.0), "room": Vector3(3.4, 5.4, 2.7),
		"wood": Color(1.0, 0.94, 0.86), "roof_moss": 0.25, "inner": ["stone", Color(1.0, 0.95, 0.88)],
		"smoke": [[Vector3(-2.36, 5.75, -3.75), 1.0], [Vector3(0.0, 5.5, -3.2), 0.5]],
		"lights": [[Vector3(-2.3, 1.0, -3.0), 1.5, 6.0], [Vector3(0.3, 2.1, -2.2), 0.9, 6.5], [Vector3(2.0, 2.0, -4.2), 0.7, 5.0],
			[Vector3(0, 1.9, -0.8), 0.4, 4.0]],
		"inside": [[Vector3(-2.9, 1.3, -3.0), Vector3(1.0, 2.6, 2.4)], [Vector3(-3.08, 0.3, -4.78), Vector3(0.55, 0.6, 0.95)],
			[Vector3(0.1, 0.4, -2.55), Vector3(0.8, 0.8, 1.84)], [Vector3(0.85, 0.25, -2.3), Vector3(0.36, 0.5, 0.36)],
			[Vector3(2.98, 0.4, -0.42), Vector3(0.6, 0.8, 0.6)], [Vector3(2.32, 0.33, -0.4), Vector3(0.52, 0.66, 0.52)],
			[Vector3(2.72, 0.45, -4.35), Vector3(1.26, 0.9, 2.0)], [Vector3(2.72, 0.25, -3.02), Vector3(0.88, 0.5, 0.46)]],
		"porch": [[Vector3(-2.36, 1.0, -3.75), Vector3(0.88, 3.4, 1.44)], [Vector3(3.0, 0.4, -3.27), Vector3(2.05, 1.8, 3.0)],   # chamine e puxadinho
			[Vector3(-2.75, -0.1, -1.55), Vector3(0.46, 0.8, 0.46)], [Vector3(-1.32, 0.25, -1.07), Vector3(0.95, 0.5, 0.44)],
			[Vector3(1.3, 0.25, -1.14), Vector3(0.96, 0.5, 0.3)], [Vector3(1.68, 0.2, -0.36), Vector3(0.32, 0.4, 0.32)]],
		"trophy": null,
	},
	"otto": {   # na entrada do oeste, junto do caminho das palafitas. fire: [onde queima, tamanho]
		"kind": "ground", "pos": Vector2(-20.5, 17.5), "face": 100.0, "base": 0.45, "flat": Rect2(-4.3, -1.7, 7.8, 8.1), "path": false,
		"deck": Vector2(2.7, 5.7), "body": Vector3(2.7, 2.6, 5.7), "room": Vector3(3.4, 5.4, 2.7),
		"wood": Color(0.96, 0.9, 0.84), "roof_moss": 0.2,
		"smoke": [[Vector3(-1.8, 5.45, -1.82), 0.9]], "fire": [[Vector3(-1.8, 0.8, -1.82), 1.0]],
		"lights": [[Vector3(-2.2, 0.9, -3.35), 1.1, 5.0], [Vector3(0.5, 2.1, -2.3), 1.0, 6.5], [Vector3(2.0, 2.0, -4.2), 0.7, 5.0],
			[Vector3(-1.5, 2.0, -4.2), 0.6, 4.0], [Vector3(0, 1.9, -0.8), 0.4, 4.0]],
		"inside": [[Vector3(-2.85, 0.45, -3.35), Vector3(1.05, 0.9, 1.1)], [Vector3(-3.08, 0.3, -4.5), Vector3(0.55, 0.6, 0.95)],
			[Vector3(-3.04, 0.42, -1.45), Vector3(0.7, 0.85, 1.85)], [Vector3(0.5, 0.38, -2.3), Vector3(0.9, 0.76, 0.9)],
			[Vector3(-0.27, 0.4, -2.4), Vector3(0.46, 0.8, 0.46)], [Vector3(1.28, 0.4, -2.25), Vector3(0.46, 0.8, 0.46)],
			[Vector3(2.72, 0.45, -4.35), Vector3(1.26, 0.9, 2.0)], [Vector3(2.72, 0.25, -3.02), Vector3(0.88, 0.5, 0.46)]],
		"porch": [[Vector3(-1.8, 1.0, -1.85), Vector3(1.5, 2.0, 1.3)], [Vector3(1.5, 0.4, -1.12), Vector3(0.46, 0.8, 0.72)],
			[Vector3(-1.62, 0.32, -0.76), Vector3(0.5, 0.64, 0.5)], [Vector3(2.08, 0.45, -2.04), Vector3(0.5, 0.9, 0.72)],
			[Vector3(-1.0, 1.2, -0.1), Vector3(0.18, 2.4, 0.18)], [Vector3(1.0, 1.2, -0.1), Vector3(0.18, 2.4, 0.18)],
			[Vector3(-2.62, 1.2, -0.16), Vector3(0.5, 2.4, 0.5)], [Vector3(2.62, 1.2, -0.16), Vector3(0.5, 2.4, 0.5)],
			[Vector3(1.85, 0.1, 0.42), Vector3(1.1, 1.1, 0.5)], [Vector3(-3.42, -0.15, -4.92), Vector3(1.05, 0.7, 1.25)]],   # ancora e carvao
		"trophy": null,
	},
	"lorraine": {   # no lado leste da praca
		"kind": "ground", "pos": Vector2(9.5, 0.0), "face": 180.0, "base": 0.45, "flat": Rect2(-3.1, -1.7, 6.9, 6.7), "path": false,
		"deck": Vector2(2.7, 4.7), "body": Vector3(2.7, 1.3, 4.7), "room": Vector3(3.6, 6.2, 2.7),
		"wood": Color(1.0, 0.94, 0.86), "roof_moss": 0.15, "walls": Color(1.3, 1.22, 1.12),
		"smoke": [[Vector3(-1.2, 7.4, -3.5), 0.7]],
		"lights": [[Vector3(-1.6, 2.1, -2.1), 1.1, 6.0], [Vector3(2.3, 2.1, -1.8), 0.9, 6.0], [Vector3(-2.3, 0.9, -4.3), 0.7, 3.5],
			[Vector3(1.9, 1.9, -4.4), 0.6, 5.0], [Vector3(0, 1.9, -0.8), 0.4, 4.0]],
		"inside": [[Vector3(-2.7, 1.35, -5.68), Vector3(1.82, 2.7, 1.06)], [Vector3(-1.32, 1.6, -5.17), Vector3(0.94, 3.2, 0.08)],
			[Vector3(-0.375, 1.3, -5.17), Vector3(0.95, 2.6, 0.08)], [Vector3(0.6, 0.9, -5.17), Vector3(1.0, 1.8, 0.08)],
			[Vector3(-1.6, 0.37, -2.1), Vector3(0.76, 0.74, 2.24)], [Vector3(-3.44, 0.5, -2.35), Vector3(0.32, 1.0, 1.95)],
			[Vector3(-3.05, 0.45, -4.3), Vector3(1.05, 0.9, 1.1)], [Vector3(-3.2, 0.28, -1.0), Vector3(0.46, 0.56, 0.46)],
			[Vector3(2.5, 0.38, -1.65), Vector3(0.95, 0.76, 0.95)], [Vector3(2.5, 0.4, -0.83), Vector3(0.46, 0.8, 0.46)],
			[Vector3(2.5, 0.4, -2.47), Vector3(0.46, 0.8, 0.46)], [Vector3(3.3, 0.45, -3.65), Vector3(0.62, 0.9, 1.4)]],
		"ramp": [Vector3(-1.79, 2.7, -5.67), 3.29, 1.0, 2.7],   # a mesma escada da Cecily
		"attic": {
			"room": Vector3(3.0, 5.4, 2.6), "hole": Rect2(-1.5, 3.3, 2.6, 1.0),
			"ramp": [Vector3(-1.5, 0.0, -3.8), 2.6, 1.0, 2.135],
			"arrive": [Vector3(-2.0, 0.05, -3.8), Vector3.LEFT], "leave": [Vector3(0.1, 1.2, -5.67), Vector3.RIGHT],
			"lights": [[Vector3(0, 2.2, -1.7), 1.1, 7.0], [Vector3(2.0, 1.9, -3.8), 0.7, 4.5], [Vector3(-2.0, 1.9, -3.8), 0.7, 4.5]],
			"inside": [[Vector3(-0.2, 0.5, -3.26), Vector3(2.7, 1.0, 0.1)], [Vector3(-0.2, 0.5, -4.34), Vector3(2.7, 1.0, 0.1)],
				[Vector3(1.14, 0.5, -3.8), Vector3(0.1, 1.0, 1.1)], [Vector3(-1.35, 0.4, -0.36), Vector3(1.3, 0.8, 0.62)],
				[Vector3(-1.35, 0.4, -1.0), Vector3(0.46, 0.8, 0.46)], [Vector3(1.35, 0.42, -0.3), Vector3(1.2, 0.84, 0.55)],
				[Vector3(2.3, 0.45, -4.1), Vector3(1.32, 0.9, 2.25)], [Vector3(2.3, 0.25, -2.68), Vector3(0.94, 0.5, 0.46)],
				[Vector3(-0.35, 0.95, -5.1), Vector3(1.36, 1.9, 0.6)]],
			"trophy": null,
		},
		"porch": [[Vector3(-1.78, 0.45, -0.2), Vector3(1.55, 0.9, 0.65)], [Vector3(1.78, 0.45, -0.2), Vector3(1.55, 0.9, 0.65)],
			[Vector3(-2.35, 0.2, -0.98), Vector3(0.36, 0.4, 0.36)], [Vector3(2.35, 0.2, -0.98), Vector3(0.36, 0.4, 0.36)],
			[Vector3(-1.5, 0.05, 1.05), Vector3(0.6, 1.0, 0.5)], [Vector3(3.25, -0.1, -0.76), Vector3(0.7, 0.75, 0.52)],
			[Vector3(3.2, -0.1, -1.45), Vector3(0.52, 0.75, 0.52)]],
		"trophy": null,
	},
	"helen": {   # no gramado do nordeste, virada para o caminho das salinas. tanks: aquarios [meio da agua, medidas, peixes]
		"kind": "ground", "pos": Vector2(16.0, -14.8), "face": 135.0, "base": 0.45, "flat": Rect2(-3.0, -1.7, 8.5, 7.5), "path": false,
		"deck": Vector2(2.6, 5.4), "body": Vector3(2.6, 1.3, 5.4), "room": Vector3(3.6, 6.2, 2.7),
		"wood": Color(1.0, 0.95, 0.88), "roof_moss": 0.2, "walls": Color(0.74, 0.98, 0.88),
		"smoke": [[Vector3(-1.2, 7.1, -4.3), 0.6]],
		"tanks": [[Vector3(3.86, 1.23, -3.375), Vector3(2.3, 1.2, 3.12), ["pargo", "cirurgiao", "sardinha", "palhaco", "cavala", "cirurgiao", "sardinha", "palhaco"]]],
		"lights": [[Vector3(-1.7, 2.1, -1.9), 1.0, 6.0], [Vector3(2.2, 2.1, -1.6), 1.0, 6.0], [Vector3(-2.2, 1.9, -4.0), 0.6, 4.5],
			[Vector3(1.6, 1.9, -4.4), 0.6, 5.0], [Vector3(0, 1.9, -0.8), 0.4, 4.0]],
		"inside": [[Vector3(-2.7, 1.35, -5.68), Vector3(1.82, 2.7, 1.06)], [Vector3(-1.32, 1.6, -5.17), Vector3(0.94, 3.2, 0.08)],
			[Vector3(-0.375, 1.3, -5.17), Vector3(0.95, 2.6, 0.08)], [Vector3(0.6, 0.9, -5.17), Vector3(1.0, 1.8, 0.08)],
			[Vector3(3.23, 0.43, -1.45), Vector3(0.7, 0.86, 2.06)], [Vector3(2.51, 0.25, -1.5), Vector3(0.36, 0.5, 0.36)],
			[Vector3(3.2, 0.7, -3.8), Vector3(0.72, 1.4, 1.8)], [Vector3(-1.75, 0.4, -1.25), Vector3(1.38, 0.8, 0.64)],
			[Vector3(-1.75, 0.4, -0.63), Vector3(0.46, 0.8, 0.46)], [Vector3(-1.65, 0.25, -1.97), Vector3(0.36, 0.5, 0.36)],
			[Vector3(-3.1, 0.4, -3.5), Vector3(0.82, 0.8, 1.95)], [Vector3(-3.24, 0.85, -0.24), Vector3(0.7, 1.7, 0.46)]],
		"tanks_in": [[Vector3(3.2, 1.0, -3.8), Vector3(0.55, 0.7, 1.55), ["pargo", "sardinha", "atum", "sardinha", "pargo"]]],
		"ramp": [Vector3(-1.79, 2.7, -5.67), 3.29, 1.0, 2.7],   # a mesma escada da Cecily
		"attic": {
			"room": Vector3(3.0, 5.4, 2.6), "hole": Rect2(-1.5, 3.3, 2.6, 1.0),
			"ramp": [Vector3(-1.5, 0.0, -3.8), 2.6, 1.0, 2.135],
			"arrive": [Vector3(-2.0, 0.05, -3.8), Vector3.LEFT], "leave": [Vector3(0.1, 1.2, -5.67), Vector3.RIGHT],
			"lights": [[Vector3(0, 2.2, -1.7), 1.1, 7.0], [Vector3(2.0, 1.9, -3.8), 0.7, 4.5], [Vector3(-2.0, 1.9, -3.8), 0.7, 4.5]],
			"inside": [[Vector3(-0.2, 0.5, -3.26), Vector3(2.7, 1.0, 0.1)], [Vector3(-0.2, 0.5, -4.34), Vector3(2.7, 1.0, 0.1)],
				[Vector3(1.14, 0.5, -3.8), Vector3(0.1, 1.0, 1.1)], [Vector3(1.35, 0.4, -0.36), Vector3(1.3, 0.8, 0.62)],
				[Vector3(1.35, 0.4, -1.0), Vector3(0.46, 0.8, 0.46)], [Vector3(-1.35, 0.55, -0.3), Vector3(1.2, 1.1, 0.55)],
				[Vector3(-2.83, 0.95, -2.35), Vector3(0.36, 1.9, 1.56)], [Vector3(2.3, 0.45, -4.1), Vector3(1.32, 0.9, 2.25)],
				[Vector3(2.3, 0.25, -2.68), Vector3(0.94, 0.5, 0.46)]],
			"tanks_in": [[Vector3(-1.35, 0.895, -0.32), Vector3(0.75, 0.34, 0.35), ["sardinha", "pargo", "sardinha"]]],
			"trophy": null,
		},
		"porch": [[Vector3(3.9, 0.75, -3.37), Vector3(2.55, 3.4, 3.35)], [Vector3(1.25, -0.25, 0.35), Vector3(0.34, 0.5, 0.34)],   # laboratorio e vasos
			[Vector3(-1.25, -0.25, 0.3), Vector3(0.34, 0.5, 0.34)], [Vector3(-1.6, -0.25, 0.62), Vector3(0.4, 0.5, 0.4)]],
		"trophy": null,
	},
	"ignatius": {   # capela no gramado do noroeste, virada para a praca. As texturas novas vem nas pecas _t_ do modelo
		"kind": "ground", "pos": Vector2(-15.2, -13.2), "face": 45.0, "base": 0.45, "flat": Rect2(-3.0, -1.7, 9.2, 11.3), "path": false,
		"deck": Vector2(2.3, 9.1), "body": Vector3(2.3, 1.4, 9.1), "room": Vector3(3.4, 8.8, 2.9),
		"wood": Color(1.0, 0.95, 0.88), "roof_moss": 0.15, "roof": "telhas", "leaf": "madeiras",
		"smoke": [[Vector3(-1.35, 4.55, -8.1), 0.55]],
		"lights": [[Vector3(0, 2.4, -1.5), 0.9, 6.0], [Vector3(0, 2.3, -4.2), 1.1, 6.0], [Vector3(-1.7, 2.1, -7.2), 0.8, 5.0], [Vector3(1.7, 2.1, -7.2), 0.8, 5.0]],
		"inside": [[Vector3(-1.7, 0.45, -1.52), Vector3(1.9, 0.9, 0.5)], [Vector3(1.7, 0.45, -1.52), Vector3(1.9, 0.9, 0.5)],
			[Vector3(-1.7, 0.45, -2.47), Vector3(1.9, 0.9, 0.5)], [Vector3(1.7, 0.45, -2.47), Vector3(1.9, 0.9, 0.5)],
			[Vector3(-1.7, 0.45, -3.42), Vector3(1.9, 0.9, 0.5)], [Vector3(1.7, 0.45, -3.42), Vector3(1.9, 0.9, 0.5)],
			[Vector3(0, 0.6, -4.94), Vector3(1.8, 1.2, 0.6)], [Vector3(-0.83, 0.8, -5.6), Vector3(5.16, 1.6, 0.14)], [Vector3(3.22, 0.6, -5.6), Vector3(0.36, 1.2, 0.14)],
			[Vector3(1.35, 0.45, -0.35), Vector3(0.44, 0.9, 0.44)], [Vector3(-3.06, 0.45, -6.32), Vector3(0.7, 0.9, 1.25)],
			[Vector3(-2.1, 0.45, -8.15), Vector3(1.0, 0.9, 1.1)], [Vector3(0.1, 0.4, -8.44), Vector3(1.2, 0.8, 0.56)],
			[Vector3(0.15, 0.4, -7.84), Vector3(0.46, 0.8, 0.46)], [Vector3(2.77, 0.45, -7.7), Vector3(1.2, 0.9, 1.95)]],
		"porch": [[Vector3(4.5, -0.2, -3.1), Vector3(2.0, 0.7, 0.95)], [Vector3(4.5, -0.2, -4.6), Vector3(2.0, 0.7, 0.95)], [Vector3(4.5, -0.2, -6.1), Vector3(2.0, 0.7, 0.95)],   # horta
			[Vector3(4.78, 0.1, -2.2), Vector3(2.5, 1.2, 0.14)], [Vector3(5.95, 0.1, -4.6), Vector3(0.14, 1.2, 4.9)], [Vector3(4.28, 0.1, -7.0), Vector3(3.4, 1.2, 0.14)],
			[Vector3(1.25, -0.25, 0.35), Vector3(0.34, 0.5, 0.34)], [Vector3(-1.25, -0.25, 0.35), Vector3(0.34, 0.5, 0.34)]],
		"trophy": null,
	},
	"jo": {   # taverna no lado oeste da praca
		"kind": "ground", "pos": Vector2(-6.6, 1.0), "face": 0.0, "base": 0.45, "flat": Rect2(-3.6, -1.7, 9.3, 8.9), "path": false,
		"deck": Vector2(3.1, 6.6), "body": Vector3(3.1, 1.6, 6.6), "room": Vector3(3.6, 6.2, 2.7),
		"wood": Color(1.0, 0.94, 0.86), "roof_moss": 0.2, "roof": "telhas", "leaf": "madeiras",
		"smoke": [[Vector3(3.33, 8.2, -3.35), 0.8]],
		"fire_in": [[Vector3(-3.24, 0.16, -3.35), 0.62]],
		"lights": [[Vector3(-0.6, 2.35, -2.4), 1.2, 6.5], [Vector3(2.4, 2.2, -2.2), 0.8, 5.0], [Vector3(1.9, 1.9, -4.6), 0.6, 4.5], [Vector3(0, 1.9, -0.8), 0.4, 4.0]],
		"inside": [[Vector3(-2.7, 1.35, -5.68), Vector3(1.82, 2.7, 1.06)], [Vector3(-1.32, 1.6, -5.17), Vector3(0.94, 3.2, 0.08)],
			[Vector3(-0.375, 1.3, -5.17), Vector3(0.95, 2.6, 0.08)], [Vector3(0.6, 0.9, -5.17), Vector3(1.0, 1.8, 0.08)],
			[Vector3(2.2, 0.55, -2.34), Vector3(0.6, 1.1, 2.86)], [Vector3(3.45, 0.9, -2.25), Vector3(0.3, 1.8, 3.1)],
			[Vector3(3.1, 0.65, -4.52), Vector3(1.0, 1.3, 1.3)], [Vector3(1.6, 0.33, -1.48), Vector3(0.36, 0.66, 0.36)], [Vector3(1.6, 0.33, -2.12), Vector3(0.36, 0.66, 0.36)],
			[Vector3(1.6, 0.33, -2.76), Vector3(0.36, 0.66, 0.36)], [Vector3(1.6, 0.33, -3.4), Vector3(0.36, 0.66, 0.36)],
			[Vector3(-3.28, 0.7, -3.35), Vector3(0.7, 1.4, 1.95)],
			[Vector3(-1.85, 0.4, -1.25), Vector3(1.66, 0.8, 1.1)], [Vector3(-1.3, 0.4, -3.35), Vector3(1.66, 0.8, 1.1)], [Vector3(1.05, 0.4, -0.3), Vector3(0.5, 0.8, 0.4)]],
		"ramp": [Vector3(-1.79, 2.7, -5.67), 3.29, 1.0, 2.7],   # a mesma escada da Cecily
		"attic": {
			"room": Vector3(3.0, 5.4, 2.6), "hole": Rect2(-1.5, 3.3, 2.6, 1.0),
			"ramp": [Vector3(-1.5, 0.0, -3.8), 2.6, 1.0, 2.135],
			"arrive": [Vector3(-2.0, 0.05, -3.8), Vector3.LEFT], "leave": [Vector3(0.1, 1.2, -5.67), Vector3.RIGHT],
			"lights": [[Vector3(0, 2.2, -1.7), 1.1, 7.0], [Vector3(2.0, 1.9, -3.8), 0.7, 4.5], [Vector3(-2.0, 1.9, -3.8), 0.7, 4.5]],
			"inside": [[Vector3(-0.2, 0.5, -3.26), Vector3(2.7, 1.0, 0.1)], [Vector3(-0.2, 0.5, -4.34), Vector3(2.7, 1.0, 0.1)],
				[Vector3(1.14, 0.5, -3.8), Vector3(0.1, 1.0, 1.1)], [Vector3(-2.36, 0.45, -1.07), Vector3(1.14, 0.9, 1.98)], [Vector3(2.36, 0.45, -1.07), Vector3(1.14, 0.9, 1.98)],
				[Vector3(-1.54, 0.7, -0.91), Vector3(0.12, 1.4, 1.7)], [Vector3(1.54, 0.7, -0.91), Vector3(0.12, 1.4, 1.7)],
				[Vector3(0, 0.45, -0.32), Vector3(1.0, 0.9, 0.5)], [Vector3(2.3, 0.45, -4.12), Vector3(1.32, 0.9, 2.2)], [Vector3(-2.55, 0.9, -5.12), Vector3(0.86, 1.8, 0.52)]],
			"trophy": null,
		},
		"porch": [[Vector3(4.75, 0.0, -1.5), Vector3(0.95, 0.9, 0.95)], [Vector3(4.75, 0.0, -5.3), Vector3(0.95, 0.9, 0.95)],   # mesas de fora
			[Vector3(3.4, 1.0, -3.35), Vector3(0.68, 4.0, 1.55)], [Vector3(5.45, 0.8, -0.3), Vector3(0.14, 2.5, 0.14)], [Vector3(5.45, 0.8, -6.2), Vector3(0.14, 2.5, 0.14)],
			[Vector3(-1.97, 0.24, -1.2), Vector3(1.6, 0.48, 0.36)], [Vector3(2.6, 0.33, -1.15), Vector3(0.5, 0.66, 0.5)],
			[Vector3(1.6, -0.1, 0.52), Vector3(0.52, 0.7, 0.52)], [Vector3(-1.45, -0.05, 0.6), Vector3(0.56, 0.8, 0.4)], [Vector3(-2.4, -0.28, 0.45), Vector3(0.34, 0.34, 0.34)]],
		"trophy": null,
	},
	"abel": {   # casarao do prefeito, no norte da praca, de frente para quem vem do pier. flag: bandeira [topo do mastro, tamanho]
		"kind": "ground", "pos": Vector2(1.2, -9.5), "face": 90.0, "base": 0.45, "flat": Rect2(-5.6, -2.3, 11.2, 10.0), "path": false,
		"deck": Vector2(3.3, 7.2), "body": Vector3(3.3, 1.8, 7.2), "room": Vector3(3.6, 6.2, 2.7),
		"wood": Color(1.0, 0.94, 0.86), "roof_moss": 0.1, "roof": "telhas", "leaf": "madeiras",
		"smoke": [[Vector3(2.15, 8.15, -5.7), 0.7]],
		"flag": [Vector3(0.03, 9.72, -4.5), Vector2(1.7, 1.1)],
		"fire_in": [[Vector3(-3.32, 0.14, -3.95), 0.5]],
		"lights": [[Vector3(0, 2.3, -2.7), 1.2, 7.0], [Vector3(-1.4, 1.6, -1.6), 0.6, 4.0], [Vector3(2.2, 2.0, -3.6), 0.6, 4.5], [Vector3(0, 1.9, -0.8), 0.4, 4.0]],
		"inside": [[Vector3(-2.7, 1.35, -5.68), Vector3(1.82, 2.7, 1.06)], [Vector3(-1.32, 1.6, -5.17), Vector3(0.94, 3.2, 0.08)],
			[Vector3(-0.375, 1.3, -5.17), Vector3(0.95, 2.6, 0.08)], [Vector3(0.6, 0.9, -5.17), Vector3(1.0, 1.8, 0.08)],
			[Vector3(-2.05, 0.42, -1.62), Vector3(1.7, 0.84, 0.8)], [Vector3(-2.05, 0.6, -2.45), Vector3(0.6, 1.2, 0.6)],
			[Vector3(-2.5, 0.4, -0.62), Vector3(0.44, 0.8, 0.44)], [Vector3(-1.6, 0.4, -0.62), Vector3(0.44, 0.8, 0.44)], [Vector3(-3.22, 1.0, -0.38), Vector3(0.36, 2.0, 0.36)],
			[Vector3(2.35, 0.45, -2.15), Vector3(1.58, 0.9, 1.86)], [Vector3(-3.38, 0.65, -3.95), Vector3(0.46, 1.3, 1.7)],
			[Vector3(3.42, 1.1, -4.31), Vector3(0.36, 2.2, 1.46)], [Vector3(1.06, 1.0, -0.24), Vector3(0.48, 2.0, 0.4)]],
		"ramp": [Vector3(-1.79, 2.7, -5.67), 3.29, 1.0, 2.7],   # a mesma escada da Cecily
		"attic": {
			"room": Vector3(3.0, 5.4, 2.6), "hole": Rect2(-1.5, 3.3, 2.6, 1.0),
			"ramp": [Vector3(-1.5, 0.0, -3.8), 2.6, 1.0, 2.135],
			"arrive": [Vector3(-2.0, 0.05, -3.8), Vector3.LEFT], "leave": [Vector3(0.1, 1.2, -5.67), Vector3.RIGHT],
			"lights": [[Vector3(0, 2.2, -1.7), 1.1, 7.0], [Vector3(1.0, 1.9, -3.0), 0.6, 4.5], [Vector3(-2.0, 1.9, -3.8), 0.7, 4.5]],
			"inside": [[Vector3(-0.2, 0.5, -3.26), Vector3(2.7, 1.0, 0.1)], [Vector3(-0.2, 0.5, -4.34), Vector3(2.7, 1.0, 0.1)],
				[Vector3(1.14, 0.5, -3.8), Vector3(0.1, 1.0, 1.1)], [Vector3(2.17, 0.45, -4.12), Vector3(1.56, 0.9, 2.3)],
				[Vector3(2.3, 0.35, -1.2), Vector3(0.86, 0.7, 1.64)], [Vector3(1.5, 0.3, -1.95), Vector3(0.36, 0.6, 0.36)],
				[Vector3(-1.35, 0.6, -0.75), Vector3(0.6, 1.2, 0.6)], [Vector3(-1.15, 0.6, -1.75), Vector3(0.6, 1.2, 0.6)],
				[Vector3(-2.84, 0.95, -1.3), Vector3(0.32, 1.9, 1.4)], [Vector3(-2.76, 0.42, -2.65), Vector3(0.48, 0.84, 1.04)], [Vector3(-2.5, 0.95, -5.12), Vector3(0.96, 1.9, 0.54)]],
			"trophy": null,
		},
		"porch": [[Vector3(4.25, 1.0, -4.55), Vector3(2.02, 4.0, 3.84)], [Vector3(-4.25, 1.0, -4.55), Vector3(2.02, 4.0, 3.84)],   # alas
			[Vector3(1.32, 0.0, 0.42), Vector3(0.52, 0.9, 0.52)], [Vector3(-1.32, 0.0, 0.42), Vector3(0.52, 0.9, 0.52)],
			[Vector3(3.0, 0.4, 1.95), Vector3(1.5, 1.8, 0.2)]],
		"trophy": null,
	},
}

var ground := func(_x: float, _z: float) -> float: return 0.0
var can_use := func() -> bool: return true   # o mundo diz se da para usar a porta (nao no barco, nem pescando)
var player: Player
var camera: OrbitCamera
var at := {}                        # nome -> do modelo para o mundo
var inside := ""                    # em que casa o jogador esta por dentro ("" = fora)
var hint := ""                      # o que o E faz aqui, para a dica na tela
var peek := false                  # a camera espia uma sala sem ninguem entrar nela
var _rooms := {}                    # nome -> sala de dentro
var _doors := {}                    # nome -> [folha da porta, fechada, aberta]
var _inner := {}                    # nome -> a porta vista de dentro: o mesmo, e a nevoa atras dela
var _swings := {}                   # folha -> movimento em curso
var _level := {}                    # casas no chao: nome -> altura do chao aplainado
var _near := ""                     # a porta perto do jogador
var _fade: ColorRect
var _busy := false
var _closeness := 1.0


## Acha o lugar de cada casa antes do terreno: anda da ilha para o mar ate o raso.
func place() -> void:
	for name: String in HOMES:
		var h: Dictionary = HOMES[name]
		var deck: Vector2 = h.deck
		if h.get("kind", "") == "ground":
			_settle(name)
			continue
		var dir := Vector2.from_angle(deg_to_rad(h.dir))
		var r := 20.0
		while ground.call(dir.x * r, dir.y * r) > SHALLOW:
			r += 0.05
		var front := dir * r
		var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
		var top := -INF
		for i in 9:
			for j in 9:
				var q := Vector3(front.x, 0, front.y) + basis * Vector3(lerpf(-deck.x, deck.x, i / 8.0), 0, -deck.y * j / 8.0)
				top = maxf(top, ground.call(q.x, q.z))
		at[name] = Transform3D(basis, Vector3(front.x, top + ABOVE, front.y))


## Casa no chao: o chao embaixo fica na media do terreno do lugar, e o piso base acima dele.
func _settle(name: String) -> void:
	var h: Dictionary = HOMES[name]
	var dir := Vector2.from_angle(deg_to_rad(h.face))
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
	var o := Vector3(h.pos.x, 0, h.pos.y)
	var r: Rect2 = h.flat
	var sum := 0.0
	for i in 9:
		for j in 9:
			var q := o + basis * Vector3(lerpf(r.position.x, r.end.x, i / 8.0), 0, -lerpf(r.position.y, r.end.y, j / 8.0))
			sum += ground.call(q.x, q.z)
	var level := sum / 81.0
	at[name] = Transform3D(basis, o + Vector3(0, level + h.base, 0))
	_level[name] = level


var _yards := {}      # nome -> meio (x, z) e raio do terreno aplainado
var _back := {}       # nome -> mundo para a casa


## Terreno aplainado embaixo das casas no chao (usado pelo terreno, como o mercado).
func flatten(x: float, z: float, y: float) -> float:
	var here := Vector2(x, z)
	for name: String in _level:
		if not _yards.has(name):      # circulo que cobre o terreno da casa: fora dele nao ha o que aplainar
			var yard: Rect2 = HOMES[name].flat
			var mid: Vector3 = at[name] * Vector3(yard.get_center().x, 0, -yard.get_center().y)
			_yards[name] = Vector3(mid.x, mid.z, yard.size.length() * 0.5 + 1.8)
			_back[name] = (at[name] as Transform3D).affine_inverse()
		var near: Vector3 = _yards[name]
		if here.distance_squared_to(Vector2(near.x, near.y)) > near.z * near.z:
			continue
		var t: Transform3D = at[name]
		var q: Vector3 = _back[name] * Vector3(x, t.origin.y, z)
		var r: Rect2 = HOMES[name].flat
		var d := Vector2(maxf(maxf(r.position.x - q.x, q.x - r.end.x), 0.0), maxf(maxf(r.position.y + q.z, -q.z - r.end.y), 0.0)).length()
		y = lerpf(_level[name], y, smoothstep(0.0, 1.8, d))
	return y


func build() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for name: String in HOMES:
		var model: Node3D = load("res://assets/houses/%s.glb" % name).instantiate()
		var h: Dictionary = HOMES[name]
		var t: Transform3D = at[name]
		var ground_home: bool = h.get("kind", "") == "ground"
		var foot := t.origin.y - (h.base as float if ground_home else ABOVE)
		var walls: Array = ["props", 0.0, h.walls] if h.has("walls") else ["driftwood", 0.0, h.wood]
		var looks := {
			"": ["driftwood", 0.25, (h.wood as Color) * Color(0.78, 0.74, 0.72)],
			"_estacas" if not ground_home else "_pedra": ["driftwood", 0.0, Color(0.80, 0.72, 0.64)] if not ground_home else ["stone", 0.45, Color(1.0, 0.96, 0.9)],
			"_paredes": walls, "_oitao": walls,
			"_piso": ["driftwood", 0.0, Color(1.0, 0.88, 0.76)], "_telhado": [h.get("roof", "props"), h.roof_moss, Color(1, 1, 1), 1.0],
			"_beiral": ["props", 0.0, Color(1, 1, 1)], "_janela": ["props", 0.0, Color(1, 1, 1)], "_porta": [h.get("leaf", "props"), 0.0, Color(1, 1, 1)], "_objetos": ["props", 0.0, Color(1, 1, 1)],
		}
		for part: String in looks:
			if not model.find_child(name + part):   # casa de pedra nao tem oitao nem estrutura de madeira
				continue
			var look: Array = looks[part]
			var m := _part(model, name + part, _weathered(look[0], look[1], look[2], foot, look[3] if look.size() > 3 else 0.0), t, self)
			if part == "_porta":  # abre para dentro, como a do farol
				_doors[name] = [m, m.transform, Transform3D(m.transform.basis.rotated(Vector3.UP, deg_to_rad(100.0)), m.transform.origin)]
		_surfaces(model, name + "_t_", foot, t, self)
		_window_light(model, name, t, ground_home)
		if model.find_child(name + "_sal"):   # salinas: sal limpo e agua rasa parada
			_part(model, name + "_sal", _weathered("sal", 0.0, Color(1, 1, 1), -100000.0), t, self)
			var water := ShaderMaterial.new()
			water.shader = load("res://shaders/fountain.gdshader")
			water.set_shader_parameter("still", true)
			_part(model, name + "_agua", water, t, self)
		if model.find_child(name + "_oleo"):   # barril de tempera do ferreiro
			var oil := ShaderMaterial.new()
			oil.shader = load("res://shaders/oil.gdshader")
			var mid := _part(model, name + "_oleo", oil, t, self).mesh.get_aabb().get_center()
			oil.set_shader_parameter("middle", Vector2(mid.x, mid.z))
			oil.set_shader_parameter("fire", (h.fire[0][0] as Vector3) - mid)
		if model.find_child(name + "_vidro"):
			_part(model, name + "_vidro", _glass(), t, self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s: Array in h.get("tanks", []):
			Aquarium.fill(self, t * Transform3D(Basis.IDENTITY, s[0]), s[1], s[2])
		_drinks(model, name + "_", t, self)
		if model.find_child(name + "_plantas"):  # vasos e floreiras: a vegetacao do gramado
			_part(model, name + "_plantas", _foliage(), t, self)
		for s: Array in h.get("smoke", []):
			_smoke(t * (s[0] as Vector3), s[1])
		if h.has("flag"):
			_flag(t * Transform3D(Basis.IDENTITY, h.flag[0]), h.flag[1])
		for s: Array in h.get("fire", []):
			LampFlame.burn(self, t * (s[0] as Vector3), s[1], true)
		_make_room(model, name, h, h.wood, Transform3D(t.basis, t.origin + AWAY))
		if h.has("attic"):
			_make_room(model, name + UPSTAIRS, h.attic, h.wood, Transform3D(t.basis, t.origin + AWAY + Vector3(0, 45, 0)))
		_collide(name)
		model.free()
	_overlay()


## Janelas acesas a noite e um lampiao na varanda. Cada casa dorme na sua hora.
const BEDTIME := {"barlow": 21.5, "cecily": 22.5, "ben": 22.0, "otto": 21.8, "ignatius": 21.2, "bea": 21.0, "lorraine": 22.2, "lia": 25.0, "helen": 23.6,
	"abel": 23.2, "jo": 26.0, "tess": 22.4, "toby": 27.0, "marina": 22.8, "jonah": 21.4, "rook": 24.0}
var _lamps := 0.0
var _windows := {}      # casa -> [material das janelas, luz da varanda]
var _stained: Array[StandardMaterial3D] = []


func _window_light(model: Node3D, name: String, t: Transform3D, ground_home: bool) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/lit.gdshader")
	_part(model, name + "_escuro", mat, t, self)
	var o := OmniLight3D.new()
	o.light_color = Color("#ffb05a")
	o.omni_range = 5.0
	o.position = t * Vector3(0, 1.9, -0.5 if ground_home else -0.7)
	o.visible = false
	add_child(o)
	_windows[name] = [mat, o]


## Quanto a casa esta acesa, de 0 a 1.
func lit(name: String) -> float:
	return _windows[name][0].get_shader_parameter("on") * _lamps


## Sala com luz concentrada nos lampioes e no fogao (DayNight escurece o sol e a luz ambiente nela).
func cozy() -> bool:
	return inside != "" and inside.trim_suffix(UPSTAIRS) not in ["jo", "ignatius", "abel"]     # estas ja tem a luz acertada


func light_up(k: float, hour: float, tint: Vector3) -> void:
	_lamps = k
	var late := fposmod(hour - 12.0, 24.0) + 12.0      # 1h da manha = 25
	for name: String in _windows:
		var on := maxf(1.0 - smoothstep(BEDTIME[name], BEDTIME[name] + 0.1, late), smoothstep(29.2, 29.4, late))
		_windows[name][0].set_shader_parameter("on", on)
		var o: OmniLight3D = _windows[name][1]
		o.light_energy = 0.9 * k * on
		o.visible = o.light_energy > 0.01
	for m in _stained:
		m.albedo_color = Color(tint.x, tint.y, tint.z).linear_to_srgb().clamp()


## Fumaca de chamine: um volume desenhado no smoke.gdshader.
func _smoke(from: Vector3, size: float) -> void:
	var m := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)
	m.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/smoke.gdshader")
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 3.0
	m.transform = Transform3D(Basis.from_scale(Vector3(3.4, 5.2, 1.0) * size), from)
	add_child(m)


## Bandeira presa no mastro por cima (at: a ponta de cima, no mastro), balancando no flag.gdshader.
func _flag(at_: Transform3D, size: Vector2) -> void:
	var m := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	quad.center_offset = Vector3(size.x * 0.5, -size.y * 0.5, 0)
	quad.subdivide_width = 20
	quad.subdivide_depth = 4
	m.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/flag.gdshader")
	m.material_override = mat
	m.extra_cull_margin = 0.5
	m.transform = at_
	add_child(m)


## Uma sala de dentro (name + "_int_..." no modelo), escondida ate alguem entrar.
func _make_room(model: Node3D, name: String, h: Dictionary, wood: Color, where: Transform3D) -> void:
	var room := Node3D.new()
	room.transform = where
	room.visible = false
	add_child(room)
	_rooms[name] = room
	var inner := {"_int_parede": h.get("inner", ["driftwood", wood * Color(1.02, 1.0, 0.98)]), "_int_piso": ["driftwood", Color(1.0, 0.86, 0.72)],
		"_int_moveis": ["driftwood", Color(1.08, 0.96, 0.84)], "_int_pano": ["props", Color(1, 1, 1)]}
	for part: String in inner:
		if not model.find_child(name + part):
			continue
		var look: Array = inner[part]
		_part(model, name + part, _weathered(look[0], 0.0, look[1], -100000.0), Transform3D.IDENTITY, room)  # sem sujeira de chao
	_surfaces(model, name + "_int_t_", -100000.0, Transform3D.IDENTITY, room)
	_part(model, name + "_int_janela", _window(), Transform3D.IDENTITY, room)
	if model.find_child(name + "_int_vao"):
		var frame := ShaderMaterial.new()
		frame.shader = load("res://shaders/window.gdshader")
		frame.set_shader_parameter("albedo_tex", load("res://assets/textures/props.png"))
		frame.set_shader_parameter("room", h.room)
		_part(model, name + "_int_vao", frame, Transform3D.IDENTITY, room)
	if model.find_child(name + "_int_caldo"):
		var stew := ShaderMaterial.new()
		stew.shader = load("res://shaders/stew.gdshader")
		var pot := _part(model, name + "_int_caldo", stew, Transform3D.IDENTITY, room)
		var mid := pot.mesh.get_aabb().get_center()
		stew.set_shader_parameter("middle", Vector2(mid.x, mid.z))
	if model.find_child(name + "_int_banho"):   # a agua e a espuma da banheira
		var bath := ShaderMaterial.new()
		bath.shader = load("res://shaders/bath.gdshader")
		var tub := _part(model, name + "_int_banho", bath, Transform3D.IDENTITY, room)
		var mid := tub.mesh.get_aabb().get_center()
		bath.set_shader_parameter("middle", Vector2(mid.x, mid.z))
	if model.find_child(name + "_int_pedra"):
		_part(model, name + "_int_pedra", _weathered("stone", 0.0, Color(1.0, 0.96, 0.9), -100000.0), Transform3D.IDENTITY, room)
	if model.find_child(name + "_int_porta"):  # abre para fora, para nao bater em quem sai; atras dela so ha nevoa
		var leaf := _part(model, name + "_int_porta", _weathered(h.get("leaf", "props"), 0.0, Color(1, 1, 1), -100000.0), Transform3D.IDENTITY, room)
		_inner[name] = [leaf, leaf.transform, Transform3D(leaf.transform.basis.rotated(Vector3.UP, deg_to_rad(-100.0)), leaf.transform.origin), _doorway(room)]
	_drinks(model, name + "_int_", Transform3D.IDENTITY, room)
	if model.find_child(name + "_int_agua"):   # a agua das bacias
		var wash := ShaderMaterial.new()
		wash.shader = load("res://shaders/fountain.gdshader")
		wash.set_shader_parameter("still", true)
		wash.set_shader_parameter("indoor", true)
		wash.set_shader_parameter("grain", 5.0)
		_part(model, name + "_int_agua", wash, Transform3D.IDENTITY, room)
	if model.find_child(name + "_int_chama"):
		LampFlame.candles(room, (model.find_child(name + "_int_chama") as MeshInstance3D).mesh)
	for s: Array in h.get("tanks_in", []):
		Aquarium.fill(room, Transform3D(Basis.IDENTITY, s[0]), s[1], s[2])
	for s: Array in h.get("fire_in", []):
		LampFlame.burn(room, s[0], s[1])
	if h.has("hole"):
		_stairwell(h.hole, room)
	Rugs.lay(name, room)
	_furnish(h, room)


func _collide(name: String) -> void:
	var h: Dictionary = HOMES[name]
	var t: Transform3D = at[name]
	if h.get("kind", "") == "ground":
		_collide_ground(name)
		return
	var deck: Vector2 = h.deck
	var b: Vector3 = h.body
	var body := StaticBody3D.new()
	add_child(body)
	var back := b.y - 0.15           # onde o guarda-corpo dos lados volta ate a quina da casa
	var fw := deck.x
	for s: Array in [
			[Vector3(0, -0.75, -deck.y * 0.5), Vector3(fw * 2.0, 1.5, deck.y)],                              # piso, cheio por baixo
			[Vector3(0, 1.2, -(b.y + b.z) * 0.5), Vector3(b.x * 2.0 + 0.12, 2.4, b.z - b.y + 0.12)],          # casa
			[Vector3(0, 0.5, -0.06), Vector3(fw * 2.0, 1.0, 0.1)],                                          # guarda-corpo da frente
			[Vector3(-fw + 0.06, 0.5, -back * 0.5), Vector3(0.1, 1.0, back)],                               # esquerda
			[Vector3(fw - 0.06, 0.5, -(STAIR.y + 0.1 + back) * 0.5), Vector3(0.1, 1.0, back - STAIR.y - 0.1)],  # direita
			[Vector3(-(fw + b.x) * 0.5, 0.5, -back), Vector3(fw - b.x, 1.0, 0.1)],                          # voltas ate a casa
			[Vector3((fw + b.x) * 0.5, 0.5, -back), Vector3(fw - b.x, 1.0, 0.1)]] + h.porch:
		_box(body, t * Transform3D(Basis.IDENTITY, s[0]), s[1])
	# escada: uma rampa por baixo dos degraus, do piso ate dentro da areia
	var run := STAIR.z * STEP.x
	var drop := STAIR.z * STEP.y
	var a := atan2(drop, run)
	var n := Vector3(sin(a), cos(a), 0)
	var along := Vector3(cos(a), -sin(a), 0)
	var length := Vector2(run, drop).length() + 1.0  # continua 1 m para dentro da areia: nada de degrau no pe da escada
	var top := Vector3(fw, 0, -(STAIR.x + STAIR.y) * 0.5)  # rente ao piso no topo
	_box(body, t * Transform3D(Basis(Vector3(0, 0, 1), -a), top + along * length * 0.5 - n * 0.1), Vector3(length, 0.2, STAIR.y - STAIR.x))


## Casa no chao: piso da varanda e casa ate dentro da terra, guarda-corpo com o vao da escada e a rampa dos degraus.
func _collide_ground(name: String) -> void:
	var h: Dictionary = HOMES[name]
	var t: Transform3D = at[name]
	var b: Vector3 = h.body
	var w := b.x
	var right := [Vector3(w - 0.06, 0.5, -(b.y - 0.12) * 0.5), Vector3(0.1, 1.0, b.y - 0.12)]
	if h.has("annex"):   # no lugar do guarda-corpo da direita, o piso do terraco
		var r: Rect2 = h.annex
		right = [Vector3(r.get_center().x, -0.5, -r.get_center().y), Vector3(r.size.x, 1.0, r.size.y)]
	var body := StaticBody3D.new()
	add_child(body)
	for s: Array in [
			[Vector3(0, -0.5, -b.y * 0.5), Vector3(w * 2.0, 1.0, b.y)],                                         # varanda
			[Vector3(0, 0.7, -(b.y + b.z) * 0.5), Vector3(w * 2.0 + 0.12, 3.4, b.z - b.y + 0.12)],              # casa
			[Vector3(-(w + 0.92) * 0.5, 0.5, -0.06), Vector3(w - 0.92, 1.0, 0.1)],                             # guarda-corpo da frente
			[Vector3((w + 0.92) * 0.5, 0.5, -0.06), Vector3(w - 0.92, 1.0, 0.1)],
			[Vector3(-(w - 0.06), 0.5, -(b.y - 0.12) * 0.5), Vector3(0.1, 1.0, b.y - 0.12)],                   # lados
			right] + h.porch:
		_box(body, t * Transform3D(Basis.IDENTITY, s[0]), s[1])
	# degraus: rampa por baixo, do piso da varanda ate dentro da terra
	var a := atan2(h.base, 1.28)
	var along := Vector3(0, -sin(a), cos(a))
	var n := Vector3(0, cos(a), sin(a))
	var length := Vector2(1.28, h.base).length() + 1.0
	_box(body, t * Transform3D(Basis(Vector3(1, 0, 0), a), along * length * 0.5 - n * 0.1), Vector3(1.4, 0.2, length))


func _box(body: StaticBody3D, where: Transform3D, size: Vector3) -> void:
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = size
	c.transform = where
	body.add_child(c)


## A sala de dentro: escuro em volta, luz de lampiao, trofeu na parede e as colisoes.
func _furnish(h: Dictionary, room: Node3D) -> void:
	var r: Vector3 = h.room
	var void_ := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 20.0
	sphere.height = 40.0
	sphere.flip_faces = true
	void_.mesh = sphere
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color("#070b10")
	void_.material_override = dark
	void_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	void_.position = Vector3(0, 2, -r.y * 0.5)
	room.add_child(void_)
	for l: Array in h.lights:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = Color("#ffc98a")
		o.light_energy = l[1]
		o.omni_range = l[2]
		o.shadow_enabled = l[1] > 1.0
		room.add_child(o)
	if h.trophy != null:  # peixe no quadro da parede do fundo (no modelo o corpo vai da boca para -Y e o dorso para +X)
		var fish := MeshInstance3D.new()
		fish.mesh = Market.fish("atum")
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/part.gdshader")
		mat.set_shader_parameter("albedo_tex", load("res://assets/textures/fish.png"))
		mat.set_shader_parameter("tint", Vector3(1, 1, 1))
		fish.material_override = mat
		var size := 0.78 / fish.mesh.get_aabb().size.y  # quase o quadro todo, que cabe entre as janelas
		fish.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1)).scaled(Vector3.ONE * size), (h.trophy as Vector3) - Vector3(0.39, 0, 0))
		room.add_child(fish)
	var body := StaticBody3D.new()
	room.add_child(body)
	var floors := [[Vector3(0, -0.25, -r.y * 0.5), Vector3(r.x * 2.0 + 0.4, 0.5, r.y + 0.4)]]
	if h.has("hole"):  # o piso em volta do vao da escada
		var o: Rect2 = h.hole
		var mid := -o.get_center().y
		floors = [[Vector3(0, -0.25, -o.position.y * 0.5), Vector3(r.x * 2.0, 0.5, o.position.y)],
			[Vector3(0, -0.25, -(o.end.y + r.y) * 0.5), Vector3(r.x * 2.0, 0.5, r.y - o.end.y)],
			[Vector3((o.position.x - r.x) * 0.5, -0.25, mid), Vector3(o.position.x + r.x, 0.5, o.size.y)],
			[Vector3((o.end.x + r.x) * 0.5, -0.25, mid), Vector3(r.x - o.end.x, 0.5, o.size.y)]]
	for s: Array in floors + [
			[Vector3(0, 1.3, -r.y - 0.1), Vector3(r.x * 2.0 + 0.4, 2.6, 0.2)],           # paredes
			[Vector3(0, 1.3, 0.1), Vector3(r.x * 2.0 + 0.4, 2.6, 0.2)],
			[Vector3(-r.x - 0.1, 1.3, -r.y * 0.5), Vector3(0.2, 2.6, r.y)],
			[Vector3(r.x + 0.1, 1.3, -r.y * 0.5), Vector3(0.2, 2.6, r.y)]] + h.inside:
		_box(body, Transform3D(Basis.IDENTITY, s[0]), s[1])
	if h.has("ramp"):  # escada de dentro: rampa por baixo dos degraus, entrando um pouco no piso
		var top: Vector3 = h.ramp[0]
		var a := atan2(h.ramp[3], h.ramp[1])
		var length := Vector2(h.ramp[1], h.ramp[3]).length() + 0.3
		_box(body, Transform3D(Basis(Vector3(0, 0, 1), -a), top + Vector3(cos(a), -sin(a), 0) * length * 0.5 - Vector3(sin(a), cos(a), 0) * 0.1), Vector3(length, 0.2, h.ramp[2]))


## Nevoa escura atras da porta de dentro, como a do farol: uma caixa vista so por dentro. Some com a porta fechada.
func _doorway(room: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 2.0, 1.4)
	box.flip_faces = true
	m.mesh = box
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 local;
varying vec3 eye;
void vertex() { local = VERTEX; eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; }
void fragment() {
	// so aparece pelo vao da porta, olhando da sala: de fora, com a parede sumida, seria uma caixa preta no ar
	vec2 hole = mix(eye, local, (-0.699 - eye.z) / (local.z - eye.z)).xy;
	if (local.z < -0.699 || eye.z > -0.7 || abs(hole.x) > 0.5 || hole.y > 0.97) discard;
	float near_door = (1.0 - smoothstep(-0.7, 0.3, local.z)) * (1.0 - smoothstep(-1.0, 0.6, local.y));
	ALBEDO = mix(vec3(0.012, 0.016, 0.02), vec3(0.07, 0.075, 0.08), near_door);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = s
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, 0.99, 0.7)
	m.visible = false
	room.add_child(m)
	return m


## Nevoa no vao da escada: uma tampa invisivel no nivel do piso que escurece o que esta embaixo dela, quanto mais fundo mais.
func _stairwell(hole: Rect2, room: Node3D) -> void:
	var m := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = hole.size
	m.mesh = plane
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying float top;
void vertex() { top = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y; }
void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float down = top - (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).y;
	ALBEDO = vec3(0.012, 0.016, 0.02);
	ALPHA = smoothstep(0.1, 1.25, down);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = s
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(hole.get_center().x, -0.03, -hole.get_center().y)
	room.add_child(m)


## Janela de dentro: nevoa escura, como atras da porta.
func _window() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/view.gdshader")
	return m


func _overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)


func _process(_delta: float) -> void:
	if not player:
		return
	hint = ""
	_near = ""
	if _busy or player.boat or player.busy or player.standing:
		pass
	elif inside != "":
		var q := (_rooms[inside] as Node3D).transform.affine_inverse() * player.global_position
		if inside == Skipper.ROOM:   # o quarto da traineira cuida de si
			pass
		elif inside.ends_with(UPSTAIRS):
			if q.y < -0.7:
				_climb(false)
		elif HOMES[inside].has("attic") and q.y > 1.6:
			_climb(true)
		elif absf(q.x) < 0.8 and q.z > -0.9:
			hint = "E  sair"
			_near = inside
	else:
		for name: String in HOMES:
			var q := (at[name] as Transform3D).affine_inverse() * player.global_position
			var b: Vector3 = HOMES[name].body
			if absf(q.x) < 0.7 and q.z < -0.55 and q.z > -b.y - 0.1 and q.y > -0.3 and q.y < 1.0:
				hint = "E  entrar"
				_near = name
	var want := 0.7 if inside != "" else 1.0
	if want != _closeness and camera:
		_closeness = want
		camera.closeness = want


## A porta da dica de agora.
func door() -> Vector3:
	return (_rooms[_near] as Node3D).global_position if inside != "" else (at[_near] as Transform3D) * Vector3(0, 0, -(HOMES[_near].body as Vector3).y)


func _unhandled_input(e: InputEvent) -> void:
	if hint == "" or _busy or not e.is_action_pressed("acenar") or not can_use.call():
		return
	get_viewport().set_input_as_handled()
	if inside == "":
		_enter(_near)
	else:
		_leave(_near)


## A porta abre, a tela escurece e o jogador aparece do outro lado; na volta ela fecha atras dele (como no farol).
func _enter(name: String) -> void:
	_hold()
	Sfx.play(self, "porta_abre")
	await _swing(_doors[name], 2)
	var inner: Array = _inner[name]
	_stop(inner[0])
	(inner[0] as Node3D).transform = inner[2]
	(inner[3] as Node3D).visible = true
	var room: Node3D = _rooms[name]
	await _travel(room.transform * Vector3(0, 0.05, -0.8), room.transform.basis * Vector3.FORWARD, name)
	if inside == name and not _busy:   # quem ja esta saindo de novo encontra a porta aberta
		_swing(inner, 1)
		Sfx.play(self, "porta_fecha")


func _leave(name: String) -> void:
	_hold()
	Sfx.play(self, "porta_abre")
	await _swing(_inner[name], 2)
	_stop(_doors[name][0])
	(_doors[name][0] as Node3D).transform = _doors[name][2]
	var t: Transform3D = at[name]
	await _travel(t * Vector3(0, 0.05, -0.8), t.basis * Vector3.BACK, "")
	if inside == "" and not _busy:   # quem ja esta entrando de novo e que manda na porta
		_swing(_doors[name], 1)
		Sfx.play(self, "porta_fecha")


## Um morador passa pela porta, vista de fora ou de dentro: abre e fecha atras dele, a nao ser que o jogador esteja usando a mesma.
func let_through(name: String) -> void:
	if _busy or inside != "" and inside != name:
		return
	var door: Array = _doors[name] if inside == "" else _inner[name]
	var loud := 0.7 - player.global_position.distance_to((door[0] as Node3D).global_position) / 14.0   # de longe nao se ouve
	Sfx.play(self, "porta_abre", loud)
	await _swing(door, 2)
	await get_tree().create_timer(0.9).timeout
	if not _busy:
		_swing(door, 1)
		Sfx.play(self, "porta_fecha", loud)


## door: uma entrada de _doors ou de _inner; to: 1 fecha, 2 abre.
func _swing(door: Array, to: int) -> void:
	_stop(door[0])
	if door.size() > 3 and to == 2:
		(door[3] as Node3D).visible = true
	var t := create_tween()
	_swings[door[0]] = t
	t.tween_property(door[0], "transform", door[to], 0.35).set_trans(Tween.TRANS_SINE)
	if door.size() > 3 and to == 1:
		t.tween_callback((door[3] as Node3D).hide)
	await get_tree().create_timer(0.35).timeout   # e nao t.finished: um movimento interrompido nunca termina


func _stop(leaf: Node3D) -> void:
	if _swings.has(leaf):
		(_swings[leaf] as Tween).kill()


## No meio da escada: passa para a sala de cima ou volta para a de baixo.
func _climb(up: bool) -> void:
	var name := inside.trim_suffix(UPSTAIRS)
	var spot: Array = HOMES[name].attic["arrive" if up else "leave"]
	var into := name + UPSTAIRS if up else name
	var room: Transform3D = (_rooms[into] as Node3D).transform
	_travel(room * (spot[0] as Vector3), room.basis * (spot[1] as Vector3), into)


func _hold() -> void:
	_busy = true
	hint = ""
	player.rooted = true
	player.velocity = Vector3.ZERO
	player.look.play("parado")


func _travel(dest: Vector3, facing: Vector3, into: String) -> void:
	_hold()
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, FADE)
	await t.finished
	if inside != "":
		(_rooms[inside] as Node3D).visible = false
	inside = into
	if into != "":
		(_rooms[into] as Node3D).visible = true
	player.global_position = dest
	player.velocity = Vector3.ZERO
	player.look.rotation.y = atan2(facing.x, facing.z)
	player.reset_physics_interpolation()
	player.look.reset_physics_interpolation()
	await get_tree().create_timer(0.12).timeout
	player.rooted = false
	_busy = false
	t = create_tween()
	t.tween_property(_fade, "color:a", 0.0, FADE)
	await t.finished


## No piso, na escada ou dentro de casa: madeira.
func on_wood(p: Vector3) -> bool:
	if inside != "":
		return true
	for name: String in HOMES:
		var deck: Vector2 = HOMES[name].deck
		var q := (at[name] as Transform3D).affine_inverse() * p
		if HOMES[name].get("kind", "") == "ground":  # so a varanda e de madeira; os degraus sao de pedra
			if absf(q.x) < deck.x + 0.1 and q.z < 0.05 and q.z > -(HOMES[name].body as Vector3).y - 0.05 and q.y > -0.3:
				return true
			if HOMES[name].has("annex") and (HOMES[name].annex as Rect2).grow(0.05).has_point(Vector2(q.x, -q.z)) and q.y > -0.3:
				return true
			continue
		if absf(q.x) < deck.x + 0.1 and q.z < 0.1 and q.z > -deck.y - 0.1 and q.y > -0.35:
			return true
		if q.x > deck.x - 0.1 and q.x < deck.x + STAIR.z * STEP.x + 0.1 and q.z < -STAIR.x + 0.1 and q.z > -STAIR.y - 0.1:
			return true
	return false


## Para a trilha: [pe da escada, direcao da frente] de cada casa no chao.
func paths() -> Array:
	var out := []
	for name: String in HOMES:
		if HOMES[name].get("kind", "") == "ground" and HOMES[name].get("path", true) and at.has(name):  # antes de place() ainda nao ha lugar
			var t: Transform3D = at[name]
			var foot := t * Vector3(0, 0, 1.1)
			out.append([Vector2(foot.x, foot.z), Vector2(t.basis.z.x, t.basis.z.z).normalized()])
	return out


## Para o chao em volta: [meio e meias medidas, eixo da largura] de cada casa.
func blots() -> Array:
	var out := []
	for name: String in HOMES:
		var t: Transform3D = at[name]
		var deck: Vector2 = HOMES[name].deck
		var mid := t * Vector3(0, 0, -deck.y * 0.5)
		out.append([Vector4(mid.x, mid.z, deck.x + 0.1, deck.y * 0.5 + 0.1), Vector2(t.basis.x.x, t.basis.x.z).normalized()])
	return out


## Ocupado pelas casas e pelas escadas: a praia nao poe nada aqui.
func covers(p: Vector2, margin := 0.6) -> bool:
	for name: String in HOMES:
		var o: Vector3 = at[name].origin
		if Vector2(o.x, o.z).distance_squared_to(p) > 225.0 and margin < 2.0:      # nenhuma casa chega tao longe da porta
			continue
		var t: Transform3D = at[name]
		var deck: Vector2 = HOMES[name].deck
		var q := t.affine_inverse() * Vector3(p.x, t.origin.y, p.y)
		if HOMES[name].get("kind", "") == "ground":
			var r: Rect2 = HOMES[name].flat
			if q.x > r.position.x - margin and q.x < r.end.x + margin and -q.z > r.position.y - margin and -q.z < r.end.y + margin:
				return true
			continue
		if absf(q.x) < deck.x + 0.5 + margin and q.z < 0.6 + margin and q.z > -deck.y - 0.6 - margin:
			return true
		if q.x > 0.0 and q.x < deck.x + STAIR.z * STEP.x + 0.4 + margin and q.z < margin and q.z > -STAIR.y - margin:
			return true
	return false


## Pecas <casa>_t_<textura> e <casa>_int_t_<textura>: cada uma usa a textura do proprio nome (docs/texturas.md).
func _surfaces(model: Node3D, prefix: String, foot: float, where: Transform3D, parent: Node3D) -> void:
	for from: Node in model.find_children(prefix + "*", "MeshInstance3D"):
		var tex := str(from.name).trim_prefix(prefix)
		var mat: Material = _weathered(tex, 0.0, Color(1, 1, 1), foot)
		if tex in ["lucio", "comidas", "objetos", "cartazes", "armarinho", "fogao", "ferraria"]:   # desenho miudo: precisa de todos os pixels
			(mat as ShaderMaterial).set_shader_parameter("chunk", 1.0)
		if tex == "ferraria":   # sem a terra clara do pe das paredes: a ancora encosta no chao
			(mat as ShaderMaterial).set_shader_parameter("foot", -100000.0)
		if tex == "fish":   # folha mais alta que as outras
			(mat as ShaderMaterial).set_shader_parameter("chunk", 0.5)
		if tex == "vitral" and parent != self:   # de dentro o vitral brilha com a luz de fora
			var glow := StandardMaterial3D.new()
			glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			glow.albedo_texture = load("res://assets/textures/vitral.png")
			mat = glow
			_stained.append(glow)
		parent.set_meta("t_" + tex, _part(model, str(from.name), mat, where, parent))


## Canecas e garrafas: o vidro e o que ha dentro dele.
func _drinks(model: Node3D, prefix: String, where: Transform3D, parent: Node3D) -> void:
	for k: Array in [["liquido", "drink"], ["copo", "glass"]]:
		if not model.find_child(prefix + k[0]):
			continue
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/%s.gdshader" % k[1])
		mat.set_shader_parameter("albedo_tex", load("res://assets/textures/props.png"))
		var m := _part(model, prefix + k[0], mat, where, parent)
		if k[1] == "glass":
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Vidraca do laboratorio: quase so o brilho.
func _glass() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.75, 0.95, 0.98, 0.1)
	mat.roughness = 0.08
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 1   # por cima da agua dos aquarios
	return mat


func _foliage() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/plant.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/foliage.png"))
	mat.set_shader_parameter("bend", 0.0)   # planta de vaso fica parada
	mat.set_shader_parameter("pace", 1.2)
	return mat


func _weathered(tex: String, moss: float, tint: Color, foot: float, patches := 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/shore.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/%s.png" % tex))
	mat.set_shader_parameter("moss_tex", load("res://assets/textures/moss.png"))
	mat.set_shader_parameter("moss", moss)
	mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	mat.set_shader_parameter("patches", patches)
	mat.set_shader_parameter("chunk", 2.0)
	mat.set_shader_parameter("foot", foot)
	return mat


func _part(model: Node3D, part: String, mat: Material, where: Transform3D, parent: Node3D) -> MeshInstance3D:
	var from: MeshInstance3D = model.find_child(part)
	var m := MeshInstance3D.new()
	m.mesh = from.mesh
	m.material_override = mat
	m.transform = where * from.transform
	parent.add_child(m)
	return m
