extends RefCounted
## Logique des « Mots mêlés », sans nœud : facile à tester.
## Une grille carrée de lettres cache quelques mots (ceux du Pont du volcan, avec leurs images et leurs voix).
## Les mots sont toujours placés « vers l'avant » (jamais à l'envers). Le niveau règle la taille de la grille,
## le nombre de mots, les directions possibles et ce qu'on montre à l'enfant (le mot écrit, son image, ou les deux).

const Volcano = preload("res://scripts/logic/volcano_logic.gd")

const RIGHT := Vector2i(1, 0)
const DOWN := Vector2i(0, 1)
const DOWN_RIGHT := Vector2i(1, 1)
const UP_RIGHT := Vector2i(1, -1)

const ALL_DIRECTIONS := [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1),
]

## Niveau 1 : gauche vers droite et haut vers bas, mot écrit + image. Niveau 2 : + diagonale vers le bas, mot écrit seul.
## Niveau 3 : + diagonale vers le haut, image seule (l'enfant doit lire le mot dans la grille).
const LEVELS := {
	1: {"size": 5, "count": 3, "min_length": 3, "max_length": 3, "directions": [RIGHT, DOWN], "show_word": true, "show_image": true},
	2: {"size": 6, "count": 4, "min_length": 4, "max_length": 4, "directions": [RIGHT, DOWN, DOWN_RIGHT], "show_word": true, "show_image": false},
	3: {"size": 7, "count": 4, "min_length": 4, "max_length": 5, "directions": [RIGHT, DOWN, DOWN_RIGHT, UP_RIGHT], "show_word": false, "show_image": true},
}

const MAX_LEVEL := 3
## Nombre d'erreurs sur un mot avant que sa première lettre se mette à briller.
const HELP_AFTER_ERRORS := 2
const MAX_ATTEMPTS := 80


static func config_for(level: int) -> Dictionary:
	return LEVELS[clampi(level, 1, MAX_LEVEL)]


static func _rand(rng: RandomNumberGenerator, low: int, high: int) -> int:
	return rng.randi_range(low, high) if rng != null else randi_range(low, high)


## Les mots d'une grille : ceux de la bonne longueur, les pas encore vus d'abord (`used` : mots déjà joués
## dans cette partie). Aucun mot n'en contient un autre (sinon la grille aurait deux solutions).
static func pick_words(level: int, used: Array = [], rng: RandomNumberGenerator = null) -> Array:
	var config := config_for(level)
	var fresh: Array = []
	var reused: Array = []

	for item in Volcano.WORDS:
		var length: int = String(item["word"]).length()

		if length < int(config["min_length"]) or length > int(config["max_length"]):
			continue

		if used.has(item["word"]):
			reused.append(item)
		else:
			fresh.append(item)

	var candidates: Array = Volcano.shuffled(fresh, rng) + Volcano.shuffled(reused, rng)
	var chosen: Array = []

	for item in candidates:
		if chosen.size() >= int(config["count"]):
			break

		var word := String(item["word"])
		var clash := false

		for other in chosen:
			var other_word := String(other["word"])
			clash = clash or word.contains(other_word) or other_word.contains(word)

		if not clash:
			chosen.append(item)

	return chosen


## Une grille : {size, rows (lettres en minuscules), words}. Chaque mot : {word, cells (cases dans l'ordre de lecture), ...}.
## Chaque mot n'apparaît qu'une seule fois dans la grille (dans les 8 sens).
static func build(level: int, used: Array = [], rng: RandomNumberGenerator = null) -> Dictionary:
	var config := config_for(level)
	var size: int = config["size"]
	var directions: Array = config["directions"]
	var words := pick_words(level, used, rng)
	var fallback := {}

	for attempt in MAX_ATTEMPTS:
		var rows := _empty_rows(size)
		var placed := _place_words(rows, size, words, directions, rng)

		if placed.is_empty():
			continue

		_fill(rows, size, words, rng)
		var grid := {"size": size, "rows": rows, "words": placed}
		fallback = grid

		if _is_unique(rows, size, placed):
			return grid

	return fallback


static func _empty_rows(size: int) -> Array:
	var rows: Array = []

	for y in size:
		var row: Array = []

		for x in size:
			row.append("")

		rows.append(row)

	return rows


## Place les mots du plus long au plus court (ils ne se croisent que sur une même lettre).
## Les mots rendus sont dans le même ordre que `words`. Vide si un mot ne trouve pas de place.
static func _place_words(rows: Array, size: int, words: Array, directions: Array, rng: RandomNumberGenerator) -> Array:
	var order: Array = range(words.size())
	order.sort_custom(func(a: int, b: int) -> bool: return String(words[a]["word"]).length() > String(words[b]["word"]).length())

	var placed: Array = []
	placed.resize(words.size())

	for index in order:
		var item: Dictionary = words[index]
		var letters := Volcano.letters_of(String(item["word"]))
		var cells := _find_spot(rows, size, letters, directions, rng)

		if cells.is_empty():
			return []

		for i in cells.size():
			var cell: Vector2i = cells[i]
			rows[cell.y][cell.x] = letters[i]

		var entry := item.duplicate()
		entry["cells"] = cells
		placed[index] = entry

	return placed


static func _find_spot(rows: Array, size: int, letters: Array, directions: Array, rng: RandomNumberGenerator) -> Array:
	var length := letters.size()

	for attempt in 300:
		var direction: Vector2i = directions[_rand(rng, 0, directions.size() - 1)]
		var min_x := 0
		var max_x := size - 1
		var min_y := 0
		var max_y := size - 1

		if direction.x == 1:
			max_x = size - length

		if direction.y == 1:
			max_y = size - length
		elif direction.y == -1:
			min_y = length - 1

		if max_x < min_x or max_y < min_y:
			continue

		var start := Vector2i(_rand(rng, min_x, max_x), _rand(rng, min_y, max_y))
		var cells: Array = []
		var free := true

		for i in length:
			var cell := start + direction * i
			var current: String = rows[cell.y][cell.x]

			if current != "" and current != letters[i]:
				free = false
				break

			cells.append(cell)

		if free:
			return cells

	return []


## Remplit les cases vides : surtout des lettres qui ressemblent à celles des mots (pièges), sinon au hasard.
static func _fill(rows: Array, size: int, words: Array, rng: RandomNumberGenerator) -> void:
	var word_letters: Array = []

	for item in words:
		word_letters.append_array(Volcano.letters_of(String(item["word"])))

	var alphabet: Array = Volcano.letters_of(Volcano.ALPHABET)

	for y in size:
		for x in size:
			if rows[y][x] != "":
				continue

			var letter: String = alphabet[_rand(rng, 0, alphabet.size() - 1)]

			if _rand(rng, 0, 99) < 55:
				var base: String = word_letters[_rand(rng, 0, word_letters.size() - 1)]
				var similar: Array = Volcano.CONFUSABLE.get(base, [])

				if not similar.is_empty():
					var candidate: String = similar[_rand(rng, 0, similar.size() - 1)]

					# Une lettre accentuée n'est proposée que si un mot en contient une (sinon elle trahirait le mot).
					if alphabet.has(candidate) or word_letters.has(candidate):
						letter = candidate

			rows[y][x] = letter


static func _is_unique(rows: Array, size: int, placed: Array) -> bool:
	for item in placed:
		if count_occurrences(rows, size, String(item["word"])) != 1:
			return false

	return true


## Combien de fois le mot se lit dans la grille, dans les 8 sens.
static func count_occurrences(rows: Array, size: int, word: String) -> int:
	var letters := Volcano.letters_of(word)
	var count := 0

	for y in size:
		for x in size:
			for direction in ALL_DIRECTIONS:
				var fits := true

				for i in letters.size():
					var cx: int = x + direction.x * i
					var cy: int = y + direction.y * i

					if cx < 0 or cy < 0 or cx >= size or cy >= size or rows[cy][cx] != letters[i]:
						fits = false
						break

				if fits:
					count += 1

	return count


## Les cases touchées quand le doigt glisse de `start` vers `end` : toujours une ligne droite (8 sens),
## même si le doigt dévie un peu. La ligne s'arrête au bord de la grille.
static func snap_path(start: Vector2i, end: Vector2i, size: int) -> Array:
	var path: Array = [start]
	var dx := end.x - start.x
	var dy := end.y - start.y

	if dx == 0 and dy == 0:
		return path

	var octant := int(round(atan2(float(dy), float(dx)) / (PI / 4.0)))
	var direction := Vector2i(int(round(cos(float(octant) * PI / 4.0))), int(round(sin(float(octant) * PI / 4.0))))
	var steps := maxi(absi(dx), absi(dy))

	for i in range(1, steps + 1):
		var cell := start + direction * i

		if cell.x < 0 or cell.y < 0 or cell.x >= size or cell.y >= size:
			break

		path.append(cell)

	return path


## Le mot dont les cases sont exactement celles du chemin (dans un sens ou dans l'autre : l'enfant a trouvé le mot
## même s'il glisse du bout vers le début), ou -1.
static func match_word(words: Array, path: Array) -> int:
	for i in words.size():
		var cells: Array = words[i]["cells"]

		if cells.size() != path.size():
			continue

		var reversed := cells.duplicate()
		reversed.reverse()

		if cells == path or reversed == path:
			return i

	return -1


static func accuracy_from(found_words: int, errors: int) -> float:
	return Volcano.accuracy_from(found_words, errors)


## 1 à 3 étoiles, comme le Pont du volcan : on gagne toujours au moins une étoile.
static func stars_from_errors(errors: int) -> int:
	return Volcano.stars_from_errors(errors)
