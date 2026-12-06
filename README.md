# Lettres en Quête

[![Godot 4.7](https://img.shields.io/badge/Godot-4.7-478cbf)](https://godotengine.org)
[![Android](https://img.shields.io/badge/Android-API%2036-3ddc84)](https://developer.android.com)
[![Soutenir sur Liberapay](https://img.shields.io/badge/Liberapay-soutenir%20le%20projet-f6c915)](https://liberapay.com/11zerocool/donate)

**Six mini-jeux de lecture pour les enfants de 5 à 8 ans.** Une application Android qui tient dans la poche
d'une tablette : on écoute, on touche, on construit des mots. Sans compte, sans serveur, sans collecte :
les prénoms et les progrès restent sur l'appareil.

[Site du projet](https://cedricmrt.github.io/atelier-lecture/) ·
[Politique de confidentialité](https://cedricmrt.github.io/atelier-lecture/confidentialite.html) ·
Bientôt sur Google Play

![Le jeu de la course au rythme : le personnage court derrière le buggy sur une route de campagne](android/assets/images/captures/rythme.png)


| Le pont des castors | Les mots mêlés | Dedans ou pas ? |
|---|---|---|
| ![Le pont des castors](android/assets/images/captures/castors.png) | ![Les mots mêlés](android/assets/images/captures/mots-meles.png) | ![Dedans ou pas ?](android/assets/images/captures/dedans.png) |

## Les six jeux

| Jeu | Ce qu'on y travaille |
|---|---|
| **Le pont du volcan** | Écouter un mot, toucher ses lettres dans l'ordre et traverser la lave. |
| **Dedans ou pas ?** | Une suite de lettres clignote : la lettre proposée y était-elle ? (empan visuel) |
| **La chasse aux fantômes** | Écouter une syllabe, un son ou une position, et toucher le bon fantôme. |
| **Les mots mêlés** | Retrouver les mots cachés dans une grille, avec leur image pour seul indice. |
| **Le pont des castors** | Compléter le mot avec le bon groupe de lettres, puis traverser en buggy. |
| **La course au rythme** | Écouter le mot et sauter — au doigt ou en inclinant la tablette — pour attraper la bonne bulle. |

Chaque jeu propose **trois niveaux** qui s'adaptent aux réussites de l'enfant, et une **voix française**
accompagne toutes les consignes : pas besoin de savoir lire pour jouer.

## Ce que l'application ne fait pas

- **Aucun compte**, aucun e-mail, aucune inscription. On ouvre et on joue.
- **Aucune donnée envoyée** : les profils tiennent dans un fichier `user://profiles.json`, sur l'appareil.
- **Aucun achat pour jouer** : les étoiles de la boutique se gagnent uniquement en partie. Un pourboire
  facultatif existe pour soutenir le projet — il ne débloque rien et le paiement est traité par Google Play.
- **Aucune publicité personnalisée** : les rares emplacements publicitaires sont réglés pour un public
  enfant (programme « Familles » de Google Play), et l'application fonctionne sans.

## Soutenir le projet

L'application est gratuite et le restera. Elle est développée par une seule personne, sur son temps libre.

- **Depuis l'application** : un cœur discret sur l'accueil, réservé aux adultes, propose un pourboire
  facultatif de 1,99 € via Google Play.
- **Sur Liberapay** : <https://liberapay.com/11zerocool/donate> — dons libres, récurrents ou ponctuels,
  sans commission de la plateforme. Vous pouvez arrêter quand vous voulez.

Les dons financent les décors, les enregistrements de voix et le temps de développement. Ils ne donnent
accès à aucun contenu supplémentaire.

## Technique

- **Godot 4.7** / GDScript, rendu *GL Compatibility* (tablettes d'entrée de gamme), 1280 × 720 paysage.
- Une seule scène `.tscn` : tout le reste de l'interface est construit par code.
- 6 mini-jeux, plus de 200 textes enregistrés, 36 images-indices, un buggy 3D.
- Règles de jeu isolées dans `scripts/logic/` (sans nœud, donc testables) : **302 tests** exécutés en headless.

```bash
cd android
godot --headless --path . --script tests/run_tests.gd
```

## Organisation

```
android/          tout le projet Godot (voir android/README.md)
  scripts/        logic/ (règles pures), games/, screens/, ui/, data/, autoload/
  assets/         modèles 3D (CC0), enregistrements de voix, images, police Fredoka
  tests/          suite de tests headless
  store/          fiche Play Store, politique de confidentialité, guides de publication
  store/site/     générateur du site public (branche gh-pages)
```

## Crédits et licences

Les modèles 3D, les sons, la musique et les polices sont listés avec leur source et leur licence dans
[android/CREDITS.md](android/CREDITS.md). Les packs 3D viennent de KayKit et Quaternius (CC0), la police
Fredoka est sous SIL Open Font License.

Le **code source** de l'application n'est pas publié sous licence libre : tous droits réservés à
l'éditeur. Écrivez à <atelierlecture11@gmail.com> pour toute demande.

---

*Développé par **Atelier_lecture** · [atelierlecture11@gmail.com](mailto:atelierlecture11@gmail.com)*
