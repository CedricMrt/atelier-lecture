# Voix et images-indices

## Enregistrements : terminé le 5 décembre 2026

Les 21 nouveaux mots et phrases sont enregistrés dans `assets/voix/` (`vélo.mp3` et `souris.mp3`
existaient déjà). Un fichier porte exactement le texte dit, en `.mp3`, et son `.import` est versionné
avec lui pour que l'export Android l'embarque.

| Où le mot est utilisé | Fichiers |
|---|---|
| Pont du volcan, Mots mêlés, Course (niveau 1) | `bus` `nez` `pot` `ski` |
| Pont du volcan, Mots mêlés (niveau 2) | `rose` `cage` `bébé` |
| Pont du volcan, Mots mêlés (niveau 3) | `sapin` `tapis` `livre` `avion` |
| Pont des castors (les trois premiers aussi en Course) | `salon` `marin` `jambon` `orange` `chapeau` `sentier` `enfant` `balcon` |
| Course au rythme (niveau 3) | `le chien dort` `un chat court` |

Tout est vérifié par les tests : depuis le dossier `android/`,

```bash
godot --headless --path . --script tests/run_tests.gd
```

La suite échoue en nommant chaque mot ou phrase qui n'a pas son MP3, et affiche « 0 échec(s) » quand
tout est là. L'appli, elle, retombe sur la synthèse vocale du système tant qu'un enregistrement manque
(muette sur un émulateur sans voix française).

**Attention aux accents** : un fichier doit être en Unicode composé (`bébé.mp3` avec le « é » d'un seul
bloc, ce que produit l'explorateur Windows). Un nom décomposé (copié depuis un Mac) ne serait pas
retrouvé par la recherche de l'appli, qui réduit les textes à des lettres et des espaces.
## Images-indices des mots (reste à faire)

Deux jeux affichent l'image du mot quand `assets/images/words/<mot>.png` existe :

- **Pont du volcan** : l'image est le seul indice visuel, le mot est dit à voix haute ;
- **Mots mêlés** : niveau 1, le mot écrit **et** son image ; niveau 3, **l'image seule**.

Quand l'image manque, le volcan n'affiche rien, et les Mots mêlés niveau 3 écrivent le mot à la place
de l'image : l'enfant n'a alors plus besoin de le lire dans la grille.

**36 images sont nécessaires** : les deux jeux partagent la même liste de mots
(`scripts/logic/volcano_logic.gd`). Le nom du fichier est le mot, en minuscules, accent compris.

| Niveau | Mots (fichiers `.png`) | Nombre |
|---|---|---|
| 1 (3 lettres) | `lit` `rat` `bol` `sac` `mur` `lac` `riz` `bus` `nez` `pot` `ski` | 11 |
| 2 (4 lettres) | `lune` `robe` `vase` `cube` `moto` `kiwi` `lama` `sofa` `vélo` `rose` `cage` `bébé` | 12 |
| 3 (5 lettres) | `lapin` `radio` `balai` `pomme` `fusée` `robot` `tigre` `zèbre` `pizza` `sapin` `tapis` `livre` `avion` | 13 |

**Priorité : les 25 mots de 4 et 5 lettres** (niveaux 2 et 3), ce sont eux que les Mots mêlés
montrent en image seule au niveau 3. Les 11 mots de 3 lettres sont un bonus : le niveau 1 écrit déjà le mot.

Format :

- PNG carré, **fond transparent**, 256 × 256 px suffisent (l'image est affichée en 130 × 130 dans le
  Pont du volcan et 100 × 100 dans les Mots mêlés, sur une scène de 1280 × 720) ;
- même style que les autres illustrations du jeu (`assets/images/castor_gauche.png`,
  `chasse_aux_fantome_background.png`) : dessin coloré, contours doux, **sans texte** ;
- objet unique, reconnaissable par un enfant de 5 ans : `mur` un pan de mur, `riz` des grains de riz,
  `rose` une fleur, `cage` une cage à oiseaux, `bébé` un bébé, `pot` un pot, etc. ;
- nom en Unicode composé (NFC), comme les MP3 ; Godot crée le `.import` à l'ouverture du projet,
  à commiter avec l'image.

