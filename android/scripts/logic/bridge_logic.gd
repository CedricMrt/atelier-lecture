extends RefCounted
## Logique du « Pont des castors », sans nœud : facile à tester.
## Un mot de plusieurs syllabes est dit à voix haute ; deux de ses lettres manquent sur le pont (« c _ rageux »).
## Des rondins portent des groupes de 2 lettres : l'enfant touche le bon pour reconstituer le mot.

const Volcano = preload("res://scripts/logic/volcano_logic.gd")

## `group` : les 2 lettres manquantes. `traps` : les autres groupes proposés (mis à la place, ils ne donnent jamais
## un mot valable). `at` (facultatif) : place du groupe dans le mot ; par défaut, sa première apparition.
const WORDS := [
	# Niveau 1 : 2 rondins, des sons très différents.
	{"word": "poulet", "group": "ou", "level": 1, "traps": ["on"]},
	{"word": "maison", "group": "ai", "level": 1, "traps": ["ou"]},
	{"word": "jardin", "group": "in", "level": 1, "traps": ["ou"]},
	{"word": "bonbon", "group": "on", "level": 1, "traps": ["ai"]},
	{"word": "mouton", "group": "ou", "level": 1, "traps": ["an"]},
	{"word": "lapin", "group": "in", "level": 1, "traps": ["ou"]},
	{"word": "fourmi", "group": "ou", "level": 1, "traps": ["ai"]},
	{"word": "souris", "group": "ou", "level": 1, "traps": ["on"]},
	{"word": "salon", "group": "on", "level": 1, "traps": ["ou"]},
	{"word": "marin", "group": "in", "level": 1, "traps": ["ou"]},
	# Niveau 2 : 3 rondins, des sons proches.
	{"word": "chanson", "group": "an", "level": 2, "traps": ["on", "in"]},
	{"word": "courage", "group": "ou", "level": 2, "traps": ["on", "au"]},
	{"word": "éléphant", "group": "an", "level": 2, "traps": ["en", "on"]},
	{"word": "dauphin", "group": "au", "level": 2, "traps": ["ou", "an"]},
	{"word": "pantalon", "group": "an", "level": 2, "traps": ["in", "on"]},
	{"word": "moineau", "group": "oi", "level": 2, "traps": ["ou", "ai"]},
	{"word": "fontaine", "group": "on", "level": 2, "traps": ["an", "in"]},
	{"word": "bouteille", "group": "ou", "level": 2, "traps": ["on", "au"]},
	{"word": "jambon", "group": "on", "level": 2, "traps": ["an", "in"]},
	{"word": "orange", "group": "an", "level": 2, "traps": ["on", "in"]},
	{"word": "chapeau", "group": "au", "level": 2, "traps": ["ou", "an"]},
	# Niveau 3 : 4 rondins, an/en, on/un/in, au/ou/oi/eu (ici l'orthographe compte).
	{"word": "lundi", "group": "un", "level": 3, "traps": ["on", "an", "in"]},
	{"word": "parent", "group": "en", "level": 3, "traps": ["an", "on", "in"]},
	{"word": "dimanche", "group": "an", "level": 3, "traps": ["en", "on", "in"]},
	{"word": "content", "group": "en", "level": 3, "traps": ["an", "on", "in"]},
	{"word": "vacances", "group": "an", "level": 3, "traps": ["en", "on", "in"]},
	{"word": "serpent", "group": "en", "level": 3, "traps": ["an", "on", "in"]},
	{"word": "lanterne", "group": "an", "level": 3, "traps": ["en", "on", "in"]},
	{"word": "chaussette", "group": "au", "level": 3, "traps": ["ou", "oi", "eu"]},
	{"word": "couleur", "group": "ou", "level": 3, "traps": ["au", "oi", "eu"]},
	{"word": "poisson", "group": "oi", "level": 3, "traps": ["ou", "ai", "au"]},
	{"word": "sentier", "group": "en", "level": 3, "traps": ["an", "on", "in"]},
	{"word": "enfant", "group": "an", "level": 3, "traps": ["en", "on", "in"]},
	{"word": "balcon", "group": "on", "level": 3, "traps": ["an", "en", "in"]},
]

## `choices` : nombre de rondins par vague. `speed` : vitesse du courant (pixels par seconde).
const LEVELS := {
	1: {"choices": 2, "speed": 36.0},
	2: {"choices": 3, "speed": 46.0},
	3: {"choices": 4, "speed": 56.0},
}

const MAX_LEVEL := 3
## Nombre d'erreurs sur un mot avant que le bon rondin se mette à briller.
const HELP_AFTER_ERRORS := 2


static func config_for(level: int) -> Dictionary:
	return LEVELS[clampi(level, 1, MAX_LEVEL)]


## Place du groupe manquant dans le mot.
static func position_of(item: Dictionary) -> int:
	if item.has("at"):
		return int(item["at"])

	return String(item["word"]).find(String(item["group"]))


## Les lettres avant et après le trou.
static func parts_of(item: Dictionary) -> Dictionary:
	var word := String(item["word"])
	var at := position_of(item)
	var group_length := String(item["group"]).length()
	return {"left": word.substr(0, at), "right": word.substr(at + group_length)}


## Une manche : {word, group, left, right, choices (mélangés)}. Le bon groupe est toujours parmi les choix.
static func build_round(item: Dictionary, level: int, rng: RandomNumberGenerator = null) -> Dictionary:
	var needed: int = int(config_for(level)["choices"])
	var group := String(item["group"])
	var choices: Array = [group]

	for trap in Volcano.shuffled(item["traps"], rng):
		if choices.size() >= needed:
			break

		if not choices.has(trap):
			choices.append(trap)

	var parts := parts_of(item)

	return {
		"word": String(item["word"]),
		"group": group,
		"left": parts["left"],
		"right": parts["right"],
		"choices": Volcano.shuffled(choices, rng),
	}


## Les manches d'une partie : des mots du niveau (complétés au besoin par les autres niveaux), tous différents.
static func make_rounds(level: int, count: int, rng: RandomNumberGenerator = null) -> Array:
	var wanted := clampi(level, 1, MAX_LEVEL)
	var exact: Array = []
	var others: Array = []

	for item in WORDS:
		if int(item["level"]) == wanted:
			exact.append(item)
		else:
			others.append(item)

	var pool: Array = Volcano.shuffled(exact, rng) + Volcano.shuffled(others, rng)
	var rounds: Array = []

	for item in pool.slice(0, count):
		rounds.append(build_round(item, wanted, rng))

	return rounds


static func accuracy_from(correct: int, errors: int) -> float:
	return Volcano.accuracy_from(correct, errors)


## 1 à 3 étoiles, comme les autres jeux : on gagne toujours au moins une étoile.
static func stars_from_errors(errors: int) -> int:
	return Volcano.stars_from_errors(errors)
