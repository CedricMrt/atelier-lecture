@tool
extends EditorExportPlugin
## Allège l'export : dans les packs d'assets 3D (PACK_ROOTS), seuls les fichiers de keep_assets.txt sont exportés.
## Les packs complets pèsent près de 260 Mo, l'appli n'en utilise qu'environ 37 Mo ; le reste dépasserait la limite
## de taille de l'AAB du Play Store. Les fichiers restent dans le projet, ils sont seulement ignorés à l'export.
##
## La liste se régénère avec : python3 store/make_export_keep_list.py (voir ce script).
## Les dossiers hors packs (voix, images, polices, scripts, scènes) ne sont jamais touchés.

const KEEP_LIST := "res://addons/slim_export/keep_assets.txt"

const PACK_ROOTS := [
	"res://assets/KayKit_Adventurers_2.0_FREE/",
	"res://assets/KayKit_Character_Animations_1.1/",
	"res://assets/KayKit_Dungeon_Pack_1.1_FREE/",
	"res://assets/KayKit_Medieval_Hexagon_Pack_1.0_FREE/",
	"res://assets/KayKit_Skeletons_1.1_FREE/",
	"res://assets/Pirate Kit - Nov 2023/",
	"res://assets/Ultimate Monsters/",
	"res://assets/Ultimate Space Kit - March 2023/",
	"res://assets/stylized_Nature_kit/",
	"res://assets/buggy/",
]

var _keep := {}
var _skipped := 0
var _kept := 0


func _get_name() -> String:
	return "ExportAllege"


## Lit keep_assets.txt : un chemin « res://... » par ligne, les lignes commençant par # sont des commentaires.
static func read_keep_list(path: String = KEEP_LIST) -> Dictionary:
	var keep := {}
	var file := FileAccess.open(path, FileAccess.READ)

	if file == null:
		return keep

	while not file.eof_reached():
		var line := file.get_line().strip_edges()

		if line != "" and not line.begins_with("#"):
			keep[line] = true

	return keep


## Vrai si ce fichier est dans un pack d'assets et pas dans la liste à garder.
static func is_excluded(path: String, keep: Dictionary) -> bool:
	for root: String in PACK_ROOTS:
		if path.begins_with(root):
			return not keep.has(path)

	return false


func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	_keep = read_keep_list()
	_skipped = 0
	_kept = 0

	# Liste introuvable ou vide : on n'exclut rien (un AAB lourd vaut mieux qu'une appli sans décor).
	if _keep.is_empty():
		push_warning("Export allégé : %s introuvable, aucun fichier n'est exclu." % KEEP_LIST)


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	if _keep.is_empty():
		return

	if is_excluded(path, _keep):
		_skipped += 1
		skip()
	elif path.begins_with("res://assets/") and _is_in_pack(path):
		_kept += 1


func _export_end() -> void:
	print("Export allégé : %d fichiers de packs gardés, %d ignorés." % [_kept, _skipped])


static func _is_in_pack(path: String) -> bool:
	for root: String in PACK_ROOTS:
		if path.begins_with(root):
			return true

	return false
