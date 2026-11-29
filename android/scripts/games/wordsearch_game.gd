extends Control
## « Mots mêlés » en carte au trésor : une grille de lettres sur un parchemin et un mot à retrouver, dit à voix haute
## (avec son image et/ou écrit, selon le niveau). L'enfant glisse le doigt de la première à la dernière lettre.
## À gauche : l'avatar du joueur et un coffre de pirate (Pirate Kit) qui s'ouvre à la fin de la partie.
## La mer et le parchemin sont dessinés par code. Images-indices : assets/images/words/<mot>.png.
## La logique (grille, mots, étoiles) est dans logic/wordsearch_logic.gd.

signal finished(result: Dictionary)

const Ui = preload("res://scripts/ui/ui.gd")
const StarView = preload("res://scripts/ui/star_view.gd")
const Logic = preload("res://scripts/logic/wordsearch_logic.gd")
const Score = preload("res://scripts/logic/score_rules.gd")
const Avatars = preload("res://scripts/data/avatars.gd")
const Outfit = preload("res://scripts/logic/avatar_outfit.gd")

# Interface 2D dessinée dans une scène de 1280 x 720, mise à l'échelle de l'écran.
const W := 1280.0
const H := 720.0
const HUD_H := 130.0
# Le parchemin (avec la grille) à droite ; la colonne de gauche montre l'avatar et le coffre en 3D.
const BOARD_RECT := Rect2(440.0, 142.0, 810.0, 560.0)
const BOARD_MARGIN := 34.0

const PIRATE := "res://assets/Pirate Kit - Nov 2023/glTF/"
const CHEST_CLOSED := PIRATE + "Prop_Chest_Closed.gltf"
const CHEST_GOLD := PIRATE + "Prop_Chest_Gold.gltf"
const HERO_MODEL := "res://assets/KayKit_Adventurers_2.0_FREE/Characters/gltf/Mage.glb"
const RIG_ANIMS := "res://assets/KayKit_Character_Animations_1.1/Animations/gltf/Rig_Medium/"
const RIG_ANIMATION_FILES := [
	RIG_ANIMS + "Rig_Medium_General.glb",
	RIG_ANIMS + "Rig_Medium_MovementBasic.glb",
	RIG_ANIMS + "Rig_Medium_Simulation.glb",
]
const IMAGE_PATH := "res://assets/images/words/%s.png"

const ANIM_IDLE := ["idle_a", "idle"]
const ANIM_CHEER := ["cheer", "wave"]

const HERO_HEIGHT := 1.6
const HERO_POS := Vector3(-0.5, 0.0, 0.0)
const HERO_YAW := 0.5
const CHEST_HEIGHT := 0.85
const CHEST_POS := Vector3(0.6, 0.0, 0.5)
const CHEST_YAW := -0.4

# Phrases dites. Les enregistrements MP3 doivent porter exactement ces textes (voir logic/voice_files.gd).
const VOICE_INTRO := "Trouve le mot dans la grille."
const VOICE_DRAG := "Glisse ton doigt de la première à la dernière lettre."
const PRAISE_LINES := [
	"Bravo ! Tu as trouvé !",
	"Super, tu l'as trouvé !",
	"Bien joué !",
	"Excellent !",
	"Génial, c'est ça !",
	"Oui, c'est le bon mot !",
	"Formidable !",
]
const VOICE_RETRY := "Écoute encore, puis essaie une autre réponse."
const VOICE_TREASURE := "Tu as trouvé le trésor !"
const VOICE_PAUSE := 0.7

const TOUCH_MESSAGE := "Glisse ton doigt sur le mot !"

const SELECT_COLOR := Color(1.0, 0.62, 0.15, 0.65)
const WRONG_COLOR := Color(0.90, 0.20, 0.20, 0.60)
const FOUND_COLORS := [
	Color(0.30, 0.75, 0.35, 0.60),
	Color(0.25, 0.60, 0.95, 0.60),
	Color(0.85, 0.40, 0.85, 0.55),
	Color(0.95, 0.75, 0.15, 0.60),
]
const GOLD := Color(1.0, 0.85, 0.3)
const OUTLINE := Color(0.04, 0.16, 0.20)

var level: int = 1
var grids_count: int = 3
var avatar_id: String = "mage"

var _rng := RandomNumberGenerator.new()
var _config: Dictionary = {}
var _grid_index := 0
var _used_words: Array = []
var _data: Dictionary = {}
var _found: Array = []
var _target := 0
var _errors := 0
var _errors_here := 0
var _total_found := 0
var _combo := 0
var _last_praise := ""
var _points := 0  # les étoiles gagnées : 5 par mot trouvé x le combo
var _locked := true
var _alive := true
var _stage_base := Vector2.ZERO

var _stage: Control
var _hud_band: ColorRect
var _left_container: SubViewportContainer
var _left_viewport: SubViewport
var _world: Node3D
var _hero: Node3D
var _hero_player: AnimationPlayer
var _chest: Node3D
var _panel: Panel
var _board: Board

var _counter: Label
var _word_label: Label
var _clue_image: TextureRect
var _speaker: Button
var _progress: HBoxContainer
var _score_label: Label
var _combo_label: Label
var _message: Label


## La mer : dégradé bleu-vert et quelques vagues.
class Sea extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var top := Color(0.13, 0.50, 0.60)
		var bottom := Color(0.07, 0.32, 0.45)
		draw_polygon(
			PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([top, top, bottom, bottom]),
		)
		var wave := Color(1.0, 1.0, 1.0, 0.12)

		for row in 6:
			for column in 9:
				var center := Vector2((float(column) + float(row % 2) * 0.5 + 0.3) * w / 8.5, h * (0.18 + float(row) * 0.15))
				draw_arc(center, 26.0, PI * 1.15, PI * 1.85, 10, wave, 4.0)


## Quelques taches sur le parchemin, pour qu'il ait l'air vieux.
class Stains extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var stain := Color(0.72, 0.52, 0.25, 0.14)
		draw_circle(Vector2(w * 0.10, h * 0.16), 50.0, stain)
		draw_circle(Vector2(w * 0.90, h * 0.30), 38.0, stain)
		draw_circle(Vector2(w * 0.78, h * 0.90), 56.0, stain)
		draw_circle(Vector2(w * 0.18, h * 0.84), 34.0, stain)


## Icône de haut-parleur dessinée par code (pas de police ni d'image à charger).
class SpeakerIcon extends Control:
	func _draw() -> void:
		var c: Vector2 = size / 2.0
		var body := PackedVector2Array([
			c + Vector2(-26.0, -10.0),
			c + Vector2(-14.0, -10.0),
			c + Vector2(4.0, -24.0),
			c + Vector2(4.0, 24.0),
			c + Vector2(-14.0, 10.0),
			c + Vector2(-26.0, 10.0),
		])
		draw_colored_polygon(body, Color.WHITE)
		draw_arc(c + Vector2(4.0, 0.0), 14.0, -0.9, 0.9, 12, Color.WHITE, 4.0)
		draw_arc(c + Vector2(4.0, 0.0), 26.0, -0.9, 0.9, 16, Color.WHITE, 4.0)


## La grille de lettres : dessine les lettres et les mots trouvés, et suit le doigt qui glisse.
class Board extends Control:
	const BoardLogic = preload("res://scripts/logic/wordsearch_logic.gd")

	signal selected(path: Array)

	var enabled := false
	var n := 5
	var cell := 80.0
	var letters: Array = []
	var found: Array = []
	var preview: Array = []
	var preview_color := Color(1.0, 0.62, 0.15, 0.65)
	var hint_cell := Vector2i(-1, -1)

	var _start := Vector2i(-1, -1)
	var _dragging := false
	var _time := 0.0

	func setup(rows: Array, cell_size: float) -> void:
		letters = []

		for row in rows:
			var upper: Array = []

			for letter in row:
				upper.append(String(letter).to_upper())

			letters.append(upper)

		n = letters.size()
		cell = cell_size
		size = Vector2(cell * float(n), cell * float(n))
		found = []
		preview = []
		hint_cell = Vector2i(-1, -1)
		_dragging = false
		queue_redraw()

	func center_of(c: Vector2i) -> Vector2:
		return (Vector2(c) + Vector2(0.5, 0.5)) * cell

	func add_found(cells: Array, color: Color) -> void:
		found.append({"cells": cells, "color": color})
		queue_redraw()

	func show_preview(cells: Array, color: Color) -> void:
		preview = cells
		preview_color = color
		queue_redraw()

	func _process(delta: float) -> void:
		_time += delta

		if hint_cell.x >= 0:
			queue_redraw()

	func _cell_at(point: Vector2, clamp_inside: bool) -> Vector2i:
		var c := Vector2i(floori(point.x / cell), floori(point.y / cell))

		if clamp_inside:
			return Vector2i(clampi(c.x, 0, n - 1), clampi(c.y, 0, n - 1))

		if c.x < 0 or c.y < 0 or c.x >= n or c.y >= n:
			return Vector2i(-1, -1)

		return c

	func _gui_input(event: InputEvent) -> void:
		if not enabled:
			return

		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				var c := _cell_at(event.position, false)

				if c.x >= 0:
					_dragging = true
					_start = c
					show_preview([c], Color(1.0, 0.62, 0.15, 0.65))
			elif _dragging:
				_dragging = false
				var path := preview.duplicate()
				show_preview([], preview_color)

				if path.size() >= 2:
					selected.emit(path)
		elif event is InputEventMouseMotion and _dragging:
			var end := _cell_at(event.position, true)
			show_preview(BoardLogic.snap_path(_start, end, n), Color(1.0, 0.62, 0.15, 0.65))

	func _capsule(cells: Array, color: Color) -> void:
		if cells.is_empty():
			return

		var a := center_of(cells[0])
		var b := center_of(cells[cells.size() - 1])
		var width := cell * 0.78
		draw_line(a, b, color, width)
		draw_circle(a, width / 2.0, color)
		draw_circle(b, width / 2.0, color)

	func _draw() -> void:
		for item in found:
			_capsule(item["cells"], item["color"])

		_capsule(preview, preview_color)

		if hint_cell.x >= 0:
			var pulse := 0.5 + 0.5 * sin(_time * 6.0)
			draw_circle(center_of(hint_cell), cell * (0.40 + 0.08 * pulse), Color(1.0, 0.90, 0.20, 0.75))

		var font := get_theme_default_font()
		var font_size := int(cell * 0.56)
		var ink := Color(0.25, 0.14, 0.06)

		for y in n:
			for x in n:
				var text: String = letters[y][x]
				var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
				var baseline := (float(y) + 0.5) * cell + (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
				draw_string(font, Vector2((float(x) + 0.5) * cell - text_size.x / 2.0, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)


func setup(p_level: int, p_grids: int, p_avatar_id: String) -> void:
	level = p_level
	grids_count = p_grids
	avatar_id = p_avatar_id


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	_rng.randomize()
	_config = Logic.config_for(level)

	var sea := Sea.new()
	add_child(sea)
	sea.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_left_container = SubViewportContainer.new()
	_left_container.stretch = true
	_left_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_left_container)

	_left_viewport = SubViewport.new()
	_left_viewport.own_world_3d = true
	_left_viewport.transparent_bg = true
	_left_viewport.msaa_3d = Viewport.MSAA_2X
	_left_container.add_child(_left_viewport)

	_world = Node3D.new()
	_left_viewport.add_child(_world)

	_hud_band = ColorRect.new()
	_hud_band.color = Color(0.05, 0.20, 0.26)
	_hud_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_band)

	_stage = Control.new()
	_stage.size = Vector2(W, H)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	resized.connect(_fit_stage)

	_build_world()
	_build_hud()
	_build_board()
	_build_hero()
	_build_chest()
	_fit_stage()

	_start_grid()


func _exit_tree() -> void:
	_alive = false
	Speech.cancel()


func _fit_stage() -> void:
	var factor := minf(size.x / W, size.y / H)

	if factor <= 0.0:
		return

	_stage.scale = Vector2(factor, factor)
	_stage_base = (size - Vector2(W, H) * factor) / 2.0
	_stage.position = _stage_base

	# Le bandeau du haut couvre toute la largeur ; l'avatar et le coffre sont en 3D dans la colonne de gauche.
	_hud_band.position = Vector2.ZERO
	_hud_band.size = Vector2(size.x, _stage_base.y + HUD_H * factor)
	_left_container.position = _stage_base + Vector2(0.0, HUD_H) * factor
	_left_container.size = Vector2(BOARD_RECT.position.x, H - HUD_H) * factor


# ---------- Chargement des modèles ----------

## Charge un modèle, le met à la hauteur voulue, pose ses pieds à y = 0 et le centre. Null si le fichier est absent.
func _load_model(path: String, height: float) -> Node3D:
	if not ResourceLoader.exists(path):
		push_warning("Modèle introuvable ou non importé : " + path)
		return null

	var res := load(path)

	if not (res is PackedScene):
		return null

	var inst: Node = res.instantiate()

	if not (inst is Node3D):
		inst.queue_free()
		return null

	var acc: Array = []
	_accumulate_aabb(inst, Transform3D.IDENTITY, acc)

	if acc.is_empty() or (acc[0] as AABB).size.y <= 0.0001:
		inst.queue_free()
		return null

	var box: AABB = acc[0]
	var s := height / box.size.y
	var model := inst as Node3D
	model.scale = Vector3.ONE * s
	model.position = Vector3(
		-(box.position.x + box.size.x / 2.0) * s,
		-box.position.y * s,
		-(box.position.z + box.size.z / 2.0) * s,
	)

	var holder := Node3D.new()
	holder.add_child(model)
	return holder


func _accumulate_aabb(node: Node, xf: Transform3D, acc: Array) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var box: AABB = xf * node.mesh.get_aabb()

		if acc.is_empty():
			acc.append(box)
		else:
			acc[0] = (acc[0] as AABB).merge(box)

	for child in node.get_children():
		if child is Node3D:
			_accumulate_aabb(child, xf * child.transform, acc)


func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node

	for child in node.get_children():
		var found := _find_player(child)

		if found != null:
			return found

	return null


## Copie les animations du pack KayKit_Character_Animations (Rig_Medium) dans le personnage.
func _load_rig_animations(root: Node3D) -> void:
	if root.find_child("Skeleton3D", true, false) == null:
		push_warning("Pas de squelette dans le personnage : animations KayKit ignorées.")
		return

	var target := _find_player(root)

	if target == null:
		target = AnimationPlayer.new()
		target.name = "RigAnimations"
		root.add_child(target)

	var library: AnimationLibrary

	if target.has_animation_library(&""):
		library = target.get_animation_library(&"")
	else:
		library = AnimationLibrary.new()
		target.add_animation_library(&"", library)

	for path in RIG_ANIMATION_FILES:
		if not ResourceLoader.exists(path):
			push_warning("Fichier d'animations introuvable ou non importé : " + path)
			continue

		var scene := load(path)

		if not (scene is PackedScene):
			continue

		var inst: Node = scene.instantiate()
		var source := _find_player(inst)

		if source != null:
			for anim_name in source.get_animation_list():
				if not library.has_animation(anim_name):
					library.add_animation(anim_name, source.get_animation(anim_name))

		inst.queue_free()


## Joue la première animation dont le nom contient l'un des mots (dans l'ordre des mots).
func _play(keywords: Array, loop: bool) -> void:
	if _hero_player == null:
		return

	for keyword in keywords:
		for anim_name in _hero_player.get_animation_list():
			if String(anim_name).to_lower().contains(keyword):
				var animation := _hero_player.get_animation(anim_name)
				animation.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
				_hero_player.play(anim_name, 0.1)
				return


# ---------- Décor 3D (colonne de gauche) ----------

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.95, 0.88)
	env.ambient_light_energy = 0.9

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_world.add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 25.0, 0.0)
	sun.light_energy = 1.1
	_world.add_child(sun)

	var camera := Camera3D.new()
	camera.fov = 35.0
	camera.position = Vector3(0.0, 1.4, 5.4)
	camera.rotation_degrees = Vector3(-5.0, 0.0, 0.0)
	_world.add_child(camera)
	camera.current = true

	# Un petit îlot de sable sous l'avatar et le coffre.
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.5
	mesh.bottom_radius = 1.6
	mesh.height = 0.1
	var sand := StandardMaterial3D.new()
	sand.albedo_color = Color(0.88, 0.78, 0.52)
	mesh.material = sand

	var island := MeshInstance3D.new()
	island.mesh = mesh
	island.position = Vector3(0.0, -0.05, 0.2)
	_world.add_child(island)


func _build_hero() -> void:
	var avatar: Dictionary = Avatars.get_avatar(avatar_id)
	var path: String = avatar.get("model", HERO_MODEL)
	var model := _load_model(path, HERO_HEIGHT)

	if model == null and path != HERO_MODEL:
		model = _load_model(HERO_MODEL, HERO_HEIGHT)

	if model == null:
		return

	Outfit.apply(model)

	# Les personnages KayKit (rig « medium ») reçoivent les animations du pack ; les pirates ont les leurs.
	if avatar.get("rig", "medium") == "medium" and model.get_child_count() > 0:
		_load_rig_animations(model.get_child(0) as Node3D)

	model.position = HERO_POS
	model.rotation.y = HERO_YAW
	_world.add_child(model)
	_hero = model
	_hero_player = _find_player(model)
	_play(ANIM_IDLE, true)


func _build_chest() -> void:
	_chest = _load_model(CHEST_CLOSED, CHEST_HEIGHT)

	if _chest == null:
		return

	_chest.position = CHEST_POS
	_chest.rotation.y = CHEST_YAW
	_world.add_child(_chest)


## Le coffre fait un petit bond à chaque mot trouvé.
func _chest_hop() -> void:
	if not is_instance_valid(_chest):
		return

	var tween := create_tween()
	tween.tween_property(_chest, "scale", Vector3.ONE * 1.15, 0.12)
	tween.tween_property(_chest, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## À la fin de la partie : le coffre s'ouvre (coffre plein d'or) dans une gerbe d'étincelles.
func _open_chest() -> void:
	var gold := _load_model(CHEST_GOLD, CHEST_HEIGHT)

	if gold != null:
		if is_instance_valid(_chest):
			_chest.queue_free()

		gold.position = CHEST_POS
		gold.rotation.y = CHEST_YAW
		gold.scale = Vector3.ONE * 0.7
		_world.add_child(gold)
		_chest = gold

		var pop := create_tween()
		pop.tween_property(gold, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	_sparks(CHEST_POS + Vector3(0.0, 0.6, 0.0), 40, 0.07)


## Gerbe d'étincelles dorées (particules CPU : légères et compatibles avec toutes les tablettes).
func _sparks(pos: Vector3, count: int, size_value: float) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = size_value
	mesh.height = size_value * 2.0

	var mat := StandardMaterial3D.new()
	mat.albedo_color = GOLD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat

	var particles := CPUParticles3D.new()
	particles.mesh = mesh
	particles.amount = count
	particles.lifetime = 0.8
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = Vector3.UP
	particles.spread = 70.0
	particles.initial_velocity_min = 2.0
	particles.initial_velocity_max = 4.5
	particles.gravity = Vector3(0.0, -9.0, 0.0)
	particles.position = pos
	_world.add_child(particles)
	particles.emitting = true

	get_tree().create_timer(1.6).timeout.connect(particles.queue_free)


# ---------- Interface 2D ----------

func _outline(label: Label, outline_size: int = 8) -> void:
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", outline_size)


func _build_hud() -> void:
	_counter = Ui.label("", 22, Color.html("d9f4f0"), HORIZONTAL_ALIGNMENT_LEFT)
	_counter.position = Vector2(16.0, 72.0)
	_counter.size = Vector2(300.0, 32.0)
	_stage.add_child(_counter)

	_clue_image = TextureRect.new()
	_clue_image.size = Vector2(100.0, 100.0)
	_clue_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clue_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_clue_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_stage.add_child(_clue_image)

	_word_label = Ui.label("", 64, Color.WHITE)
	_word_label.size = Vector2(380.0, 84.0)
	_outline(_word_label, 10)
	_stage.add_child(_word_label)

	_speaker = Ui.button("", 30, Ui.ORANGE)
	_speaker.custom_minimum_size = Vector2(92.0, 72.0)
	_speaker.size = Vector2(92.0, 72.0)

	var icon := SpeakerIcon.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker.add_child(icon)
	_speaker.pressed.connect(func() -> void:
		if not _data.is_empty():
			_say_target()
	)
	_stage.add_child(_speaker)

	_progress = HBoxContainer.new()
	_progress.add_theme_constant_override("separation", 8)
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_progress)

	var score_star := StarView.new()
	score_star.filled = true
	score_star.position = Vector2(1090.0, 16.0)
	score_star.size = Vector2(48.0, 48.0)
	score_star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(score_star)

	_score_label = Ui.label("0", 44, Ui.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	_score_label.position = Vector2(1146.0, 10.0)
	_score_label.size = Vector2(130.0, 60.0)
	_outline(_score_label, 8)
	_stage.add_child(_score_label)

	_combo_label = Ui.label("", 30, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_combo_label.position = Vector2(960.0, 70.0)
	_combo_label.size = Vector2(290.0, 44.0)
	_outline(_combo_label, 8)
	_stage.add_child(_combo_label)

	_message = Ui.label("", 30, Color.WHITE)
	_message.position = Vector2(20.0, 640.0)
	_message.size = Vector2(400.0, 60.0)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_outline(_message, 8)
	_stage.add_child(_message)


func _build_board() -> void:
	_panel = Panel.new()
	_panel.position = BOARD_RECT.position
	_panel.size = BOARD_RECT.size
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", Ui.flat(Color(0.96, 0.88, 0.68), 40, 10, Color(0.55, 0.36, 0.17), true))
	_stage.add_child(_panel)

	var stains := Stains.new()
	stains.position = BOARD_RECT.position
	stains.size = BOARD_RECT.size
	_stage.add_child(stains)

	_board = Board.new()
	_board.selected.connect(_on_selected)
	_stage.add_child(_board)


func _update_score() -> void:
	_score_label.text = str(_points)

	if _combo >= 2:
		_combo_label.text = "Combo x%d" % Score.multiplier(_combo)
	else:
		_combo_label.text = ""


func _popup(pos: Vector2, gained: int) -> void:
	var label := Ui.label("+%d" % gained, 64, GOLD)
	label.size = Vector2(200.0, 80.0)
	label.position = pos - Vector2(100.0, 40.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outline(label, 10)
	_stage.add_child(label)

	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 90.0, 0.9)
	tween.tween_property(label, "modulate:a", 0.0, 0.5).set_delay(0.4)
	tween.finished.connect(label.queue_free)


## L'indice du mot à chercher : le mot écrit et/ou son image, selon le niveau. Si l'image manque, le mot s'écrit.
func _refresh_clue() -> void:
	var word: String = _data["words"][_target]["word"]
	var image_path := IMAGE_PATH % word
	var has_image := ResourceLoader.exists(image_path)
	var show_image: bool = bool(_config["show_image"]) and has_image
	var show_word: bool = bool(_config["show_word"]) or not show_image

	_word_label.text = word.to_upper()
	_word_label.visible = show_word
	_clue_image.texture = load(image_path) as Texture2D if show_image else null
	_clue_image.visible = show_image

	# Mise en page centrée : image (100) + mot (380) + haut-parleur (92), avec 15 de marge entre eux.
	var total := 92.0

	if show_image:
		total += 100.0 + 15.0

	if show_word:
		total += 380.0 + 15.0

	var x := W / 2.0 - total / 2.0

	if show_image:
		_clue_image.position = Vector2(x, 12.0)
		x += 115.0

	if show_word:
		_word_label.position = Vector2(x, 16.0)
		x += 395.0

	_speaker.position = Vector2(x, 24.0)


func _refresh_progress() -> void:
	for child in _progress.get_children():
		_progress.remove_child(child)
		child.queue_free()

	for i in _found.size():
		var star := StarView.new()
		star.filled = bool(_found[i])
		star.custom_minimum_size = Vector2(30.0, 30.0)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_progress.add_child(star)

	_progress.position = Vector2(W / 2.0 - float(_found.size()) * 19.0, 94.0)


# ---------- Déroulement ----------

func _start_grid() -> void:
	_locked = true
	_board.enabled = false
	_data = Logic.build(level, _used_words, _rng)
	_found = []
	_target = 0
	_errors_here = 0

	for item in _data["words"]:
		_used_words.append(item["word"])
		_found.append(false)

	var grid_size: int = _data["size"]
	var inner := BOARD_RECT.size - Vector2(BOARD_MARGIN, BOARD_MARGIN) * 2.0
	var cell := floorf(minf(inner.x, inner.y) / float(grid_size))
	_board.setup(_data["rows"], cell)
	_board.position = BOARD_RECT.position + (BOARD_RECT.size - _board.size) / 2.0

	_counter.text = "Grille %d sur %d" % [_grid_index + 1, grids_count]
	_message.text = ""
	_refresh_clue()
	_refresh_progress()
	_play(ANIM_IDLE, true)

	await get_tree().create_timer(0.6).timeout

	if not _alive:
		return

	# La toute première grille : la consigne est dite une seule fois.
	if _grid_index == 0:
		await Speech.speak(VOICE_INTRO)

		if not _alive:
			return

		await Speech.speak(VOICE_DRAG)

		if not _alive:
			return

		await get_tree().create_timer(VOICE_PAUSE).timeout

		if not _alive:
			return

	await _say_target()

	if not _alive:
		return

	_message.text = TOUCH_MESSAGE
	_board.enabled = true
	_locked = false


func _say_target() -> void:
	var item: Dictionary = _data["words"][_target]
	var word: String = item["word"]
	# « spoken » ne sert qu'à la synthèse vocale : l'enregistrement MP3, lui, porte le nom du mot.
	var spoken: String = word if Speech.has_recording(word) else String(item.get("spoken", word))
	await Speech.speak(spoken)


func _on_selected(path: Array) -> void:
	if _locked or _data.is_empty():
		return

	var index := Logic.match_word(_data["words"], path)

	# Un mot déjà trouvé qu'on retouche : ni erreur ni point.
	if index >= 0 and bool(_found[index]):
		return

	if index < 0:
		_on_wrong(path)
	else:
		_on_found(index)


func _on_wrong(path: Array) -> void:
	_locked = true
	_board.enabled = false
	_errors += 1
	_errors_here += 1
	_combo = 0
	_update_score()
	_board.show_preview(path, WRONG_COLOR)
	_message.text = "Essaie encore !"
	Speech.speak(VOICE_RETRY)

	await get_tree().create_timer(0.6).timeout

	if not _alive:
		return

	_board.show_preview([], SELECT_COLOR)

	# Après quelques erreurs, la première lettre du mot cherché se met à briller.
	if _errors_here >= Logic.HELP_AFTER_ERRORS:
		var cells: Array = _data["words"][_target]["cells"]
		_board.hint_cell = cells[0]

	_message.text = TOUCH_MESSAGE
	_board.enabled = true
	_locked = false

## Une félicitation au hasard, jamais la même deux fois de suite. Seules les phrases déjà enregistrées
## sont proposées (sinon la synthèse vocale parlerait avec une autre voix) ; à défaut, la première.
func _praise() -> String:
	var choices: Array = []

	for line in PRAISE_LINES:
		if line != _last_praise and Speech.has_recording(line):
			choices.append(line)

	if choices.is_empty():
		_last_praise = PRAISE_LINES[0]
	else:
		_last_praise = choices[_rng.randi_range(0, choices.size() - 1)]

	return _last_praise
	
func _on_found(index: int) -> void:
	_locked = true
	_board.enabled = false
	_found[index] = true
	_total_found += 1
	_combo += 1

	var gained := Score.answer_points(_combo)
	_points += gained
	_update_score()

	var cells: Array = _data["words"][index]["cells"]
	_board.add_found(cells, FOUND_COLORS[index % FOUND_COLORS.size()])
	_board.hint_cell = Vector2i(-1, -1)
	_board.show_preview([], SELECT_COLOR)
	_errors_here = 0
	_popup(_stage_point(cells[cells.size() - 1]), gained)
	_play(ANIM_CHEER, false)
	_chest_hop()
	_refresh_progress()
	_message.text = "Bravo !"

	await Speech.speak(_praise())

	if not _alive:
		return

	await get_tree().create_timer(0.3).timeout

	if not _alive:
		return

	if not _found.has(false):
		await _finish_grid()
		return

	# Le mot cherché passe au premier mot pas encore trouvé (l'enfant a pu trouver un autre mot de la grille).
	if bool(_found[_target]):
		_target = _found.find(false)

	_refresh_clue()
	_play(ANIM_IDLE, true)
	await _say_target()

	if not _alive:
		return

	_message.text = TOUCH_MESSAGE
	_board.enabled = true
	_locked = false


## Position d'une case de la grille dans la scène 2D (pour faire monter le « +N »).
func _stage_point(cell: Vector2i) -> Vector2:
	return _board.position + _board.center_of(cell)


func _finish_grid() -> void:
	_message.text = "Grille terminée !"

	await get_tree().create_timer(1.0).timeout

	if not _alive:
		return

	_grid_index += 1

	if _grid_index >= grids_count:
		await _finish_game()
	else:
		await _start_grid()


func _finish_game() -> void:
	_message.text = "Tu as trouvé le trésor !"
	_open_chest()
	_play(ANIM_CHEER, false)
	Speech.speak(VOICE_TREASURE)

	await get_tree().create_timer(2.4).timeout

	if not _alive:
		return

	finished.emit({
		"stars": Logic.stars_from_errors(_errors),
		"accuracy": Logic.accuracy_from(_total_found, _errors),
	})
