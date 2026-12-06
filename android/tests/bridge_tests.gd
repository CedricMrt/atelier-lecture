extends RefCounted
## Tests de la logique du « Pont des castors » (logic/bridge_logic.gd), appelés par run_tests.gd :
##   BridgeTests.run(self)

const Logic = preload("res://scripts/logic/bridge_logic.gd")
const VoiceFiles = preload("res://scripts/logic/voice_files.gd")


static func run(t) -> void:
	_test_words(t)
	_test_levels(t)
	_test_rounds(t)
	_test_stars(t)
	_report_voices()


static func _all_words() -> Array:
	var words: Array = []

	for item in Logic.WORDS:
		words.append(String(item["word"]))

	return words


## La table des mots : chaque groupe est bien dans son mot, chaque piège ne donne jamais un vrai mot.
static func _test_words(t) -> void:
	var words := _all_words()
	var unique := {}

	for word in words:
		unique[word] = true

	t.check(unique.size() == words.size(), "castors : aucun mot en double")

	var counts := {1: 0, 2: 0, 3: 0}
	var bad_shape: Array = []
	var bad_traps: Array = []
	var bad_fake: Array = []
	var bad_count: Array = []

	for item in Logic.WORDS:
		var word := String(item["word"])
		var group := String(item["group"])
		var level := int(item["level"])
		var traps: Array = item["traps"]
		var at := Logic.position_of(item)
		var parts := Logic.parts_of(item)
		var left := String(parts["left"])
		var right := String(parts["right"])

		counts[level] = int(counts.get(level, 0)) + 1

		if group.length() != 2 or at < 0 or word.substr(at, 2) != group or left + group + right != word:
			bad_shape.append(word)

		var seen := {}

		for trap in traps:
			var text := String(trap)

			if text.length() != 2 or text == group or seen.has(text):
				bad_traps.append(word)

			seen[text] = true

			var fake := left + text + right

			if words.has(fake):
				bad_fake.append(word + " -> " + fake)

		if traps.size() < int(Logic.config_for(level)["choices"]) - 1:
			bad_count.append(word)

	t.check(bad_shape.is_empty(), "castors : chaque groupe est bien dans son mot, à la bonne place (%s)" % ", ".join(PackedStringArray(bad_shape)))
	t.check(bad_traps.is_empty(), "castors : pièges de 2 lettres, sans doublon, jamais le bon groupe (%s)" % ", ".join(PackedStringArray(bad_traps)))
	t.check(bad_fake.is_empty(), "castors : un piège ne donne jamais un autre mot de la liste (%s)" % ", ".join(PackedStringArray(bad_fake)))
	t.check(bad_count.is_empty(), "castors : assez de pièges pour le nombre de rondins du niveau (%s)" % ", ".join(PackedStringArray(bad_count)))
	t.check(int(counts[1]) >= 6 and int(counts[2]) >= 6 and int(counts[3]) >= 6, "castors : au moins 6 mots par niveau (une partie = 6 ponts)")


static func _test_levels(t) -> void:
	t.check(int(Logic.config_for(1)["choices"]) == 2, "castors niveau 1 : 2 rondins")
	t.check(int(Logic.config_for(2)["choices"]) == 3, "castors niveau 2 : 3 rondins")
	t.check(int(Logic.config_for(3)["choices"]) == 4, "castors niveau 3 : 4 rondins")
	t.check(float(Logic.config_for(1)["speed"]) < float(Logic.config_for(2)["speed"]) and float(Logic.config_for(2)["speed"]) < float(Logic.config_for(3)["speed"]), "castors : le courant accélère à chaque niveau")
	t.check(int(Logic.config_for(0)["choices"]) == 2 and int(Logic.config_for(9)["choices"]) == 4, "castors : un niveau hors limites retombe sur 1 ou 3")
	t.check(Logic.HELP_AFTER_ERRORS == 2, "castors : l'aide arrive après 2 erreurs")


## Parties tirées au hasard (graine fixe) : bon nombre de choix, bonne réponse toujours présente et qui change de place.
static func _test_rounds(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261201

	var words := _all_words()
	var levels := {}

	for item in Logic.WORDS:
		levels[String(item["word"])] = int(item["level"])

	for level in [1, 2, 3]:
		var needed := int(Logic.config_for(level)["choices"])
		var count_ok := true
		var shape_ok := true
		var unique_ok := true
		var rebuild_ok := true
		var fake_ok := true
		var level_ok := true
		var positions := {}

		for draw in 60:
			var rounds: Array = Logic.make_rounds(level, 6, rng)
			var seen := {}
			count_ok = count_ok and rounds.size() == 6

			for item in rounds:
				var choices: Array = item["choices"]
				var group := String(item["group"])
				var word := String(item["word"])
				var distinct := {}

				for choice in choices:
					distinct[choice] = true

				shape_ok = shape_ok and choices.size() == needed and distinct.size() == needed and choices.has(group)
				positions[choices.find(group)] = true
				seen[word] = true
				rebuild_ok = rebuild_ok and String(item["left"]) + group + String(item["right"]) == word
				level_ok = level_ok and int(levels.get(word, 0)) == level

				for choice in choices:
					if String(choice) != group:
						fake_ok = fake_ok and not words.has(String(item["left"]) + String(choice) + String(item["right"]))

			unique_ok = unique_ok and seen.size() == rounds.size()

		t.check(count_ok, "castors niveau %d : 6 manches par partie" % level)
		t.check(shape_ok, "castors niveau %d : %d rondins différents, dont le bon" % [level, needed])
		t.check(unique_ok, "castors niveau %d : jamais deux fois le même mot dans une partie" % level)
		t.check(rebuild_ok, "castors niveau %d : lettres avant + groupe + lettres après = le mot" % level)
		t.check(level_ok, "castors niveau %d : seulement des mots de ce niveau" % level)
		t.check(fake_ok, "castors niveau %d : aucun mauvais rondin ne fabrique un vrai mot" % level)
		t.check(positions.size() == needed, "castors niveau %d : la bonne réponse change de place" % level)

	var long_game: Array = Logic.make_rounds(1, 8, rng)
	var long_seen := {}

	for item in long_game:
		long_seen[String(item["word"])] = true

	t.check(long_game.size() == 8 and long_seen.size() == 8, "castors : une partie plus longue que la liste du niveau est complétée par d'autres niveaux, sans doublon")


static func _test_stars(t) -> void:
	t.check(Logic.stars_from_errors(0) == 3, "castors : 0 erreur = 3 étoiles")
	t.check(Logic.stars_from_errors(20) == 1, "castors : beaucoup d'erreurs = 1 étoile")
	t.check(is_equal_approx(Logic.accuracy_from(10, 0), 1.0), "castors : précision 100 %")
	t.check(is_equal_approx(Logic.accuracy_from(0, 0), 0.0), "castors : précision nulle sans réponse")


## Les MP3 des mots ne bloquent pas les tests (la synthèse vocale les dit en attendant) : on les liste seulement.
static func _report_voices() -> void:
	var recordings: Dictionary = VoiceFiles.index_from(DirAccess.get_files_at("res://assets/voix/"))
	var missing: Array = []

	for word in _all_words():
		if not recordings.has(VoiceFiles.key(word)):
			missing.append(word)

	if missing.is_empty():
		print("ok     : castors : chaque mot a son MP3")
	else:
		print("à faire : castors : %d mot(s) sans MP3 : %s" % [missing.size(), ", ".join(PackedStringArray(missing))])
