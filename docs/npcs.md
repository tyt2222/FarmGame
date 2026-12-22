# Moradores de Saltwick

20 moradores, 17 casas. Cada um ligado a uma parte do jogo; a casa conta quem ele é.

| # | Nome | Quem é | Casa | Grupo da casa |
|---|------|--------|------|---------------|
| 1 | **Benedict "Ben" Hale** | Construtor naval, dono do estaleiro. Ranzinza, mas ensina tudo sobre barco. | Casinha colada ao estaleiro, cavaco na porta, remos encostados | Família |
| 2 | **Lorraine Pike** | Peixeira do mercado. Fala alto e sabe o preço de cada peixe. | Sobrado com a loja embaixo e vasos de temperos na janela | Especial |
| 3 | **Tobias "Toby" Wren** | Faroleiro. Vive sozinho e conta histórias do mar. | Casinha de pedra ao pé do farol, luneta na varanda | Especial |
| 4 | **Marina Cole** | Pescadora jovem e competitiva, rival do jogador nas pescarias. | Barraco de palafita na beira, redes secando | Palafita |
| 5 | **Grandpa Jonah** | O pescador mais velho; dá dicas de onde os peixes estão. | Casebre torto, banco na frente e cachimbo | Palafita |
| 6 | **Nina Barlow** | Criança curiosa, coleciona conchas e pede ajuda. | Mora com os pais (7 e 8) | — |
| 7 | **Ross Barlow** | Pai da Nina, mantém o píer e as estacas. | Casa de família, balanço de corda na árvore | Família |
| 8 | **Clara Barlow** | Mãe da Nina, costureira; conserta velas e redes. | A mesma casa, varanda de costura | — |
| 9 | **Josephine "Jo" Marsh** | Dona da taverna, cozinha ensopado de peixe e sabe todas as fofocas. | Taverna com quartos em cima | Especial |
| 10 | **Gaspard Vane** | Comerciante que chega de barco em dias certos com itens raros. | Sem casa: barco ancorado com uma tenda | — |
| 11 | **Father Ignatius** | Cuida da capelinha e do sino; organiza a festa do mar. | Casinha atrás da capela, com horta | Especial |
| 12 | **Tess Smokewell** | Defumadora: transforma peixe em peixe seco. | Defumadouro de pedra com chaminé, onde ela mora | Especial |
| 13 | **Otto Brandt** | Ferreiro; faz anzóis, âncoras e ferragens. | Oficina com forja e casa no fundo | Especial |
| 14 | **Dr. Helen Moss** | Médica e bióloga marinha, estuda os corais e os peixes. | Casa com laboratório e aquários na janela | Especial |
| 15 | **Jake Fenwick** | Adolescente que sonha sair da ilha; ajuda no estaleiro. | Sótão da casa da avó (16) | — |
| 16 | **Granny Cecily Fenwick** | Rendeira; faz bordados e conhece as lendas da ilha. | Casinha florida, cadeira de balanço | Família |
| 17 | **Rook** | Mergulhador; busca coisas no fundo e conhece os naufrágios. | Cabana com escafandro velho e tralha achada no mar | Palafita |
| 18 | **Lia Hart** | Pintora vinda do continente, pinta a paisagem do farol. | Ateliê com claraboia e telas na varanda | Família |
| 19 | **Mayor Abel Thorne** | Prefeito, preocupado com a festa e com o porto. | A maior casa da vila, com bandeira | Especial |
| 20 | **Bea Salter** | Cuida das salinas e do sal para a salga. | Casinha baixa perto das salinas, montes de sal | Especial |

## Vendas, casáveis e os outros

- **Vendas e serviços:** Lorraine, Jo, Ben, Otto, Tess, Bea, Gaspard (só em dias certos).
- **Casáveis** (todos adultos): Marina, Rook, Lia, Toby, Dra. Helen.
- **Outros adultos:** Ross e Clara (casados), Mayor Abel, Father Ignatius, Grandpa Jonah, Granny Cecily.
- **Menores, nunca casáveis:** Nina (criança), Jake (adolescente).

O visual de cada um fica em `game/scripts/character/residents.gd` e aparece na tela de personagem (tecla C), em "Moradores".

## Rotina

A agenda de cada um está em `game/scripts/character/routines.gd`: uma letra por dia da semana e, em cada letra, a hora de sair e o lugar. O jogo começa numa segunda-feira.

| Venda | Dias de semana | Sábado | Domingo |
|-------|----------------|--------|---------|
| Ben (estaleiro) | 7h30–17h, almoço às 12h | até 12h | folga |
| Lorraine (peixaria, dentro da loja) | 7h–17h | até 13h | folga |
| Otto (forja) | 7h30–17h, almoço às 12h | folga | folga |
| Tess (defumadouro) | terça a sexta, 7h30–17h, almoço às 12h | igual | folga (e segunda) |
| Bea (salinas) | 6h30–16h, almoço às 11h30 | até 11h | folga |
| Jo (taverna) | terça a sexta, 11h–0h30 | igual | igual (fecha segunda) |
| Gaspard (perto do píer) | só quarta, 8h–18h | 8h–18h | — |

Quem não tem venda também tem rotina: Jonah pesca no píer, Ross conserta tábuas perto da ponte, Clara costura na varanda, a Dra. Helen atende em casa, o prefeito fica na prefeitura. Domingo às 10h quase todos vão à capela; à noite, a taverna enche.

## Conversa do dia a dia

E perto de alguém conversa, sem cena: o jogador e a câmera ficam livres. As falas de cada um estão em `game/scripts/story/lines.gd` (gerais, de chuva, de noite e de amizade, que aparecem depois de 5 dias de conversa). Todo dia dois moradores pedem um peixe e pagam mais que a peixaria (`Lines.ASKS`). A Lorraine compra peixe quando está no balcão. O Ben, no estaleiro, conserta o casco e o quarto da traineira (ficam prontos quando o jogador dorme com ela no píer) e depois vende pinturas: preços, cores, estampas do casco e papéis de parede em `game/scripts/sea/refit.gd` (desenhos em `tools/make_prints.py`). Também vende os móveis do quarto e do convés (`game/scripts/sea/furniture.gd`), que o jogador arruma com B (`game/scripts/ui/decorate.gd`). Preço e peso de cada espécie: `FISH`, em `game/scripts/sea/fishing.gd`.

## Como amarram o jogo

- **Pesca:** Marina, Grandpa Jonah, Rook, Dr. Helen (rivalidade, dicas, pontos escondidos, coleção de peixes).
- **Economia:** Lorraine, Tess, Bea, Gaspard, Otto (vender, processar peixe, itens raros, equipamento).
- **Barco:** Ben, Jake, Clara, Ross (reformas, velas, píer).
- **Vida da vila:** Jo, Father Ignatius, Mayor Abel, Granny Cecily, Lia, Nina, Toby (pedidos, festas, histórias, amizade).

## Ordem das casas

Das mais simples para as maiores: cada fase cria peças (paredes, telhados, janelas, pedra) que as próximas reaproveitam.

**Fase 1: palafitas de madeira** (estacas, parede de tábua, telhado simples)
1. Marina Cole
2. Grandpa Jonah
3. Rook

**Fase 2: casas de família** (fundação no chão, varanda, dois cômodos, sótão)
4. Barlow (Ross, Clara, Nina)
5. Granny Cecily e Jake
6. Ben Hale
7. Lia Hart

**Fase 3: pedra e caiado** (parede de pedra, chaminé)
8. Toby Wren
9. Bea Salter
10. Tess Smokewell
11. Otto Brandt

**Fase 4: grandes e de dois andares**
12. Lorraine Pike
13. Dr. Helen Moss
14. Father Ignatius (capela)
15. Jo Marsh (taverna)
16. Mayor Abel Thorne

**Fase 5: especial**
17. Gaspard Vane (barco com tenda)

Depois das casas: construções da ilha.
