# Nouveaux mots : enregistrements à faire (5 décembre 2026)

Les mots ci-dessous sont déjà dans le code. Le jeu retombe sur la synthèse vocale tant que le MP3 manque
(muette sur l'émulateur), et les tests « chaque mot a son MP3 » échouent en listant ce qui manque :
c'est la liste de contrôle. Le nom du fichier est le texte dit, en `.mp3`, dans `assets/voix/`.

## 21 enregistrements

(`vélo.mp3` et `souris.mp3` existaient déjà : il ne reste que les mots ci-dessous.)

**Pont du volcan, Mots mêlés et Course (niveau 1) : 4 mots de 3 lettres**
`bus.mp3` `nez.mp3` `pot.mp3` `ski.mp3`

**Pont du volcan et Mots mêlés (niveau 2) : 3 mots de 4 lettres**
`rose.mp3` `cage.mp3` `bébé.mp3`

**Pont du volcan et Mots mêlés (niveau 3) : 4 mots de 5 lettres**
`sapin.mp3` `tapis.mp3` `livre.mp3` `avion.mp3`

**Pont des castors (et Course niveau 2 pour les trois premiers) : 8 mots**
`salon.mp3` `marin.mp3` `jambon.mp3` `orange.mp3` `chapeau.mp3` `sentier.mp3` `enfant.mp3` `balcon.mp3`

**Course au rythme (niveau 3) : 2 phrases** (leurs mots « le », « chien », « dort », « un », « chat », « court » existent déjà)
`le chien dort.mp3` `un chat court.mp3`

## Vérifier ce qui reste

Depuis le dossier `android/` :

```bash
godot --headless --path . --script tests/run_tests.gd
```

Deux sortes de lignes donnent la liste :

- `ÉCHEC  : mots mêlés : tous les mots ont leur MP3 (manque : …)` (les mots du volcan et des mots mêlés) ;
- `à faire : castors : N mot(s) sans MP3 : …` et la même chose pour la course au rythme.

Quand tout est enregistré, ces lignes disparaissent et « 0 échec(s) » revient.

## Images-indices des Mots mêlés (facultatif)

Les Mots mêlés montrent l'image du mot aux niveaux 1 et 3 : `assets/images/words/<mot>.png`.
**Le dossier n'existe pas encore** : le jeu écrit alors le mot à la place de l'image (au niveau 3, on voit donc le mot écrit).
Pour avoir de vraies images, il en faut une par mot du volcan (36 mots, dont les 12 nouveaux).
