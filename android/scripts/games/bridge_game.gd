extends Control
## « Pont des castors » : un mot de plusieurs syllabes est dit à voix haute ; deux de ses lettres manquent sur le pont
## de bois (« c _ rageux »). Deux castors envoient des rondins qui descendent la rivière : l'enfant touche celui qui porte
## les bonnes lettres. Le trou se comble, puis le buggy traverse le pont vers une nouvelle rive (un nouveau décor).
## Décor, eau (petit shader), pont, rondins et éclaboussures sont dessinés par code. Castors : assets/images/castor_gauche.png
## et castor_droit.png. Buggy : assets/buggy/Mini_Dune_Buggy.glb, dont on fait tourner les 4 roues par leurs noms de nœuds.
## La logique (mots, choix, niveaux, étoiles) est dans logic/bridge_logic.gd.

signal finished(result: Dictionary)

const Ui = preload("res://scripts/ui/ui.gd")
const StarView = preload("res://scripts/ui/star_view.gd")
const Logic = preload("res://scripts/logic/bridge_logic.gd")
const Score = preload("res://scripts/logic/score_rules.gd")
const Volcano = preload("res://scripts/logic/volcano_logic.gd")
const Avatars = preload("res://scripts/data/avatars.gd")
const Outfit = preload("res://scripts/logic/avatar_outfit.gd")

# Scène 2D de 1280 x 720, mise à l'échelle de l'écran. La caméra 3D du buggy est orthogonale : 1 unité = 100 pixels.
const W := 1280.0
const H := 720.0

const BUGGY_PATH := "res://assets/buggy/Mini_Dune_Buggy.glb"
const BEAVER_LEFT_PATH := "res://assets/images/castor_gauche.png"
const BEAVER_RIGHT_PATH := "res://assets/images/castor_droit.png"
## Noms des nœuds des 4 roues dans le fichier du buggy.
const WHEEL_NODES := ["node_id60", "node_id67", "node_id53", "node_id72"]

## Longueur du buggy à l'écran (unités). Si le buggy roule à reculons ou de côté, changer BUGGY_YAW (PI, -PI / 2.0...).
const BUGGY_LENGTH := 2.4
const BUGGY_YAW := PI / 2.0 - 0.45
## Hauteur du sol sous les roues (unités) : monter ou descendre le buggy.
const GROUND_Y := -1.85
const START_X := -8.2
const PARK_X := -4.7
const EXIT_X := 8.2
const CAMERA_SIZE := 7.2

## Avatar assis dans le buggy : taille et place du siège (repère du buggy : x côté, y hauteur, z avant/arrière).
## y plus petit = plus enfoncé dans le siège ; z : essayer entre -0.3 et 0.3 ; AVATAR_YAW = PI retourne l'avatar.
const HERO_MODEL := "res://assets/KayKit_Adventurers_2.0_FREE/Characters/gltf/Mage.glb"
const RIG_ANIMS := "res://assets/KayKit_Character_Animations_1.1/Animations/gltf/Rig_Medium/"
const RIG_ANIMATION_FILES := [
	RIG_ANIMS + "Rig_Medium_General.glb",
	RIG_ANIMS + "Rig_Medium_MovementBasic.glb",
	RIG_ANIMS + "Rig_Medium_Simulation.glb",
]
const ANIM_IDLE := ["idle_a", "idle"]
const ANIM_CHEER := ["cheer", "wave"]
const AVATAR_HEIGHT := 1.3
const AVATAR_POS := Vector3(0.0, 0.3, -0.1)
const AVATAR_YAW := 0.0

# Phrases dites. Les enregistrements MP3 doivent porter exactement ces textes (voir logic/voice_files.gd).
const VOICE_INTRO := "Choisis le groupe de lettres qui manque pour compléter le mot."
const VOICE_RETRY := "Écoute encore, puis essaie une autre réponse."
const PRAISE_LINES := [
	"Bravo ! Tu as trouvé !",
	"Super, tu l'as trouvé !",
	"Bien joué !",
	"Excellent !",
	"Génial, c'est ça !",
	"Oui, c'est le bon mot !",
	"Formidable !",
]
const TOUCH_MESSAGE := "Touche le bon rondin !"

const GOLD := Color(1.0, 0.85, 0.3)
const OUTLINE := Color(0.04, 0.16, 0.20)

## Eau : dégradé + reflets qui bougent, transparente tout en haut (elle sort de la forêt).
const WATER_SHADER := """shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(0.42, 0.82, 0.92, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.10, 0.48, 0.70, 1.0);

void fragment() {
  vec2 uv = UV;
  float t = TIME;
  vec3 base = mix(top_color.rgb, bottom_color.rgb, uv.y);
  float w1 = sin(uv.x * 22.0 + uv.y * 7.0 + t * 0.9);
  float w2 = sin(uv.x * 37.0 - uv.y * 11.0 - t * 1.3);
  float w3 = sin(uv.y * 46.0 + sin(uv.x * 8.0 + t * 0.6) * 2.0 - t * 0.5);
  float caustic = smoothstep(0.55, 0.95, (w1 + w2 + w3) / 3.0 + 0.5);
  float band = 0.5 + 0.5 * sin(uv.y * 80.0 - t * 1.6 + sin(uv.x * 12.0) * 1.5);
  vec3 color = base + vec3(1.0) * caustic * 0.14 + vec3(1.0) * pow(band, 12.0) * 0.08;
  float alpha = smoothstep(0.0, 0.10, uv.y);
  COLOR = vec4(color, alpha);
}
"""

## Un décor différent par pont (6 rives).
const PALETTES := [
	{"grass": Color(0.46, 0.78, 0.30), "grass_dark": Color(0.30, 0.60, 0.22), "dirt": Color(0.55, 0.38, 0.22), "forest_a": Color(0.08, 0.30, 0.22), "forest_b": Color(0.20, 0.52, 0.34), "tree_a": Color(0.18, 0.55, 0.30), "tree_b": Color(0.32, 0.72, 0.38), "trunk": Color(0.42, 0.28, 0.16), "flower": Color(1.0, 0.85, 0.25), "water_top": Color(0.42, 0.82, 0.92), "water_bottom": Color(0.10, 0.48, 0.70)},
	{"grass": Color(0.62, 0.80, 0.28), "grass_dark": Color(0.45, 0.62, 0.18), "dirt": Color(0.58, 0.42, 0.22), "forest_a": Color(0.10, 0.36, 0.20), "forest_b": Color(0.25, 0.55, 0.28), "tree_a": Color(0.20, 0.55, 0.22), "tree_b": Color(0.45, 0.74, 0.25), "trunk": Color(0.40, 0.27, 0.15), "flower": Color(1.0, 0.50, 0.60), "water_top": Color(0.38, 0.84, 0.86), "water_bottom": Color(0.08, 0.50, 0.62)},
	{"grass": Color(0.78, 0.66, 0.28), "grass_dark": Color(0.60, 0.46, 0.18), "dirt": Color(0.50, 0.33, 0.18), "forest_a": Color(0.30, 0.16, 0.10), "forest_b": Color(0.58, 0.34, 0.14), "tree_a": Color(0.85, 0.45, 0.15), "tree_b": Color(0.96, 0.66, 0.20), "trunk": Color(0.35, 0.22, 0.12), "flower": Color(0.90, 0.25, 0.20), "water_top": Color(0.45, 0.75, 0.82), "water_bottom": Color(0.12, 0.40, 0.58)},
	{"grass": Color(0.55, 0.80, 0.45), "grass_dark": Color(0.38, 0.62, 0.32), "dirt": Color(0.55, 0.40, 0.26), "forest_a": Color(0.16, 0.30, 0.28), "forest_b": Color(0.34, 0.54, 0.44), "tree_a": Color(0.95, 0.60, 0.75), "tree_b": Color(1.0, 0.80, 0.88), "trunk": Color(0.40, 0.27, 0.20), "flower": Color(1.0, 1.0, 1.0), "water_top": Color(0.55, 0.85, 0.95), "water_bottom": Color(0.15, 0.50, 0.75)},
	{"grass": Color(0.35, 0.75, 0.55), "grass_dark": Color(0.22, 0.58, 0.42), "dirt": Color(0.50, 0.38, 0.24), "forest_a": Color(0.05, 0.28, 0.30), "forest_b": Color(0.14, 0.48, 0.46), "tree_a": Color(0.12, 0.55, 0.50), "tree_b": Color(0.26, 0.74, 0.62), "trunk": Color(0.38, 0.26, 0.16), "flower": Color(0.95, 0.95, 0.40), "water_top": Color(0.30, 0.85, 0.90), "water_bottom": Color(0.05, 0.45, 0.65)},
	{"grass": Color(0.50, 0.62, 0.45), "grass_dark": Color(0.35, 0.45, 0.35), "dirt": Color(0.45, 0.32, 0.25), "forest_a": Color(0.14, 0.12, 0.30), "forest_b": Color(0.30, 0.25, 0.50), "tree_a": Color(0.30, 0.35, 0.60), "tree_b": Color(0.46, 0.52, 0.76), "trunk": Color(0.30, 0.20, 0.20), "flower": Color(1.0, 0.90, 0.50), "water_top": Color(0.40, 0.60, 0.85), "water_bottom": Color(0.10, 0.25, 0.55)},
]

var level: int = 1
var rounds_count: int = 6
var avatar_id: String = "mage"

var _rng := RandomNumberGenerator.new()
var _config: Dictionary = {}
var _rounds: Array = []
var _round_index := 0
var _current: Dictionary = {}
var _errors := 0
var _errors_here := 0
var _correct := 0
var _combo := 0
var _last_praise := ""
var _points := 0  # les étoiles gagnées : 5 par mot réussi x le combo
var _locked := true
var _resolving := false
var _alive := true
var _stage_base := Vector2.ZERO

var _world_stage: Control
var _hud_stage: Control
var _backdrop: Backdrop
var _water: ColorRect
var _river: River
var _container: SubViewportContainer
var _viewport: SubViewport
var _world3d: Node3D
var _fade_rect: ColorRect

var _buggy: Node3D = null
var _buggy_x := START_X
var _last_x := START_X
var _loading_buggy := false
var _wheels: Array = []
var _wheel_radius := 0.3
var _avatar_player: AnimationPlayer

var _counter: Label
var _speaker: Button
var _progress: HBoxContainer
var _score_label: Label
var _combo_label: Label
var _message: Label


## Forêt du fond : dégradé et rangées d'arbres lointains.
class Backdrop extends Control:
	var palette: Dictionary = {}

	func _init() -> void:
		size = Vector2(1280.0, 720.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var top: Color = palette.get("forest_a", Color(0.08, 0.30, 0.22))
		var bottom: Color = palette.get("forest_b", Color(0.20, 0.52, 0.34))
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(1280.0, 0.0), Vector2(1280.0, 720.0), Vector2(0.0, 720.0)]),
			PackedColorArray([top, top, bottom, bottom]),
		)

		for row in 3:
			var shade := top.lerp(bottom, 0.25 + 0.3 * float(row))

			for k in 18:
				var x := float(k) * 80.0 - 20.0 + float(row) * 27.0
				var y := 70.0 + float(row) * 38.0 + sin(float(k) * 1.7 + float(row)) * 12.0
				draw_circle(Vector2(x, y), 62.0 - float(row) * 6.0, shade)


## Icône de haut-parleur dessinée par code.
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


## La rivière : rives, arbres, castors, pont de lettres, rondins qui descendent et éclaboussures.
## L'eau (shader) est dessinée derrière, par le jeu. Ici on gère aussi le mouvement des rondins.
class River extends Control:
	signal log_tapped(id: int)
	signal wave_done
	signal landed

	const W := 1280.0
	const H := 720.0
	const BRIDGE_Y := 575.0
	const BRIDGE_X0 := 250.0
	const BRIDGE_X1 := 1030.0
	const RIVER_LEFT := 330.0
	const RIVER_RIGHT := 950.0
	const LOG_SIZE := Vector2(168.0, 80.0)
	const BEAVER_SIZE := Vector2(236.0, 170.0)
	const BEAVER_LEFT_POS := Vector2(470.0, 180.0)
	const BEAVER_RIGHT_POS := Vector2(810.0, 180.0)
	const SLOT_Y := [255.0, 350.0]

	var enabled := false
	var palette: Dictionary = {}
	var beaver_left: Texture2D
	var beaver_right: Texture2D
	var left_text := ""
	var right_text := ""
	var filled_text := ""
	var hint_text := ""
	var speed := 40.0
	var logs: Array = []
	var particles: Array = []

	var _pending: Array = []
	var _wave_active := false
	var _time := 0.0
	var _next_id := 1
	var _push_left := 0.0
	var _push_right := 0.0
	var _pop := 0.0
	var buggy_x_px := -2000.0

	func _init() -> void:
		size = Vector2(W, H)
		mouse_filter = Control.MOUSE_FILTER_STOP

	## Un nouveau mot : le pont montre les lettres autour du trou.
	func set_word(left: String, right: String) -> void:
		left_text = left.to_upper()
		right_text = right.to_upper()
		filled_text = ""
		hint_text = ""
		logs.clear()
		_pending.clear()
		particles.clear()
		_wave_active = false
		queue_redraw()

	func _cell() -> float:
		return minf(76.0, 640.0 / float(maxi(left_text.length() + right_text.length() + 2, 1)))

	func _letters_left() -> float:
		var total := float(left_text.length() + right_text.length() + 2) * _cell()
		return W / 2.0 - total / 2.0

	func _tile_top() -> float:
		return BRIDGE_Y - _cell() / 2.0 - 6.0

	## Le trou du pont (2 lettres de large).
	func gap_rect() -> Rect2:
		var c := _cell()
		return Rect2(_letters_left() + float(left_text.length()) * c, _tile_top(), c * 2.0, c)

	## Une vague de rondins : chacun sort de devant un castor, se place sur l'eau, puis descend.
	func spawn_wave(choices: Array, new_speed: float) -> void:
		speed = new_speed
		_pending.clear()
		var n := choices.size()

		for i in n:
			var tx := lerpf(RIVER_LEFT + 120.0, RIVER_RIGHT - 120.0, (float(i) + 0.5) / float(n))
			var ty: float = SLOT_Y[i % 2]
			var from_left := tx < W / 2.0 - 1.0 or (absf(tx - W / 2.0) <= 1.0 and i % 2 == 0)
			_pending.append({"text": String(choices[i]), "target": Vector2(tx, ty), "left": from_left, "delay": 0.15 + 0.55 * float(i)})

		_wave_active = true

	func text_of(id: int) -> String:
		for item in logs:
			if int(item["id"]) == id:
				return String(item["text"])

		return ""

	## Mauvais rondin : il coule avec un plouf.
	func sink(id: int) -> void:
		for item in logs:
			if int(item["id"]) == id:
				item["state"] = "sink"
				item["t"] = 0.0
				splash(item["pos"], 16)

	## Bon rondin : il vole jusqu'au trou ; les autres s'effacent.
	func choose(id: int) -> void:
		_pending.clear()
		_wave_active = false
		var target := gap_rect().get_center()

		for item in logs:
			if int(item["id"]) == id:
				item["state"] = "fly"
				item["from"] = item["pos"]
				item["to"] = target
				item["t"] = 0.0
			else:
				item["state"] = "fade"

	func splash(pos: Vector2, count: int) -> void:
		for k in count:
			var angle := randf_range(-PI * 0.95, -PI * 0.05)
			var power := randf_range(120.0, 320.0)
			particles.append({"kind": "drop", "pos": pos, "vel": Vector2(cos(angle), sin(angle)) * power, "life": randf_range(0.5, 0.9), "max": 0.9, "size": randf_range(4.0, 9.0)})

		_ripple(pos, 0.9)

	func _ripple(pos: Vector2, life: float) -> void:
		particles.append({"kind": "ring", "pos": pos, "vel": Vector2.ZERO, "life": life, "max": life, "size": 1.0})

	func _spawn_log(info: Dictionary) -> void:
		var from_left: bool = info["left"]
		var origin := BEAVER_LEFT_POS + Vector2(105.0, 58.0) if from_left else BEAVER_RIGHT_POS + Vector2(-105.0, 58.0)

		if from_left:
			_push_left = 0.35
		else:
			_push_right = 0.35

		var target: Vector2 = info["target"]
		logs.append({
			"id": _next_id, "text": String(info["text"]), "state": "arrive", "t": 0.0,
			"from": origin, "to": target, "pos": origin, "base_x": target.x,
			"scale": 0.3, "alpha": 1.0, "phase": randf() * TAU,
		})
		_next_id += 1
		_ripple(origin, 0.6)

	func _process(delta: float) -> void:
		_time += delta
		_push_left = maxf(_push_left - delta, 0.0)
		_push_right = maxf(_push_right - delta, 0.0)
		_pop = maxf(_pop - delta, 0.0)

		for info in _pending:
			info["delay"] = float(info["delay"]) - delta

		while not _pending.is_empty() and float(_pending[0]["delay"]) <= 0.0:
			_spawn_log(_pending.pop_front())

		var landed_now := false
		var i := logs.size() - 1

		while i >= 0:
			var item: Dictionary = logs[i]
			var remove := false
			var pos: Vector2 = item["pos"]

			match String(item["state"]):
				"arrive":
					item["t"] = minf(float(item["t"]) + delta / 0.9, 1.0)
					var e := 1.0 - pow(1.0 - float(item["t"]), 3.0)
					var from: Vector2 = item["from"]
					var to: Vector2 = item["to"]
					item["pos"] = from.lerp(to, e) + Vector2(0.0, -sin(e * PI) * 40.0)
					item["scale"] = 0.3 + 0.7 * e

					if float(item["t"]) >= 1.0:
						item["state"] = "drift"
						_ripple(item["pos"], 0.7)
				"drift":
					pos.y += speed * delta
					pos.x = float(item["base_x"]) + sin(_time * 1.2 + float(item["phase"])) * 9.0
					item["pos"] = pos

					if pos.y > BRIDGE_Y - 80.0:
						item["alpha"] = float(item["alpha"]) - delta * 1.8

						if float(item["alpha"]) <= 0.0:
							remove = true
				"sink":
					item["t"] = minf(float(item["t"]) + delta / 0.8, 1.0)
					item["scale"] = lerpf(1.0, 0.75, float(item["t"]))
					item["alpha"] = 1.0 - float(item["t"])
					pos.y += 34.0 * delta
					item["pos"] = pos

					if float(item["t"]) >= 1.0:
						remove = true
				"fade":
					item["alpha"] = float(item["alpha"]) - delta * 3.0

					if float(item["alpha"]) <= 0.0:
						remove = true
				"fly":
					item["t"] = minf(float(item["t"]) + delta / 0.65, 1.0)
					var k := float(item["t"])
					var e2 := k * k * (3.0 - 2.0 * k)
					var from2: Vector2 = item["from"]
					var to2: Vector2 = item["to"]
					item["pos"] = from2.lerp(to2, e2) + Vector2(0.0, -sin(e2 * PI) * 110.0)
					item["scale"] = lerpf(1.0, gap_rect().size.x / LOG_SIZE.x, e2)

					if k >= 1.0:
						filled_text = String(item["text"])
						_pop = 0.5
						splash(to2, 10)
						landed_now = true
						remove = true

			if remove:
				logs.remove_at(i)

			i -= 1

		var j := particles.size() - 1

		while j >= 0:
			var p: Dictionary = particles[j]
			p["life"] = float(p["life"]) - delta

			if String(p["kind"]) == "drop":
				var vel: Vector2 = p["vel"]
				vel += Vector2(0.0, 520.0) * delta
				p["vel"] = vel
				var ppos: Vector2 = p["pos"]
				p["pos"] = ppos + vel * delta

			if float(p["life"]) <= 0.0:
				particles.remove_at(j)

			j -= 1

		if _wave_active and logs.is_empty() and _pending.is_empty():
			_wave_active = false
			wave_done.emit()

		if landed_now:
			landed.emit()

		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if not enabled:
			return

		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var i := logs.size() - 1

			while i >= 0:
				var item: Dictionary = logs[i]
				var state := String(item["state"])

				if (state == "drift" or state == "arrive") and float(item["scale"]) > 0.6:
					var pos: Vector2 = item["pos"]
					var rect := Rect2(pos - LOG_SIZE / 2.0, LOG_SIZE).grow(20.0)

					if rect.has_point(event.position):
						log_tapped.emit(int(item["id"]))
						return

				i -= 1

			accept_event()

	# ---------- Dessin ----------

	func _c(key: String, fallback: Color) -> Color:
		var value: Variant = palette.get(key, fallback)
		return value as Color

	func _rr(rect: Rect2, radius: float) -> PackedVector2Array:
		var points := PackedVector2Array()
		# Jamais tout à fait la moitié du plus petit côté : sinon les arcs se rejoignent en un même point,
		# et la triangulation de draw_colored_polygon échoue de temps en temps (« Invalid polygon data »).
		var r := clampf(minf(radius, minf(rect.size.x, rect.size.y) * 0.49), 0.0, 10000.0)
		var corners := [
			[rect.position + Vector2(r, r), PI],
			[Vector2(rect.end.x - r, rect.position.y + r), PI * 1.5],
			[rect.end - Vector2(r, r), 0.0],
			[Vector2(rect.position.x + r, rect.end.y - r), PI * 0.5],
		]

		for corner in corners:
			var center: Vector2 = corner[0]
			var start: float = corner[1]

			for k in 7:
				var angle := start + (PI * 0.5) * float(k) / 6.0
				points.append(center + Vector2(cos(angle), sin(angle)) * r)

		return points

	func _text(text: String, center: Vector2, font_size: int, color: Color, outline: Color, outline_size: int) -> void:
		var font := get_theme_default_font()
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var pos := Vector2(center.x - text_size.x / 2.0, center.y + (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0)
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline_size, outline)
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

	func _edge_x(y: float) -> float:
		return 318.0 + sin(y * 0.021 + 1.3) * 16.0 + sin(y * 0.047) * 7.0

	func _draw() -> void:
		_draw_banks()
		_draw_trees()
		_draw_beavers()
		_draw_bridge()
		_draw_buggy_shadow()

		for item in logs:
			_draw_log(item)

		_draw_particles()

	func _draw_banks() -> void:
		var grass := _c("grass", Color(0.46, 0.78, 0.30))
		var dark := _c("grass_dark", Color(0.30, 0.60, 0.22))
		var dirt := _c("dirt", Color(0.55, 0.38, 0.22))
		var flower := _c("flower", Color(1.0, 0.85, 0.25))
		var left_poly := PackedVector2Array([Vector2(0.0, 150.0)])
		var right_poly := PackedVector2Array([Vector2(W, 150.0)])
		var left_edge := PackedVector2Array()
		var right_edge := PackedVector2Array()
		var y := 150.0

		while y <= H + 20.0:
			var lx := _edge_x(y)
			var rx := W - _edge_x(y + 61.0)
			left_poly.append(Vector2(lx, y))
			right_poly.append(Vector2(rx, y))
			left_edge.append(Vector2(lx, y))
			right_edge.append(Vector2(rx, y))
			y += 20.0

		left_poly.append(Vector2(0.0, H + 20.0))
		right_poly.append(Vector2(W, H + 20.0))

		draw_colored_polygon(left_poly, grass)
		draw_colored_polygon(right_poly, grass)
		draw_polyline(left_edge, dirt, 26.0)
		draw_polyline(right_edge, dirt, 26.0)
		draw_polyline(left_edge, dirt.lightened(0.18), 8.0)
		draw_polyline(right_edge, dirt.lightened(0.18), 8.0)

		for k in 8:
			var bx := 20.0 + fmod(float(k) * 71.0, 230.0)
			var by := 200.0 + fmod(float(k) * 97.0, 480.0)
			draw_circle(Vector2(bx, by), 34.0 + float(k % 3) * 8.0, Color(dark, 0.35))
			draw_circle(Vector2(W - bx, by + 30.0), 34.0 + float(k % 3) * 8.0, Color(dark, 0.35))

		for k in 9:
			var fx := 30.0 + fmod(float(k) * 53.0, 220.0)
			var fy := 360.0 + fmod(float(k) * 71.0, 170.0)
			draw_circle(Vector2(fx, fy), 5.0, flower)
			draw_circle(Vector2(W - fx, fy + 20.0), 5.0, flower)

	func _tree(base: Vector2, s: float) -> void:
		var trunk := _c("trunk", Color(0.42, 0.28, 0.16))
		var a := _c("tree_a", Color(0.18, 0.55, 0.30))
		var b := _c("tree_b", Color(0.32, 0.72, 0.38))
		draw_circle(base + Vector2(0.0, 4.0), 46.0 * s, Color(0.0, 0.0, 0.0, 0.15))
		draw_rect(Rect2(base.x - 12.0 * s, base.y - 90.0 * s, 24.0 * s, 92.0 * s), trunk)
		draw_circle(base + Vector2(0.0, -150.0 * s), 72.0 * s, a)
		draw_circle(base + Vector2(-46.0 * s, -112.0 * s), 52.0 * s, a)
		draw_circle(base + Vector2(46.0 * s, -112.0 * s), 52.0 * s, a)
		draw_circle(base + Vector2(-14.0 * s, -168.0 * s), 40.0 * s, b)
		draw_circle(base + Vector2(30.0 * s, -140.0 * s), 30.0 * s, b)

	func _draw_trees() -> void:
		_tree(Vector2(92.0, 300.0), 1.0)
		_tree(Vector2(225.0, 262.0), 0.75)
		_tree(Vector2(W - 92.0, 310.0), 1.0)
		_tree(Vector2(W - 228.0, 268.0), 0.8)

		# Panneau « GO » sur la rive d'arrivée.
		var trunk := _c("trunk", Color(0.42, 0.28, 0.16))
		draw_rect(Rect2(1120.0, 470.0, 14.0, 80.0), trunk.darkened(0.2))
		var board := Rect2(1066.0, 430.0, 130.0, 58.0)
		draw_colored_polygon(_rr(board.grow(3.0), 10.0), Color(0.25, 0.14, 0.06))
		draw_colored_polygon(_rr(board, 8.0), Color(0.70, 0.48, 0.25))
		_text("GO", board.get_center(), 36, Color(1.0, 0.97, 0.88), Color(0.22, 0.12, 0.05), 6)

	func _draw_beavers() -> void:
		var items := [
			[beaver_left, BEAVER_LEFT_POS, _push_left, 0.0],
			[beaver_right, BEAVER_RIGHT_POS, _push_right, 1.7],
		]

		for entry in items:
			var texture: Texture2D = entry[0]
			var pos: Vector2 = entry[1]
			var push := float(entry[2]) / 0.35
			var phase := float(entry[3])
			var bob := sin(_time * 2.2 + phase) * 4.0

			draw_set_transform(pos + Vector2(0.0, 80.0), 0.0, Vector2(1.0, 0.26))
			draw_arc(Vector2.ZERO, 112.0 + sin(_time * 2.0 + phase) * 5.0, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.45), 4.0)
			draw_arc(Vector2.ZERO, 142.0 + sin(_time * 1.6 + phase) * 6.0, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.25), 3.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

			if texture != null:
				var sz := BEAVER_SIZE * Vector2(1.0 + 0.08 * push, 1.0 - 0.08 * push)
				draw_texture_rect(texture, Rect2(pos - sz / 2.0 + Vector2(0.0, bob), sz), false)

	func _tile(rect: Rect2, letter: String, golden: bool) -> void:
		var border := Color(0.25, 0.14, 0.06)
		var body := Color(0.66, 0.43, 0.22)

		if golden:
			body = Color(0.88, 0.68, 0.30)

		draw_colored_polygon(_rr(Rect2(rect.position + Vector2(0.0, 5.0), rect.size), 9.0), Color(0.0, 0.0, 0.0, 0.25))
		draw_colored_polygon(_rr(rect, 9.0), border)
		draw_colored_polygon(_rr(rect.grow(-3.0), 7.0), body)
		draw_line(rect.position + Vector2(10.0, 11.0), Vector2(rect.end.x - 10.0, rect.position.y + 11.0), body.lightened(0.35), 3.0)
		draw_line(rect.position + Vector2(8.0, rect.size.y * 0.74), Vector2(rect.end.x - 8.0, rect.position.y + rect.size.y * 0.74), body.darkened(0.2), 2.0)
		_text(letter, rect.get_center() + Vector2(0.0, 2.0), int(rect.size.y * 0.66), Color(1.0, 0.97, 0.88), Color(0.22, 0.12, 0.05), 6)

	func _dashed_rect(rect: Rect2, color: Color, width: float) -> void:
		var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y), rect.position]

		for side in 4:
			var a: Vector2 = corners[side]
			var b: Vector2 = corners[side + 1]
			var steps := maxi(int(a.distance_to(b) / 16.0), 1)

			for s in steps:
				if s % 2 == 0:
					draw_line(a.lerp(b, float(s) / float(steps)), a.lerp(b, float(s + 1) / float(steps)), color, width)

	func _draw_bridge() -> void:
		var wood_dark := Color(0.30, 0.18, 0.09)
		var deck := Rect2(BRIDGE_X0, BRIDGE_Y - 34.0, BRIDGE_X1 - BRIDGE_X0, 70.0)

		for px in [RIVER_LEFT + 70.0, W / 2.0, RIVER_RIGHT - 70.0]:
			draw_rect(Rect2(px - 11.0, BRIDGE_Y + 20.0, 22.0, 84.0), wood_dark)
			draw_set_transform(Vector2(px, BRIDGE_Y + 102.0), 0.0, Vector2(1.0, 0.3))
			draw_arc(Vector2.ZERO, 30.0 + sin(_time * 2.4 + px) * 3.0, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.55), 3.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		draw_colored_polygon(_rr(deck.grow(3.0), 12.0), wood_dark.darkened(0.3))
		draw_colored_polygon(_rr(deck, 10.0), wood_dark)

		var x := deck.position.x + 22.0

		while x < deck.end.x - 10.0:
			draw_line(Vector2(x, deck.position.y + 6.0), Vector2(x, deck.end.y - 6.0), wood_dark.darkened(0.35), 3.0)
			x += 46.0

		var cell := _cell()
		var x0 := _letters_left()
		var top := _tile_top()

		for k in left_text.length():
			_tile(Rect2(x0 + float(k) * cell + 3.0, top, cell - 6.0, cell), left_text.substr(k, 1), false)

		var gap := gap_rect()

		if filled_text.is_empty():
			draw_colored_polygon(_rr(gap.grow(-3.0), 10.0), Color(0.05, 0.12, 0.2, 0.3))
			_dashed_rect(gap.grow(-3.0), Color(1.0, 1.0, 1.0, 0.85), 4.0)
			_text("?", gap.get_center(), int(cell * 0.7), Color(1.0, 1.0, 1.0, 0.55), Color(0.0, 0.0, 0.0, 0.3), 4)
		else:
			var pop := sin(clampf(_pop / 0.5, 0.0, 1.0) * PI) * 5.0
			var letters := filled_text.to_upper()

			for k in 2:
				_tile(Rect2(gap.position.x + float(k) * cell + 3.0, top, cell - 6.0, cell).grow(pop), letters.substr(k, 1), true)

		for k in right_text.length():
			_tile(Rect2(x0 + float(left_text.length() + 2 + k) * cell + 3.0, top, cell - 6.0, cell), right_text.substr(k, 1), false)
	
	func _draw_buggy_shadow() -> void:
		draw_set_transform(Vector2(buggy_x_px, BRIDGE_Y - 26.0), 0.0, Vector2(1.0, 0.16))
		draw_circle(Vector2.ZERO, 140.0, Color(0.0, 0.0, 0.0, 0.22))
		draw_circle(Vector2.ZERO, 100.0, Color(0.0, 0.0, 0.0, 0.28))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		
	func _draw_log(item: Dictionary) -> void:
		var pos: Vector2 = item["pos"]
		var s: float = item["scale"]
		var a: float = item["alpha"]
		var text := String(item["text"])
		var phase := float(item["phase"])
		var size_px := LOG_SIZE * s
		var rect := Rect2(pos - size_px / 2.0, size_px)
		rect.position.y += sin(_time * 3.0 + phase) * 2.0
		var radius := size_px.y * 0.5

		if size_px.x < 6.0 or size_px.y < 6.0:
			return

		# Ombre et remous sur l'eau.
		draw_set_transform(Vector2(pos.x, rect.end.y + 2.0), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, size_px.x * 0.52, Color(0.0, 0.1, 0.2, 0.22 * a))
		draw_arc(Vector2.ZERO, size_px.x * (0.60 + 0.04 * sin(_time * 2.5 + phase)), 0.0, TAU, 36, Color(1.0, 1.0, 1.0, 0.5 * a), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Le tronc.
		draw_colored_polygon(_rr(rect.grow(2.0), radius + 2.0), Color(0.22, 0.12, 0.05, a))
		draw_colored_polygon(_rr(rect, radius), Color(0.52, 0.32, 0.15, a))
		draw_colored_polygon(_rr(Rect2(rect.position.x + 5.0, rect.position.y + size_px.y * 0.56, maxf(size_px.x - 10.0, 2.0), size_px.y * 0.40), radius * 0.5), Color(0.38, 0.22, 0.10, a))
		draw_line(Vector2(rect.position.x + radius, rect.position.y + size_px.y * 0.2), Vector2(rect.end.x - radius, rect.position.y + size_px.y * 0.2), Color(0.80, 0.58, 0.34, 0.7 * a), maxf(5.0 * s, 1.0))

		# Les deux bouts coupés, avec leurs cernes.
		for side in 2:
			var cx := rect.position.x + radius

			if side == 1:
				cx = rect.end.x - radius

			var end_center := Vector2(cx, rect.get_center().y)
			draw_circle(end_center, radius * 0.74, Color(0.85, 0.68, 0.42, a))
			draw_arc(end_center, radius * 0.5, 0.0, TAU, 20, Color(0.62, 0.42, 0.22, a), 2.5)
			draw_arc(end_center, radius * 0.26, 0.0, TAU, 16, Color(0.62, 0.42, 0.22, a), 2.0)

		_text(text.to_upper(), rect.get_center(), int(size_px.y * 0.74), Color(1.0, 0.97, 0.88, a), Color(0.20, 0.10, 0.04, a), 7)

		# Aide : le bon rondin brille.
		var state := String(item["state"])

		if not hint_text.is_empty() and text == hint_text and (state == "drift" or state == "arrive"):
			var pulse := 0.5 + 0.5 * sin(_time * 7.0)
			var outline := _rr(rect.grow(7.0 + pulse * 5.0), radius + 8.0)
			outline.append(outline[0])
			draw_polyline(outline, Color(1.0, 0.92, 0.25, 0.55 + 0.4 * pulse), 5.0)

	func _draw_particles() -> void:
		for p in particles:
			var k := clampf(float(p["life"]) / float(p["max"]), 0.0, 1.0)
			var pos: Vector2 = p["pos"]

			if String(p["kind"]) == "ring":
				var t := 1.0 - k
				draw_set_transform(pos, 0.0, Vector2(1.0, 0.3))
				draw_arc(Vector2.ZERO, 14.0 + 90.0 * t, 0.0, TAU, 36, Color(1.0, 1.0, 1.0, 0.55 * k), 3.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				draw_circle(pos, float(p["size"]) * (0.4 + 0.6 * k), Color(0.88, 0.96, 1.0, 0.9 * k))


func setup(p_level: int, p_rounds: int, p_avatar_id: String = "") -> void:
	level = p_level
	rounds_count = p_rounds
	avatar_id = p_avatar_id


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	_rng.randomize()
	_config = Logic.config_for(level)
	_rounds = Logic.make_rounds(level, rounds_count, _rng)

	var base := ColorRect.new()
	base.color = Color(0.05, 0.20, 0.26)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_world_stage = Control.new()
	_world_stage.size = Vector2(W, H)
	_world_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_world_stage)

	_backdrop = Backdrop.new()
	_world_stage.add_child(_backdrop)

	_water = ColorRect.new()
	_water.position = Vector2(290.0, 150.0)
	_water.size = Vector2(750.0, 590.0)
	_water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = WATER_SHADER
	var water_material := ShaderMaterial.new()
	water_material.shader = shader
	_water.material = water_material
	_world_stage.add_child(_water)

	_river = River.new()
	_river.beaver_left = _load_texture(BEAVER_LEFT_PATH)
	_river.beaver_right = _load_texture(BEAVER_RIGHT_PATH)
	_river.log_tapped.connect(_on_log_tapped)
	_river.wave_done.connect(_on_wave_done)
	_world_stage.add_child(_river)

	_build_world3d()

	_hud_stage = Control.new()
	_hud_stage.size = Vector2(W, H)
	_hud_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_stage)
	_build_hud()

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.04, 0.16, 0.20, 1.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	resized.connect(_fit_stage)
	_fit_stage()
	_request_buggy()
	_start_round()


func _exit_tree() -> void:
	_alive = false
	Speech.cancel()


func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D

	push_warning("Image introuvable ou non importée : " + path)
	return null


func _fit_stage() -> void:
	var factor := minf(size.x / W, size.y / H)

	if factor <= 0.0:
		return

	_stage_base = (size - Vector2(W, H) * factor) / 2.0

	for stage in [_world_stage, _hud_stage]:
		stage.scale = Vector2(factor, factor)
		stage.position = _stage_base

	_container.position = _stage_base
	_container.size = Vector2(W, H) * factor


# ---------- Le buggy en 3D, par-dessus le décor ----------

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
	env.ambient_light_color = Color(1.0, 0.97, 0.90)
	env.ambient_light_energy = 0.9

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_world3d.add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, -30.0, 0.0)
	sun.light_energy = 1.2
	_world3d.add_child(sun)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = CAMERA_SIZE
	camera.position = Vector3(0.0, 0.0, 12.0)
	_world3d.add_child(camera)
	camera.current = true


## Le fichier du buggy est lourd : il se charge en arrière-plan, le jeu démarre sans attendre.
func _request_buggy() -> void:
	if not ResourceLoader.exists(BUGGY_PATH):
		push_warning("Buggy introuvable ou non importé : " + BUGGY_PATH)
		_build_fallback_buggy()
		return

	ResourceLoader.load_threaded_request(BUGGY_PATH)
	_loading_buggy = true


func _process(_delta: float) -> void:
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

	_update_buggy()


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


## Comme _accumulate_aabb, mais dans le monde (le nœud doit être dans l'arbre).
func _world_aabb(node: Node, acc: Array) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var box: AABB = node.global_transform * node.mesh.get_aabb()

		if acc.is_empty():
			acc.append(box)
		else:
			acc[0] = (acc[0] as AABB).merge(box)

	for child in node.get_children():
		_world_aabb(child, acc)

## Taille voulue en hauteur ; pieds à y = 0, centré. Renvoie un conteneur (ou null si le modèle est introuvable).
func _load_by_height(path: String, height: float) -> Node3D:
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
		-(box.position.x + box.size.x / 2.0) * s,
		-box.position.y * s,
		-(box.position.z + box.size.z / 2.0) * s,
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


## Copie les animations du pack KayKit_Character_Animations (Rig_Medium) dans le personnage.
func _load_rig_animations(root: Node3D) -> void:
	if root.find_child("Skeleton3D", true, false) == null:
		push_warning("Pas de squelette dans l'avatar : animations ignorées.")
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


## Joue la première animation de l'avatar dont le nom contient l'un des mots.
func _play(keywords: Array, loop: bool) -> void:
	if _avatar_player == null:
		return

	for keyword in keywords:
		for anim_name in _avatar_player.get_animation_list():
			if String(anim_name).to_lower().contains(keyword):
				var animation := _avatar_player.get_animation(anim_name)
				animation.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
				_avatar_player.play(anim_name, 0.1)
				return


## L'avatar du joueur est assis dans le buggy : il en est l'enfant, il roule avec lui.
func _build_avatar(holder: Node3D) -> void:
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

	model.position = AVATAR_POS
	model.rotation.y = AVATAR_YAW
	holder.add_child(model)
	_avatar_player = _find_player(model)
	_play(ANIM_IDLE, true)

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
	print("Buggy : taille du modèle ", box.size, " (si elle paraît bizarre, un décor est peut-être dans le fichier)")
	var extent := maxf(box.size.x, maxf(box.size.y, box.size.z))
	var factor := BUGGY_LENGTH / maxf(extent, 0.0001)
	model.scale = Vector3.ONE * factor
	model.position = Vector3(
		-(box.position.x + box.size.x / 2.0) * factor,
		-box.position.y * factor,
		-(box.position.z + box.size.z / 2.0) * factor,
	)

	var holder := Node3D.new()
	holder.add_child(model)
	holder.position = Vector3(_buggy_x, GROUND_Y, 0.0)
	_world3d.add_child(holder)
	_buggy = holder
	_last_x = _buggy_x

	_prepare_wheels(model)
	_measure_wheel_radius()
	holder.rotation.y = BUGGY_YAW
	_measure_wheel_signs()
	_build_avatar(holder)


## Chaque roue est placée dans un pivot à son centre, sinon elle tournerait autour du centre de la voiture.
## L'axe de la roue est sa dimension la plus fine.
func _prepare_wheels(model: Node3D) -> void:
	_wheels.clear()

	for node_name in WHEEL_NODES:
		var wheel := model.find_child(node_name, true, false) as Node3D

		if wheel == null:
			push_warning("Roue introuvable dans le buggy : " + String(node_name))
			continue

		var acc: Array = []
		_accumulate_aabb(wheel, Transform3D.IDENTITY, acc)
		var parent := wheel.get_parent() as Node3D

		if acc.is_empty() or parent == null:
			push_warning("Roue sans forme visible : " + String(node_name))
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
			"node": wheel, "pivot": pivot, "parent": parent,
			"axis": (wheel_transform.basis * axis_local).normalized(),
			"angle": 0.0, "sign": 1.0,
		})

	if _wheels.size() < WHEEL_NODES.size():
		push_warning("Seules %d roues sur %d ont été trouvées." % [_wheels.size(), WHEEL_NODES.size()])


## Rayon moyen des roues, mesuré avant de tourner le buggy.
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
		total += (float(dims[1]) + float(dims[2])) / 4.0
		count += 1

	if count > 0:
		_wheel_radius = maxf(total / float(count), 0.05)


## Sens de rotation : le buggy avance vers la droite de l'écran, les roues doivent rouler dans ce sens.
func _measure_wheel_signs() -> void:
	for wheel in _wheels:
		var parent: Node3D = wheel["parent"]
		var axis_world: Vector3 = (parent.global_transform.basis * (wheel["axis"] as Vector3)).normalized()
		wheel["sign"] = -1.0 if axis_world.z > 0.0 else 1.0


## Un petit buggy de secours (boîte rouge et 4 roues) si le fichier est absent ou illisible.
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
	holder.position = Vector3(_buggy_x, GROUND_Y, 0.0)
	_world3d.add_child(holder)
	_buggy = holder
	_last_x = _buggy_x
	_build_avatar(holder)


## Les roues tournent selon la distance parcourue ; le buggy tressaute un peu quand il roule.
func _update_buggy() -> void:
	if _buggy == null:
		return

	var dx := _buggy.position.x - _last_x
	_last_x = _buggy.position.x
	_river.buggy_x_px = W / 2.0 + _buggy.position.x * 100.0

	for wheel in _wheels:
		var angle := float(wheel["angle"]) + float(wheel["sign"]) * dx / _wheel_radius
		wheel["angle"] = angle
		var pivot: Node3D = wheel["pivot"]
		pivot.basis = Basis(wheel["axis"] as Vector3, angle)

	var bob := 0.0

	if absf(dx) > 0.0004:
		bob = sin(float(Time.get_ticks_msec()) / 1000.0 * 17.0) * 0.012

	_buggy.position.y = GROUND_Y + bob


func _set_buggy_x(x: float) -> void:
	_buggy_x = x

	if _buggy != null:
		_buggy.position.x = x
		_last_x = x


func _drive_to(x: float, duration: float, linear: bool = false) -> void:
	_buggy_x = x

	if _buggy == null:
		await get_tree().create_timer(duration).timeout
		return

	var tween := create_tween()
	var step := tween.tween_property(_buggy, "position:x", x, duration)

	if not linear:
		step.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	await tween.finished


# ---------- Interface 2D ----------

func _outline(label: Label, outline_size: int = 8) -> void:
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", outline_size)


func _build_hud() -> void:
	_counter = Ui.label("", 22, Color.html("e8fbff"), HORIZONTAL_ALIGNMENT_LEFT)
	_counter.position = Vector2(16.0, 72.0)
	_counter.size = Vector2(300.0, 32.0)
	_outline(_counter, 6)
	_hud_stage.add_child(_counter)

	_speaker = Ui.button("", 30, Ui.ORANGE)
	_speaker.custom_minimum_size = Vector2(92.0, 72.0)
	_speaker.size = Vector2(92.0, 72.0)
	_speaker.position = Vector2(W / 2.0 - 46.0, 16.0)

	var icon := SpeakerIcon.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker.add_child(icon)
	_speaker.pressed.connect(func() -> void:
		if not _current.is_empty() and not _resolving:
			_say_word()
	)
	_hud_stage.add_child(_speaker)

	_progress = HBoxContainer.new()
	_progress.add_theme_constant_override("separation", 8)
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_stage.add_child(_progress)

	var score_star := StarView.new()
	score_star.filled = true
	score_star.position = Vector2(1090.0, 16.0)
	score_star.size = Vector2(48.0, 48.0)
	score_star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_stage.add_child(score_star)

	_score_label = Ui.label("0", 44, Ui.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	_score_label.position = Vector2(1146.0, 10.0)
	_score_label.size = Vector2(130.0, 60.0)
	_outline(_score_label, 8)
	_hud_stage.add_child(_score_label)

	_combo_label = Ui.label("", 30, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_combo_label.position = Vector2(960.0, 70.0)
	_combo_label.size = Vector2(290.0, 44.0)
	_outline(_combo_label, 8)
	_hud_stage.add_child(_combo_label)

	_message = Ui.label("", 32, Color.WHITE)
	_message.position = Vector2(0.0, 664.0)
	_message.size = Vector2(W, 48.0)
	_outline(_message, 8)
	_hud_stage.add_child(_message)


func _update_score() -> void:
	_score_label.text = str(_points)

	if _combo >= 2:
		_combo_label.text = "Combo x%d" % Score.multiplier(_combo)
	else:
		_combo_label.text = ""


func _refresh_progress() -> void:
	for child in _progress.get_children():
		_progress.remove_child(child)
		child.queue_free()

	for i in _rounds.size():
		var star := StarView.new()
		star.filled = i < _correct
		star.custom_minimum_size = Vector2(30.0, 30.0)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_progress.add_child(star)

	_progress.position = Vector2(W / 2.0 - float(_rounds.size()) * 19.0, 94.0)


func _popup(pos: Vector2, gained: int) -> void:
	var label := Ui.label("+%d" % gained, 64, GOLD)
	label.size = Vector2(200.0, 80.0)
	label.position = pos - Vector2(100.0, 40.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outline(label, 10)
	_hud_stage.add_child(label)

	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 90.0, 0.9)
	tween.tween_property(label, "modulate:a", 0.0, 0.5).set_delay(0.4)
	tween.finished.connect(label.queue_free)


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade_rect, "color:a", alpha, 0.45)
	await tween.finished


func _apply_palette(index: int) -> void:
	var palette: Dictionary = PALETTES[index % PALETTES.size()]
	_backdrop.palette = palette
	_backdrop.queue_redraw()
	_river.palette = palette
	_river.queue_redraw()

	var water_material := _water.material as ShaderMaterial
	water_material.set_shader_parameter("top_color", palette["water_top"])
	water_material.set_shader_parameter("bottom_color", palette["water_bottom"])


## Une félicitation au hasard, jamais la même deux fois de suite. Seules les phrases déjà enregistrées sont
## proposées (sinon la synthèse vocale parlerait avec une autre voix) ; à défaut, la première.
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


# ---------- Déroulement ----------

func _start_round() -> void:
	_locked = true
	_resolving = false
	_errors_here = 0
	_river.enabled = false
	_play(ANIM_IDLE, true)
	_current = _rounds[_round_index]
	_apply_palette(_round_index)
	_river.set_word(String(_current["left"]), String(_current["right"]))
	_set_buggy_x(START_X)
	_counter.text = "Pont %d sur %d" % [_round_index + 1, _rounds.size()]
	_message.text = ""
	_refresh_progress()

	await _fade_to(0.0)

	if not _alive:
		return

	await _drive_to(PARK_X, 1.5)

	if not _alive:
		return

	# La consigne n'est dite qu'une fois, au tout début.
	if _round_index == 0:
		await Speech.speak(VOICE_INTRO)

		if not _alive:
			return

		await get_tree().create_timer(0.3).timeout

		if not _alive:
			return

	await _say_word()

	if not _alive:
		return

	_message.text = TOUCH_MESSAGE
	_river.enabled = true
	_locked = false
	_spawn_wave()


func _say_word() -> void:
	await Speech.speak(String(_current["word"]))


func _spawn_wave() -> void:
	if not _alive or _resolving or _current.is_empty():
		return

	_river.spawn_wave(Volcano.shuffled(_current["choices"], _rng), float(_config["speed"]))


func _on_wave_done() -> void:
	if _resolving or _locked or not _alive:
		return

	await get_tree().create_timer(0.8).timeout

	if _resolving or _locked or not _alive:
		return

	_spawn_wave()


func _on_log_tapped(id: int) -> void:
	if _locked or _resolving:
		return

	var text := _river.text_of(id)

	if text.is_empty():
		return

	if text == String(_current["group"]):
		_on_correct(id)
	else:
		_on_wrong(id)


func _on_wrong(id: int) -> void:
	_errors += 1
	_errors_here += 1
	_combo = 0
	_update_score()
	_river.sink(id)
	_message.text = "Plouf ! Essaie encore !"
	Speech.speak(VOICE_RETRY)

	# Après quelques erreurs, le bon rondin se met à briller.
	if _errors_here >= Logic.HELP_AFTER_ERRORS:
		_river.hint_text = String(_current["group"])


func _on_correct(id: int) -> void:
	_resolving = true
	_locked = true
	_river.enabled = false
	_river.choose(id)

	await _river.landed

	if not _alive:
		return

	_correct += 1
	_combo += 1
	var gained := Score.answer_points(_combo)
	_points += gained
	_update_score()
	_refresh_progress()
	_river.hint_text = ""
	_popup(_river.gap_rect().get_center() + Vector2(0.0, -50.0), gained)
	_message.text = "Bravo !"
	_play(ANIM_CHEER, false)

	await Speech.speak(_praise())

	if not _alive:
		return

	await get_tree().create_timer(0.25).timeout

	if not _alive:
		return

	# Le pont est reconstitué : le buggy le traverse.
	await _drive_to(EXIT_X, 2.8, true)

	if not _alive:
		return

	if _round_index + 1 >= _rounds.size():
		finished.emit({
			"stars": Logic.stars_from_errors(_errors),
			"accuracy": Logic.accuracy_from(_correct, _errors),
		})
		return

	await _fade_to(1.0)

	if not _alive:
		return

	_round_index += 1
	_start_round()
