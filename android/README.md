# Lettres en Quête : application Android (Godot 4)

Application pour enfants de 5 à 8 ans : six mini-jeux de lecture, sans compte ni serveur.
Tout reste sur l'appareil.

## État actuel

- **Démarrage** (`scripts/screens/splash.gd`) : logo Android qui glisse à gauche pendant que le titre se forme en tuiles de lettres et que les modèles 3D se chargent en tâche de fond, puis « Touche pour jouer ».
- **Profils et avatars** (`scripts/screens/who_plays.gd`, `scripts/autoload/profiles.gd`) : jusqu'à 12 profils locaux (`user://profiles.json`, aucun compte ni synchronisation distante), prénom + avatar 3D (10 personnages KayKit gratuits + 4 pirates déblocables), suppression protégée par une question d'adulte (`scripts/ui/adult_gate.gd`).
- **Accueil et progression** (`scripts/screens/home.gd`, `scripts/logic/progression.gd`, `scripts/logic/score_rules.gd`) : écran « À quoi on joue ? » avec captures des jeux (`assets/images/captures/`), niveaux adaptatifs (1 à 3) par jeu et par joueur, et étoiles gagnées en partie (5 étoiles par bonne réponse × combo jusqu'à ×5).
- **Pourboire facultatif** (`scripts/screens/support.gd`, `scripts/autoload/billing.gd`, `addons/GodotGooglePlayBilling/`) : un cœur discret sur l'accueil, réservé aux adultes par la question de calcul (`scripts/ui/adult_gate.gd`), ouvre un écran « Soutenir le projet ». Produit Google Play consommable `soutenir` (1,99 €), sans contenu débloqué : l'écran affiche le prix renvoyé par la boutique et ne reçoit aucune donnée bancaire.
- **Boutique 3D** (`scripts/screens/shop.gd`, `scripts/logic/shop.gd`, [`docs/boutique.md`](docs/boutique.md)) : onglets **Tête**, **Dos**, **Main** et **Pirates** pour essayer gratuitement sur l'aperçu 3D, acheter avec les étoiles et équiper accessoires, armes/boucliers et personnages pirates complets.
- **Six mini-jeux jouables** (`scripts/data/games.gd`, `scripts/games/`) :
  1. **Pont du volcan** (`volcano_game.gd`) : jeu en 3D (décors KayKit Medieval Hexagon, dalles Stylized Nature Kit, coffre Pirate Kit, avatar du joueur), écoute le mot et traverse la lave sur les bonnes lettres.
  2. **Dedans ou pas ?** (`dedans_game.gd`) : entraînement de l'empan visuel sur une suite de lettres affichée brièvement.
  3. **Chasse aux fantômes** (`ghost_game.gd`) : décor spatial, rover (`Rover_1.gltf`) avec l'avatar du joueur et fantômes 3D (`Ghost.gltf`), écoute de syllabes, sons et positions dans le mot.
  4. **Mots mêlés** (`wordsearch_game.gd`) : grille en carte au trésor avec l'avatar et le coffre en 3D, images-indices (`assets/images/words/<mot>.png`) et sélection des mots cachés au glissé.
  5. **Pont des castors** (`bridge_game.gd`) : complète le mot entendu avec le bon groupe de lettres sur les rondins, puis traversée du buggy 3D (`Mini_Dune_Buggy.glb`).
  6. **Course au rythme** (`rythme_game.gd`) : route qui défile derrière le buggy, une musique par niveau, l'enfant écoute le mot (ou la phrase au niveau 3) et saute — bouton tactile ou inclinaison de la tablette — pour attraper la bonne bulle.
- **Voix** (`scripts/autoload/speech.gd`, `scripts/logic/voice_files.gd`) : enregistrements MP3 (`assets/voix/`) joués en priorité, avec synthèse vocale du système (`DisplayServer.tts_*`, voix française cherchée au démarrage) en secours.
- **Publicité** (`scripts/autoload/ads.gd`, `scripts/ads/ad_backend_admob.gd`, `scripts/logic/ad_rules.gd`) : avant un jeu uniquement (jamais au lancement, un jeu sur quatre au plus, 3 minutes d'écart minimum). Code et plugins (`addons/admob/`, `addons/no_ad_id/`) prêts en mode « Familles », à configurer avec les vrais identifiants ([`store/ads-setup.md`](store/ads-setup.md)) ; simulation en développement, aucune pub en release sans configuration.
- **Identité visuelle et Play Store** : police **Fredoka** (`assets/fonts/`), icône adaptative Android (`assets/icons/`), et kit complet dans [`store/`](store/README.md) (fiches FR, politique de confidentialité + script GitHub Pages, sécurité des données, guide d'export, icône 512 × 512 et bannière 1024 × 500).
- **Affichage** : paysage uniquement (`1280 × 720`), rendu « GL Compatibility » (compatible avec les tablettes d'entrée de gamme).

## Ouvrir et lancer sur le PC

1. Installer **Godot 4.7** (ou 4.3+ standard, pas « .NET ») : https://godotengine.org
2. Godot → *Importer* → choisir `android/project.godot`.
3. Touche **F5** pour lancer.

Sur PC, la synthèse vocale de secours dépend des voix françaises installées sur Windows (les enregistrements `assets/voix/` sont joués directement).

## Vérifier la logique

Depuis le dossier `android/` :

```bash
godot --headless --path . --script tests/run_tests.gd
```

Code de sortie `0` si tout passe (couvre progression, règles de publicité, correspondance des fichiers vocaux, règles de score, logique des jeux et boutique via `run_tests.gd`, `boutique_tests.gd`, `bridge_tests.gd`, `wordsearch_tests.gd` et `rythme_tests.gd`). Remplacer `godot` par le chemin de l'exécutable si besoin.

## Fabriquer l'APK ou l'AAB pour Android

Prérequis : **JDK 17**, **Android Studio** (pour le SDK Android) et un téléphone en mode développeur pour le test direct.

- Pour les tests sur appareil : *Projet → Exporter… → Android* puis « Déploiement en un clic » ou export `.apk`.
- Pour le Google Play Store (format `.aab` obligatoire) : suivre le guide détaillé [`store/export-android.md`](store/export-android.md).
- Identifiant du paquet retenu : `io.github.cedricmrt.lettresenquete` (défini dans [`store/README.md`](store/README.md), ne plus le modifier après publication). `export_presets.cfg` et les clés de signature (`*.keystore`, `*.jks`) sont ignorés par Git.

## Organisation

```
android/
  project.godot
  CREDITS.md                sources et licences des modèles 3D, images, sons et polices
  addons/                   plugins Godot (admob, no_ad_id)
  docs/                     documentation (boutique, maquettes, voix et images)
  scenes/main.tscn          seule scène .tscn (le reste est construit par code)
  scripts/
    main.gd                 navigation entre écrans, accessoires d'avatar, bouton retour Android
    ads/                    fournisseur AdMob (ad_backend.gd, ad_backend_admob.gd)
    autoload/               profiles.gd (sauvegarde), speech.gd (voix), ads.gd (pubs)
    data/                   games.gd (catalogue), avatars.gd, weapons.gd, ad_config.gd
    logic/                  règles pures testées (jeux, boutique, progression, score, voix, pubs)
    screens/                splash.gd, who_plays.gd, home.gd, game_host.gd, shop.gd
    games/                  volcano_game.gd, dedans_game.gd, ghost_game.gd, wordsearch_game.gd, bridge_game.gd, rythme_game.gd
    ui/                     composants réutilisables (ui.gd, modal.gd, adult_gate.gd, aperçus 3D…)
  tests/                    run_tests.gd, boutique_tests.gd, bridge_tests.gd, wordsearch_tests.gd, rythme_tests.gd
  assets/                   modèles 3D (glTF/GLB), voix MP3, sons, police Fredoka, images, icônes
  store/                    ressources et guides de publication Google Play Store
```

## À prévoir ensuite

- **Test fermé Play Store** : 12 testeurs inscrits pendant 14 jours, puis demande d'accès à la production (voir [`store/README.md`](store/README.md)).
- **Créer le produit intégré `soutenir`** (1,99 €, consommable) dans la Play Console, puis tester un achat réel depuis la piste de test interne.
- Tester la sauvegarde et la restauration Android (`user://profiles.json`) sur une vraie tablette.
- Ajouter les apparences de fantômes dans la boutique (prévues dans [`docs/boutique.md`](docs/boutique.md)).
- Compléter les images-indices quand de nouveaux mots sont ajoutés (voir [`docs/voix-et-images.md`](docs/voix-et-images.md)).
