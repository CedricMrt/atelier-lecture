extends RefCounted
## Tests des « Mots mêlés » : niveaux, choix des mots, grilles, glisser du doigt, étoiles et voix.
## Sans interface. Appelés par tests/run_tests.gd : WordsearchTests.run(self)

const Logic = preload("res://scripts/logic/wordsearch_logic.gd")
const Volcano = preload("res://scripts/logic/volcano_logic.gd")
const VoiceFiles = preload("res://scripts/logic/voice_files.gd")

## Phrases dites par games/wordsearch_game.gd (le jeu ne peut pas être chargé ici : il a besoin de l'autoload Speech).
## À tenir à jour si le jeu change une phrase.
const INTRO_PHRASES := ["Trouve le mot dans la grille.", "Retrouve le mot caché dans la grille."]
const SPOKEN_PHRASES := [
	"Glisse ton doigt de la première à la dernière lettre.",
	"Écoute encore, puis essaie une autre réponse.",
	"Tu as trouvé le trésor !",
]
const PRAISE_LINES := [
	"Bravo ! Tu as trouvé !",
	"Super, tu l'as trouvé !",
	"Bien joué !",
	"Excellent !",
	"Génial, c'est ça !",
	"Oui, c'est le bon mot !",
	"Formidable !",
]


## `t` : le lanceur de tests, qui fournit check(condition, libellé).
static func run(t) -> void:
	_test_levels(t)
	_test_words(t)
	_test_grids(t)
	_test_no_repeat(t)
	_test_selection(t)
	_test_stars(t)
	_test_voices(t)


static func _test_levels(t) -> void:
	t.check(Logic.config_for(1)["size"] == 5 and Logic.config_for(2)["size"] == 6 and Logic.config_for(3)["size"] == 7, "mots mêlés : grilles de 5, 6 et 7 cases de côté")
	t.check(Logic.config_for(1)["count"] == 3 and Logic.config_for(2)["count"] == 4 and Logic.config_for(3)["count"] == 4, "mots mêlés : 3, 4 et 4 mots par grille")
	t.check(Logic.config_for(1)["show_word"] and Logic.config_for(1)["show_image"], "mots mêlés : niveau 1, mot écrit et image")
	t.check(Logic.config_for(2)["show_word"] and not Logic.config_for(2)["show_image"], "mots mêlés : niveau 2, mot écrit sans image")
	t.check(not Logic.config_for(3)["show_word"] and Logic.config_for(3)["show_image"], "mots mêlés : niveau 3, image sans mot écrit")
	t.check(Logic.config_for(1)["directions"].size() == 2 and Logic.config_for(2)["directions"].size() == 3 and Logic.config_for(3)["directions"].size() == 4, "mots mêlés : 2, 3 puis 4 sens de lecture")
	t.check(Logic.config_for(1)["directions"].has(Vector2i(1, 0)) and Logic.config_for(1)["directions"].has(Vector2i(0, 1)), "mots mêlés : niveau 1, de gauche à droite et de haut en bas")
	t.check(Logic.config_for(2)["directions"].has(Vector2i(1, 1)) and not Logic.config_for(2)["directions"].has(Vector2i(1, -1)), "mots mêlés : niveau 2, diagonale vers le bas seulement")
	t.check(Logic.config_for(3)["directions"].has(Vector2i(1, -1)), "mots mêlés : niveau 3, diagonale vers le haut en plus")

	var backwards := false

	for level in [1, 2, 3]:
		for direction in Logic.config_for(level)["directions"]:
			backwards = backwards or direction.x < 0

	t.check(not backwards, "mots mêlés : aucun mot ne se lit à l'envers")
	t.check(Logic.config_for(0)["size"] == 5 and Logic.config_for(9)["size"] == 7, "mots mêlés : un niveau hors limites est ramené entre 1 et 3")
	t.check(Logic.HELP_AFTER_ERRORS == 2, "mots mêlés : l'aide arrive après 2 erreurs sur un mot")


static func _test_words(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var lengths_ok := true
	var distinct_ok := true
	var count_ok := true

	for level in [1, 2, 3]:
		var config: Dictionary = Logic.config_for(level)

		for i in 20:
			var words: Array = Logic.pick_words(level, [], rng)
			count_ok = count_ok and words.size() == int(config["count"])
			var seen := {}

			for item in words:
				var length: int = String(item["word"]).length()
				lengths_ok = lengths_ok and length >= int(config["min_length"]) and length <= int(config["max_length"])
				distinct_ok = distinct_ok and not seen.has(item["word"])
				seen[item["word"]] = true

	t.check(count_ok, "mots mêlés : le bon nombre de mots à chaque niveau")
	t.check(lengths_ok, "mots mêlés : mots de 3 lettres au niveau 1, de 4 au niveau 2, de 4 ou 5 au niveau 3")
	t.check(distinct_ok, "mots mêlés : jamais deux fois le même mot dans une grille")

	# Les mots pas encore joués passent avant ceux déjà joués.
	var used := ["lit", "rat", "bol", "sac"]
	var fresh_ok := true

	for i in 20:
		for item in Logic.pick_words(1, used, rng):
			fresh_ok = fresh_ok and not used.has(item["word"])

	t.check(fresh_ok, "mots mêlés : les mots déjà joués ne reviennent que s'il n'y en a pas assez de nouveaux")

	var all_used: Array = []

	for item in Volcano.WORDS:
		all_used.append(item["word"])

	t.check(Logic.pick_words(1, all_used, rng).size() == 3, "mots mêlés : si tous les mots ont été joués, la grille est quand même complète")


static func _test_grids(t) -> void:
	for level in [1, 2, 3]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 777 + int(level)
		var config: Dictionary = Logic.config_for(level)
		var size: int = config["size"]
		var directions: Array = config["directions"]
		var shape_ok := true
		var words_ok := true
		var unique_ok := true
		var direction_ok := true

		for i in 40:
			var grid: Dictionary = Logic.build(level, [], rng)
			var rows: Array = grid["rows"]
			var words: Array = grid["words"]

			shape_ok = shape_ok and grid["size"] == size and rows.size() == size and words.size() == int(config["count"])

			for row in rows:
				shape_ok = shape_ok and row.size() == size

				for letter in row:
					shape_ok = shape_ok and String(letter).length() == 1

			for item in words:
				var word: String = item["word"]
				var cells: Array = item["cells"]
				var letters := Volcano.letters_of(word)
				words_ok = words_ok and cells.size() == letters.size()

				for k in cells.size():
					var cell: Vector2i = cells[k]
					words_ok = words_ok and cell.x >= 0 and cell.y >= 0 and cell.x < size and cell.y < size

					if words_ok:
						words_ok = rows[cell.y][cell.x] == letters[k]

				if cells.size() >= 2:
					var step: Vector2i = (cells[1] as Vector2i) - (cells[0] as Vector2i)
					direction_ok = direction_ok and directions.has(step)

					for k in range(1, cells.size()):
						direction_ok = direction_ok and (cells[k] as Vector2i) - (cells[k - 1] as Vector2i) == step

				unique_ok = unique_ok and Logic.count_occurrences(rows, size, word) == 1

		t.check(shape_ok, "mots mêlés niveau %d : grille carrée pleine de lettres, bon nombre de mots" % level)
		t.check(words_ok, "mots mêlés niveau %d : les cases de chaque mot écrivent bien le mot, dans la grille" % level)
		t.check(direction_ok, "mots mêlés niveau %d : mots alignés dans un sens autorisé du niveau" % level)
		t.check(unique_ok, "mots mêlés niveau %d : chaque mot n'apparaît qu'une fois dans la grille" % level)

	# Même graine : même grille (utile pour rejouer un bug).
	var first := RandomNumberGenerator.new()
	var second := RandomNumberGenerator.new()
	first.seed = 5
	second.seed = 5
	var grid_a: Dictionary = Logic.build(3, [], first)
	var grid_b: Dictionary = Logic.build(3, [], second)
	var names_a: Array = []
	var names_b: Array = []

	for item in grid_a["words"]:
		names_a.append(item["word"])

	for item in grid_b["words"]:
		names_b.append(item["word"])

	t.check(grid_a["rows"] == grid_b["rows"] and names_a == names_b, "mots mêlés : avec la même graine, on obtient la même grille")

	# Le comptage voit bien un mot présent deux fois (dans les 8 sens), et zéro fois un mot absent.
	var sample := [["l", "i", "t"], ["x", "x", "x"], ["t", "i", "l"]]
	t.check(Logic.count_occurrences(sample, 3, "lit") == 2, "mots mêlés : un mot lisible dans les deux sens est compté deux fois")
	t.check(Logic.count_occurrences(sample, 3, "sac") == 0, "mots mêlés : un mot absent est compté zéro fois")


## Sur une partie de 3 grilles, un mot ne revient pas tant qu'il en reste de nouveaux.
static func _test_no_repeat(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var level3_ok := true
	var level2_ok := true

	for i in 20:
		var used: Array = []

		for g in 3:
			var grid: Dictionary = Logic.build(3, used, rng)

			for item in grid["words"]:
				level3_ok = level3_ok and not used.has(item["word"])
				used.append(item["word"])

		var used_two: Array = []

		for g in 2:
			var grid_two: Dictionary = Logic.build(2, used_two, rng)

			for item in grid_two["words"]:
				level2_ok = level2_ok and not used_two.has(item["word"])
				used_two.append(item["word"])

	t.check(level3_ok, "mots mêlés : niveau 3, 3 grilles de suite sans aucun mot déjà vu")
	t.check(level2_ok, "mots mêlés : niveau 2, les 2 premières grilles n'ont aucun mot en commun")


static func _test_selection(t) -> void:
	var across: Array = Logic.snap_path(Vector2i(1, 1), Vector2i(4, 1), 5)
	t.check(across == [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)], "glisser : un trait horizontal donne les 4 cases de la ligne")

	var down: Array = Logic.snap_path(Vector2i(2, 0), Vector2i(2, 3), 5)
	t.check(down.size() == 4 and down[3] == Vector2i(2, 3), "glisser : un trait vertical donne les cases de la colonne")

	var diagonal: Array = Logic.snap_path(Vector2i(0, 0), Vector2i(3, 3), 5)
	t.check(diagonal == [Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 3)], "glisser : une diagonale donne les cases en biais")

	var up: Array = Logic.snap_path(Vector2i(0, 3), Vector2i(3, 0), 5)
	t.check(up == [Vector2i(0, 3), Vector2i(1, 2), Vector2i(2, 1), Vector2i(3, 0)], "glisser : une diagonale vers le haut est acceptée")

	var backward: Array = Logic.snap_path(Vector2i(3, 0), Vector2i(0, 0), 5)
	t.check(backward == [Vector2i(3, 0), Vector2i(2, 0), Vector2i(1, 0), Vector2i(0, 0)], "glisser : on peut aussi glisser de droite à gauche")

	var drift: Array = Logic.snap_path(Vector2i(0, 0), Vector2i(3, 1), 5)
	t.check(drift == [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)], "glisser : un doigt qui dévie un peu est ramené sur la ligne")

	t.check(Logic.snap_path(Vector2i(2, 2), Vector2i(2, 2), 5) == [Vector2i(2, 2)], "glisser : sans bouger, une seule case")

	var edge: Array = Logic.snap_path(Vector2i(3, 3), Vector2i(4, 3), 5)
	t.check(edge.size() == 2 and edge[1] == Vector2i(4, 3), "glisser : jusqu'au bord de la grille")
	var beyond: Array = Logic.snap_path(Vector2i(3, 3), Vector2i(4, 3), 4)
	t.check(beyond == [Vector2i(3, 3)], "glisser : la ligne s'arrête au bord de la grille")

	var words := [
		{"word": "lit", "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]},
		{"word": "rat", "cells": [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)]},
	]
	t.check(Logic.match_word(words, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]) == 0, "mot trouvé : le chemin exact du premier mot")
	t.check(Logic.match_word(words, [Vector2i(0, 3), Vector2i(0, 2), Vector2i(0, 1)]) == 1, "mot trouvé : le même mot, glissé de la fin vers le début")
	t.check(Logic.match_word(words, [Vector2i(0, 0), Vector2i(1, 0)]) == -1, "mot trouvé : un chemin trop court n'est pas un mot")
	t.check(Logic.match_word(words, [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]) == -1, "mot trouvé : un chemin décalé n'est pas un mot")
	t.check(Logic.match_word([], [Vector2i(0, 0), Vector2i(1, 0)]) == -1, "mot trouvé : sans mot, rien n'est trouvé")

	# De bout en bout : on glisse sur les cases d'un vrai mot d'une grille, le jeu le reconnat.
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var grid: Dictionary = Logic.build(3, [], rng)
	var found_ok := true

	for i in grid["words"].size():
		var cells: Array = grid["words"][i]["cells"]
		var path: Array = Logic.snap_path(cells[0], cells[cells.size() - 1], int(grid["size"]))
		found_ok = found_ok and Logic.match_word(grid["words"], path) == i

	t.check(found_ok, "glisser : du premier au dernier caractère de chaque mot, le mot est reconnu")


static func _test_stars(t) -> void:
	t.check(Logic.stars_from_errors(0) == 3 and Logic.stars_from_errors(2) == 3, "mots mêlés : 0 à 2 erreurs = 3 étoiles")
	t.check(Logic.stars_from_errors(3) == 2 and Logic.stars_from_errors(6) == 2, "mots mêlés : 3 à 6 erreurs = 2 étoiles")
	t.check(Logic.stars_from_errors(7) == 1 and Logic.stars_from_errors(30) == 1, "mots mêlés : au moins une étoile, toujours")
	t.check(is_equal_approx(Logic.accuracy_from(12, 0), 1.0), "mots mêlés : 12 mots sans erreur = 100 %")
	t.check(is_equal_approx(Logic.accuracy_from(12, 4), 0.75), "mots mêlés : 12 mots et 4 erreurs = 75 %")


## Chaque mot et chaque phrase dite a son enregistrement MP3 (sinon l'enfant entend la voix de synthèse).
static func _test_voices(t) -> void:
	var recordings: Dictionary = VoiceFiles.index_from(DirAccess.get_files_at("res://assets/voix/"))
	t.check(not recordings.is_empty(), "mots mêlés : le dossier assets/voix est lisible")

	var missing: Array = []

	for item in Volcano.WORDS:
		if not recordings.has(VoiceFiles.key(String(item["word"]))):
			missing.append(String(item["word"]))

	for phrase in SPOKEN_PHRASES + PRAISE_LINES:
		if not recordings.has(VoiceFiles.key(String(phrase))):
			missing.append(String(phrase))

	t.check(missing.is_empty(), "mots mêlés : tous les mots et toutes les phrases ont leur MP3 (manque : %s)" % ", ".join(PackedStringArray(missing)))

	var intro_ok := false

	for phrase in INTRO_PHRASES:
		intro_ok = intro_ok or recordings.has(VoiceFiles.key(String(phrase)))

	t.check(intro_ok, "mots mêlés : la consigne de départ a son MP3")
	t.check(PRAISE_LINES.size() >= 5, "mots mêlés : au moins 5 félicitations différentes")
