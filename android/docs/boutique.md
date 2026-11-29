# Boutique - catalogue valide

Document de reference de la boutique, a jour avec le code. Prix en etoiles.

## Regles

- Un objet achete suit le joueur, quel que soit son avatar.
- Un objet n'est propose et porte que sur les personnages compatibles (voir tableaux). S'il change d'avatar, les objets incompatibles restent possedes mais ne sont plus proposes ni portes.
- Les pieces d'origine (casque du Chevalier, etc.) ne s'affichent que sur leur personnage.
- Essayage visuel gratuit sur l'apercu avant achat (pieces, armes et personnages pirates).
- Onglets : Tete, Dos, Main, Pirates. Cartes : acheter / possede / equipe. Acces depuis "A quoi on joue" ; l'etiquette "Nouveau" disparait pour un joueur apres sa premiere visite.
- Public 5-8 ans : pas d'armes a feu, pas d'objets effrayants.
- Equilibre : les parties rapportent environ 300 etoiles (5 etoiles par bonne reponse, combo jusqu'a x5). Tous les prix de base ci-dessous sont multiplies par 2,5 et arrondis a 50 : `PRICE_FACTOR` dans `scripts/logic/shop.gd`. Changer ce facteur change tous les prix d'un coup. Les achats deja faits ne sont pas remboursés.
- Les prix de base sont dans `scripts/logic/shop.gd` (pieces), `scripts/data/weapons.gd` (objets de la main) et `scripts/data/avatars.gd` (pirates).

## 1. Personnages pirates (achat complet, avec leur arme de base, aucun achat supplementaire)

| Personnage | Prix de base | Prix affiche |
|---|---|---|
| Anne (double hache) | 600 | 1500 |
| Henry (luth) | 600 | 1500 |
| Mako (epee) | 600 | 1500 |
| Capitaine Barbarossa (sabre, perroquet Ernest inclus) | 800 | 2000 |

Rig "pirate" : animations integrees (Idle, Jump, Wave, Walk, Run...). Exclus : Sharky, Skeleton (pirate), Tentacle.

Un pirate achete n'est pas equipe automatiquement : le joueur l'equipe ensuite (il devient son avatar), ou le retire pour retrouver le personnage choisi a la creation (`base_avatar_id`). Un pirate equipe a deja sa tenue complete : les onglets Tete, Dos et Main sont alors remplaces par un message. Les accessoires achetes pour le personnage d'origine restent possedes.

## 2. Pieces d'origine des avatars KayKit (17)

| Type | Personnage et piece | Prix de base | Prix affiche |
|---|---|---|---|
| Capes (6) | Chevalier, Mage, Ranger, Rodeur, Voleur, Squelette rodeur | 200 | 500 |
| Manteaux (2) | Squelette guerrier, Squelette sbire | 200 | 500 |
| Coiffes (6) | casque du Chevalier, chapeau du Mage, bonnet d'ours du Barbare, casque du Squelette guerrier, chapeau du Squelette mage, capuche du Squelette rodeur | 250 | 650 |
| Visiere (1) | Chevalier, vendue avec le casque | 150 | 400 |
| Masque (1) | Voleur a capuche | 200 | 500 |
| Carquois (1) | Ranger | 150 | 400 |

Le casque du Chevalier avec sa visiere coute 1000 (prix de base 400). Le Squelette mage n'a pas de cape. Le Voleur a capuche garde sa capuche integree a la tete.

## 3. Onglet Main - compatibilite par personnage

| Personnage | Objets proposes |
|---|---|
| Chevalier | epees, haches (1 et 2 mains), dague, tous les boucliers, chopes |
| Barbare | haches, epees, dague, boucliers ronds et a pointes, chopes |
| Mage | baton, baguette, grimoires, dague, chopes |
| Ranger | arc, arbaletes, dague, chopes |
| Voleur et Voleur a capuche | dague, epee 1 main, arbalete 1 main, boucliers (ronds / ecusson), chopes |
| Squelette guerrier et sbire | armes squelettes (hache, lame), grands et petits boucliers |
| Squelette mage | baton squelette, grimoires |
| Squelette rodeur | arbalete squelette, dague |

### Prix des objets de la main

| Objet | Prix de base | Prix affiche |
|---|---|---|
| Chope pleine ou vide | 100 | 250 |
| Dague, baguette, boucliers simples (rond, carre) | 150 | 400 |
| Epee 1 main, hache 1 main, baton, grimoire ferme ou ouvert, boucliers de couleur et a ecusson, petits boucliers squelettes | 200 | 500 |
| Epee 2 mains, hache 2 mains, arc, arbalete 1 main, boucliers a pointes et rond barbare, armes squelettes (hache, lame, arbalete, baton), grands boucliers squelettes | 250 | 650 |
| Epee 2 mains de couleur, arbalete 2 mains | 300 | 750 |

Sources : pack Adventurers (epee 1 main, epee 2 mains, epee 2 mains couleur, hache 1 et 2 mains, dague, arc, arbalete 1 et 2 mains, baton, baguette, grimoires ouvert/ferme, 9 boucliers, chopes pleine/vide) et pack Skeletons (hache, lame, arbalete, baton, 4 boucliers).

### Armes pirates pour les KayKit : non retenues

Decision : les personnages KayKit gardent uniquement leurs armes KayKit. Les armes du pack pirate ne servent que sur les personnages pirates, qui les tiennent deja.

## 4. Apparences des fantomes (Ultimate Monsters / Flying) - pas encore codees

| Apparence | Prix de base | Prix affiche prevu |
|---|---|---|
| Fantome actuel | gratuit (defaut) | gratuit |
| Hywirl, Pigeon, Squidle, Tribal (pas de version Evolved) | 250 | 650 |
| Alpaking, Armabee, Glub, Goleling (version Evolved) | 450 | 1150 |
| Dragon (version Evolved) | 550 | 1400 |

Tribal est a regarder avant de le garder. A verifier : animations et taille dans le jeu.

## 5. Exclus

- Vehicules (Rover, vaisseaux) : oublies pour l'instant.
- Armes a feu du pack pirate : pistolet, fusil, double fusil, hache-fusil.
- Autres objets : bombe (pirate), bombe fumigene (Adventurers), crânes, os.
- Monstres : demon, Ghost_Skull.
- Pirates Sharky, Skeleton et Tentacle.

## 6. A faire plus tard

- Apparences des fantomes (voir section 4).
- Tester la boutique sur une tablette reelle (vitesse d'ouverture : une vignette 3D par carte).
- Reverifier l'equilibre des etoiles avec le 4eme jeu.
