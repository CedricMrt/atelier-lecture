extends RefCounted
## Logique de « Course au rythme », sans nœud : facile à tester.
## L'avatar court derrière le buggy et attrape les bulles portant les mots entendus :
## - Niveau 1 : 12 mots courts (3-5 lettres), bulles avec d'autres mots du niveau en pièges.
## - Niveau 2 : 7 mots de 5-7 lettres avec variante mal écrite proche (+ 1 mot du niveau 1 pour faire 8 bulles).
## - Niveau 3 : 5 phrases courtes découpées en mots à attraper dans l'ordre.

const Volcano = preload("res://scripts/logic/volcano_logic.gd")
const ScoreRules = preload("res://scripts/logic/score_rules.gd")

const LEVEL_1_WORDS := [
	"lit",
	"rat",
	"bol",
	"sac",
	"mur",
	"lac",
	"riz",
	"lune",
	"chat",
	"chien",
	"jour",
	"école",
]

const LEVEL_2_WORDS := [
	{"word": "poulet", "trap": "poulai"},
	{"word": "maison", "trap": "maizon"},
	{"word": "jardin", "trap": "jardan"},
	{"word": "bonbon", "trap": "bombon"},
	{"word": "mouton", "trap": "moutton"},
	{"word": "lapin", "trap": "lapan"},
	{"word": "fourmi", "trap": "formi"},
]

## Pièges orthographiques pour le 8e mot issu du niveau 1 lorsque le niveau 2 complète sa série.
const LEVEL_2_EXTRA_TRAPS := {
	"lit": "ly",
	"rat": "ra",
	"bol": "bole",
	"sac": "sak",
	"mur": "murr",
	"lac": "lak",
	"riz": "ry",
	"lune": "lunne",
	"chat": "chatt",
	"chien": "chian",
	"jour": "joure",
	"école": "écolle",
}

const LEVEL_3_SENTENCES := [
	{"sentence": "le chat dort", "words": ["le", "chat", "dort"]},
	{"sentence": "la lune brille", "words": ["la", "lune", "brille"]},
	{"sentence": "le chien court", "words": ["le", "chien", "court"]},
	{"sentence": "un jour nouveau", "words": ["un", "jour", "nouveau"]},
	{"sentence": "l'école commence", "words": ["l'", "école", "commence"]},
]

## `choices` : nombre de bulles par vague. `speed` : défilement (px/s). `wave_interval` : tempo entre vagues (s).
const LEVELS := {
	1: {"choices": 2, "speed": 250.0, "wave_interval": 3.4, "rounds": 8},
	2: {"choices": 2, "speed": 300.0, "wave_interval": 3.0, "rounds": 8},
	3: {"choices": 3, "speed": 350.0, "wave_interval": 2.7, "rounds": 9},
}

const MAX_LEVEL := 3
const HELP_AFTER_ERRORS := 2

const TILT_CALIBRATION_SAMPLES := 12
const TILT_ALPHA := 0.22
const TILT_JUMP_THRESHOLD := 0.24
const TILT_RESET_THRESHOLD := 0.10
const TILT_COOLDOWN := 0.35


static func config_for(level: int) -> Dictionary:
	return LEVELS[clampi(level, 1, MAX_LEVEL)]


static func default_rounds_for(level: int) -> int:
	return int(config_for(level)["rounds"])


## Ce que la voix dit au début d'une manche, dans l'ordre :
## - niveaux 1 et 2 : le mot ;
## - niveau 3 : la phrase entière quand on commence la phrase (premier mot), puis, à chaque manche, le mot à attraper.
static func texts_to_say(round_item: Dictionary) -> Array:
	var word := word_to_say(round_item)

	if int(round_item.get("level", 1)) >= 3 and int(round_item.get("word_index", 0)) == 0:
		return [String(round_item["sentence"]), word]

	return [word]


## Le mot à attraper tel qu'on le dit (au niveau 3, `spoken` est la phrase, pas le mot).
static func word_to_say(round_item: Dictionary) -> String:
	if int(round_item.get("level", 1)) >= 3:
		return String(round_item["word"])

	return String(round_item["spoken"])


## Tous les textes dits par le jeu (mots, phrases, mots des phrases), pour vérifier les enregistrements MP3.
static func all_voice_texts() -> Array:
	var texts: Array = all_single_words()

	for entry in LEVEL_3_SENTENCES:
		for text in [String(entry["sentence"])] + (entry["words"] as Array):
			if not texts.has(String(text)):
				texts.append(String(text))

	return texts


## Tous les mots simples (niveaux 1 et 2), utiles pour vérifier les enregistrements MP3.
static func all_single_words() -> Array:
	var words: Array = LEVEL_1_WORDS.duplicate()

	for item in LEVEL_2_WORDS:
		words.append(String(item["word"]))

	return words


## Liste des manches d'une partie :
## - Niveau 1 : `count` mots distincts du niveau 1.
## - Niveau 2 : les 7 mots du niveau 2 + mots du niveau 1 si `count > 7` (tous distincts).
## - Niveau 3 : phrases tirées au hasard dont les mots s'enchaînent strictement dans l'ordre.
static func make_rounds(level: int, count: int = -1, rng: RandomNumberGenerator = null) -> Array:
	var wanted := clampi(level, 1, MAX_LEVEL)
	var target_count := count if count > 0 else default_rounds_for(wanted)

	if wanted == 1:
		return _make_level_1_rounds(target_count, rng)

	if wanted == 2:
		return _make_level_2_rounds(target_count, rng)

	return _make_level_3_rounds(target_count, rng)


static func _make_level_1_rounds(count: int, rng: RandomNumberGenerator) -> Array:
	var picked: Array = Volcano.shuffled(LEVEL_1_WORDS, rng).slice(0, mini(count, LEVEL_1_WORDS.size()))
	var rounds: Array = []

	for word in picked:
		var distractors: Array = []

		for candidate in Volcano.shuffled(LEVEL_1_WORDS, rng):
			if String(candidate) != String(word):
				distractors.append(String(candidate))

		rounds.append({
			"level": 1,
			"word": String(word),
			"spoken": String(word),
			"traps": distractors,
		})

	return rounds


static func _make_level_2_rounds(count: int, rng: RandomNumberGenerator) -> Array:
	var rounds: Array = []
	var used := {}
	var shuffled_n2: Array = Volcano.shuffled(LEVEL_2_WORDS, rng)

	for item in shuffled_n2:
		if rounds.size() >= count:
			break

		var word := String(item["word"])
		used[word] = true
		rounds.append({
			"level": 2,
			"word": word,
			"spoken": word,
			"traps": [String(item["trap"])],
		})

	if rounds.size() < count:
		for word in Volcano.shuffled(LEVEL_1_WORDS, rng):
			if rounds.size() >= count:
				break

			var w := String(word)

			if used.has(w):
				continue

			used[w] = true
			rounds.append({
				"level": 2,
				"word": w,
				"spoken": w,
				"traps": [String(LEVEL_2_EXTRA_TRAPS.get(w, w + "e"))],
			})

	return rounds


static func _make_level_3_rounds(count: int, rng: RandomNumberGenerator) -> Array:
	var rounds: Array = []
	var group_id := 0

	for entry in Volcano.shuffled(LEVEL_3_SENTENCES, rng):
		var sentence := String(entry["sentence"])
		var words: Array = entry["words"]

		for i in words.size():
			if rounds.size() >= count:
				return rounds

			var target := String(words[i])
			var traps: Array = []

			for j in words.size():
				if j != i:
					var other := String(words[j])
					if other != target and not traps.has(other):
						traps.append(other)

			rounds.append({
				"level": 3,
				"word": target,
				"spoken": sentence,
				"sentence": sentence,
				"sentence_id": group_id,
				"word_index": i,
				"sentence_length": words.size(),
				"traps": traps,
			})

		group_id += 1

	return rounds


## Construit les bulles d'une vague pour la manche donnée :
## - à 2 choix : une bulle « low » (sol) et une bulle « high » (saut) sur le même créneau (`slot = 0`) ;
## - à 3 choix (niveau 3) : 3 bulles sur des créneaux successifs (`slot = 0, 1, 2`), alternant sol et saut.
static func build_wave(round_item: Dictionary, level: int, rng: RandomNumberGenerator = null) -> Array:
	var needed: int = int(config_for(level)["choices"])
	var target := String(round_item["word"])
	var candidates: Array = [{"text": target, "correct": true}]

	for trap in Volcano.shuffled(round_item.get("traps", []), rng):
		if candidates.size() >= needed:
			break

		var text := String(trap)

		if text != target and not _has_text(candidates, text):
			candidates.append({"text": text, "correct": false})

	var mixed: Array = Volcano.shuffled(candidates, rng)
	var wave: Array = []

	if needed == 2:
		var lanes := ["low", "high"]

		for i in mixed.size():
			wave.append({
				"text": String(mixed[i]["text"]),
				"correct": bool(mixed[i]["correct"]),
				"lane": lanes[i],
				"slot": 0,
			})

		return wave

	var start_high := (rng.randi_range(0, 1) == 1) if rng != null else (randi_range(0, 1) == 1)

	for i in mixed.size():
		var lane := "high" if ((i % 2 == 0) == start_high) else "low"
		wave.append({
			"text": String(mixed[i]["text"]),
			"correct": bool(mixed[i]["correct"]),
			"lane": lane,
			"slot": i,
		})

	return wave


static func _has_text(items: Array, text: String) -> bool:
	for item in items:
		if String(item["text"]) == text:
			return true

	return false


## État de score d'une partie (étoiles, combo, erreurs, aide après 2 erreurs).
static func initial_score_state() -> Dictionary:
	return {
		"correct": 0,
		"errors": 0,
		"errors_here": 0,
		"combo": 0,
		"points": 0,
	}


static func apply_catch(state: Dictionary, is_correct: bool) -> Dictionary:
	var next := state.duplicate()

	if is_correct:
		var combo := int(next["combo"]) + 1
		var gained := ScoreRules.answer_points(combo)
		next["correct"] = int(next["correct"]) + 1
		next["combo"] = combo
		next["points"] = int(next["points"]) + gained
		next["errors_here"] = 0
		next["gained"] = gained
		next["show_help"] = false
	else:
		next["errors"] = int(next["errors"]) + 1
		next["errors_here"] = int(next["errors_here"]) + 1
		next["combo"] = 0
		next["gained"] = 0
		next["show_help"] = int(next["errors_here"]) >= HELP_AFTER_ERRORS

	return next


static func accuracy_from(correct: int, errors: int) -> float:
	return Volcano.accuracy_from(correct, errors)


static func stars_from_errors(errors: int) -> int:
	return Volcano.stars_from_errors(errors)


## Angle d'inclinaison de l'écran (indépendant de la rotation gauche/droite en mode paysage).
static func tilt_angle(sensor: Vector3) -> float:
	var planar := Vector2(sensor.x, sensor.y).length()
	return atan2(sensor.z, planar)


static func tilt_initial_state() -> Dictionary:
	return {
		"calibrated": false,
		"samples": 0,
		"sum": 0.0,
		"baseline": 0.0,
		"filtered": 0.0,
		"armed": true,
		"cooldown": 0.0,
	}


## Met à jour le filtre d'inclinaison à partir d'une lecture gravité/accéléromètre.
## Retourne {state, jump} : `jump` vaut true uniquement sur le front montant filtré.
static func tilt_step(state: Dictionary, sensor: Vector3, delta_t: float) -> Dictionary:
	var next := state.duplicate()

	if sensor.length_squared() < 0.01:
		return {"state": next, "jump": false}

	var angle := tilt_angle(sensor)
	next["cooldown"] = maxf(0.0, float(next["cooldown"]) - maxf(0.0, delta_t))

	if not bool(next["calibrated"]):
		var samples := int(next["samples"]) + 1
		var total := float(next["sum"]) + angle
		next["samples"] = samples
		next["sum"] = total

		if samples >= TILT_CALIBRATION_SAMPLES:
			var base := total / float(samples)
			next["calibrated"] = true
			next["baseline"] = base
			next["filtered"] = base

		return {"state": next, "jump": false}

	var filtered := lerpf(float(next["filtered"]), angle, TILT_ALPHA)
	next["filtered"] = filtered

	var diff := filtered - float(next["baseline"])
	var jump := false

	if bool(next["armed"]):
		if diff >= TILT_JUMP_THRESHOLD and float(next["cooldown"]) <= 0.0:
			jump = true
			next["armed"] = false
			next["cooldown"] = TILT_COOLDOWN
	else:
		if diff <= TILT_RESET_THRESHOLD:
			next["armed"] = true

	return {"state": next, "jump": jump}
