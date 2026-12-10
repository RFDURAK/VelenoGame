extends Node3D
## Tek haritalık oynanabilir prototip (3D görünüm).
##
## Oyun mantığı düz bir harita üzerinde (390x844 "piksel" koordinatı, y aşağı doğru) çalışır,
## görünüm ise bunu 3D sahneye çevirir: 40 piksel = 1 birim, harita y'si 3D'de z ekseni.
## Üstte taş tapınakta duran tanrı ve koridorun sonundaki geçit, ortada sığ lagünün altındaki
## kum koridoru, altta kontrol paneli.

const Cfg = preload("res://scripts/config.gd")
const Models = preload("res://scripts/models.gd")
const WaterShader = preload("res://shaders/water.gdshader")

# MARK: Harita (piksel koordinatı, y aşağı doğru artar)

const PATH_POINTS := [
	Vector2(-30, 684), Vector2(300, 684), Vector2(300, 544), Vector2(90, 544),
	Vector2(90, 394), Vector2(300, 394), Vector2(300, 244), Vector2(195, 244), Vector2(195, 119),
]

const SPOT_POSITIONS := [
	Vector2(60, 614), Vector2(150, 614), Vector2(230, 614), Vector2(355, 614),
	Vector2(30, 469), Vector2(160, 469), Vector2(240, 469), Vector2(330, 469),
	Vector2(60, 319), Vector2(150, 319), Vector2(230, 319), Vector2(355, 319),
	Vector2(115, 174), Vector2(275, 174),
]

const PANEL_TOP := 734.0
const GOD_POS := Vector2(195, 22)

# MARK: 3D ölçüler

const PX := 40.0                       # 1 birim = 40 piksel
const CENTER := Vector2(195, 422)
const WATER_Y := 0.9                   # su yüzeyi yüksekliği
const SWIM_Y := 0.5                    # balıkların yüzdüğü derinlik
const PILLAR_TOP := 1.15               # olta sütunlarının üstü
const TEMPLE_TOP := 1.5
const CREATURE_SCALE := 1.6         # yer tutucu modeller için görünür boy çarpanı
const TOWER_SCALE := 1.35

const COLOR_PINK := Color(1.0, 0.45, 0.65)


static func to3d(p: Vector2, y := 0.0) -> Vector3:
	return Vector3((p.x - CENTER.x) / PX, y, (p.y - CENTER.y) / PX)


static func to2d(v: Vector3) -> Vector2:
	return Vector2(v.x * PX + CENTER.x, v.z * PX + CENTER.y)


# MARK: Varlıklar

class Creature:
	var kind: String
	var data: Dictionary
	var hp: int
	var max_hp: int
	var traveled := 0.0
	var pos := Vector2.ZERO
	var dir := Vector2.RIGHT
	var slow_timer := 0.0
	var stun_timer := 0.0
	var satiety := 0.0
	var eating := false
	var airborne := false
	var jump_phase := 0.0
	var jump_clock := 0.0
	var dying := false
	var death_type := ""     # "caught", "burst", "gate"
	var death_t := 0.0
	var death_to := Vector2.ZERO
	var node: Node3D
	var model: Node3D
	var hp_bar: MeshInstance3D
	var sat_bar: MeshInstance3D
	var wiggle_seed := 0.0

	func _init(k: String) -> void:
		kind = k
		data = Cfg.CREATURES[k]
		hp = data["hp"]
		max_hp = hp
		jump_clock = randf_range(0.0, 1.5)
		wiggle_seed = randf_range(0.0, 10.0)


class Tower:
	var kind: String
	var data: Dictionary
	var spot: int
	var pos: Vector2
	var cooldown := 0.0
	var grow := 0.0
	var node: Node3D
	var fisher: Node3D
	var tip: Node3D

	func _init(k: String, spot_index: int, p: Vector2) -> void:
		kind = k
		data = Cfg.TOWERS[k]
		spot = spot_index
		pos = p

	func tip_position() -> Vector3:
		if tip and tip.is_inside_tree():
			return tip.global_position
		return node.global_position + Vector3(0, 1.0, 0)


class Bait:
	var tower: Tower
	var target: Creature
	var pos: Vector2
	var dest: Vector2
	var start_h := 2.0
	var total := 1.0
	var node: MeshInstance3D

	func _init(t: Tower, c: Creature, start2d: Vector2, height: float) -> void:
		tower = t
		target = c
		pos = start2d
		start_h = height
		dest = c.pos
		total = maxf(pos.distance_to(dest), 1.0)


class Pile:
	var pos: Vector2
	var time_left: float
	var node: Node3D

	func _init(p: Vector2) -> void:
		pos = p
		time_left = Cfg.BAIT_PILE_DURATION


class Fx:
	var type: String        # "text", "ring", "bolt", "throw", "light"
	var pos := Vector2.ZERO
	var t := 0.0
	var duration := 0.6
	var radius := 0.0
	var node: Node3D
	var materials: Array = []


# MARK: Durum

var seg_lengths: Array = []
var path_total := 0.0

var spot_towers: Array = []   # her inşa noktası için Tower ya da null
var spot_nodes: Array = []    # her inşa noktasının halkası (boşken görünür)
var towers: Array = []
var creatures: Array = []
var baits: Array = []
var piles: Array = []
var effects: Array = []

var lives := Cfg.STARTING_LIVES
var gold := Cfg.STARTING_GOLD
var next_wave := 0
var wave_in_progress := false
var spawn_queue: Array = []   # [zaman, canlı türü]
var wave_clock := 0.0

var lightning_cd := 0.0
var bait_stock := Cfg.BAIT_STOCK_MAX
var bait_regen := 0.0

var armed := ""               # "", "lightning", "bait"
var selected_spot := -1
var selected_tower: Tower = null
var game_over := false
var shake_time := 0.0
var shake_power := 0.0
var clock := 0.0

# 3D sahne
var camera: Camera3D
var actors: Node3D            # canlılar, kuleler, yemler, efektler
var line_mesh: ImmediateMesh
var line_material: StandardMaterial3D
var range_disc: MeshInstance3D
var god: Node3D
var staff_tip: Node3D
var gate_shield: Node3D
var bar_hp_mat: StandardMaterial3D
var bar_sat_mat: StandardMaterial3D

# Arayüz
var ui: CanvasLayer
var lives_label: Label
var gold_label: Label
var wave_label: Label
var toast_label: Label
var toast_time := 0.0
var hint_label: Label
var button_row: HBoxContainer
var lightning_btn: Button
var bait_btn: Button
var wave_btn: Button
var tower_btns: Array = []    # [Button, tür]
var overlay: Control
var flash_rect: ColorRect

# Demo modu (otomatik test için: "-- --demo", ekran görüntüsü için "-- --demo --shots")
var is_demo := false
var take_shots := false
var shot_times := [3.0, 33.0, 92.0]
var demo_clock := 0.0
var demo_bait_thrown := false
var demo_log_clock := 0.0
const DEMO_PLAN := [[1, "lrf"], [2, "lrf"], [6, "surf"], [9, "jig"], [5, "spin"], [10, "aji"], [13, "lrf"], [12, "surf"]]


# MARK: Kurulum

func _ready() -> void:
	randomize()
	var args := OS.get_cmdline_user_args()
	is_demo = "--demo" in args
	take_shots = "--shots" in args
	for i in range(PATH_POINTS.size() - 1):
		var l: float = PATH_POINTS[i].distance_to(PATH_POINTS[i + 1])
		seg_lengths.append(l)
		path_total += l
	_build_world()
	_build_ui()
	reset_game()


func reset_game() -> void:
	for t in towers:
		t.node.queue_free()
	for c in creatures:
		c.node.queue_free()
	for b in baits:
		b.node.queue_free()
	for p in piles:
		p.node.queue_free()
	for fx in effects:
		if fx.node:
			fx.node.queue_free()
	spot_towers = []
	for i in SPOT_POSITIONS.size():
		spot_towers.append(null)
		spot_nodes[i].visible = true
	towers = []
	creatures = []
	baits = []
	piles = []
	effects = []
	lives = Cfg.STARTING_LIVES
	gold = Cfg.STARTING_GOLD
	next_wave = 0
	wave_in_progress = false
	spawn_queue = []
	wave_clock = 0.0
	lightning_cd = 0.0
	bait_stock = Cfg.BAIT_STOCK_MAX
	bait_regen = 0.0
	armed = ""
	selected_spot = -1
	selected_tower = null
	game_over = false
	if overlay:
		overlay.queue_free()
		overlay = null
	_refresh_panel()
	_update_hud()
	show_toast("Sütunlara olta kur, sonra dalgayı başlat!")


# MARK: 3D dünya

func _build_world() -> void:
	# ortam ve ışık
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.35, 0.5)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.65, 0.8, 0.9)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 0.9
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)

	# kamera: eğik, ortografik ("masa üstü" görünüm)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 10.8
	camera.near = 0.5
	camera.far = 100.0
	add_child(camera)
	var target := Vector3(0, 0, -1.85)
	var pitch := deg_to_rad(60.0)
	camera.position = target + Vector3(0, sin(pitch), cos(pitch)) * 30.0
	camera.look_at(target, Vector3.UP)
	camera.current = true

	# deniz tabanı
	add_child(Models.part(_plane(Vector2(40, 50)), Models.mat(Color(0.08, 0.3, 0.38), 1.0), Vector3(0, -0.02, -2)))

	# kum koridor
	var sand := Models.mat(Color(0.92, 0.74, 0.45), 0.95)
	var sand_edge := Models.mat(Color(0.62, 0.48, 0.3), 0.95)
	for i in range(PATH_POINTS.size() - 1):
		var a := to3d(PATH_POINTS[i])
		var b := to3d(PATH_POINTS[i + 1])
		var mid := (a + b) / 2.0
		var length := a.distance_to(b)
		var horizontal := absf(a.z - b.z) < 0.01
		var size := Vector3(length, 0.06, 1.2) if horizontal else Vector3(1.2, 0.06, length)
		add_child(Models.part(Models.box(size), sand, mid + Vector3(0, 0.03, 0)))
		var edge_size := Vector3(length, 0.04, 1.45) if horizontal else Vector3(1.45, 0.04, length)
		add_child(Models.part(Models.box(edge_size), sand_edge, mid + Vector3(0, 0.01, 0)))
	for p in PATH_POINTS:
		add_child(Models.part(Models.cylinder(0.6, 0.6, 0.06, 12), sand, to3d(p, 0.03)))
		add_child(Models.part(Models.cylinder(0.72, 0.72, 0.04, 12), sand_edge, to3d(p, 0.01)))

	_build_decor()

	# olta sütunları ve boş nokta halkaları
	for i in SPOT_POSITIONS.size():
		var sp: Vector2 = SPOT_POSITIONS[i]
		var pillar := Models.make_pillar(PILLAR_TOP)
		pillar.position = to3d(sp)
		add_child(pillar)
		var marker := Node3D.new()
		marker.position = to3d(sp, PILLAR_TOP + 0.02)
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.3
		torus.outer_radius = 0.38
		torus.rings = 24
		torus.ring_segments = 4
		ring.mesh = torus
		ring.material_override = Models.unshaded(Color(1, 1, 1, 0.75))
		ring.name = "Ring"
		marker.add_child(ring)
		var plus := Label3D.new()
		plus.text = "+"
		plus.font_size = 64
		plus.pixel_size = 0.008
		plus.outline_size = 12
		plus.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		plus.position = Vector3(0, 0.2, 0)
		marker.add_child(plus)
		add_child(marker)
		spot_nodes.append(marker)

	# tapınak, tanrı ve geçit
	var temple := Models.make_temple()
	temple.position = to3d(GOD_POS)
	add_child(temple)
	god = Models.make_god()
	god.position = to3d(GOD_POS, TEMPLE_TOP)
	god.scale = Vector3.ONE * 1.3
	add_child(god)
	staff_tip = god.find_child("StaffTip", true, false) as Node3D
	var gate := Models.make_gate()
	gate.position = to3d(PATH_POINTS[PATH_POINTS.size() - 1]) + Vector3(0, 0, 0.3)
	add_child(gate)
	gate_shield = gate.find_child("Shield", true, false) as Node3D

	# su yüzeyi
	var water := MeshInstance3D.new()
	var plane := _plane(Vector2(40, 50))
	plane.subdivide_width = 40
	plane.subdivide_depth = 50
	water.mesh = plane
	var wmat := ShaderMaterial.new()
	wmat.shader = WaterShader
	water.material_override = wmat
	water.position = Vector3(0, WATER_Y, -2)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

	# hareketli şeyler
	actors = Node3D.new()
	add_child(actors)

	line_mesh = ImmediateMesh.new()
	line_material = Models.unshaded(Color(1, 1, 1, 0.85))
	var lines := MeshInstance3D.new()
	lines.mesh = line_mesh
	lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lines)

	range_disc = MeshInstance3D.new()
	range_disc.mesh = Models.cylinder(1.0, 1.0, 0.02, 48)
	range_disc.material_override = Models.unshaded(Color(1, 1, 1, 0.18))
	range_disc.visible = false
	range_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(range_disc)

	bar_hp_mat = Models.unshaded(Color(0.3, 0.95, 0.4), true)
	bar_hp_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bar_hp_mat.billboard_keep_scale = true
	bar_sat_mat = Models.unshaded(COLOR_PINK, true)
	bar_sat_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bar_sat_mat.billboard_keep_scale = true


func _plane(size: Vector2) -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = size
	return p


func _dist_to_path(p: Vector2) -> float:
	var best := INF
	for i in range(PATH_POINTS.size() - 1):
		var a: Vector2 = PATH_POINTS[i]
		var b: Vector2 = PATH_POINTS[i + 1]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		best = minf(best, p.distance_to(q))
	return best


func _near_spot(p: Vector2, r: float) -> bool:
	for sp in SPOT_POSITIONS:
		if p.distance_to(sp) < r:
			return true
	return false


func _build_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# koridor duvarları: kenar boyunca kaya, mercan ve yosun
	for i in range(PATH_POINTS.size() - 1):
		var a: Vector2 = PATH_POINTS[i]
		var b: Vector2 = PATH_POINTS[i + 1]
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x)
		var length := a.distance_to(b)
		var s := 0.0
		while s <= length:
			for side in [-1.0, 1.0]:
				var p: Vector2 = a + d * s + n * side * rng.randf_range(36.0, 44.0)
				if _dist_to_path(p) < 32.0 or _near_spot(p, 30.0) or p.x < -40 or p.x > 430 or p.y < 140:
					continue
				_place_decor(rng, p, rng.randf())
			s += rng.randf_range(24.0, 34.0)
	# açık alanlara serpiştirilmiş süsler
	for i in 60:
		var p := Vector2(rng.randf_range(-20, 410), rng.randf_range(150, 760))
		if _dist_to_path(p) < 40.0 or _near_spot(p, 32.0):
			continue
		_place_decor(rng, p, rng.randf())


func _place_decor(rng: RandomNumberGenerator, p: Vector2, roll: float) -> void:
	var node: Node3D
	if roll < 0.45:
		node = Models.make_rock(rng)
	elif roll < 0.8:
		node = Models.make_coral(rng)
	else:
		node = Models.make_seaweed(rng)
	node.position = to3d(p)
	node.rotation.y = rng.randf_range(0, TAU)
	add_child(node)


# MARK: Yol

func sample_path(d: float) -> Array:
	var remaining := maxf(d, 0.0)
	for i in seg_lengths.size():
		var length: float = seg_lengths[i]
		var a: Vector2 = PATH_POINTS[i]
		var b: Vector2 = PATH_POINTS[i + 1]
		if remaining <= length or i == seg_lengths.size() - 1:
			var t := clampf(remaining / length, 0.0, 1.0) if length > 0.0 else 0.0
			return [a.lerp(b, t), (b - a).normalized()]
		remaining -= length
	return [PATH_POINTS[PATH_POINTS.size() - 1], Vector2.UP]


# MARK: Arayüz

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)

	var top_bar := ColorRect.new()
	top_bar.color = Color(0.05, 0.1, 0.18, 0.55)
	top_bar.position = Vector2.ZERO
	top_bar.size = Vector2(390, 62)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(top_bar)

	lives_label = _make_label(20, HORIZONTAL_ALIGNMENT_LEFT)
	lives_label.position = Vector2(12, 6)
	lives_label.size = Vector2(150, 30)
	lives_label.add_theme_color_override("font_color", Color(1, 0.6, 0.6))
	ui.add_child(lives_label)

	gold_label = _make_label(20, HORIZONTAL_ALIGNMENT_RIGHT)
	gold_label.position = Vector2(228, 6)
	gold_label.size = Vector2(150, 30)
	gold_label.add_theme_color_override("font_color", Color(1, 0.88, 0.4))
	ui.add_child(gold_label)

	wave_label = _make_label(15, HORIZONTAL_ALIGNMENT_LEFT)
	wave_label.position = Vector2(12, 34)
	wave_label.size = Vector2(150, 24)
	ui.add_child(wave_label)

	toast_label = _make_label(17, HORIZONTAL_ALIGNMENT_CENTER)
	toast_label.position = Vector2(0, 66)
	toast_label.size = Vector2(390, 28)
	ui.add_child(toast_label)

	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.position = Vector2.ZERO
	flash_rect.size = Vector2(390, 844)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(flash_rect)

	var panel := ColorRect.new()
	panel.color = Color(0.08, 0.1, 0.16, 0.92)
	panel.position = Vector2(0, PANEL_TOP)
	panel.size = Vector2(390, 844 - PANEL_TOP)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(panel)

	hint_label = _make_label(13, HORIZONTAL_ALIGNMENT_CENTER)
	hint_label.position = Vector2(0, PANEL_TOP + 4)
	hint_label.size = Vector2(390, 22)
	hint_label.modulate = Color(1, 1, 1, 0.8)
	ui.add_child(hint_label)

	button_row = HBoxContainer.new()
	button_row.position = Vector2(6, PANEL_TOP + 30)
	button_row.size = Vector2(378, 66)
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	button_row.add_theme_constant_override("separation", 6)
	ui.add_child(button_row)


func _make_label(font_size: int, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("outline_size", 5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_button(text: String, color: Color, min_size: Vector2, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", 14)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = color.darkened(0.2) if state == "pressed" else color
		if state == "disabled":
			sb.bg_color = Color(color.r, color.g, color.b, 0.35)
		sb.set_corner_radius_all(12)
		sb.set_border_width_all(2)
		sb.border_color = Color(1, 1, 1, 0.85)
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 3
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.45))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	b.add_theme_constant_override("outline_size", 4)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	button_row.add_child(b)
	return b


func _refresh_panel() -> void:
	for c in button_row.get_children():
		button_row.remove_child(c)
		c.queue_free()
	lightning_btn = null
	bait_btn = null
	wave_btn = null
	tower_btns = []

	if armed != "":
		hint_label.text = "Şimşek için koridora dokun" if armed == "lightning" else "Yemi atmak için koridora dokun"
		_make_button("İptal", Color(0.35, 0.35, 0.35), Vector2(140, 56), func():
			armed = ""
			_refresh_panel())
	elif selected_spot >= 0:
		hint_label.text = "Olta seç (yem = mermi)"
		for kind in Cfg.TOWER_ORDER:
			var d: Dictionary = Cfg.TOWERS[kind]
			var b := _make_button("%s\n%d altın" % [d["title"], d["cost"]], d["color"].darkened(0.15), Vector2(68, 60),
				func(): _on_build(kind))
			tower_btns.append([b, kind])
	elif selected_tower != null:
		var d: Dictionary = selected_tower.data
		hint_label.text = "%s · yem: %s · menzil %d" % [d["title"], d["bait"], int(d["range"])]
		var refund := int(float(d["cost"]) * Cfg.SELL_REFUND_RATE)
		_make_button("Topla\n+%d altın" % refund, Color(0.65, 0.30, 0.20), Vector2(140, 56), func():
			_sell(selected_tower)
			_clear_selection()
			_refresh_panel())
		_make_button("Kapat", Color(0.35, 0.35, 0.35), Vector2(140, 56), func():
			_clear_selection()
			_refresh_panel())
	else:
		hint_label.text = "Boş bir sütuna dokunup olta kur"
		lightning_btn = _make_button("Şimşek", Color(0.30, 0.30, 0.8), Vector2(118, 60), func():
			_clear_selection()
			armed = "lightning"
			_refresh_panel())
		bait_btn = _make_button("Yem at", Color(0.75, 0.42, 0.35), Vector2(118, 60), func():
			_clear_selection()
			armed = "bait"
			_refresh_panel())
		wave_btn = _make_button("Dalga", Color(0.20, 0.6, 0.38), Vector2(118, 60), func():
			start_next_wave()
			_refresh_panel())
	_update_selection_visuals()
	_update_buttons()


func _update_buttons() -> void:
	if lightning_btn:
		if lightning_cd > 0.0:
			lightning_btn.text = "Şimşek\n%d sn" % int(ceil(lightning_cd))
			lightning_btn.disabled = true
		else:
			lightning_btn.text = "Şimşek\nhazır"
			lightning_btn.disabled = false
	if bait_btn:
		bait_btn.text = "Yem at\n%d/%d" % [bait_stock, Cfg.BAIT_STOCK_MAX]
		bait_btn.disabled = bait_stock <= 0
	if wave_btn:
		if wave_in_progress:
			wave_btn.text = "Dalga\nsürüyor"
			wave_btn.disabled = true
		else:
			wave_btn.text = "Dalga başlat\n%d/%d" % [mini(next_wave + 1, Cfg.WAVES.size()), Cfg.WAVES.size()]
			wave_btn.disabled = next_wave >= Cfg.WAVES.size()
	for entry in tower_btns:
		var d: Dictionary = Cfg.TOWERS[entry[1]]
		entry[0].disabled = gold < int(d["cost"])


func _update_hud() -> void:
	lives_label.text = "Can %d" % lives
	gold_label.text = "Altın %d" % gold
	var shown := next_wave if wave_in_progress else mini(next_wave + 1, Cfg.WAVES.size())
	wave_label.text = "Dalga %d/%d" % [shown, Cfg.WAVES.size()]


func show_toast(text: String) -> void:
	toast_label.text = text
	toast_time = 2.7
	toast_label.modulate.a = 1.0


func _update_selection_visuals() -> void:
	for i in spot_nodes.size():
		var ring := (spot_nodes[i] as Node3D).get_node("Ring") as MeshInstance3D
		var m := ring.material_override as StandardMaterial3D
		m.albedo_color = Color(1, 0.9, 0.2, 1) if i == selected_spot else Color(1, 1, 1, 0.75)
	if selected_tower != null:
		var r: float = float(selected_tower.data["range"]) / PX
		range_disc.position = to3d(selected_tower.pos, WATER_Y + 0.05)
		range_disc.scale = Vector3(r, 1, r)
		range_disc.visible = true
	else:
		range_disc.visible = false


# MARK: Dokunma

## Ekrandaki noktadan çıkan ışının `height` yüksekliğindeki düzlemi kestiği harita noktası
func _screen_to_map(screen: Vector2, height := 0.0) -> Variant:
	var origin := camera.project_ray_origin(screen)
	var normal := camera.project_ray_normal(screen)
	if absf(normal.y) < 0.0001:
		return null
	var t := (height - origin.y) / normal.y
	return to2d(origin + normal * t)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if game_over:
		return
	var screen := get_viewport().get_mouse_position()
	var hit: Variant = _screen_to_map(screen)
	if hit == null:
		return
	var p: Vector2 = hit
	var in_field := p.y > 100.0 and p.y < 760.0 and p.x > -20.0 and p.x < 410.0

	if armed == "lightning":
		if in_field:
			cast_lightning(p)
		armed = ""
		_refresh_panel()
		return
	if armed == "bait":
		if in_field:
			throw_bait(p)
		armed = ""
		_refresh_panel()
		return

	_clear_selection()
	# sütun tepesi yüksekte; o yükseklikteki düzlemle kesişimi de dene
	var top_hit: Variant = _screen_to_map(screen, PILLAR_TOP)
	var candidates: Array = [p]
	if top_hit != null:
		candidates.append(top_hit)
	for q in candidates:
		for t in towers:
			if t.pos.distance_to(q) < 26.0:
				selected_tower = t
				break
		if selected_tower != null:
			break
	if selected_tower == null:
		for q in candidates:
			for i in SPOT_POSITIONS.size():
				if spot_towers[i] == null and SPOT_POSITIONS[i].distance_to(q) < 26.0:
					selected_spot = i
					break
			if selected_spot >= 0:
				break
	_refresh_panel()


func _clear_selection() -> void:
	selected_spot = -1
	selected_tower = null


func _on_build(kind: String) -> void:
	if selected_spot >= 0:
		build(kind, selected_spot)
	_clear_selection()
	_refresh_panel()


# MARK: Kule kurma / toplama

func build(kind: String, spot: int) -> void:
	var cost: int = Cfg.TOWERS[kind]["cost"]
	if gold < cost or spot_towers[spot] != null:
		return
	gold -= cost
	var t := Tower.new(kind, spot, SPOT_POSITIONS[spot])
	t.node = Models.make_tower(kind, t.data)
	t.node.position = to3d(t.pos, PILLAR_TOP)
	t.node.scale = Vector3.ONE * 0.2 * TOWER_SCALE
	actors.add_child(t.node)
	t.fisher = t.node.get_node("Fisher") as Node3D
	t.tip = t.fisher.find_child("RodTip", true, false) as Node3D
	towers.append(t)
	spot_towers[spot] = t
	(spot_nodes[spot] as Node3D).visible = false
	_update_hud()


func _sell(t: Tower) -> void:
	if t == null:
		return
	gold += int(float(t.data["cost"]) * Cfg.SELL_REFUND_RATE)
	spot_towers[t.spot] = null
	(spot_nodes[t.spot] as Node3D).visible = true
	towers.erase(t)
	var remaining: Array = []
	for b in baits:
		if b.tower == t:
			b.node.queue_free()
		else:
			remaining.append(b)
	baits = remaining
	t.node.queue_free()
	_update_hud()


# MARK: Dalgalar

func start_next_wave() -> void:
	if wave_in_progress or next_wave >= Cfg.WAVES.size():
		return
	var queue: Array = []
	for group in Cfg.WAVES[next_wave]:
		for i in int(group["count"]):
			queue.append([float(group["delay"]) + float(i) * float(group["interval"]), group["kind"]])
	queue.sort_custom(func(a, b): return a[0] < b[0])
	spawn_queue = queue
	wave_clock = 0.0
	next_wave += 1
	wave_in_progress = true
	show_toast("Dalga %d geliyor!" % next_wave)
	_update_hud()


func _update_spawns(dt: float) -> void:
	if not wave_in_progress:
		return
	wave_clock += dt
	while spawn_queue.size() > 0 and spawn_queue[0][0] <= wave_clock:
		var entry: Array = spawn_queue.pop_front()
		_spawn(entry[1])


func _spawn(kind: String) -> void:
	var c := Creature.new(kind)
	var s := sample_path(0.0)
	c.pos = s[0]
	c.dir = s[1]
	c.node = Models.make_creature(kind, c.data)
	c.model = c.node.get_node("Model") as Node3D
	c.node.position = to3d(c.pos, _base_height(c))
	c.model.rotation.y = _yaw(c.dir)
	c.hp_bar = _make_bar(bar_hp_mat, 1.0)
	c.sat_bar = _make_bar(bar_sat_mat, 1.12)
	c.node.add_child(c.hp_bar)
	c.node.add_child(c.sat_bar)
	actors.add_child(c.node)
	creatures.append(c)


func _make_bar(material: Material, height: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.08)
	var bar := MeshInstance3D.new()
	bar.mesh = q
	bar.material_override = material
	bar.position = Vector3(0, height, 0)
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar.visible = false
	return bar


func _check_wave_end() -> void:
	if not wave_in_progress or spawn_queue.size() > 0 or creatures.size() > 0:
		return
	wave_in_progress = false
	var bonus := Cfg.wave_bonus(next_wave)
	gold += bonus
	_update_hud()
	if next_wave >= Cfg.WAVES.size():
		end_game(true)
	else:
		show_toast("Dalga %d bitti! +%d altın" % [next_wave, bonus])


# MARK: Oyun döngüsü

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	clock += dt
	if toast_time > 0.0:
		toast_time -= dt
		toast_label.modulate.a = clampf(toast_time / 0.5, 0.0, 1.0)
	_update_effects(dt)
	_update_shake(dt)

	if not game_over:
		_update_abilities(dt)
		_update_spawns(dt)
		_update_piles(dt)
		_update_creatures(dt)
		_update_towers(dt)
		_update_baits(dt)
		_check_wave_end()
		if is_demo:
			_run_demo(dt)
		_update_buttons()
	_update_dying(dt)
	_sync_visuals(dt)


func _update_abilities(dt: float) -> void:
	if lightning_cd > 0.0:
		lightning_cd = maxf(0.0, lightning_cd - dt)
	if bait_stock < Cfg.BAIT_STOCK_MAX:
		bait_regen += dt
		if bait_regen >= Cfg.BAIT_REGEN_TIME:
			bait_regen = 0.0
			bait_stock += 1
	else:
		bait_regen = 0.0


func _update_creatures(dt: float) -> void:
	for c in creatures:
		if c.dying:
			continue
		if c.data["jumps"]:
			c.jump_clock += dt
			var cycle := fmod(c.jump_clock, 2.6)
			c.airborne = cycle > 1.7 and not c.eating and c.stun_timer <= 0.0
			c.jump_phase = (cycle - 1.7) / 0.9 if c.airborne else 0.0

		if c.stun_timer > 0.0:
			c.stun_timer -= dt
			continue

		var at_pile := false
		for pile in piles:
			if pile.pos.distance_to(c.pos) <= Cfg.BAIT_PILE_RADIUS:
				at_pile = true
				break
		if at_pile:
			c.eating = true
			c.satiety += dt
			if c.satiety >= float(c.data["satiety"]):
				_burst(c)
			continue
		c.eating = false

		if c.slow_timer > 0.0:
			c.slow_timer -= dt
		var speed: float = c.data["speed"]
		if c.slow_timer > 0.0:
			speed *= 0.55
		if c.airborne:
			speed *= 1.3
		c.traveled += speed * dt

		if c.traveled >= path_total:
			_reach_gate(c)
			continue
		var s := sample_path(c.traveled)
		c.pos = s[0]
		c.dir = s[1]


func _update_dying(dt: float) -> void:
	var alive: Array = []
	for c in creatures:
		if c.dying:
			c.death_t += dt
			if c.death_type == "caught":
				c.pos = c.pos.lerp(c.death_to, minf(1.0, dt * 8.0))
			if c.death_t < 0.4:
				alive.append(c)
			else:
				c.node.queue_free()
		else:
			alive.append(c)
	creatures = alive


func _living_count() -> int:
	var n := 0
	for c in creatures:
		if not c.dying:
			n += 1
	return n


func _reach_gate(c: Creature) -> void:
	c.dying = true
	c.death_type = "gate"
	lives -= 1
	_shake(0.25)
	_update_hud()
	if lives <= 0:
		lives = 0
		_update_hud()
		end_game(false)


func _update_towers(dt: float) -> void:
	for t in towers:
		t.grow = minf(1.0, t.grow + dt * 6.0)
		if t.cooldown > 0.0:
			t.cooldown -= dt
		if t.cooldown > 0.0:
			continue
		# menzildeki, yakalanabilecek, en önde giden canlı
		var best: Creature = null
		for c in creatures:
			if c.dying:
				continue
			if c.pos.distance_to(t.pos) > float(t.data["range"]):
				continue
			if Cfg.catch_chance(t.kind, c.kind) <= 0.0:
				continue
			if c.airborne and not t.data["air"]:
				continue
			if best == null or c.traveled > best.traveled:
				best = c
		if best == null:
			continue
		t.fisher.rotation.y = _yaw(best.pos - t.pos)   # atış anında hedefe dön
		t.cooldown = float(t.data["cooldown"])
		var tip: Vector3 = t.tip_position()
		var b := Bait.new(t, best, to2d(tip), tip.y)
		var r := 0.09 if t.kind == "jig" else 0.07
		b.node = Models.part(Models.sphere(r, 8, 4), Models.mat(t.data["color"], 0.3, 0.6))
		b.node.position = tip
		actors.add_child(b.node)
		baits.append(b)


func _update_baits(dt: float) -> void:
	var remaining: Array = []
	for b in baits:
		if b.target != null and not b.target.dying:
			b.dest = b.target.pos
		var d: float = b.pos.distance_to(b.dest)
		var step: float = float(b.tower.data["bait_speed"]) * dt
		if d <= maxf(step, 6.0):
			b.pos = b.dest
			b.node.queue_free()
			_resolve(b)
			continue
		b.pos += (b.dest - b.pos) / d * step
		remaining.append(b)
	baits = remaining


func _resolve(b: Bait) -> void:
	var td: Dictionary = b.tower.data
	if td["slow"]:
		for c in creatures:
			if not c.dying and c.pos.distance_to(b.pos) < 45.0:
				c.slow_timer = 1.5
		_ring(b.pos, 45.0, Color(1, 1, 0.3, 0.7), 0.45)

	var target := b.target
	if target == null or target.dying:
		return
	if target.airborne and not td["air"]:
		_float_text("kaçtı", target.pos, Color(1, 1, 1, 0.8))
		return
	if randf() < Cfg.catch_chance(b.tower.kind, target.kind):
		target.hp -= int(td["power"])
		if target.hp <= 0:
			_caught(target, b.tower)
		else:
			_float_text("takıldı!", target.pos, Color.YELLOW)
	else:
		_float_text("kaçtı", target.pos, Color(1, 1, 1, 0.8))


func _caught(c: Creature, t: Tower) -> void:
	c.dying = true
	c.death_type = "caught"
	c.death_to = t.pos
	gold += int(c.data["reward"])
	_update_hud()
	_float_text("+%d" % int(c.data["reward"]), c.pos, Color(1, 0.9, 0.3))


func _kill(c: Creature, label: String) -> void:
	c.dying = true
	c.death_type = "burst"
	gold += int(c.data["reward"])
	_update_hud()
	_float_text("%s +%d" % [label, int(c.data["reward"])], c.pos, Color(1, 0.9, 0.3))


# MARK: Görsel senkron

func _yaw(d: Vector2) -> float:
	return atan2(-d.x, -d.y)


func _base_height(c: Creature) -> float:
	return 0.12 if c.kind == "yengec" else SWIM_Y


func _sync_visuals(dt: float) -> void:
	for c in creatures:
		var h := _base_height(c)
		if c.airborne:
			h = SWIM_Y + sin(c.jump_phase * PI) * 1.4
		var sc := 1.0
		if c.dying:
			var k := clampf(c.death_t / 0.4, 0.0, 1.0)
			match c.death_type:
				"caught":
					h = lerpf(h, PILLAR_TOP + 0.8, k)
					sc = 1.0 - 0.7 * k
				"burst":
					sc = 1.0 + 1.0 * k if k < 0.6 else maxf(0.01, (1.0 - k) * 4.0)
				_:
					sc = 1.0 - 0.9 * k
		c.node.position = to3d(c.pos, h)
		c.node.scale = Vector3.ONE * maxf(sc * CREATURE_SCALE, 0.01)
		if not c.dying:
			c.model.rotation.y = lerp_angle(c.model.rotation.y, _yaw(c.dir), minf(1.0, dt * 10.0))
		if c.kind == "yengec":
			c.model.rotation.z = sin(clock * 9.0 + c.wiggle_seed) * 0.08
		elif c.stun_timer <= 0.0:
			var wiggle := 22.0 if c.eating else 12.0
			c.model.rotation.z = sin(clock * wiggle + c.wiggle_seed) * 0.12
			c.model.rotation.x = -0.6 * cos(c.jump_phase * PI) if c.airborne else 0.0
		# can ve doyma çubukları
		c.hp_bar.visible = c.max_hp > 1 and not c.dying
		if c.hp_bar.visible:
			var ratio := clampf(float(c.hp) / c.max_hp, 0.0, 1.0)
			c.hp_bar.scale = Vector3(maxf(ratio, 0.01), 1, 1)
			c.hp_bar.position.x = -0.35 * (1.0 - ratio)
		c.sat_bar.visible = c.satiety > 0.0 and not c.dying
		if c.sat_bar.visible:
			var sat := clampf(c.satiety / float(c.data["satiety"]), 0.0, 1.0)
			c.sat_bar.scale = Vector3(maxf(sat, 0.01), 1, 1)
			c.sat_bar.position.x = -0.35 * (1.0 - sat)
			c.sat_bar.position.y = 1.0 if c.max_hp <= 1 else 1.12

	for t in towers:
		t.node.scale = Vector3.ONE * (0.2 + 0.8 * t.grow) * TOWER_SCALE

	# yemler ve misinalar
	line_mesh.clear_surfaces()
	if baits.size() > 0:
		line_mesh.surface_begin(Mesh.PRIMITIVE_LINES, line_material)
		for b in baits:
			var prog := clampf(1.0 - b.pos.distance_to(b.dest) / b.total, 0.0, 1.0)
			var y := lerpf(b.start_h, SWIM_Y, prog) + sin(prog * PI) * 0.9
			b.node.position = to3d(b.pos, y)
			line_mesh.surface_add_vertex(b.tower.tip_position())
			line_mesh.surface_add_vertex(b.node.position)
		line_mesh.surface_end()

	# yem yığınları
	for pile in piles:
		var fade := clampf(pile.time_left, 0.0, 1.0)
		pile.node.scale = Vector3.ONE * (0.4 + 0.6 * fade)
		pile.node.rotation.y += dt * 0.6

	if gate_shield:
		gate_shield.scale.y = 0.95 + 0.05 * sin(clock * 3.0)


# MARK: Yem atma

func throw_bait(p: Vector2) -> void:
	if bait_stock <= 0:
		return
	bait_stock -= 1
	var fx := Fx.new()
	fx.type = "throw"
	fx.pos = p
	fx.duration = 0.5
	fx.node = Models.part(Models.sphere(0.16, 8, 5), Models.mat(Color(0.9, 0.5, 0.4), 0.6))
	fx.node.position = god.global_position + Vector3(0, 1.6, 0)
	actors.add_child(fx.node)
	effects.append(fx)


func _land_bait(p: Vector2) -> void:
	if game_over:
		return
	var pile := Pile.new(p)
	pile.node = Node3D.new()
	pile.node.position = to3d(p, 0.0)
	var r := Cfg.BAIT_PILE_RADIUS / PX
	pile.node.add_child(Models.part(Models.cylinder(r, r, 0.02, 32), Models.unshaded(Color(1.0, 0.6, 0.5, 0.25)), Vector3(0, WATER_Y + 0.03, 0)))
	var crumb_mat := Models.mat(Color(0.9, 0.45, 0.35), 0.7)
	for i in 9:
		var off := Vector3(randf_range(-0.4, 0.4), randf_range(0.15, 0.7), randf_range(-0.4, 0.4))
		pile.node.add_child(Models.part(Models.sphere(randf_range(0.05, 0.09), 6, 3), crumb_mat, off))
	actors.add_child(pile.node)
	piles.append(pile)
	_ring(p, Cfg.BAIT_PILE_RADIUS, Color(1, 0.7, 0.6, 0.8), 0.35)


func _update_piles(dt: float) -> void:
	var remaining: Array = []
	for pile in piles:
		pile.time_left -= dt
		if pile.time_left > 0.0:
			remaining.append(pile)
		else:
			pile.node.queue_free()
	piles = remaining


func _burst(c: Creature) -> void:
	_kill(c, "Çatladı!")
	_ring(c.pos, 30.0, COLOR_PINK, 0.35)


# MARK: Şimşek asası

func cast_lightning(p: Vector2) -> void:
	if lightning_cd > 0.0:
		return
	lightning_cd = Cfg.LIGHTNING_COOLDOWN

	var start := staff_tip.global_position if staff_tip else to3d(GOD_POS, 5.0)
	var end := to3d(p, 0.2)
	var bolt := Fx.new()
	bolt.type = "bolt"
	bolt.duration = 0.4
	bolt.node = Node3D.new()
	actors.add_child(bolt.node)
	var core := Models.unshaded(Color(1, 1, 1, 1))
	var glow := Models.unshaded(Color(0.55, 0.8, 1.0, 0.55))
	bolt.materials = [core, glow]
	var prev := start
	var segments := 10
	for i in range(1, segments + 1):
		var t := float(i) / segments
		var q := start.lerp(end, t)
		if i < segments:
			q += Vector3(randf_range(-0.45, 0.45), 0, randf_range(-0.3, 0.3))
		_bolt_segment(bolt.node, prev, q, 0.07, core)
		_bolt_segment(bolt.node, prev, q, 0.22, glow)
		prev = q
	effects.append(bolt)

	var light := Fx.new()
	light.type = "light"
	light.duration = 0.5
	var omni := OmniLight3D.new()
	omni.light_color = Color(0.7, 0.85, 1.0)
	omni.light_energy = 8.0
	omni.omni_range = 6.0
	omni.position = to3d(p, 1.5)
	light.node = omni
	actors.add_child(omni)
	effects.append(light)

	flash_rect.color = Color(1, 1, 1, 0.25)
	_ring(p, Cfg.LIGHTNING_RADIUS, Color(0.7, 0.88, 1.0, 0.9), 0.5)
	_shake(0.35)

	for c in creatures:
		if not c.dying and c.pos.distance_to(p) <= Cfg.LIGHTNING_RADIUS:
			c.hp -= Cfg.LIGHTNING_DAMAGE
			c.stun_timer = Cfg.LIGHTNING_STUN
			if c.hp <= 0:
				_kill(c, "Şimşek!")


func _bolt_segment(parent: Node3D, a: Vector3, b: Vector3, width: float, material: Material) -> void:
	var length := a.distance_to(b)
	if length < 0.001:
		return
	var seg := Models.part(Models.box(Vector3(width, width, length)), material)
	seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(seg)
	var mid := (a + b) / 2.0
	var up := Vector3.UP if absf((b - a).normalized().dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	seg.look_at_from_position(mid, b, up)


# MARK: Efektler

func _float_text(text: String, p: Vector2, color: Color) -> void:
	var fx := Fx.new()
	fx.type = "text"
	fx.duration = 0.8
	var label := Label3D.new()
	label.text = text
	label.font_size = 44
	label.pixel_size = 0.0075
	label.outline_size = 10
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = to3d(p, 1.4)
	fx.node = label
	actors.add_child(label)
	effects.append(fx)


func _ring(p: Vector2, r: float, color: Color, duration: float) -> void:
	var fx := Fx.new()
	fx.type = "ring"
	fx.duration = duration
	fx.radius = r / PX
	var m := Models.unshaded(color)
	var disc_m := Models.unshaded(Color(color.r, color.g, color.b, color.a * 0.3))
	fx.materials = [m, disc_m]
	var n := Node3D.new()
	n.position = to3d(p, WATER_Y + 0.06)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 4
	n.add_child(Models.part(torus, m))
	n.add_child(Models.part(Models.cylinder(0.95, 0.95, 0.01, 32), disc_m))
	fx.node = n
	actors.add_child(n)
	effects.append(fx)


func _update_effects(dt: float) -> void:
	if flash_rect.color.a > 0.0:
		flash_rect.color.a = maxf(0.0, flash_rect.color.a - dt * 1.5)
	var remaining: Array = []
	for fx in effects:
		fx.t += dt
		var k: float = clampf(fx.t / fx.duration, 0.0, 1.0)
		match fx.type:
			"text":
				var lbl := fx.node as Label3D
				lbl.position.y += dt * 1.0
				lbl.modulate.a = 1.0 - k
				lbl.outline_modulate.a = 1.0 - k
			"ring":
				var r: float = fx.radius * (0.3 + 0.7 * minf(1.0, k * 3.0))
				fx.node.scale = Vector3(r, 1, r)
				(fx.materials[0] as StandardMaterial3D).albedo_color.a = (1.0 - k) * 0.9
				(fx.materials[1] as StandardMaterial3D).albedo_color.a = (1.0 - k) * 0.3
			"bolt":
				(fx.materials[0] as StandardMaterial3D).albedo_color.a = 1.0 - k
				(fx.materials[1] as StandardMaterial3D).albedo_color.a = (1.0 - k) * 0.55
			"light":
				(fx.node as OmniLight3D).light_energy = 8.0 * (1.0 - k)
			"throw":
				var from := god.global_position + Vector3(0, 1.6, 0)
				var to := to3d(fx.pos, SWIM_Y)
				var q := from.lerp(to, k)
				q.y += sin(k * PI) * 2.0
				fx.node.position = q
		if fx.t >= fx.duration:
			if fx.type == "throw":
				_land_bait(fx.pos)
			if fx.node:
				fx.node.queue_free()
			continue
		remaining.append(fx)
	effects = remaining


func _shake(power: float) -> void:
	shake_power = power
	shake_time = 0.25


func _update_shake(dt: float) -> void:
	if shake_time > 0.0:
		shake_time -= dt
		camera.h_offset = randf_range(-shake_power, shake_power)
		camera.v_offset = randf_range(-shake_power, shake_power)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


# MARK: Oyun sonu

func end_game(won: bool) -> void:
	if game_over:
		return
	game_over = true
	armed = ""
	_clear_selection()
	_refresh_panel()

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.position = Vector2.ZERO
	bg.size = Vector2(390, 844)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay = bg
	ui.add_child(overlay)

	var title := _make_label(30, HORIZONTAL_ALIGNMENT_CENTER)
	title.text = "Geçit korundu!" if won else "Geçit düştü"
	title.add_theme_color_override("font_color", Color.YELLOW if won else Color(1, 0.5, 0.5))
	title.position = Vector2(0, 320)
	title.size = Vector2(390, 44)
	overlay.add_child(title)

	var detail := _make_label(18, HORIZONTAL_ALIGNMENT_CENTER)
	if won:
		var stars := 3 if lives >= 18 else (2 if lives >= 10 else 1)
		detail.text = "%d yıldız · Kalan can: %d" % [stars, lives]
	else:
		detail.text = "Dalga %d/%d" % [next_wave, Cfg.WAVES.size()]
	detail.position = Vector2(0, 370)
	detail.size = Vector2(390, 30)
	overlay.add_child(detail)

	var restart := Button.new()
	restart.text = "Tekrar oyna"
	restart.add_theme_font_size_override("font_size", 18)
	restart.position = Vector2(95, 430)
	restart.size = Vector2(200, 56)
	restart.pressed.connect(reset_game)
	overlay.add_child(restart)

	if is_demo:
		print("DEMO_RESULT %s lives=%d gold=%d wave=%d towers=%d" % ["won" if won else "lost", lives, gold, next_wave, towers.size()])
		if not take_shots:
			get_tree().quit()


# MARK: Demo modu

func _run_demo(dt: float) -> void:
	demo_clock += dt
	demo_log_clock += dt
	for step in DEMO_PLAN:
		if spot_towers[step[0]] == null:
			if gold >= int(Cfg.TOWERS[step[1]]["cost"]):
				build(step[1], step[0])
			break
	if not wave_in_progress and next_wave < Cfg.WAVES.size() and demo_clock > 1.0:
		start_next_wave()
	var leader: Creature = null
	for c in creatures:
		if not c.dying and (leader == null or c.traveled > leader.traveled):
			leader = c
	if leader != null and not demo_bait_thrown and demo_clock > 6.0:
		demo_bait_thrown = true
		throw_bait(leader.pos)
	if not take_shots and leader != null and lightning_cd <= 0.0 and _living_count() >= 4 and demo_clock > 10.0:
		cast_lightning(leader.pos)
	if take_shots and leader != null and demo_clock >= 32.8 and demo_clock - dt < 32.8:
		lightning_cd = 0.0
		cast_lightning(leader.pos)
	if take_shots and shot_times.size() > 0 and demo_clock >= shot_times[0]:
		var shot_name := "t%d" % int(shot_times.pop_front())
		_take_shot(shot_name, shot_times.is_empty())
	if demo_log_clock >= 5.0:
		demo_log_clock = 0.0
		print("DEMO t=%.0f wave=%d lives=%d gold=%d towers=%d creatures=%d piles=%d" % [demo_clock, next_wave, lives, gold, towers.size(), _living_count(), piles.size()])


## Ekran görüntüsünü JPG + base64 olarak log'a yazar (CI'da görüntüyü okumak için)
func _take_shot(shot_name: String, quit_after: bool) -> void:
	for _f in 3:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		print("SHOT_FAIL ", shot_name)
	else:
		var buf := img.save_jpg_to_buffer(0.85)
		var b64 := Marshalls.raw_to_base64(buf)
		print("SHOT_BEGIN %s %dx%d" % [shot_name, img.get_width(), img.get_height()])
		var i := 0
		while i < b64.length():
			print("SHOT_DATA " + b64.substr(i, 8000))
			i += 8000
		print("SHOT_END ", shot_name)
	if quit_after:
		get_tree().quit()
