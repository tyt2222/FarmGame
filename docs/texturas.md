# Texturas das construções

Geradas por `python tools/make_surfaces.py` (as antigas, por `make_textures.py`). Todas têm 128 px = 1,536 m, em poucos tons e manchas largas.
Exemplo de uso: a capela, em `tools/houses/ignatius.py`.

## Como usar numa casa

- No Blender, desenhe na malha `tex(m, "<textura>")`. A peça sai como `<casa>_t_<textura>` (ou `<casa>_int_t_<textura>` por dentro) e o
  jogo põe a textura do nome sozinho (`surfaces`, em `house_builder.gd`).
- Superfície inteira: `skin` (parede com furos), `floor` (piso), `block` (caixa), de `tools/houses/surfaces.py`. Não use `beam` nelas.
- Folha de faixas: `beam`, `tube` e afins, com o número da fileira, como em `props`.
- Telhado: `"roof": "telhas"` na casa em `homes.gd`, e `ROOF` com as fileiras (`LINING`: a do forro). Porta: `"leaf": "madeiras"` e `PAINT`.

## Superfícies inteiras (repetem nos dois sentidos)

| Textura | Para quê |
|---|---|
| `reboco` | parede caiada, por dentro e por fora |
| `tijolo` | parede, chaminé, forno, bancada |
| `lajota` | piso de pedra irregular, terraço |
| `xadrez` | ladrilho creme e verde-azulado |
| `taco` | piso de tacos de madeira |
| `terracota` | piso de lajota de barro |
| `azulejo` | azulejo branco e azul: cozinha, balcão, banheiro |
| `papel_flor`, `papel_listra` | papel de parede |
| `terra` | horta, canteiro, vaso grande |
| `sal` | montes e tanques de sal |
| `palhinha` | esteira, cesto, encosto |

## Folhas de oito faixas

| Fileira | `madeiras` | `tecidos` | `metais` | `telhas` |
|---|---|---|---|---|
| 0 | bétula | xadrez vermelho | ferro | ardósia azul |
| 1 | nogueira | xadrez azul | latão | ardósia roxa |
| 2 | cerejeira | vichy verde | cobre | barro |
| 3 | cinza do tempo | listra azul | cobre esverdeado | barro claro |
| 4 | branca gasta | tricô ocre | dourado | lasca cinza |
| 5 | azul gasta | retalhos | ferrugem | lasca com musgo |
| 6 | verde gasta | veludo vinho | prata | chapa verde |
| 7 | mogno | renda | chapa rebitada | sapé |

`pintadas` (tinta lisa, paredes de dentro): 0 a 2 brancos, 3 azul, 4 verde, 5 ocre, 6 e 7 madeira encerada.

## Desenho único

`vitral`: metade esquerda, janela em arco (`glass_arch`); no alto à direita, rosácea (`rosette`). Por dentro ele brilha.

## Colchas e comidas

- `colcha_<nome>`: uma por cama (`COLCHAS`, em `make_surfaces.py`). Cama nova: `bed(fu, cl, ..., tex(m, "colcha_<nome>"))`; cama feita a mão: `bedding`.
- `comidas`: folha de 4 x 4 desenhos usada por `tools/houses/food.py` (`burger`, `taco`, `pie`, `loaf`, `stew`, `rolls`, `baked_fish`, `cheese`, `bun_basket`, `plate`).

## Objetos e cartazes
Props de dentro das casas: forma simples de poucos lados, um pouco maior que o natural, e o detalhe pintado (nao modelado).
- `objetos`: folha de 4 x 4 desenhos usada por `tools/houses/objects.py` (`jar`, `cup`, `teapot`, `kettle`, `pan`, `frypan`, `jug`, `basin`, `books`, `lying_book`, `open_book`, `sheet`, `ball`, `scallop`, `conch`, `oil_lamp`, `dial`, `paint_pot`, `cloths`).
- `armarinho`: panos enrolados, pontas de rolo, linha de carretel, almofada de alfinetes e porta do fogao, usada por `tools/houses/oficina.py` (`roll`, `folded`, `spool`).
- `fogao` e `ferraria`: um pedaco pintado para cada peca (`px`, em `tools/houses/ironwork.py`): fogao de todas as casas, chaleira, bigorna, ancora, rebolo, morsa e anzois.
- `tapete_*`: pacote de tapetes prontos (`tools/make_rugs.py` pinta, `tools/build_rugs.py` da a forma). No jogo: `Rugs.make("persa")`; os de cada casa ficam em `Rugs.ROOMS`; os de pelo usam `rug.gdshader`. Mostruario: `python tools/dev.py testar tapetes --fotos`.
- `cartazes`: mapas, planta do barco, quadro de peixes, tabela de letras e bordados (`poster` e `medal`; os nomes estao em `POSTERS`).
- Vidro e bebida vao nas malhas `copo` e `liquido` (`glass.gdshader` e `drink.gdshader`), que recebem luz e sombra.
- Dentro das casas a luz e sempre a das 9h (`INDOORS` em `day_night.gd`).
