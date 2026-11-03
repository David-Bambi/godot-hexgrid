# HexGrid — Guide technique

*[English version](technical-guide.md)*

Ce guide explique comment le module est construit : son architecture, ses systèmes de coordonnées,
le comportement de chaque classe et de chaque algorithme, et la façon dont il est testé. Pour
apprendre à l'utiliser, commencer par le [guide d'utilisation](user-guide.fr.md). La documentation
complète de chaque méthode se trouve aussi dans l'aide de Godot (F1), générée à partir des
commentaires `##` du code (en anglais).

## Sommaire

1. [Architecture](#architecture)
2. [Systèmes de coordonnées](#systèmes-de-coordonnées)
3. [Référence des classes](#référence-des-classes)
4. [Algorithmes de recherche](#algorithmes-de-recherche)
5. [Signaux](#signaux)
6. [Gestion des erreurs](#gestion-des-erreurs)
7. [Performance](#performance)
8. [Organisation du projet](#organisation-du-projet)
9. [Tests et qualité du code](#tests-et-qualité-du-code)

## Architecture

### La logique ne dépend pas du visuel

Le principe directeur du module : **les scripts du module n'utilisent aucun nœud de rendu.** Ils ne
font jamais référence à un `TileMapLayer`, un `Sprite2D` ou une scène. Les visuels (les exemples,
le jeu) lisent la grille et écoutent ses signaux ; jamais l'inverse.

```
  Jeu                                    Module (addons/hex_grid)
 ┌─────────────────────────┐          ┌───────────────────────────┐
 │ Terrain (Resource)      │◄─stocké──│ HexGrid                   │
 │  move_cost, walkable    │   dans   │  case -> valeur           │
 └───────────┬─────────────┘          │  signal cell_changed      │
             │                        │  voisins, recherches      │
             │ lu par                 └─────────────┬─────────────┘
             ▼                                      │ signal
 ┌─────────────────────────┐                        │
 │ Vue                     │◄───────────────────────┘
 │  écoute HexGrid         │
 │  TileMapLayer.set_cell()│
 └─────────────────────────┘
```

- **Module** — coordonnées, stockage d'une valeur par case, algorithmes. Il ne connaît ni les
  terrains ni le `TileMapLayer`.
- **Données** (jeu) — ce qu'est une case pour ce jeu, en général une ressource `Terrain`.
- **Vue** (jeu ou exemple) — traduit l'état de la grille en tuiles, sprites ou maillages.

Conséquences :
- Le module se teste en headless, sans aucune scène.
- Un jeu peut changer de visuel (tuiles, `Polygon2D`, 3D) sans toucher à sa logique.
- Les conversions entre cases et pixels (`HexLayout`) sont de simples calculs : les tests les
  comparent à `TileMapLayer.map_to_local()`, mais le module n'en dépend pas.

### La grille est la source de vérité

La carte existe à deux endroits : la grille (les données) et le `TileMapLayer` (les tuiles). Pour
qu'ils ne se contredisent pas, **pendant la partie, seule la grille est modifiée** ; la vue la
recopie dans le `TileMapLayer`. Une carte peut être créée de deux façons, identiques une fois
chargée :

- **la logique d'abord** — la carte est générée ou chargée dans la grille, puis la vue la peint
  (cartes procédurales, sauvegardes) ;
- **peinte dans l'éditeur** — au chargement, le jeu lit le `TileMapLayer` une fois pour remplir la
  grille (niveaux faits à la main). Cette étape appartient au jeu, pas au module : elle lit un
  `TileMapLayer`.

### Des données génériques

`HexGrid` stocke `case -> valeur` dans un `Dictionary[Vector2i, Variant]`. La valeur peut être de
n'importe quel type et le module ne l'interprète jamais. Le module n'impose ainsi aucun modèle de
jeu : un jeu de stratégie stocke des terrains, un jeu de gestion des bâtiments, un puzzle des
couleurs.

Règles qui en découlent :
- **`null` n'est jamais stocké.** Une case est présente avec une vraie valeur, ou absente ;
  `has_cell` est la seule façon de le tester. La forme de la carte est l'ensemble des cases
  présentes : n'importe quelle forme marche, sans case « vide ».
- **Les règles viennent de l'extérieur.** Les algorithmes qui dépendent du terrain reçoivent un
  `Callable` de coût au lieu de lire un champ de la valeur (voir
  [Algorithmes de recherche](#algorithmes-de-recherche)).
- GDScript n'a pas de génériques : le jeu convertit la valeur qu'il lit
  (`grid.get_cell(c) as Terrain`).
- Plusieurs informations par case (terrain, unité, brouillard) se stockent dans plusieurs grilles,
  ou dans une valeur composée.

## Systèmes de coordonnées

### Coordonnées axiales (le système du module)

Une case est un `Vector2i (q, r)`. La coordonnée cubique `s = -q - r` est implicite et jamais
stockée. Toutes les fonctions du module reçoivent et renvoient des cases axiales.

**Directions**, dans le sens antihoraire, avec des indices qui bouclent
(`direction(6) == direction(0)`, `direction(-1) == direction(5)`) :

```
0 : (+1,  0)    1 : (+1, -1)    2 : ( 0, -1)
3 : (-1,  0)    4 : (-1, +1)    5 : ( 0, +1)
```

`HexCoords.neighbors` et `HexGrid.get_neighbors` renvoient les cases dans cet ordre. Attention :
`TileMapLayer.get_surrounding_cells()` utilise un autre ordre (sens horaire).

**Distance** : `(|Δq| + |Δr| + |Δq + Δr|) / 2`, le nombre de pas entre deux cases, sans tenir
compte des obstacles.

Le système axial ne dépend pas de l'orientation des hexagones : les mêmes cases, distances et
algorithmes servent pour les cartes à sommet pointu et à sommet plat. Seule la conversion vers les
pixels ou vers les coordonnées décalées en dépend.

### Coordonnées cubiques

`HexCoords.to_cube(cell)` renvoie `(q, r, -q - r)`. `HexCoords.from_cube` vérifie que `q + r + s`
vaut 0. Les coordonnées cubiques servent en interne à l'arrondi.

**L'arrondi cubique** (`HexCoords.cube_round`) transforme des coordonnées axiales fractionnaires en
la case la plus proche : il arrondit `q`, `r` et `s`, et si leur somme ne vaut pas 0, recalcule
celle qui a la plus grande erreur d'arrondi à partir des deux autres. Il sert à convertir un pixel
en case et à tracer des lignes.

### Coordonnées décalées `(col, row)`

Ce sont les coordonnées d'un `TileMapLayer` hexagonal en disposition *Stacked* et *Stacked
Offset*. Une rangée (sommet pointu) ou une colonne (sommet plat) sur deux est décalée d'une
demi-case. `HexCoords.OffsetLayout` liste les quatre cas :

| `OffsetLayout` | Hexagone | Décalées | Disposition du `TileSet` Godot |
|---|---|---|---|
| `ODD_R` | Sommet pointu | Rangées impaires, vers la droite | Stacked |
| `EVEN_R` | Sommet pointu | Rangées paires, vers la droite | Stacked Offset |
| `ODD_Q` | Sommet plat | Colonnes impaires, vers le bas | Stacked |
| `EVEN_Q` | Sommet plat | Colonnes paires, vers le bas | Stacked Offset |

Conversions, avec `&` le ET bit à bit (il donne la parité, et reste juste pour les nombres
négatifs) :

| Disposition | `to_offset(q, r)` | `from_offset(col, row)` |
|---|---|---|
| `ODD_R` | `(q + (r - (r & 1)) / 2, r)` | `(col - (row - (row & 1)) / 2, row)` |
| `EVEN_R` | `(q + (r + (r & 1)) / 2, r)` | `(col - (row + (row & 1)) / 2, row)` |
| `ODD_Q` | `(q, r + (q - (q & 1)) / 2)` | `(col, row - (col - (col & 1)) / 2)` |
| `EVEN_Q` | `(q, r + (q + (q & 1)) / 2)` | `(col, row - (col + (col & 1)) / 2)` |

Les coordonnées décalées ne servent qu'à la frontière avec un `TileMapLayer` : les distances et les
voisins n'y sont pas simples, c'est pourquoi le module travaille en coordonnées axiales.

### Pixels (`HexLayout`)

`HexLayout` convertit entre cases et positions en pixels selon une orientation (`orientation`), une
taille de case (`cell_size`, largeur et hauteur en pixels) et une origine (`origin`, la position en
pixels du centre de la case `(0, 0)`). Avec `w, h = cell_size` :

| Orientation | `cell_to_pixel(q, r)` | `pixel_to_cell(x, y)`, avant `cube_round` |
|---|---|---|
| `POINTY` | `x = w (q + r / 2)`, `y = 0,75 h r` | `r = y / 0,75h`, `q = x / w - r / 2` |
| `FLAT` | `x = 0,75 w q`, `y = h (q / 2 + r)` | `q = x / 0,75w`, `r = y / h - q / 2` |

(`x` et `y` sont mesurés depuis `origin`.) Avec `origin = cell_size / 2`, `cell_to_pixel` donne
les mêmes positions que `TileMapLayer.map_to_local()` avec les dispositions *Stairs Right*
(sommet pointu) et *Stairs Down* (sommet plat), où les cases de Godot sont exactement les cases
axiales. Les tests le vérifient.

## Référence des classes

### `HexCoords` (`RefCounted`, fonctions statiques uniquement)

Calculs sans état sur les cases, sans grille et sans visuel.

| Fonction | Renvoie |
|---|---|
| `to_cube(cell)`, `from_cube(cube)` | Conversions axiales ↔ cubiques |
| `distance(a, b)` | Nombre de pas entre deux cases |
| `direction(index)` | Vecteur de direction ; l'indice boucle |
| `neighbor(cell, index)`, `neighbors(cell)` | Un voisin, ou les 6 voisins dans l'ordre des directions |
| `to_offset(cell, layout)`, `from_offset(offset, layout)` | Conversions axiales ↔ décalées |
| `cube_round(fractional)` | Case la plus proche de coordonnées axiales fractionnaires |
| `cells_in_range(center, radius)` | Cases à une distance ≤ radius : `3N(N + 1) + 1` cases |
| `ring(center, radius)` | Cases à une distance exactement égale à radius : `6N` cases, `[center]` pour 0 |
| `spiral(center, radius)` | Les mêmes cases que `cells_in_range`, centre en premier, puis anneau par anneau |
| `line(a, b)` | `distance + 1` cases de `a` à `b`, chacune voisine de la précédente |
| `parallelogram(origin, size)` | `size.x * size.y` cases |
| `triangle_up(origin, size)`, `triangle_down(origin, size)` | `size (size + 1) / 2` cases |
| `rectangle(origin, size, layout)` | Un rectangle à l'écran, défini en coordonnées décalées |

Détails utiles :
- `line` décale les deux extrémités du même petit écart `(1e-6, 2e-6)` avant d'interpoler : un
  point situé exactement sur le bord entre deux cases est ainsi toujours arrondi du même côté.
- `ring` commence à `center + direction(4) * radius` et fait `radius` pas dans chaque direction de
  0 à 5.
- Les formes renvoient les cases colonne par colonne (`q` puis `r`), sauf `rectangle`, qui va
  rangée par rangée. `rectangle` reçoit son `origin` en coordonnées décalées : le rectangle garde
  sa forme quelle que soit la parité de sa première rangée ou colonne.
- La portée, l'anneau, la spirale et la ligne ignorent toute grille : ils peuvent renvoyer des cases
  absentes.

### `HexGrid` (`Resource`)

Stocke une valeur par case et lance les recherches.

| Méthode | Comportement |
|---|---|
| `set_cell(cell, value)` | Ajoute ou remplace. `null` est refusé. N'émet rien si la valeur est égale. |
| `get_cell(cell, default = null)` | La valeur, ou `default` si la case est absente (pas d'erreur) |
| `has_cell(cell)` | Si la case est présente |
| `erase_cell(cell)` | Retire la case ; renvoie si elle était présente |
| `get_cells()` | Un nouveau tableau des cases présentes, dans un ordre non garanti |
| `get_cell_count()` | Nombre de cases présentes |
| `clear()` | Retire toutes les cases |
| `get_neighbors(cell)` | Les voisins présents dans la grille, dans l'ordre des directions ; `cell` peut être absente |
| `breadth_first_search(start, cost, max_steps)` | Voir [Algorithmes de recherche](#algorithmes-de-recherche) |
| `dijkstra(start, cost, max_cost)` | |
| `greedy_best_first_search(start, goal, cost)` | |
| `a_star(start, goal, cost)` | |
| `reconstruct_path(came_from, destination)` (statique) | Chemin du départ à `destination`, les deux inclus ; vide si non atteinte |

**Stockage.** Les cases sont dans `_grid: Dictionary[Vector2i, Variant]`, marqué
`@export_storage` : sauvegardé dans le fichier `.tres` mais caché dans l'inspecteur. Une carte est
faite pour être peinte dans un `TileMapLayer` ou générée, pas modifiée case par case dans
l'inspecteur.

**Égalité.** En Godot 4, `==` entre deux types incompatibles (`"Test"` et `10`) est une erreur, pas
`false`. `set_cell` compare donc les types (`typeof`) avant les valeurs. Conséquence : passer de `0`
à `0.0`, ou de `0` à `false`, change le type et compte comme un changement. Pour un `Array` ou un
`Dictionary`, `==` compare le contenu.

### `HexSearchResult` (`RefCounted`)

Ce que renvoient `dijkstra` et `a_star` :

| Membre | Contenu |
|---|---|
| `came_from: Dictionary[Vector2i, Vector2i]` | Chaque case atteinte, associée à la case d'où elle a été atteinte. Le départ est associé à lui-même. |
| `cost_so_far: Dictionary[Vector2i, float]` | Chaque case atteinte, associée à son coût total depuis le départ. Le départ coûte 0. |
| `is_in_error: Array[Vector2i]` | Les cases non atteintes parce que leur coût est négatif, chacune listée une fois. |

`breadth_first_search` et `greedy_best_first_search` ne calculent que `came_from`, et le renvoient
directement sous forme de dictionnaire.

### `HexLayout` (`Resource`)

| Membre | Rôle |
|---|---|
| `orientation: ORIENTATION` | `POINTY` ou `FLAT` |
| `cell_size: Vector2` | Largeur et hauteur d'une case, en pixels (par défaut `56 × 64`) |
| `origin: Vector2` | Position en pixels du centre de la case `(0, 0)` |
| `cell_to_pixel(cell)` | Centre de la case, en pixels |
| `pixel_to_cell(pixel)` | Case qui contient le pixel, par `HexCoords.cube_round` |

Comme c'est une `Resource`, un layout peut être sauvegardé en fichier `.tres` et partagé entre
plusieurs nœuds.

## Algorithmes de recherche

### La fonction de coût

Les algorithmes qui dépendent du terrain reçoivent un `Callable`,
`func(cell: Vector2i) -> float` : le coût pour **entrer** dans la case. Le module ne lit jamais
lui-même la valeur d'une case : les règles restent dans le jeu, avec une fonction de coût par type
d'unité, sur la même grille. Sans fonction, entrer dans une case coûte 1.

| Coût | Signification |
|---|---|
| `INF` | La case est bloquée |
| `0` ou plus | Le coût pour entrer dans la case (0 est valide dans `dijkstra`) |
| Négatif | Une erreur : signalée une fois par case, la case est bloquée et listée dans `is_in_error` |

Le coût de la case de départ n'est jamais compté : l'unité y est déjà. `breadth_first_search` et
`greedy_best_first_search` ne regardent que `INF` : toute autre case compte pour un pas.

Toutes les recherches n'atteignent que des cases présentes dans la grille (par `get_neighbors`). Le
départ (et l'arrivée, pour `greedy_best_first_search` et `a_star`) doit être présent, sinon la
recherche signale une erreur et renvoie un résultat vide.

### Les quatre recherches

Toutes gardent une **bordure** : les cases vues mais pas encore explorées. Elles diffèrent par la
case qu'elles explorent ensuite.

| Recherche | Case explorée ensuite | S'arrête | Résultat |
|---|---|---|---|
| `breadth_first_search` | La plus ancienne de la bordure (une file) | Quand la bordure est vide, ou à `max_steps` pas | `came_from` |
| `dijkstra` | Le plus petit `cost_so_far` | Quand la bordure est vide ; les cases au-delà de `max_cost` sont ignorées | `HexSearchResult` |
| `greedy_best_first_search` | La plus proche de l'arrivée (`distance`) | Dès que l'arrivée est explorée | `came_from` |
| `a_star` | Le plus petit `cost_so_far + distance(cell, goal)` | Dès que l'arrivée est explorée | `HexSearchResult` |

- **`breadth_first_search`** atteint chaque case par le moins de pas possible. `max_steps = -1`
  veut dire sans limite ; en dessous, c'est une erreur.
- **`dijkstra`** trouve le coût le plus faible vers chaque case atteignable. `max_cost` est un
  budget : une case est atteinte si son coût total lui est inférieur ou égal (`INF`, la valeur par
  défaut, veut dire sans limite ; un budget négatif est une erreur). Une case est mise à jour quand
  un chemin moins cher vers elle est trouvé.
- **`greedy_best_first_search`** fonce vers l'arrivée. Elle est rapide, mais son chemin n'est sûrement
  ni le plus court ni le moins cher.
- **`a_star`** trouve le chemin le moins cher vers l'arrivée. Son heuristique,
  `distance(cell, goal)`, compte un par pas : elle ne surestime jamais le coût restant
  **seulement si entrer dans n'importe quelle case coûte au moins 1**. Avec des cases moins chères,
  le résultat reste un chemin valide, mais peut-être pas le moins cher : utiliser alors `dijkstra`.

`reconstruct_path` remonte `came_from` depuis la destination jusqu'à la case associée à elle-même
(le départ), puis inverse le chemin. Un seul résultat de `dijkstra` peut donner les chemins vers
toutes les cases atteintes.

## Signaux

| Signal | Quand |
|---|---|
| `cell_changed(cell: Vector2i)` | Après l'ajout, la modification ou le retrait d'une case. Relire la nouvelle valeur avec `get_cell` : `null` veut dire retirée. |
| `changed` (de `Resource`) | Une fois par opération qui change la grille |

Quand ils sont émis :

| Appel | `cell_changed` | `changed` |
|---|---|---|
| `set_cell` sur une case absente, ou avec une valeur différente | une fois | une fois |
| `set_cell` avec une valeur égale, ou avec `null` (refusé) | — | — |
| `erase_cell` sur une case présente | une fois | une fois |
| `erase_cell` sur une case absente | — | — |
| `clear` sur une grille non vide | une fois par case retirée | une fois |

Choix de conception :
- **Un seul signal, avec la case seulement.** Celui qui écoute fait toujours la même chose : relire
  la case et la redessiner ou l'effacer. Trois signaux (ajoutée, retirée, modifiée) demanderaient
  trois connexions, et la nouvelle valeur est à un `get_cell` de distance.
- **Rien pour une valeur égale**, pour qu'une boucle qui réécrit toute la carte ne la redessine pas.
- **`changed`** permet à un objet qui ne connaît pas `HexGrid` (une minicarte, un indicateur « non
  sauvegardé ») d'écouter n'importe quelle `Resource`. Il est émis une fois par opération, pour
  qu'un `clear` ne déclenche pas autant de redessins qu'il y a de cases.
- Modifier une valeur sur place ne passe pas par `set_cell` : rien n'est émis.

## Gestion des erreurs

Le module n'arrête pas le jeu sur un mauvais argument. Chaque méthode :
1. signale le problème avec `push_error`, sous la forme `Classe.méthode : description.` ;
2. renvoie une valeur sans danger et ne change rien : un tableau ou un dictionnaire vide, un
   `HexSearchResult` vide, `Vector2i.ZERO`, `Vector2.ZERO`.

La documentation `##` de chaque méthode liste ses erreurs. Les tests vérifient à la fois le message
(`assert_push_error` de GUT) et la valeur renvoyée.

## Performance

Les algorithmes privilégient un code simple et lisible plutôt que la vitesse brute :
- la bordure de `dijkstra`, `a_star` et `greedy_best_first_search` est un tableau, parcouru en
  entier pour trouver la case suivante : explorer `n` cases coûte environ `O(n²)`, au lieu de
  `O(n log n)` avec une file de priorité ;
- `border.has(neighbor)` est aussi une recherche linéaire ;
- `clear` construit la liste des cases avant de vider la grille, pour émettre leurs signaux
  (`O(n)`).

C'est assez rapide pour les cartes d'un jeu au tour par tour (de quelques centaines à quelques
milliers de cases). Pour de très grandes cartes ou des recherches à chaque image, limiter la
recherche (`max_cost`, `max_steps`) ou réutiliser un même résultat de `dijkstra` pour plusieurs
chemins.

## Organisation du projet

```
addons/hex_grid/        Le module : le seul dossier à copier dans un jeu
  hex_coords.gd           HexCoords
  hex_grid.gd             HexGrid
  hex_layout.gd           HexLayout
  hex_search_result.gd    HexSearchResult
  icon.svg, LICENSE
addons/gut/             GUT 9.5.0, le framework de tests (développement seulement)
tests/                  Les tests GUT du module
exemples/               Cinq scènes d'exemple qui partagent un script (exemples/shared/)
assets/                 Tuiles et sprites d'unités des exemples
docs/                   Ces guides
run_test.sh             Lint, vérification de la mise en forme et tests
format.sh               Met le code en forme avec gdformat
.githooks/pre-commit    Lance run_test.sh avant chaque commit
```

## Tests et qualité du code

- **Framework :** [GUT](https://github.com/bitwes/Gut) 9.5.0, la version pour Godot 4.5,
  installée dans `addons/gut/`. Un fichier de test par sujet dans `tests/` : coordonnées, formes,
  grille, layout et chaque algorithme de recherche. Beaucoup de tests sont paramétrés
  (`use_parameters`), pour vérifier une liste de cas avec un seul test.
- **Tout lancer :** `./run_test.sh`. Il lance `gdlint` et `gdformat --check` sur le module, les
  tests et les exemples, puis les tests GUT en headless. Les deux étapes tournent toujours ; le
  script échoue si l'une d'elles échoue. Les arguments sont passés à GUT, par exemple
  `./run_test.sh -gunit_test_name=distance`.
- **Mise en forme :** `./format.sh` met le code en forme avec `gdformat` (`./format.sh --diff` pour
  voir les changements avant).
- **Outils de lint et de mise en forme :**
  [gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit) 4.x
  (`pipx install "gdtoolkit==4.*"`). Les lignes font au plus 100 colonnes.
- **Avant chaque commit :** le hook `.githooks/pre-commit` lance `./run_test.sh` et annule le
  commit s'il échoue. L'activer une fois par clone avec `git config core.hooksPath .githooks` ; le
  contourner exceptionnellement avec `git commit --no-verify`.
