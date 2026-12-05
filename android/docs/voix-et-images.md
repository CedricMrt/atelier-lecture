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

## Images-indices des Mots mêlés (facultatif, reste à faire)

Les Mots mêlés montrent l'image du mot aux niveaux 1 et 3 : `assets/images/words/<mot>.png`.
**Le dossier n'existe pas encore** : le jeu écrit alors le mot à la place de l'image (au niveau 3, on voit donc le mot écrit).
Pour avoir de vraies images, il en faut une par mot du volcan (36 mots), plus celles des autres jeux.
