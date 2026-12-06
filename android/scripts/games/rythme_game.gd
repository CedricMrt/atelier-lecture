extends Control
## « Course au rythme » : l'avatar court derrière le buggy sur une route qui défile.
## L'enfant écoute le mot (ou la phrase au niveau 3) sans jamais le voir écrit en consigne,
## puis saute (en inclinant la tablette ou avec le bouton tactile) pour attraper la bonne bulle.
## La logique (mots, phrases, vagues, score, filtre d'inclinaison) est dans logic/rythme_logic.gd.

signal finished(result: Dictionary)

const Ui = preload("res://scripts/ui/ui.gd")
const StarView = preload("res://scripts/ui/star_view.gd")
const Logic = preload("res://scripts/logic/rythme_logic.gd")
const Score = preload("res://scripts/logic/score_rules.gd")
const Avatars = preload("res://scripts/data/avatars.gd")
const Outfit = preload("res://scripts/logic/avatar_outfit.gd")

const W := 1280.0
const H := 720.0

## Hauteur des pieds de l'avatar et des roues du buggy, en pixels (référence 1280 × 720).
## La bande de terre du décor course_decor.png occupe y = 580 à 660 : on pose tout au milieu.
const ROAD_Y := 620.0
const AVATAR_X := 180.0
const BUGGY_X := 550.0
const LANE_LOW_OFFSET := 72.0
const LANE_HIGH_OFFSET := 232.0
const JUMP_HEIGHT := 185.0
const JUMP_DURATION := 0.72
## Écart entre deux bulles : plus grand que la zone touchée pendant un saut, pour qu'un saut n'en attrape qu'une.
const SLOT_SPACING := 340.0
## Pause entre la phrase et le mot à attraper (niveau 3), en secondes.
const SPEECH_PAUSE := 0.6

## Musique de fond : un morceau par niveau (assets/voix/rythme_music_1.mp3, _2, _3), en boucle.
const MUSIC_PATH := "res://assets/voix/rythme_music_%d.mp3"
## Volumes en décibels : la musique reste discrète, et elle baisse encore quand une voix parle.
const MUSIC_DB := -15.0
const MUSIC_DUCK_DB := -28.0
const MUSIC_SILENT_DB := -60.0
const MUSIC_FADE := 0.35

const DECOR_PATH := "res://assets/images/course_decor.png"
const BUGGY_PATH := "res://assets/buggy/Mini_Dune_Buggy.glb"
const CHEST_CLOSED_PATH := "res://assets/Pirate Kit - Nov 2023/glTF/Prop_Chest_Closed.gltf"
const CHEST_GOLD_PATH := "res://assets/Pirate Kit - Nov 2023/glTF/Prop_Chest_Gold.gltf"
## Bonne bulle : correct.mp3 ; s'il n'est pas (encore) dans assets/voix, on garde zap_good.mp3.
const SFX_GOOD_PATH := "res://assets/voix/correct.mp3"
const SFX_GOOD_FALLBACK_PATH := "res://assets/voix/zap_good.mp3"
const SFX_ERROR_PATH := "res://assets/voix/erreur_volcan.mp3"
const SFX_JUMP_PATH := "res://assets/voix/jump.mp3"

const WHEEL_NODES := ["node_id60", "node_id67", "node_id53", "node_id72"]
const BUGGY_LENGTH := 2.35
const BUGGY_YAW := PI / 2.0 - 0.35
const CHEST_HEIGHT := 0.75
const CHEST_LOCAL_POS := Vector3(0.0, 0.50, -1.18)
const CHEST_LOCAL_YAW := PI

const HERO_MODEL := "res://assets/KayKit_Adventurers_2.0_FREE/Characters/gltf/Mage.glb"
const RIG_ANIMS := "res://assets/KayKit_Character_Animations_1.1/Animations/gltf/Rig_Medium/"
const RIG_ANIMATION_FILES := [
	RIG_ANIMS + "Rig_Medium_General.glb",
	RIG_ANIMS + "Rig_Medium_MovementBasic.glb",
	RIG_ANIMS + "Rig_Medium_Simulation.glb",
]
const ANIM_RUN := ["running_a", "running", "run", "walk"]
const ANIM_JUMP := ["jump_full_short", "jump_full_long", "jump_start", "jump"]
const ANIM_IDLE := ["idle_a", "idle"]
const ANIM_CHEER := ["cheer", "wave"]
const AVATAR_HEIGHT := 1.48
const AVATAR_YAW := PI / 2.0 - 0.25
const CAMERA_SIZE := 7.2

const VOICE_INTRO_WORDS := "Écoute bien le mot et saute pour attraper la bonne bulle."
const VOICE_INTRO_SENTENCES := "Écoute la phrase et attrape les mots dans l'ordre."
const PRAISE_LINES := [
	"Bravo ! Tu as trouvé !",
	"Super, tu l'as trouvé !",
	"Bien joué !",
	"Excellent !",
	"Génial, c'est ça !",
	"Oui, c'est le bon mot !",
	"Formidable !",
]

const GOLD := Color(1.0, 0.85, 0.30)
const OUTLINE := Color(0.06, 0.14, 0.24)

var level: int = 1
var rounds_count: int = 8
var avatar_id: String = "mage"

var _rng := RandomNumberGenerator.new()
var _config: Dictionary = {}
var _rounds: Array = []
var _round_index := 0
var _current: Dictionary = {}
var _score_state: Dictionary = Logic.initial_score_state()
var _points := 0
var _last_praise := ""
var _last_sentence_id := -1

var _alive := true
var _running := false
var _finishing := false
var _wave_active := false
var _waiting_next_wave := false
var _resolving_catch := false
var _scroll_speed := 0.0
var _jump_elapsed := -1.0
var _tilt_state: Dictionary = Logic.tilt_initial_state()

var _decor: ScrollingDecor
var _bubbles: BubbleLayer
var _hud_stage: Control
var _container: SubViewportContainer
var _viewport: SubViewport
var _world3d: Node3D
var _buggy: Node3D
var _chest: Node3D
var _avatar: Node3D
var _avatar_player: AnimationPlayer
var _wheels: Array = []
var _wheel_radius := 0.3
var _loading_buggy := false

var _counter: Label
var _speaker: Button
var _score_label: Label
var _combo_label: Label
var _jump_button: Button
var _sfx_player: AudioStreamPlayer
var _sfx_good: AudioStream
var _sfx_error: AudioStream
var _sfx_jump: AudioStream
var _music_player: AudioStreamPlayer
var _music_tween: Tween
var _speaking := 0  # nombre de voix en cours : la musique ne remonte que quand il n'y en a plus


## Décor défilant sans raccord : alterne l'image normale et son reflet horizontal.
class ScrollingDecor extends Control:
	var texture: Texture2D
	var offset_px := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(W, H)

	func advance(dx: float) -> void:
		if texture == null:
			return

		var tile_w := _tile_width()
		if tile_w <= 1.0:
			return

		offset_px = fposmod(offset_px + dx, tile_w * 2.0)
		queue_redraw()

	func _tile_width() -> float:
		if texture == null or texture.get_height() <= 0:
			return W

		return maxf(W, H * float(texture.get_width()) / float(texture.get_height()))

	func _draw() -> void:
		if texture == null:
			draw_rect(Rect2(0.0, 0.0, W, H), Color(0.45, 0.78, 0.96))
			draw_rect(Rect2(0.0, ROAD_Y, W, H - ROAD_Y), Color(0.38, 0.30, 0.24))
			return

		var tile_w := _tile_width()
		var period := tile_w * 2.0
		var start_x := -fposmod(offset_px, period)
		var idx := 0

		while start_x < W + tile_w:
			if idx % 2 == 0:
				draw_texture_rect(texture, Rect2(start_x, 0.0, tile_w, H), false)
			else:
				draw_set_transform(Vector2(start_x + tile_w, 0.0), 0.0, Vector2(-1.0, 1.0))
				draw_texture_rect(texture, Rect2(0.0, 0.0, tile_w, H), false)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

			start_x += tile_w
			idx += 1


## Icône de haut-parleur dessinée par code.
class SpeakerIcon extends Control:
	func _draw() -> void:
		var c: Vector2 = size / 2.0
		var body := PackedVector2Array([
			c + Vector2(-24.0, -9.0),
			c + Vector2(-12.0, -9.0),
			c + Vector2(4.0, -22.0),
			c + Vector2(4.0, 22.0),
			c + Vector2(-12.0, 9.0),
			c + Vector2(-24.0, 9.0),
		])
		draw_colored_polygon(body, Color.WHITE)
		draw_arc(c + Vector2(4.0, 0.0), 13.0, -0.9, 0.9, 12, Color.WHITE, 4.0)
		draw_arc(c + Vector2(4.0, 0.0), 23.0, -0.9, 0.9, 16, Color.WHITE, 4.0)


## Flèche vers le haut pour le bouton de saut tactile.
class JumpIcon extends Control:
	func _draw() -> void:
		var c: Vector2 = size / 2.0
		var arrow := PackedVector2Array([
			c + Vector2(0.0, -20.0),
			c + Vector2(20.0, 2.0),
			c + Vector2(8.0, 2.0),
			c + Vector2(8.0, 20.0),
			c + Vector2(-8.0, 20.0),
			c + Vector2(-8.0, 2.0),
			c + Vector2(-20.0, 2.0),
		])
		draw_colored_polygon(arrow, Color.WHITE)


## Couche 2D : bulles de mots, particules d'éclatement et étoiles volantes vers le coffre.
class BubbleLayer extends Control:
	var bubbles: Array = []
	var particles: Array = []
	var flying_stars: Array = []
	var hint_text := ""
	var font: Font
	var _time := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(W, H)

	func clear_bubbles() -> void:
		bubbles.clear()
		queue_redraw()

	func spawn_burst(pos: Vector2, color: Color, count: int = 16) -> void:
		for i in count:
			var angle := randf_range(0.0, TAU)
			var speed := randf_range(90.0, 280.0)
			particles.append({
				"pos": pos,
				"vel": Vector2(cos(angle), sin(angle)) * speed,
				"color": color,
				"life": randf_range(0.35, 0.65),
				"max": 0.65,
				"size": randf_range(4.0, 10.0),
			})
		queue_redraw()

	func add_flying_star(from_pos: Vector2, to_pos: Vector2, on_arrived: Callable) -> void:
		flying_stars.append({
			"from": from_pos,
			"to": to_pos,
			"t": 0.0,
			"duration": 0.55,
			"callback": on_arrived,
		})
		queue_redraw()

	func step(delta: float, speed: float) -> void:
		_time += delta

		for b in bubbles:
			if bool(b["active"]):
				b["x"] = float(b["x"]) - speed * delta
				b["bob"] = sin(_time * 3.8 + float(b["phase"])) * 6.0
			else:
				b["fade"] = maxf(0.0, float(b["fade"]) - delta * 4.5)

		for i in range(bubbles.size() - 1, -1, -1):
			var b: Dictionary = bubbles[i]
			if not bool(b["active"]) and float(b["fade"]) <= 0.0:
				bubbles.remove_at(i)

		for i in range(particles.size() - 1, -1, -1):
			var p: Dictionary = particles[i]
			p["life"] = float(p["life"]) - delta
			if float(p["life"]) <= 0.0:
				particles.remove_at(i)
			else:
				p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
				p["vel"] = (p["vel"] as Vector2) * 0.94 + Vector2(0.0, 320.0) * delta

		for i in range(flying_stars.size() - 1, -1, -1):
			var s: Dictionary = flying_stars[i]
			s["t"] = float(s["t"]) + delta / float(s["duration"])
			if float(s["t"]) >= 1.0:
				var cb: Callable = s["callback"]
				flying_stars.remove_at(i)
				if cb.is_valid():
					cb.call()

		if not bubbles.is_empty() or not particles.is_empty() or not flying_stars.is_empty():
			queue_redraw()

	func _draw() -> void:
		var use_font := font if font != null else ThemeDB.fallback_font

		for b in bubbles:
			var alpha := float(b.get("fade", 1.0))
			var text := String(b["text"])
			var center := Vector2(float(b["x"]), float(b["base_y"]) + float(b.get("bob", 0.0)))
			var radius := Vector2(maxf(82.0, float(text.length()) * 16.0 + 38.0), 46.0)
			var rect := Rect2(center - radius, radius * 2.0)

			var is_hint := not hint_text.is_empty() and text == hint_text and bool(b["active"])
			if is_hint:
				var pulse := 0.55 + 0.45 * sin(_time * 8.0)
				draw_rect(rect.grow(10.0), Color(1.0, 0.88, 0.25, 0.55 * pulse * alpha), true)

			var fill := Color(0.95, 0.98, 1.0, 0.92 * alpha) if not is_hint else Color(1.0, 0.96, 0.72, 0.96 * alpha)
			var border := Color(0.20, 0.58, 0.92, alpha) if not is_hint else Color(1.0, 0.72, 0.12, alpha)

			var style := StyleBoxFlat.new()
			style.bg_color = fill
			style.border_color = border
			style.set_border_width_all(5)
			style.set_corner_radius_all(44)
			draw_style_box(style, rect)

			# Reflet brillant en haut à gauche de la bulle.
			draw_circle(center + Vector2(-radius.x * 0.48, -radius.y * 0.40), 9.0, Color(1.0, 1.0, 1.0, 0.75 * alpha))

			var font_size := 34
			var text_size := use_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			var ascent := use_font.get_ascent(font_size)
			var descent := use_font.get_descent(font_size)
			var text_pos := Vector2(center.x - text_size.x * 0.5, center.y + (ascent - descent) * 0.5)
			draw_string_outline(use_font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0.08, 0.18, 0.32, 0.9 * alpha))
			draw_string(use_font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.08, 0.18, 0.34, alpha))

		for p in particles:
			var a := clampf(float(p["life"]) / float(p["max"]), 0.0, 1.0)
			var c: Color = p["color"]
			c.a *= a
			draw_circle(p["pos"], float(p["size"]) * (0.4 + 0.6 * a), c)

		for s in flying_stars:
			var t := clampf(float(s["t"]), 0.0, 1.0)
			var from_p: Vector2 = s["from"]
			var to_p: Vector2 = s["to"]
			var mid := (from_p + to_p) * 0.5 + Vector2(0.0, -130.0)
			var pos := from_p.lerp(mid, t).lerp(mid.lerp(to_p, t), t)
			_draw_star(pos, 22.0 + sin(t * PI) * 8.0)

	func _draw_star(center: Vector2, r: float) -> void:
		var pts := PackedVector2Array()
		var inner := r * 0.45
		for i in 10:
			var a := -PI / 2.0 + float(i) * PI / 5.0
			var rad := r if i % 2 == 0 else inner
			pts.append(center + Vector2(cos(a), sin(a)) * rad)
		draw_colored_polygon(pts, GOLD)


func setup(p_level: int, p_rounds: int, p_avatar_id: String = "mage") -> void:
	level = clampi(p_level, 1, Logic.MAX_LEVEL)
	rounds_count = p_rounds
	avatar_id = p_avatar_id


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.randomize()
	_config = Logic.config_for(level)
	var planned := rounds_count if rounds_count > 0 else Logic.default_rounds_for(level)
	_rounds = Logic.make_rounds(level, planned, _rng)
	_scroll_speed = float(_config["speed"])

	_decor = ScrollingDecor.new()
	if ResourceLoader.exists(DECOR_PATH):
		_decor.texture = load(DECOR_PATH) as Texture2D
	add_child(_decor)

	_build_world3d()

	_bubbles = BubbleLayer.new()
	_bubbles.font = get_theme_default_font()
	add_child(_bubbles)

	_hud_stage = Control.new()
	_hud_stage.size = Vector2(W, H)
	_hud_stage.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_hud_stage)

	_build_hud()
	_load_sfx()
	_load_music()
	_request_buggy()
	_build_running_avatar()

	resized.connect(_fit)
	_fit()
	_start_game()


func _exit_tree() -> void:
	_alive = false


func _fit() -> void:
	if _decor == null or _hud_stage == null or _container == null:
		return

	var factor := minf(size.x / W, size.y / H)
	if factor <= 0.0:
		return

	var base := (size - Vector2(W, H) * factor) / 2.0

	for layer in [_decor, _bubbles, _hud_stage]:
		layer.scale = Vector2(factor, factor)
		layer.position = base

	_container.position = base
	_container.size = Vector2(W, H) * factor


# ---------- Monde 3D (avatar qui court à gauche + buggy et coffre devant lui) ----------

func _px_to_world(px: Vector2) -> Vector3:
	return Vector3((px.x - W * 0.5) / 100.0, (H * 0.5 - px.y) / 100.0, 0.0)


func _world_to_px(pos: Vector3) -> Vector2:
	return Vector2(W * 0.5 + pos.x * 100.0, H * 0.5 - pos.y * 100.0)


func _build_world3d() -> void:
	_container = SubViewportContainer.new()
	_container.stretch = true
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_container)

	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	_container.add_child(_viewport)

	_world3d = Node3D.new()
	_viewport.add_child(_world3d)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.97, 0.92)
	env.ambient_light_energy = 0.95

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_world3d.add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36.0, -28.0, 0.0)
	sun.light_energy = 1.25
	_world3d.add_child(sun)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = CAMERA_SIZE
	camera.position = Vector3(0.0, 0.0, 12.0)
	_world3d.add_child(camera)
	camera.current = true


func _request_buggy() -> void:
	if not ResourceLoader.exists(BUGGY_PATH):
		_build_fallback_buggy()
		return

	ResourceLoader.load_threaded_request(BUGGY_PATH)
	_loading_buggy = true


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


func _world_aabb(node: Node, acc: Array) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var box: AABB = node.global_transform * node.mesh.get_aabb()
		if acc.is_empty():
			acc.append(box)
		else:
			acc[0] = (acc[0] as AABB).merge(box)

	for child in node.get_children():
		_world_aabb(child, acc)


func _load_by_height(path: String, height: float) -> Node3D:
	if not ResourceLoader.exists(path):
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
	if acc.is_empty():
		inst.queue_free()
		return null

	var box: AABB = acc[0]
	if box.size.y <= 0.0001:
		inst.queue_free()
		return null

	var s := height / box.size.y
	var model := inst as Node3D
	model.scale = Vector3.ONE * s
	model.position = Vector3(
		-(box.position.x + box.size.x * 0.5) * s,
		-box.position.y * s,
		-(box.position.z + box.size.z * 0.5) * s,
	)

	var holder := Node3D.new()
	holder.add_child(model)
	return holder


func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node

	for child in node.get_children():
		var found := _find_player(child)
		if found != null:
			return found

	return null


func _load_rig_animations(root: Node3D) -> void:
	if root.find_child("Skeleton3D", true, false) == null:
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


func _play_avatar(keywords: Array, loop: bool, fit_time: float = 0.0) -> void:
	if _avatar_player == null:
		return

	for keyword in keywords:
		for anim_name in _avatar_player.get_animation_list():
			if String(anim_name).to_lower().contains(keyword):
				var animation := _avatar_player.get_animation(anim_name)
				animation.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
				var anim_speed := 1.0
				if fit_time > 0.0 and animation.length > 0.01:
					anim_speed = animation.length / fit_time
				_avatar_player.play(anim_name, 0.1, anim_speed)
				return


func _build_running_avatar() -> void:
	var avatar: Dictionary = Avatars.get_avatar(avatar_id)
	var path: String = avatar.get("model", HERO_MODEL)
	var model := _load_by_height(path, AVATAR_HEIGHT)

	if model == null and path != HERO_MODEL:
		model = _load_by_height(HERO_MODEL, AVATAR_HEIGHT)

	if model == null:
		return

	Outfit.apply(model)

	if avatar.get("rig", "medium") == "medium" and model.get_child_count() > 0:
		_load_rig_animations(model.get_child(0) as Node3D)

	model.position = _px_to_world(Vector2(AVATAR_X, ROAD_Y))
	model.rotation.y = AVATAR_YAW
	_world3d.add_child(model)
	_avatar = model
	_avatar_player = _find_player(model)
	_play_avatar(ANIM_RUN, true)


func _build_buggy(scene: PackedScene) -> void:
	var inst := scene.instantiate()
	if not (inst is Node3D):
		inst.queue_free()
		_build_fallback_buggy()
		return

	var model := inst as Node3D
	var acc: Array = []
	_accumulate_aabb(model, Transform3D.IDENTITY, acc)
	if acc.is_empty():
		model.queue_free()
		_build_fallback_buggy()
		return

	var box: AABB = acc[0]
	var extent := maxf(box.size.x, maxf(box.size.y, box.size.z))
	var factor := BUGGY_LENGTH / maxf(extent, 0.0001)
	model.scale = Vector3.ONE * factor
	model.position = Vector3(
		-(box.position.x + box.size.x * 0.5) * factor,
		-box.position.y * factor,
		-(box.position.z + box.size.z * 0.5) * factor,
	)

	var holder := Node3D.new()
	holder.add_child(model)
	holder.position = _px_to_world(Vector2(BUGGY_X, ROAD_Y))
	_world3d.add_child(holder)
	_buggy = holder

	_prepare_wheels(model)
	_measure_wheel_radius()
	holder.rotation.y = BUGGY_YAW
	_measure_wheel_signs()
	_attach_chest(holder)


func _prepare_wheels(model: Node3D) -> void:
	_wheels.clear()

	for node_name in WHEEL_NODES:
		var wheel := model.find_child(node_name, true, false) as Node3D
		if wheel == null:
			continue

		var acc: Array = []
		_accumulate_aabb(wheel, Transform3D.IDENTITY, acc)
		var parent := wheel.get_parent() as Node3D
		if acc.is_empty() or parent == null:
			continue

		var local_box: AABB = acc[0]
		var wheel_transform := wheel.transform
		var center := wheel_transform * local_box.get_center()
		var dims: Array = [local_box.size.x, local_box.size.y, local_box.size.z]
		var axle := 0
		for k in 3:
			if float(dims[k]) < float(dims[axle]):
				axle = k

		var axis_local := Vector3.ZERO
		axis_local[axle] = 1.0

		var pivot := Node3D.new()
		pivot.position = center
		parent.add_child(pivot)
		parent.remove_child(wheel)
		pivot.add_child(wheel)
		wheel.transform = Transform3D(Basis.IDENTITY, -center) * wheel_transform

		_wheels.append({
			"node": wheel,
			"pivot": pivot,
			"parent": parent,
			"axis": (wheel_transform.basis * axis_local).normalized(),
			"angle": 0.0,
			"sign": 1.0,
		})


func _measure_wheel_radius() -> void:
	var total := 0.0
	var count := 0

	for wheel in _wheels:
		var acc: Array = []
		_world_aabb(wheel["node"], acc)
		if acc.is_empty():
			continue
		var box: AABB = acc[0]
		var dims: Array = [box.size.x, box.size.y, box.size.z]
		dims.sort()
		total += (float(dims[1]) + float(dims[2])) * 0.25
		count += 1

	if count > 0:
		_wheel_radius = maxf(total / float(count), 0.05)


func _measure_wheel_signs() -> void:
	for wheel in _wheels:
		var parent: Node3D = wheel["parent"]
		var axis_world: Vector3 = (parent.global_transform.basis * (wheel["axis"] as Vector3)).normalized()
		wheel["sign"] = -1.0 if axis_world.z > 0.0 else 1.0


func _build_fallback_buggy() -> void:
	if _buggy != null:
		return

	var holder := Node3D.new()
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.2, 0.5, 1.0)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.85, 0.30, 0.15)
	box.material = paint
	body.mesh = box
	body.position = Vector3(0.0, 0.55, 0.0)
	holder.add_child(body)

	_wheels.clear()
	for sx in [-0.75, 0.75]:
		for sz in [-0.55, 0.55]:
			var pivot := Node3D.new()
			pivot.position = Vector3(sx, 0.3, sz)
			holder.add_child(pivot)
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.3
			cylinder.bottom_radius = 0.3
			cylinder.height = 0.2
			wheel.mesh = cylinder
			wheel.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			pivot.add_child(wheel)
			_wheels.append({"node": wheel, "pivot": pivot, "parent": holder, "axis": Vector3(0.0, 0.0, 1.0), "angle": 0.0, "sign": -1.0})

	_wheel_radius = 0.3
	holder.position = _px_to_world(Vector2(BUGGY_X, ROAD_Y))
	_world3d.add_child(holder)
	_buggy = holder
	_attach_chest(holder)


func _attach_chest(holder: Node3D) -> void:
	var chest := _load_by_height(CHEST_CLOSED_PATH, CHEST_HEIGHT)
	if chest == null:
		return

	chest.position = CHEST_LOCAL_POS
	chest.rotation.y = CHEST_LOCAL_YAW
	holder.add_child(chest)
	_chest = chest


func _chest_screen_pos() -> Vector2:
	if is_instance_valid(_chest):
		return _world_to_px(_chest.global_position + Vector3(0.0, 0.35, 0.0))

	return Vector2(BUGGY_X - 70.0, ROAD_Y - 80.0)


func _chest_hop() -> void:
	if not is_instance_valid(_chest):
		return

	var tween := create_tween()
	tween.tween_property(_chest, "scale", Vector3.ONE * 1.22, 0.12)
	tween.tween_property(_chest, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _open_chest() -> void:
	if not is_instance_valid(_buggy):
		return

	var gold := _load_by_height(CHEST_GOLD_PATH, CHEST_HEIGHT)
	if gold != null:
		if is_instance_valid(_chest):
			_chest.queue_free()
		gold.position = CHEST_LOCAL_POS
		gold.rotation.y = CHEST_LOCAL_YAW
		gold.scale = Vector3.ONE * 0.7
		_buggy.add_child(gold)
		_chest = gold

		var pop := create_tween()
		pop.tween_property(gold, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	_bubbles.spawn_burst(_chest_screen_pos(), GOLD, 28)


# ---------- Interface 2D ----------

func _outline(label: Label, outline_size: int = 8) -> void:
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", outline_size)


func _build_hud() -> void:
	_counter = Ui.label("", 24, Color(0.95, 0.99, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	_counter.position = Vector2(22.0, 74.0)
	_counter.size = Vector2(240.0, 34.0)
	_outline(_counter, 6)
	_hud_stage.add_child(_counter)

	_speaker = Ui.button("", 30, Ui.ORANGE)
	_speaker.custom_minimum_size = Vector2(88.0, 88.0)
	_speaker.position = Vector2(180.0, 12.0)
	_speaker.pressed.connect(_replay_word)
	_hud_stage.add_child(_speaker)

	var icon := SpeakerIcon.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker.add_child(icon)

	var star := StarView.new()
	star.position = Vector2(1216.0, 16.0)
	star.size = Vector2(46.0, 46.0)
	star.filled = true
	_hud_stage.add_child(star)

	_score_label = Ui.label("0", 38, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_score_label.position = Vector2(1060.0, 16.0)
	_score_label.size = Vector2(146.0, 46.0)
	_outline(_score_label, 8)
	_hud_stage.add_child(_score_label)

	_combo_label = Ui.label("", 30, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_combo_label.position = Vector2(960.0, 68.0)
	_combo_label.size = Vector2(290.0, 42.0)
	_outline(_combo_label, 8)
	_hud_stage.add_child(_combo_label)

	_jump_button = Ui.button("", 30, Color(0.18, 0.62, 0.92))
	_jump_button.custom_minimum_size = Vector2(116.0, 116.0)
	_jump_button.position = Vector2(W - 144.0, H - 144.0)
	_jump_button.pressed.connect(_trigger_jump)
	_hud_stage.add_child(_jump_button)

	var jump_icon := JumpIcon.new()
	jump_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	jump_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jump_button.add_child(jump_icon)


func _load_sfx() -> void:
	_sfx_player = AudioStreamPlayer.new()
	add_child(_sfx_player)
	if ResourceLoader.exists(SFX_GOOD_PATH):
		_sfx_good = load(SFX_GOOD_PATH) as AudioStream
	elif ResourceLoader.exists(SFX_GOOD_FALLBACK_PATH):
		_sfx_good = load(SFX_GOOD_FALLBACK_PATH) as AudioStream
	if ResourceLoader.exists(SFX_ERROR_PATH):
		_sfx_error = load(SFX_ERROR_PATH) as AudioStream
	if ResourceLoader.exists(SFX_JUMP_PATH):
		_sfx_jump = load(SFX_JUMP_PATH) as AudioStream


## Prépare la musique du niveau (rien si le fichier manque), mise en boucle ; elle démarre avec la partie.
func _load_music() -> void:
	var path := MUSIC_PATH % level

	if not ResourceLoader.exists(path):
		return

	var stream := load(path) as AudioStream

	if stream == null:
		return

	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true

	_music_player = AudioStreamPlayer.new()
	_music_player.stream = stream
	_music_player.volume_db = MUSIC_SILENT_DB
	add_child(_music_player)


func _fade_music(target_db: float, duration: float) -> void:
	if _music_player == null or not is_instance_valid(_music_player):
		return

	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()

	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", target_db, duration)


func _start_music() -> void:
	if _music_player == null:
		return

	_music_player.play()
	_fade_music(MUSIC_DUCK_DB if _speaking > 0 else MUSIC_DB, 0.8)


## Une voix : la musique baisse pendant qu'elle parle, puis remonte quand plus aucune voix n'est en cours.
func _say(text: String) -> void:
	_speaking += 1
	_fade_music(MUSIC_DUCK_DB, MUSIC_FADE)

	await Speech.speak(text)

	_speaking = maxi(_speaking - 1, 0)

	if _speaking == 0 and _alive and not _finishing:
		_fade_music(MUSIC_DB, 0.6)


func _play_sfx(stream: AudioStream) -> void:
	if stream != null and is_instance_valid(_sfx_player):
		_sfx_player.stream = stream
		_sfx_player.play()


func _update_hud() -> void:
	_counter.text = "%d / %d" % [mini(_round_index + 1, _rounds.size()), _rounds.size()]
	_score_label.text = str(_points)
	var combo := int(_score_state["combo"])
	_combo_label.text = ("Combo x%d" % Score.multiplier(combo)) if combo >= 2 else ""


func _popup_points(pos: Vector2, amount: int) -> void:
	var pop := Ui.label("+%d" % amount, 36, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	pop.position = pos - Vector2(70.0, 28.0)
	pop.size = Vector2(140.0, 48.0)
	_outline(pop, 8)
	_hud_stage.add_child(pop)

	var tween := pop.create_tween()
	tween.set_parallel(true)
	tween.tween_property(pop, "position:y", pop.position.y - 54.0, 0.75)
	tween.tween_property(pop, "modulate:a", 0.0, 0.75)
	tween.chain().tween_callback(pop.queue_free)


# ---------- Boucle de jeu & contrôles ----------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_up"):
		_trigger_jump()


func _trigger_jump() -> void:
	if not _running or _finishing or _jump_elapsed >= 0.0:
		return

	_jump_elapsed = 0.0
	_play_sfx(_sfx_jump)
	_play_avatar(ANIM_JUMP, false, JUMP_DURATION)


func _current_jump_offset() -> float:
	if _jump_elapsed < 0.0:
		return 0.0

	var p := clampf(_jump_elapsed / JUMP_DURATION, 0.0, 1.0)
	return 4.0 * JUMP_HEIGHT * p * (1.0 - p)


func _process(delta: float) -> void:
	if _loading_buggy:
		var status := ResourceLoader.load_threaded_get_status(BUGGY_PATH)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_loading_buggy = false
			var scene := ResourceLoader.load_threaded_get(BUGGY_PATH) as PackedScene
			if scene != null:
				_build_buggy(scene)
			else:
				_build_fallback_buggy()
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_loading_buggy = false
			_build_fallback_buggy()

	# Calibrage & détection de saut par inclinaison de la tablette.
	if _running and not _finishing:
		var sensor := Input.get_gravity()
		if sensor.length_squared() < 0.01:
			sensor = Input.get_accelerometer()
		var tilt_res := Logic.tilt_step(_tilt_state, sensor, delta)
		_tilt_state = tilt_res["state"]
		if bool(tilt_res["jump"]):
			_trigger_jump()

	# Avancement du décor et des roues du buggy.
	if _scroll_speed > 0.1:
		var dx_px := _scroll_speed * delta
		_decor.advance(dx_px)
		_spin_wheels(dx_px / 100.0)

	# Saut de l'avatar.
	if _jump_elapsed >= 0.0:
		_jump_elapsed += delta
		if _jump_elapsed >= JUMP_DURATION:
			_jump_elapsed = -1.0
			if _running and not _finishing:
				_play_avatar(ANIM_RUN, true)

	if is_instance_valid(_avatar):
		var jump_y := _current_jump_offset()
		var base_world := _px_to_world(Vector2(AVATAR_X, ROAD_Y - jump_y))
		_avatar.position = base_world

	# Mouvement des bulles, collisions et particules.
	_bubbles.step(delta, _scroll_speed)
	if _wave_active and not _resolving_catch and not _finishing:
		_check_bubble_collisions()
		_check_wave_missed()


func _spin_wheels(dist_world: float) -> void:
	for wheel in _wheels:
		var angle := float(wheel["angle"]) + float(wheel["sign"]) * dist_world / _wheel_radius
		wheel["angle"] = angle
		var pivot: Node3D = wheel["pivot"]
		pivot.basis = Basis(wheel["axis"] as Vector3, angle)

	if is_instance_valid(_buggy):
		var bob := sin(float(Time.get_ticks_msec()) / 1000.0 * 16.0) * 0.012 * clampf(_scroll_speed / 250.0, 0.0, 1.0)
		var base := _px_to_world(Vector2(BUGGY_X, ROAD_Y))
		_buggy.position = Vector3(base.x, base.y + bob, base.z)


func _start_game() -> void:
	_round_index = 0
	_score_state = Logic.initial_score_state()
	_points = 0
	_last_sentence_id = -1
	_running = true
	_update_hud()
	_start_music()

	var intro := VOICE_INTRO_SENTENCES if level >= 3 else VOICE_INTRO_WORDS
	await _say(intro)
	if not _alive:
		return

	_begin_round()


func _begin_round() -> void:
	if not _alive or _round_index >= _rounds.size():
		return

	_current = _rounds[_round_index]
	_score_state["errors_here"] = 0
	_bubbles.hint_text = ""
	_update_hud()

	await _speak_current()
	if not _alive or _finishing:
		return

	_spawn_wave()


## Dicte la manche : au niveau 3, la phrase entière en premier mot de la phrase, puis toujours le mot à attraper.
func _speak_current() -> void:
	if _current.is_empty():
		return

	var texts := Logic.texts_to_say(_current)

	for i in texts.size():
		await _say(String(texts[i]))

		if not _alive or _finishing:
			return

		if i < texts.size() - 1:
			await get_tree().create_timer(SPEECH_PAUSE).timeout


func _replay_word() -> void:
	if _current.is_empty() or _finishing:
		return

	# Le haut-parleur redit le mot à attraper (jamais toute la phrase, pour ne pas la donner en entier à chaque fois).
	_say(Logic.word_to_say(_current))


func _spawn_wave() -> void:
	if not _alive or _finishing or _current.is_empty():
		return

	_waiting_next_wave = false
	_resolving_catch = false
	_bubbles.clear_bubbles()

	var wave := Logic.build_wave(_current, level, _rng)
	for entry in wave:
		var lane := String(entry["lane"])
		var slot := int(entry["slot"])
		var base_y := ROAD_Y - (LANE_HIGH_OFFSET if lane == "high" else LANE_LOW_OFFSET)
		_bubbles.bubbles.append({
			"text": String(entry["text"]),
			"correct": bool(entry["correct"]),
			"lane": lane,
			"x": W + 110.0 + float(slot) * SLOT_SPACING,
			"base_y": base_y,
			"bob": 0.0,
			"phase": _rng.randf_range(0.0, TAU),
			"active": true,
			"fade": 1.0,
		})

	_bubbles.hint_text = String(_current["word"]) if int(_score_state["errors_here"]) >= Logic.HELP_AFTER_ERRORS else ""
	_wave_active = true


func _check_bubble_collisions() -> void:
	var jump_offset := _current_jump_offset()
	var is_jumping := jump_offset >= 80.0
	var is_ground := jump_offset <= 50.0

	for b in _bubbles.bubbles:
		if not bool(b["active"]):
			continue

		var bx := float(b["x"])
		var lane := String(b["lane"])

		if absf(bx - AVATAR_X) > 68.0:
			continue

		var hits := (lane == "high" and is_jumping) or (lane == "low" and is_ground)
		if not hits:
			continue

		if bool(b["correct"]):
			_on_correct_bubble(b)
			return
		else:
			_on_wrong_bubble(b)


func _check_wave_missed() -> void:
	if _waiting_next_wave or _resolving_catch:
		return

	for b in _bubbles.bubbles:
		if bool(b["active"]) and float(b["x"]) > -140.0:
			return

	# Aucune bulle active restante : la vague est passée sans attraper le bon mot, on la relance.
	_wave_active = false
	_waiting_next_wave = true
	_requeue_wave()


func _requeue_wave() -> void:
	await get_tree().create_timer(0.65).timeout
	if not _alive or _finishing or _resolving_catch:
		return

	await _say(Logic.word_to_say(_current))
	if not _alive or _finishing or _resolving_catch:
		return

	_spawn_wave()


func _on_wrong_bubble(b: Dictionary) -> void:
	b["active"] = false
	var pos := Vector2(float(b["x"]), float(b["base_y"]))
	_bubbles.spawn_burst(pos, Color(0.95, 0.35, 0.30), 16)
	_play_sfx(_sfx_error)

	_score_state = Logic.apply_catch(_score_state, false)
	_update_hud()

	if bool(_score_state.get("show_help", false)):
		_bubbles.hint_text = String(_current["word"])


func _on_correct_bubble(b: Dictionary) -> void:
	_resolving_catch = true
	_wave_active = false
	b["active"] = false

	var catch_pos := Vector2(float(b["x"]), float(b["base_y"]))
	_bubbles.spawn_burst(catch_pos, GOLD, 22)
	_play_sfx(_sfx_good)

	for other in _bubbles.bubbles:
		other["active"] = false

	_score_state = Logic.apply_catch(_score_state, true)
	_points = int(_score_state["points"])
	var gained := int(_score_state.get("gained", 0))
	_update_hud()
	_bubbles.hint_text = ""

	var target := _chest_screen_pos()
	_bubbles.add_flying_star(catch_pos, target, func() -> void:
		if _alive:
			_chest_hop()
			_popup_points(target + Vector2(0.0, -30.0), gained)
	)

	await get_tree().create_timer(0.65).timeout
	if not _alive:
		return

	if _round_index + 1 >= _rounds.size():
		_finish_game()
		return

	var interval := float(_config["wave_interval"])
	var wait_more := maxf(0.25, interval * 0.25)
	await get_tree().create_timer(wait_more).timeout
	if not _alive:
		return

	_round_index += 1
	_begin_round()


func _praise() -> String:
	var pool: Array = []
	for line in PRAISE_LINES:
		if line != _last_praise:
			pool.append(line)
	var chosen: String = pool[_rng.randi() % pool.size()]
	_last_praise = chosen
	return chosen


func _finish_game() -> void:
	_finishing = true
	_running = false
	_wave_active = false
	_bubbles.clear_bubbles()
	_jump_button.disabled = true
	_speaker.disabled = true
	_fade_music(MUSIC_SILENT_DB, 1.2)

	var slow_tween := create_tween()
	slow_tween.tween_property(self, "_scroll_speed", 0.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await slow_tween.finished

	if not _alive:
		return

	_play_avatar(ANIM_CHEER, true)
	_open_chest()

	await _say(_praise())
	if not _alive:
		return

	await get_tree().create_timer(0.55).timeout
	if not _alive:
		return

	finished.emit({
		"stars": Logic.stars_from_errors(int(_score_state["errors"])),
		"accuracy": Logic.accuracy_from(int(_score_state["correct"]), int(_score_state["errors"])),
	})
