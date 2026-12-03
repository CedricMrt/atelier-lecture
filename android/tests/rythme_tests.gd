extends RefCounted
## Tests de la logique de « Course au rythme » (logic/rythme_logic.gd), appelés par run_tests.gd :
##   RythmeTests.run(self)

const Logic = preload("res://scripts/logic/rythme_logic.gd")
const VoiceFiles = preload("res://scripts/logic/voice_files.gd")


static func run(t) -> void:
	_test_word_tables(t)
	_test_levels(t)
	_test_rounds(t)
	_test_waves(t)
	_test_score_and_stars(t)
	_test_tilt_filter(t)
	_report_voices()


static func _test_word_tables(t) -> void:
	t.check(Logic.LEVEL_1_WORDS.size() == 12, "rythme : 12 mots au niveau 1")
	t.check(Logic.LEVEL_2_WORDS.size() == 7, "rythme : 7 mots au niveau 2")
	t.check(Logic.LEVEL_3_SENTENCES.size() == 5, "rythme : 5 phrases au niveau 3")

	var n1_unique := {}
	for w in Logic.LEVEL_1_WORDS:
		n1_unique[String(w)] = true
	t.check(n1_unique.size() == 12, "rythme : aucun doublon au niveau 1")

	var n2_ok := true
	for item in Logic.LEVEL_2_WORDS:
		var word := String(item["word"])
		var trap := String(item["trap"])
		n2_ok = n2_ok and word != trap and not Logic.LEVEL_1_WORDS.has(trap)
	t.check(n2_ok, "rythme : chaque piège du niveau 2 diffère du mot")

	var n3_ok := true
	for item in Logic.LEVEL_3_SENTENCES:
		var words: Array = item["words"]
		n3_ok = n3_ok and words.size() >= 3 and words.size() <= 5
	t.check(n3_ok, "rythme : chaque phrase du niveau 3 fait 3 à 5 morceaux")


static func _test_levels(t) -> void:
	t.check(int(Logic.config_for(1)["choices"]) == 2, "rythme niveau 1 : 2 bulles par vague")
	t.check(int(Logic.config_for(2)["choices"]) == 2, "rythme niveau 2 : 2 bulles par vague")
	t.check(int(Logic.config_for(3)["choices"]) == 3, "rythme niveau 3 : 3 bulles par vague")
	t.check(
		float(Logic.config_for(1)["speed"]) < float(Logic.config_for(2)["speed"])
		and float(Logic.config_for(2)["speed"]) < float(Logic.config_for(3)["speed"]),
		"rythme : les bulles accélèrent à chaque niveau"
	)
	t.check(
		float(Logic.config_for(1)["wave_interval"]) > float(Logic.config_for(2)["wave_interval"])
		and float(Logic.config_for(2)["wave_interval"]) > float(Logic.config_for(3)["wave_interval"]),
		"rythme : le tempo se resserre à chaque niveau"
	)
	t.check(Logic.HELP_AFTER_ERRORS == 2, "rythme : la bonne bulle brille après 2 erreurs")
	t.check(int(Logic.config_for(0)["choices"]) == 2 and int(Logic.config_for(9)["choices"]) == 3, "rythme : niveau hors limites borné entre 1 et 3")


static func _test_rounds(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261203

	# Niveau 1 : 8 mots distincts issus de LEVEL_1_WORDS.
	var r1: Array = Logic.make_rounds(1, -1, rng)
	var seen1 := {}
	var ok1 := r1.size() == 8
	for item in r1:
		var w := String(item["word"])
		ok1 = ok1 and Logic.LEVEL_1_WORDS.has(w) and String(item["spoken"]) == w and not item["traps"].has(w)
		seen1[w] = true
	t.check(ok1 and seen1.size() == 8, "rythme niveau 1 : 8 mots distincts du niveau 1")

	# Niveau 2 : les 7 mots du niveau 2 + 1 mot du niveau 1 = 8 mots distincts avec piège orthographique.
	var n2_words := []
	for item in Logic.LEVEL_2_WORDS:
		n2_words.append(String(item["word"]))

	var r2: Array = Logic.make_rounds(2, -1, rng)
	var seen2 := {}
	var has_n2_count := 0
	var ok2 := r2.size() == 8
	for item in r2:
		var w := String(item["word"])
		var traps: Array = item["traps"]
		ok2 = ok2 and traps.size() >= 1 and String(traps[0]) != w and String(item["spoken"]) == w
		seen2[w] = true
		if n2_words.has(w):
			has_n2_count += 1
	t.check(ok2 and seen2.size() == 8 and has_n2_count == 7, "rythme niveau 2 : 7 mots du niveau 2 + 1 mot du niveau 1, sans doublon")

	# Niveau 3 : 3 phrases (9 bulles) dans l'ordre exact des mots de chaque phrase.
	var r3: Array = Logic.make_rounds(3, -1, rng)
	var ok3 := r3.size() == 9
	var idx := 0
	while idx + 2 < r3.size():
		var sentence := String(r3[idx]["sentence"])
		var expected_words: Array = []
		for entry in Logic.LEVEL_3_SENTENCES:
			if String(entry["sentence"]) == sentence:
				expected_words = entry["words"]
				break
		ok3 = ok3 and expected_words.size() == 3
		for offset in 3:
			var step_item: Dictionary = r3[idx + offset]
			ok3 = ok3 and String(step_item["sentence"]) == sentence
			ok3 = ok3 and String(step_item["word"]) == String(expected_words[offset])
			ok3 = ok3 and int(step_item["word_index"]) == offset
		idx += 3
	t.check(ok3, "rythme niveau 3 : 9 bulles sur 3 phrases, mots attrapés strictement dans l'ordre")

	# Dictée : le mot à attraper est dit à chaque manche ; la phrase seulement avant le 1er mot de la phrase (niveau 3).
	var say_ok := true
	for item in r3:
		var said: Array = Logic.texts_to_say(item)
		say_ok = say_ok and String(said[said.size() - 1]) == String(item["word"])
		say_ok = say_ok and (said.size() == 2) == (int(item["word_index"]) == 0)
		if said.size() == 2:
			say_ok = say_ok and String(said[0]) == String(item["sentence"])
	t.check(say_ok, "rythme niveau 3 : le mot à attraper est dicté à chaque manche, la phrase avant le premier mot")

	var say_ok_12 := true
	for lvl in [1, 2]:
		for item in Logic.make_rounds(lvl, -1, rng):
			say_ok_12 = say_ok_12 and Logic.texts_to_say(item) == [String(item["word"])]
	t.check(say_ok_12, "rythme niveaux 1 et 2 : seul le mot est dicté, à chaque manche")


static func _test_waves(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42

	for level in [1, 2, 3]:
		var rounds := Logic.make_rounds(level, -1, rng)
		var expected_size := int(Logic.config_for(level)["choices"])
		var shape_ok := true
		var all_high := true
		var slots_ok := true

		for round_item in rounds:
			for repeat in 5:
				var wave := Logic.build_wave(round_item, level, rng)
				var correct_count := 0
				var texts := {}
				shape_ok = shape_ok and wave.size() == expected_size

				for bubble in wave:
					var text := String(bubble["text"])
					var lane := String(bubble["lane"])
					texts[text] = true
					all_high = all_high and lane == "high"
					if bool(bubble["correct"]):
						correct_count += 1
						shape_ok = shape_ok and text == String(round_item["word"])
					else:
						shape_ok = shape_ok and text != String(round_item["word"])

				shape_ok = shape_ok and correct_count == 1 and texts.size() == expected_size

				for k in wave.size():
					slots_ok = slots_ok and int(wave[k]["slot"]) == k

		t.check(shape_ok and all_high and slots_ok, "rythme niveau %d : vagues valides, toutes les bulles en l'air sur des créneaux distincts" % level)


static func _test_score_and_stars(t) -> void:
	var s := Logic.initial_score_state()
	s = Logic.apply_catch(s, true)
	t.check(int(s["points"]) == 5 and int(s["combo"]) == 1, "rythme : 1re bonne bulle = 5 étoiles, combo 1")

	s = Logic.apply_catch(s, true)
	t.check(int(s["points"]) == 15 and int(s["combo"]) == 2, "rythme : 2e bonne bulle d'affilée = +10 étoiles, combo 2")

	s = Logic.apply_catch(s, false)
	t.check(int(s["combo"]) == 0 and int(s["errors"]) == 1 and not bool(s["show_help"]), "rythme : 1 erreur remet le combo à 0 sans aide immédiate")

	s = Logic.apply_catch(s, false)
	t.check(int(s["errors"]) == 2 and bool(s["show_help"]), "rythme : 2e erreur sur le même mot active l'aide brillante")

	s = Logic.apply_catch(s, true)
	t.check(int(s["errors_here"]) == 0 and int(s["combo"]) == 1, "rythme : réussir réinitialise errors_here et relance le combo")

	t.check(Logic.stars_from_errors(0) == 3, "rythme : 0 erreur = 3 étoiles")
	t.check(Logic.stars_from_errors(20) == 1, "rythme : beaucoup d'erreurs = 1 étoile")
	t.check(is_equal_approx(Logic.accuracy_from(8, 0), 1.0), "rythme : précision 100 %")
	t.check(is_equal_approx(Logic.accuracy_from(0, 0), 0.0), "rythme : précision nulle sans réponse")


static func _test_tilt_filter(t) -> void:
	var state := Logic.tilt_initial_state()
	var flat := Vector3(0.0, -7.0, -7.0)  # tablette tenue à ~45°

	# Calibrage sur les premiers échantillons : jamais de saut pendant le calibrage.
	var jump_during_cal := false
	for i in Logic.TILT_CALIBRATION_SAMPLES:
		var res := Logic.tilt_step(state, flat, 0.016)
		state = res["state"]
		jump_during_cal = jump_during_cal or bool(res["jump"])

	t.check(bool(state["calibrated"]) and not jump_during_cal, "rythme inclinaison : calibrage initial sans faux saut")

	# Micro-tremblement / mouvement parasite : filtré, ne déclenche pas de saut.
	var micro := Logic.tilt_step(state, Vector3(0.0, -7.2, -6.5), 0.016)
	state = micro["state"]
	t.check(not bool(micro["jump"]), "rythme inclinaison : les micro-mouvements sont filtrés")

	# Vraie inclinaison maintenue vers le haut : déclenche un seul saut sur le front montant.
	var tilted := Vector3(0.0, -9.0, -2.0)
	var triggered := 0
	for i in 15:
		var res := Logic.tilt_step(state, tilted, 0.05)
		state = res["state"]
		if bool(res["jump"]):
			triggered += 1

	t.check(triggered == 1, "rythme inclinaison : une inclinaison franche déclenche exactement 1 saut")

	# Retour en position neutre puis nouvelle inclinaison : un 2e saut redevient possible.
	for i in 20:
		state = Logic.tilt_step(state, flat, 0.05)["state"]

	var second_triggered := false
	for i in 15:
		var res := Logic.tilt_step(state, tilted, 0.05)
		state = res["state"]
		if bool(res["jump"]):
			second_triggered = true

	t.check(second_triggered, "rythme inclinaison : après retour au neutre, un nouveau saut fonctionne")


static func _report_voices() -> void:
	var recordings: Dictionary = VoiceFiles.index_from(DirAccess.get_files_at("res://assets/voix/"))
	var missing: Array = []

	for word in Logic.all_voice_texts():
		if not recordings.has(VoiceFiles.key(String(word))):
			missing.append(String(word))

	if missing.is_empty():
		print("ok     : rythme : tous les mots et phrases ont leur MP3")
	else:
		print("info   : rythme : %d mot(s) en synthèse vocale (%s)" % [missing.size(), ", ".join(PackedStringArray(missing))])
