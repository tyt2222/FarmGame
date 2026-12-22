# Personagens modulares (Blender + Godot)

Abra `game/project.godot` no Godot 4.7 e rode: a cena inicial é a ilha jogável (`world.tscn`). A tecla C abre a customização (`demo.tscn`) e o botão Jogar volta com o personagem salvo.

Controles: WASD/setas correm, Shift caminha, botão direito + arrastar gira e inclina a câmera, E acena.
A câmera está em `game/scripts/character/orbit_camera.gd` (distância, campo de visão, limites e sensibilidade são exportados).

## Usar no jogo

Copie `game/assets`, `game/shaders` e `game/scripts/character/modular_character.gd` para o seu projeto, mantendo os caminhos `res://`.
Use as mesmas opções de importação do GLB (copie também o `.import`): LODs e shadow meshes desligados.

```gdscript
var npc := ModularCharacter.new()
add_child(npc)
npc.equip("cima", "camiseta", ["#ffffff", "#cc3333"])  # slot, peça, cores
npc.equip("chapeu", "")                                # remove
npc.set_face("eyes", "cilios")                         # eyes, brows, mouth, marks
npc.set_color("pele", Color("#a8683f"))                # pele, cabelo, olhos
npc.set_shape("robusto", 0.5)                          # feminino, robusto, altura, cabeca
npc.play("andar")                                      # parado, andar, correr, acenar, maos_na_cintura
var salvo := npc.get_config()                          # Dictionary pronto para JSON
npc.apply_config(salvo)
```

`game/scripts/character/presets.gd` traz visuais prontos. Os ids das peças estão em `game/assets/catalog.json`.

## Gerar, testar e fotografar

Tudo passa por `python tools/dev.py` (rode sem argumentos para ver os comandos). Os testes jogam sozinhos, sem janela,
sem som e com um save separado:

```bash
python tools/dev.py modelo casas/cecily   # gera, confere e importa um modelo
python tools/dev.py testar                # todos os testes de game/tests
python tools/dev.py foto casas/cecily     # folha de fotos em build/testes
python tools/dev.py abrir                 # abre o jogo
```

## Criar conteúdo

- **Rosto:** adicione uma entrada em `EYES`, `BROWS`, `MOUTHS` ou `marks` em `tools/make_textures.py`.
- **Roupa pintada:** em `build_painted()` (`tools/make_textures.py`) você desenha bolsos, botões e costuras em uma tela de 128x96 pixels; o mapa da tela está na classe `Paint`. Use com o material `t0.p_nome` em `g.trunk(...)`.
- **Proporções:** `warp()` em `tools/rig.py` ajusta cabeça, pernas e pés de todas as peças de uma vez.
- **Peça:** adicione um bloco em `tools/build_characters.py`, terminando com `item(slot, id, nome, geometria, cores, regiões_escondidas)`.
- Rode `python tools/dev.py modelo personagens` (ou `tudo`, para gerar o jogo inteiro). A peça aparece sozinha na interface.

Materiais definem o canal de cor e a textura: `t0.denim` = cor 0 com `denim.png`; `hair.hair`; `skin`.
`tools/characters.blend` é gerado: edições manuais nele são perdidas no próximo build.
