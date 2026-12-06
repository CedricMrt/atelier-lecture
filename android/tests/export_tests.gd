extends RefCounted
## Tests de l'export allégé : la liste addons/slim_export/keep_assets.txt doit contenir tous les modèles 3D
## que le code charge, sinon l'appli publiée perdrait un décor ou un personnage (l'éditeur, lui, trouve tout).
## Appelés par tests/run_tests.gd : ExportTests.run(self)

const Avatars = preload("res://scripts/data/avatars.gd")

const KEEP_LIST := "res://addons/slim_export/keep_assets.txt"
const SCRIPT_DIRS := ["res://scripts/games", "res://scripts/data", "res://scripts/screens", "res://scripts/logic"]


static func run(t) -> void:
	var keep := _read_keep()

	t.check(keep.size() > 50, "export allégé : la liste des fichiers à garder est lue (%d)" % keep.size())
	t.check(_all_exist(keep), "export allégé : tous les fichiers de la liste existent")
	t.check(_missing_models(Avatars.LIST + Avatars.PAID, keep).is_empty(), "export allégé : tous les avatars sont gardés")
	t.check(_missing_literals(keep).is_empty(), "export allégé : tous les modèles cités en toutes lettres sont gardés")
	t.check(_missing_companions(keep).is_empty(), "export allégé : les textures posées à côté des modèles gardés le sont aussi")


static func _read_keep() -> Dictionary:
	var keep := {}
	var file := FileAccess.open(KEEP_LIST, FileAccess.READ)

	if file == null:
		return keep

	while not file.eof_reached():
		var line := file.get_line().strip_edges()

		if line != "" and not line.begins_with("#"):
			keep[line] = true

	return keep


static func _all_exist(keep: Dictionary) -> bool:
	for path: String in keep:
		if not FileAccess.file_exists(path):
			printerr("  fichier de la liste introuvable : ", path)
			return false

	return true


static func _missing_models(avatars: Array, keep: Dictionary) -> Array:
	var missing := []

	for avatar: Dictionary in avatars:
		var model := String(avatar["model"])

		if _in_pack(model) and not keep.has(model):
			missing.append(model)

	for path in missing:
		printerr("  modèle d'avatar absent de la liste : ", path)

	return missing


## Les chemins complets « res://assets/... .gltf/.glb » écrits dans les scripts.
static func _missing_literals(keep: Dictionary) -> Array:
	var regex := RegEx.new()
	regex.compile('"(res://assets/[^"\\n]+\\.(?:gltf|glb))"')
	var missing := []

	for dir_path: String in SCRIPT_DIRS:
		for file_name in DirAccess.get_files_at(dir_path):
			if not file_name.ends_with(".gd"):
				continue

			var text := FileAccess.get_file_as_string(dir_path.path_join(file_name))

			for found in regex.search_all(text):
				var path := found.get_string(1)

				if _in_pack(path) and not keep.has(path):
					missing.append(path)
					printerr("  modèle cité mais absent de la liste : ", path)

	return missing


## Godot extrait les textures embarquées d'un modèle en fichiers « <Modele>_*.png » à côté de lui :
## la scène importée les recharge à l'exécution, donc elles doivent partir avec le modèle.
static func _missing_companions(keep: Dictionary) -> Array:
	var missing := []

	for path: String in keep:
		if not (path.ends_with(".glb") or path.ends_with(".gltf")):
			continue

		var folder := path.get_base_dir()
		var stem := path.get_file().get_basename()

		for item in DirAccess.get_files_at(folder):
			if item.begins_with(stem + "_") and item.to_lower().ends_with(".png"):
				var companion := folder.path_join(item)

				if not keep.has(companion):
					missing.append(companion)

	for path in missing:
		printerr("  texture d'un modèle gardé absente de la liste : ", path)

	return missing


static func _in_pack(path: String) -> bool:
	return path.begins_with("res://assets/") and not path.begins_with("res://assets/images/") \
		and not path.begins_with("res://assets/voix/") and not path.begins_with("res://assets/fonts/") \
		and not path.begins_with("res://assets/icons/")
