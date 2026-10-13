# Gabarits d'hexagones

Chemins SVG d'un hexagone, un par style et par orientation, pour dessiner
des tuiles dans GIMP puis les utiliser dans un `TileMapLayer` de Godot.

Chaque fichier contient un seul chemin fermé, dont les coins sont sur les
bords du canevas. La taille du canevas est aussi la taille de la tuile
dans Godot.

## Nom des fichiers

```
Hex-<style>-<largeur>-<hauteur>-<orientation>.svg
```

- **style** : `reg` (régulier), `pers` (écrasé, perspective), `carrer`
  (carré), `pixel` (pixel art)
- **orientation** : `plat` (côté plat en haut) ou `pointe` (pointe en haut)

## Tous les formats

| Fichier | Canevas | Rapport H / L | Style |
|---|---|---|---|
| `Hex-reg-64-56-plat.svg` | 64 × 56 | 0,875 | régulier |
| `Hex-reg-56-64-pointe.svg` | 56 × 64 | 1,143 | régulier |
| `Hex-pers-64-48-plat.svg` | 64 × 48 | 0,75 | perspective |
| `Hex-pers-64-56-pointe.svg` | 64 × 56 | 0,875 | perspective |
| `Hex-carrer-72-72-plat.svg` | 72 × 72 | 1 | carré |
| `Hex-carrer-72-72-pointe.svg` | 72 × 72 | 1 | carré |
| `Hex-pixel-32-32-plat.svg` | 32 × 32 | 1 | pixel art |
| `Hex-pixel-32-32-pointe.svg` | 32 × 32 | 1 | pixel art |
| `Hex-pixel-16-16-plat.svg` | 16 × 16 | 1 | pixel art |
| `Hex-pixel-16-16-pointe.svg` | 16 × 16 | 1 | pixel art |

`hex_paths.xcf` est le fichier de travail GIMP.

## Les styles

### Régulier (`reg`)

Hexagone géométriquement juste : 6 côtés égaux, angles de 120°. La
hauteur vaut √3 / 2 ≈ 0,866 fois la largeur (côté plat), arrondie ici
au pixel pair : 64 × 56.

- **Pour** : les 6 voisins sont à la même distance à l'écran ; un cercle
  de portée reste un cercle.
- **Contre** : les bords en biais font de petits escaliers irréguliers
  en pixel art.
- **Jeux** : *Civilization V* et *Civilization VI* (hexagones réguliers,
  pointe en haut, en 3D vue de dessus) ; la plupart des jeux de plateau
  à hexagones, comme *Catan*.

### Écrasé, perspective (`pers`)

Hexagone régulier aplati verticalement, pour donner l'impression que le
plateau est vu en biais plutôt que de dessus.

- **Pour** : donne de la profondeur sans passer en 3D ; laisse plus de
  hauteur pour dessiner des personnages ou des décors qui dépassent.
- **Contre** : les voisins du haut et du bas sont plus proches à l'écran
  que ceux des côtés ; il faut en tenir compte pour les distances en
  pixels.
- **Jeux** : grilles de combat vues en biais, comme celle de *Heroes of
  Might and Magic III* (à vérifier).

### Carré (`carrer`)

Hexagone inscrit dans un carré : plus haut qu'un régulier en côté plat,
plus large en pointe.

- **Pour** : tailles rondes, faciles à calculer et à ranger dans un atlas.
- **Contre** : hexagone visiblement étiré.
- **Jeux** : *Battle for Wesnoth* (tuiles de 72 × 72, côté plat en haut).
  C'est la référence de ce format.

### Pixel art (`pixel`)

Même forme que le carré, choisie pour que les bords en biais tombent sur
des marches régulières :

- côté plat : 1 px de côté pour 2 px de haut ;
- pointe : 2 px de côté pour 1 px de haut, la même pente que les lignes
  isométriques en pixel art.

Un format plus proche du régulier (32 × 28, par exemple) donne des
marches irrégulières.

- **Pour** : bords nets, sans adoucissement ; tailles 16 ou 32 adaptées
  aux petites résolutions.
- **Contre** : même étirement que le format carré.
- **Jeux** : jeux rétro et prototypes. Aucun exemple précis vérifié pour
  l'instant.

## Utiliser un gabarit dans GIMP

1. Créer une image transparente de la taille du canevas.
2. Fenêtre **Chemins** → clic droit → **Importer un chemin…** → choisir
   le `.svg`.
3. **Chemin vers sélection** (`Maj+V`), puis peindre dans la sélection.
   En pixel art, désactiver l'adoucissement et utiliser le **Crayon**.
4. **Fichier → Exporter sous…** en `.png`.

## Réglages Godot

Dans le `TileSet` du `TileMapLayer` :

| Propriété | Côté plat (`plat`) | Pointe (`pointe`) |
|---|---|---|
| `tile_shape` | Hexagon | Hexagon |
| `tile_offset_axis` | Vertical Offset | Horizontal Offset |
| `tile_layout` (coordonnées axiales) | Stairs Down | Stairs Right |
| `tile_size` | taille du canevas | taille du canevas |

Dans la source atlas, régler aussi `texture_region_size` à la taille du
canevas (16 × 16 par défaut).

## Géométrie

Pour un canevas de largeur L et de hauteur H :

| Orientation | Coins | Grille d'aimantation GIMP |
|---|---|---|
| Côté plat | (0, H/2) (L/4, 0) (3L/4, 0) (L, H/2) (3L/4, H) (L/4, H) | L/4 × H/2 |
| Pointe | (0, H/4) (L/2, 0) (L, H/4) (L, 3H/4) (L/2, H) (0, 3H/4) | L/2 × H/4 |

Ce sont les proportions utilisées par Godot pour placer les cases : pour
un nouveau format, reprendre ces formules avec la taille voulue.
