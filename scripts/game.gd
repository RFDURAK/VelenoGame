extends Node3D
## Tek haritalık oynanabilir prototip (3D görünüm, menü, mağaza, ses).
##
## Oyun mantığı düz bir harita üzerinde (390x844 "piksel" koordinatı, y aşağı doğru) çalışır,
## görünüm bunu 3D sahneye çevirir: 40 piksel = 1 birim, harita y'si 3D'de z ekseni.
## Canlıların canı yoktur: her olta atışı, olta/canlı tablosundaki ihtimalle canlıyı yakalar.

const Cfg = preload("res://scripts/config.gd")
const Models = preload("res://scripts/models.gd")
const Profile = preload("res://scripts/profile.gd")
const AudioBank = preload("res://scripts/audio.gd")
const VignetteShader = preload("res://shaders/vignette.gdshader")
const UIIcon = preload("res://scripts/ui_icon.gd")
const UISkin = preload("res://scripts/ui_skin.gd")
const INK := Color("0A1931")             # kalın çizgi / yazı kenarı rengi (Stitch: ocean-abyss)
# Stitch tasarım sistemi renkleri
const C_TURQ := Color("00B4D8")
const C_DEEP := Color("023E8A")
const C_SUNNY := Color("FFD166")
const C_GOLD := Color("FFB703")
const C_CORAL := Color("FF6B35")
const C_GEM := Color("9D4EDD")
const C_WOOD := Color("7F4F24")
const C_WOOD_L := Color("D4A373")
const C_FOAM := Color("90E0EF")
const C_PLAY := Color("10B981")
const C_PAPER := Color("F6FAFB")
const C_MUTED := Color("3E494B")
## Sahte yem -> Stitch yem ikonu (art/ui)
const LURE_ICONS := {"parlak_silikon": "lure_soft_shad", "surf_rapala": "lure_rapala", "altin_kasik": "lure_spoon", "agir_jig": "lure_metal_jig", "fosforlu_jig": "lure_micro_jig"}
const EMOTES := [["smile", "Aferin uşağum!"], ["laugh", "Hahaha!"], ["angry", "Ula!"], ["wow", "Hayda!"]]
const CATCH_LINES := ["Yakaladım!", "Hop!", "Süper!", "Oh be!", "Bir tane daha!"]

# MARK: Harita (piksel koordinatı, y aşağı doğru artar)

const DEFAULT_PATH := [
	Vector2(-30, 684), Vector2(300, 684), Vector2(300, 544), Vector2(90, 544),
	Vector2(90, 394), Vector2(300, 394), Vector2(300, 244), Vector2(195, 244), Vector2(195, 119),
]

const DEFAULT_SPOTS := [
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
const CREATURE_SCALE := 1.6            # yer tutucu modeller için görünür boy çarpanı
const TOWER_SCALE := 1.35

const COLOR_PINK := Color(1.0, 0.45, 0.65)
const COLOR_GOLD := Color(1.0, 0.85, 0.3)
const COLOR_DIAMOND := Color(0.55, 0.9, 1.0)


static func to3d(p: Vector2, y := 0.0) -> Vector3:
	return Vector3((p.x - CENTER.x) / PX, y, (p.y - CENTER.y) / PX)


static func to2d(v: Vector3) -> Vector2:
	return Vector2(v.x * PX + CENTER.x, v.z * PX + CENTER.y)


# MARK: Varlıklar

class Creature:
	var kind: String
	var data: Dictionary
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
	var sat_bar: MeshInstance3D
	var wiggle_seed := 0.0
	var spawn_t := 0.0       # doğma animasyonu (0 -> 1)
	var hop_t := 0.0         # yemden kaçınca küçük sıçrama

	func _init(k: String) -> void:
		kind = k
		data = Cfg.CREATURES[k]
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
	var cast_t := 0.0        # atış hareketi
	var anim_t := 0.0        # Stitch atış animasyonu (0.8 sn)
	var cheer_t := 0.0       # yakalayınca sevinç zıplaması
	var seed := 0.0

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
	var node: Node3D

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


class Bubble:
	var node: Control
	var tail: Node2D
	var anchor: Node3D
	var offset := Vector3.ZERO
	var t := 0.0
	var duration := 1.6


class Fx:
	var type: String        # "text", "ring", "bolt", "throw", "light"
	var pos := Vector2.ZERO
	var t := 0.0
	var duration := 0.6
	var radius := 0.0
	var node: Node3D
	var materials: Array = []


# MARK: Durum

var profile := Profile.new()
var audio: Node
var state := "menu"           # "menu", "playing", "over"
var selected_live: Array = [] # bu tur kullanılacak canlı yemler
var bonus := {}               # olta -> yakalama bonusu (yüzde puan)

var path_points: Array = DEFAULT_PATH    # bölümün balık yolu (arena resmine göre değişir)
var spot_positions: Array = DEFAULT_SPOTS  # bölümün olta noktaları
var temple_node: Node3D
var gate_node: Node3D
var water_node: MeshInstance3D
var seg_lengths: Array = []
var path_total := 0.0

var spot_towers: Array = []   # her inşa noktası için Tower ya da null
var spot_nodes: Array = []    # her inşa noktasının halkası (boşken görünür)
var arena_mode := false       # Stitch arenası: oltacı kıyıda boş bir yere serbest kurulur
var arena_img: Image          # arena resmi; dokunulan yer su mu diye bakılır
var spot_pillars: Array = []  # her inşa noktasının sütunu (Stitch olta resmi kendi sütunuyla gelir)
var towers: Array = []
var creatures: Array = []
var baits: Array = []
var piles: Array = []
var effects: Array = []
var seaweeds: Array = []

var lives := Cfg.STARTING_LIVES
var gold := Cfg.STARTING_GOLD
var next_wave := 0
var wave_in_progress := false
var spawn_queue: Array = []   # [zaman, canlı türü]
var wave_clock := 0.0
var caught_count := 0

var lightning_cd := 0.0
var bait_stock := Cfg.BAIT_STOCK_MAX
var bait_regen := 0.0

var armed := ""               # "", "lightning", "bait"
var selected_spot := -1
var selected_tower: Tower = null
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
var bar_sat_mat: StandardMaterial3D
var particle_mesh: QuadMesh
var spark_mesh: QuadMesh
var foams: Array = []
var level_root: Node3D       # bölüme göre değişen zemin, kanal ve süsler
var world_env: Environment
var season_label: Label
var level_title: Label

# Arayüz
var ui: CanvasLayer
var hud_root: Control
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
var screen: Control           # açık menü ekranı (yoksa null)
var screen_scroll: ScrollContainer   # açık ekranın kaydırılan içeriği
var screen_hscroll: ScrollContainer  # yana kaydırılan içerik (bölüm haritası)
var drag_hscroll0 := 0
var drag_axis := 0              # 1 dikey, 2 yatay
var drag_from := Vector2.ZERO
var drag_scroll0 := 0
var drag_moved := false      # parmak kaydırdıysa bırakınca düğme basılmasın
var flash_rect: ColorRect
var ui_root: Control
var ui_font: FontVariation
var body_font: Font
var bubble_layer: Control
var fly_layer: Control
var menu_root: Control
var tab_root: Control
var tab_buttons := {}
var logo: Control
var play_btn: Button
var gift_btn: Button
var gift_dot: Control
var sound_btn: Button
var diamond_label: Label
var best_label: Label
var info_label: Label
var wave_fill: Panel
var hp_fill: Panel
const WAVE_BAR_W := 78.0
const HP_BAR_W := 106.0
var toast_panel: PanelContainer
var emote_tray: Control
var bubbles: Array = []
var view_tween: Tween
var view_k := 1.0
var cam_offset := Vector3.ZERO
var god_hop := 0.0
var god_shake := 0.0
var god_say_cd := 0.0

# Demo modu (otomatik test için: "-- --demo", ekran görüntüsü için "-- --demo --shots")
var is_demo := false
var take_shots := false
var shot_times := [3.0, 33.0, 92.0]
var demo_clock := 0.0
var demo_menu_clock := 0.0
var demo_menu_step := 0
var demo_bait_thrown := false
var demo_log_clock := 0.0
const DEMO_PLAN := [[1, "lrf"], [2, "lrf"], [6, "surf"], [9, "jig"], [5, "spin"], [10, "aji"], [13, "lrf"], [12, "surf"]]


# MARK: Kurulum

func _ready() -> void:
	randomize()
	var args := OS.get_cmdline_user_args()
	is_demo = "--demo" in args
	take_shots = "--shots" in args
	profile.load_data()
	if is_demo:
		profile.diamonds = 420
		profile.live = {"karides": 2, "kum_kurdu": 1}
		profile.lures = ["surf_rapala"]
	audio = AudioBank.new()
	add_child(audio)
	_build_world()
	_build_ui()
	if is_demo and not take_shots:
		start_round([])
	else:
		show_menu()


func _clear_round() -> void:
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
	for i in spot_positions.size():
		spot_towers.append(null)
		(spot_nodes[i] as Node3D).visible = not arena_mode
	towers = []
	creatures = []
	baits = []
	piles = []
	effects = []


func start_round(live_ids: Array) -> void:
	_close_screen()
	_clear_round()
	selected_live = []
	for id in live_ids:
		if profile.use_live(id):
			selected_live.append(id)
	bonus = profile.bonuses(selected_live)
	lives = Cfg.STARTING_LIVES
	gold = Cfg.STARTING_GOLD
	next_wave = 0
	wave_in_progress = false
	spawn_queue = []
	wave_clock = 0.0
	caught_count = 0
	lightning_cd = 0.0
	bait_stock = Cfg.BAIT_STOCK_MAX
	bait_regen = 0.0
	armed = ""
	selected_spot = -1
	selected_tower = null
	state = "playing"
	hud_root.visible = true
	menu_root.visible = false
	tab_root.visible = false
	emote_tray.visible = false
	_set_view(false)
	audio.set_music(false)
	audio.start_loops()
	_refresh_panel()
	_update_hud()
	show_toast("Bölüm %d: %s" % [profile.level + 1, Cfg.LEVELS[profile.level]["title"]])
	_god_say("Hayde uşaklar, geçide kimse girmeyecek!", "smile", true)


# MARK: 3D dünya

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.25, 0.38)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.78, 0.95)
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.06
	world_env = env
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.0
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	sun.shadow_blur = 1.5
	add_child(sun)

	# soğuk dolgu ışığı (gölge tarafını maviye çeker, hacim hissi verir)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-35, 150, 0)
	fill.light_energy = 0.28
	fill.light_color = Color(0.55, 0.75, 1.0)
	add_child(fill)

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
	cam_offset = camera.position - target

	temple_node = Models.make_temple()
	temple_node.position = to3d(GOD_POS)
	add_child(temple_node)
	god = Models.make_god()
	god.position = to3d(GOD_POS, TEMPLE_TOP)
	god.scale = Vector3.ONE * 1.3
	god.rotation.y = PI   # yüzü kameraya dönük
	add_child(god)
	staff_tip = god.find_child("StaffTip", true, false) as Node3D
	gate_node = Models.make_gate()
	add_child(gate_node)

	water_node = MeshInstance3D.new()
	water_node.mesh = _plane(Vector2(40, 50))
	water_node.material_override = Models.textured("tex_water_surface.jpg", Color(1, 1, 1, 0.2), 0.2)
	water_node.position = Vector3(0, WATER_Y, -2)
	water_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_node)
	_build_level()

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

	bar_sat_mat = Models.unshaded(COLOR_PINK, true)
	bar_sat_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bar_sat_mat.billboard_keep_scale = true

	particle_mesh = _particle_quad(UISkin.soft_dot(), false, 0.14)
	spark_mesh = _particle_quad(UISkin.spark(), true, 0.3)

	# deniz tabanından yükselen kabarcıklar
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 7:
		var p := CPUParticles3D.new()
		p.amount = 5
		p.lifetime = 2.5
		p.mesh = particle_mesh
		p.direction = Vector3.UP
		p.spread = 8.0
		p.gravity = Vector3(0, 0.15, 0)
		p.initial_velocity_min = 0.2
		p.initial_velocity_max = 0.35
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.4
		p.color = Color(0.85, 0.95, 1.0, 0.55)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.3
		p.position = Vector3(rng.randf_range(-4.5, 4.5), 0.05, rng.randf_range(-6.5, 7.0))
		add_child(p)


## Parçacıklar için kameraya dönük dokulu kare
func _particle_quad(tex: Texture2D, additive: bool, size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.albedo_texture = tex
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = additive
	q.material = m
	return q


## Suyun bir nesneye değdiği yerde nabız gibi atan köpük halkası
func _add_foam(pos: Vector3, radius: float, phase: float) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(radius * 2.0, radius * 2.0)
	q.orientation = PlaneMesh.FACE_Y
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = UISkin.ring()
	m.albedo_color = Color(1, 1, 1, 0.55)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	foams.append([mi, phase])


## Kameraya dönük, büyüyüp sönen parlama
func _glow(pos: Vector3, color: Color, size: float, duration := 0.4) -> void:
	var fx := Fx.new()
	fx.type = "glow"
	fx.duration = duration
	fx.radius = size
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = UISkin.soft_dot()
	m.albedo_color = color
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	fx.materials = [m]
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.node = mi
	actors.add_child(mi)
	effects.append(fx)


## Yerde genişleyen şok halkası
func _shockwave(p: Vector2, r: float, color: Color, duration := 0.45) -> void:
	var fx := Fx.new()
	fx.type = "shock"
	fx.duration = duration
	fx.radius = r / PX
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	q.orientation = PlaneMesh.FACE_Y
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = UISkin.ring()
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	fx.materials = [m]
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.position = to3d(p, WATER_Y + 0.08)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.node = mi
	actors.add_child(mi)
	effects.append(fx)


## Yere yatık, dikdörtgen Stitch resmi
func _strip(file: String, size: Vector2) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	q.orientation = PlaneMesh.FACE_Y
	return Models.part(q, Models.textured(file))


func _plane(size: Vector2) -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = size
	return p


func _dist_to_path(p: Vector2) -> float:
	var best := INF
	for i in range(path_points.size() - 1):
		var a: Vector2 = path_points[i]
		var b: Vector2 = path_points[i + 1]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		best = minf(best, p.distance_to(q))
	return best


func _near_spot(p: Vector2, r: float) -> bool:
	for sp in spot_positions:
		if p.distance_to(sp) < r:
			return true
	return false


func _build_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(path_points.size() - 1):
		var a: Vector2 = path_points[i]
		var b: Vector2 = path_points[i + 1]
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
	for i in 70:
		var p := Vector2(rng.randf_range(-20, 410), rng.randf_range(150, 760))
		if _dist_to_path(p) < 40.0 or _near_spot(p, 32.0):
			continue
		_place_decor(rng, p, rng.randf())


func _place_decor(rng: RandomNumberGenerator, p: Vector2, _roll: float) -> void:
	var node := Models.make_decor(rng, Cfg.LEVELS[profile.level]["decor"])
	if node.name == "Seaweed":
		seaweeds.append(node)
	node.position = to3d(p)
	level_root.add_child(node)


## Bölüme göre zemin, su kanalı (balık yolu) ve süsleri yeniden kurar
func _build_level() -> void:
	if level_root:
		level_root.queue_free()
	seaweeds = []
	level_root = Node3D.new()
	add_child(level_root)
	var lv: Dictionary = Cfg.LEVELS[profile.level]
	world_env.background_color = lv["bg"]
	arena_mode = lv.has("arena")
	arena_img = null
	if arena_mode:
		arena_img = (load("res://models/" + lv["arena"]) as Texture2D).get_image()
		if arena_img.is_compressed():
			arena_img.decompress()
	_setup_path(lv)
	# Stitch arenası varsa: tek parça resim (nehir, kıyı, tapınak, kapı, platformlar resimde)
	var arena := lv.has("arena")
	temple_node.visible = not arena
	gate_node.visible = not arena
	water_node.visible = not arena
	gate_node.position = to3d(path_points[path_points.size() - 1]) + Vector3(0, 0, 0.3)
	if arena:
		var r: Rect2 = lv["arena_rect"]
		var ground := _strip(lv["arena"], r.size / PX)
		ground.position = to3d(r.get_center(), 0.0)
		level_root.add_child(ground)
		return
	level_root.add_child(Models.part(_plane(Vector2(40, 50)), Models.textured(lv["seabed"], Color.WHITE, 0.06), Vector3(0, -0.02, -2)))
	var water := Models.textured(lv["channel"], Color.WHITE, 0.25)
	var edge := Models.textured(lv["channel"], Color(0.55, 0.6, 0.75), 0.25)
	for i in range(path_points.size() - 1):
		var a := to3d(path_points[i])
		var b := to3d(path_points[i + 1])
		var mid := (a + b) / 2.0
		var length := a.distance_to(b)
		var horizontal := absf(a.z - b.z) < 0.01
		var size := Vector3(length, 0.06, 1.2) if horizontal else Vector3(1.2, 0.06, length)
		level_root.add_child(Models.part(Models.box(size), water, mid + Vector3(0, 0.03, 0)))
		var edge_size := Vector3(length, 0.04, 1.45) if horizontal else Vector3(1.45, 0.04, length)
		level_root.add_child(Models.part(Models.box(edge_size), edge, mid + Vector3(0, 0.01, 0)))
	for p in path_points:
		level_root.add_child(Models.part(Models.cylinder(0.6, 0.6, 0.06, 16), water, to3d(p, 0.03)))
		level_root.add_child(Models.part(Models.cylinder(0.72, 0.72, 0.04, 16), edge, to3d(p, 0.01)))
	# Stitch kıyı şeritleri (sol/sağ), üstte tapınaklı yar ve su üstünde güneş ışığı
	for side in [-1, 1]:
		for k in 7:
			var q := _strip("bg_shore_left.jpg" if side < 0 else "bg_shore_right.jpg", Vector2(1.43, 4.6))
			q.position = Vector3(side * 4.95, 0.05, -15.0 + k * 4.6)
			level_root.add_child(q)
	var cliff := _strip("bg_cliff_top.jpg", Vector2(14.0, 7.9))
	cliff.position = Vector3(0, 0.04, to3d(GOD_POS).z - 3.4)
	level_root.add_child(cliff)
	_build_decor()


# MARK: Yol

## Bölümün balık yolu ve olta noktaları; arena resmi varsa resim pikselinden oyun koordinatına çevrilir
func _setup_path(lv: Dictionary) -> void:
	path_points = DEFAULT_PATH
	spot_positions = DEFAULT_SPOTS
	if lv.has("arena"):
		var r: Rect2 = lv["arena_rect"]
		var px: Vector2 = lv["arena_px"]
		# olta sütun yüksekliğinde durur; eğik kamerada yukarı kayar, resimdeki platforma otursun diye aşağı al
		var lift := Vector2(0, PILLAR_TOP * 0.5 / 0.866 * PX)
		# balık su yüzünün altında, gövdesinin ortası ~0.9 birim yüksekte çizilir; eğik kamerada yukarı kayar, resimdeki suyun ortasında görünsün diye aşağı al
		var swim_lift := Vector2(0, (SWIM_Y + 0.4) * 0.5 / 0.866 * PX)
		path_points = lv["path_px"].map(func(p): return r.position + p / px * r.size + swim_lift)
		spot_positions = lv["spots_px"].map(func(p): return r.position + p / px * r.size + lift)
	seg_lengths = []
	path_total = 0.0
	for i in range(path_points.size() - 1):
		var l: float = path_points[i].distance_to(path_points[i + 1])
		seg_lengths.append(l)
		path_total += l
	for n in spot_pillars + spot_nodes:
		n.queue_free()
	spot_pillars = []
	spot_nodes = []
	spot_towers = []
	var pts: Array = spot_positions
	spot_positions = []
	for sp in pts:
		_add_spot(sp)


## Yeni inşa noktası (sütun + halka); dizinini döndürür
func _add_spot(sp: Vector2) -> int:
	var pillar := Models.make_pillar(PILLAR_TOP)
	pillar.position = to3d(sp)
	pillar.visible = not arena_mode
	spot_pillars.append(pillar)
	add_child(pillar)
	var marker := Node3D.new()
	marker.position = to3d(sp, PILLAR_TOP + 0.02)
	var ring := Models.flat("fx_build_spot.png", 0.8, Color(1, 1, 1, 0.75))
	ring.name = "Ring"
	marker.add_child(ring)
	add_child(marker)
	spot_nodes.append(marker)
	spot_positions.append(sp)
	spot_towers.append(null)
	return spot_positions.size() - 1


## Arenada oltacı kurulabilir mi: resimde su değil, nehir çizgisinden ve diğer oltacılardan uzak
func _can_place(p: Vector2) -> bool:
	if arena_img == null:
		return false
	var lv: Dictionary = Cfg.LEVELS[profile.level]
	var r: Rect2 = lv["arena_rect"]
	var q: Vector2 = (p - r.position) / r.size * Vector2(arena_img.get_size())
	if q.x < 4 or q.y < 4 or q.x > arena_img.get_width() - 5 or q.y > arena_img.get_height() - 5:
		return false
	for o in [Vector2.ZERO, Vector2(-4, 0), Vector2(4, 0), Vector2(0, -4), Vector2(0, 4)]:
		var c := arena_img.get_pixelv(Vector2i(q + o))
		if c.b - c.r > 0.2 and c.b > 0.45:   # turkuaz/mavi su
			return false
	for i in seg_lengths.size():
		if Geometry2D.get_closest_point_to_segment(p, path_points[i], path_points[i + 1]).distance_to(p) < 24.0:
			return false
	for t in towers:
		if t.pos.distance_to(p + _spot_lift()) < 30.0:
			return false
	return true


## Olta sütun yüksekliğinde durur; eğik kamerada yukarı kayar, ayakları dokunulan yere otursun diye aşağı al
func _spot_lift() -> Vector2:
	return Vector2(0, PILLAR_TOP * 0.5 / 0.866 * PX)


func sample_path(d: float) -> Array:
	var remaining := maxf(d, 0.0)
	for i in seg_lengths.size():
		var length: float = seg_lengths[i]
		var a: Vector2 = path_points[i]
		var b: Vector2 = path_points[i + 1]
		if remaining <= length or i == seg_lengths.size() - 1:
			var t := clampf(remaining / length, 0.0, 1.0) if length > 0.0 else 0.0
			return [a.lerp(b, t), (b - a).normalized()]
		remaining -= length
	return [path_points[path_points.size() - 1], Vector2.UP]


# MARK: Oyun içi arayüz

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)

	# Stitch yazı tipleri: Boogaloo (başlık/düğme), Capriola (açıklama metni)
	ui_font = FontVariation.new()
	ui_font.base_font = load("res://fonts/Boogaloo-Regular.ttf")
	ui_font.fallbacks = [ThemeDB.fallback_font]
	body_font = load("res://fonts/Capriola-Regular.ttf")
	body_font.fallbacks = [ThemeDB.fallback_font]
	var th := Theme.new()
	th.default_font = ui_font
	th.default_font_size = 16

	ui_root = Control.new()
	ui_root.position = Vector2.ZERO
	ui_root.size = Vector2(390, 844)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = th
	ui.add_child(ui_root)
	# Stitch güneş ışını: suyun üstünde hafif, eklemeli (add) ışık
	var beam := TextureRect.new()
	beam.texture = load("res://models/bg_sunbeam.jpg")
	beam.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	beam.stretch_mode = TextureRect.STRETCH_SCALE
	beam.size = Vector2(390, 844)
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beam.modulate = Color(1, 1, 1, 0.18)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam.material = add_mat
	ui_root.add_child(beam)

	var vig := ColorRect.new()
	vig.size = Vector2(390, 844)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = VignetteShader
	vig.material = vm
	ui_root.add_child(vig)

	bubble_layer = Control.new()
	bubble_layer.size = Vector2(390, 844)
	bubble_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(bubble_layer)

	_build_hud()
	_build_menu_root()

	fly_layer = Control.new()
	fly_layer.size = Vector2(390, 844)
	fly_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(fly_layer)

	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.position = Vector2.ZERO
	flash_rect.size = Vector2(390, 844)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(flash_rect)


## Kalın, oyuncak gibi kutu stili
func _box_style(color: Color, radius := 16, border := 3, bottom := 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border)
	sb.border_width_bottom = bottom
	sb.border_color = INK
	sb.anti_aliasing = true
	return sb


## Sayaç hapı (ikon + sayı); etiketi döndürür
func _pill(parent: Control, icon_kind: String, pos: Vector2, width: float, color := Color(0.1, 0.16, 0.32, 0.92)) -> Label:
	var pill := Panel.new()
	pill.position = pos + Vector2(14, 6)
	pill.size = Vector2(width - 14, 32)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", _box_style(color, 14, 3, 3))
	parent.add_child(pill)
	var icon := UIIcon.new(icon_kind, 40)
	icon.position = pos + Vector2(-4, 2)
	parent.add_child(icon)
	var l := _make_label(19, HORIZONTAL_ALIGNMENT_CENTER)
	l.position = Vector2(22, 0)
	l.size = Vector2(width - 40, 32)
	if color.get_luminance() > 0.6:
		_ink_text(l)
	pill.add_child(l)
	pill.set_meta("icon", icon)
	l.set_meta("pill", pill)
	return l


func _build_hud() -> void:
	hud_root = Control.new()
	hud_root.position = Vector2.ZERO
	hud_root.size = Vector2(390, 844)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(hud_root)

	var shade := ColorRect.new()
	shade.color = Color(INK, 0.45)
	shade.size = Vector2(390, 62)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(shade)

	# dalga göstergesi (Stitch: koyu mavi hap, sarı dalga ikonu)
	var wave_box := Panel.new()
	wave_box.position = Vector2(6, 8)
	wave_box.size = Vector2(118, 42)
	wave_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave_box.add_theme_stylebox_override("panel", UISkin.box(C_DEEP, 20, 3, 4))
	hud_root.add_child(wave_box)
	var wave_ic := UIIcon.new("wave", 26)
	wave_ic.position = Vector2(6, 3)
	wave_box.add_child(wave_ic)
	wave_label = _make_label(15, HORIZONTAL_ALIGNMENT_CENTER)
	wave_label.position = Vector2(28, 0)
	wave_label.size = Vector2(88, 26)
	wave_box.add_child(wave_label)
	var bar_bg := Panel.new()
	bar_bg.position = Vector2(34, 26)
	bar_bg.size = Vector2(WAVE_BAR_W, 6)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_theme_stylebox_override("panel", _box_style(INK, 3, 0, 0))
	wave_box.add_child(bar_bg)
	wave_fill = Panel.new()
	wave_fill.position = bar_bg.position
	wave_fill.size = Vector2(0, 6)
	wave_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave_fill.add_theme_stylebox_override("panel", _box_style(C_SUNNY, 3, 0, 0))
	wave_box.add_child(wave_fill)

	# tapınak canı çubuğu (Stitch: beyaz kart, mercan ikon, yeşil dolgu)
	var hp_box := Panel.new()
	hp_box.position = Vector2(130, 8)
	hp_box.size = Vector2(150, 42)
	hp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_box.add_theme_stylebox_override("panel", UISkin.box(C_DEEP, 20, 3, 4))   # dalga kutusuyla aynı mavi Stitch düğmesi, yazı okunur
	hud_root.add_child(hp_box)
	var hp_ic := UIIcon.new("heart", 26)
	hp_ic.position = Vector2(6, 4)
	hp_box.add_child(hp_ic)
	var hp_title := _make_label(10, HORIZONTAL_ALIGNMENT_LEFT)
	hp_title.text = "Tapınak Canı"
	hp_title.position = Vector2(36, 2)
	hp_title.size = Vector2(70, 16)
	hp_box.add_child(hp_title)
	lives_label = _make_label(11, HORIZONTAL_ALIGNMENT_RIGHT)
	lives_label.position = Vector2(96, 2)
	lives_label.size = Vector2(46, 16)
	lives_label.set_meta("pill", hp_box)
	hp_box.add_child(lives_label)
	var hp_bg := Panel.new()
	hp_bg.position = Vector2(36, 19)
	hp_bg.size = Vector2(HP_BAR_W, 10)
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hp_bg_sb := _box_style(Color("D6DBDC"), 5, 1, 1)
	hp_bg.add_theme_stylebox_override("panel", hp_bg_sb)
	hp_box.add_child(hp_bg)
	hp_fill = Panel.new()
	hp_fill.position = hp_bg.position + Vector2(1, 1)
	hp_fill.size = Vector2(HP_BAR_W - 2, 8)
	hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_fill.add_theme_stylebox_override("panel", _box_style(C_PLAY, 4, 0, 0))
	hp_box.add_child(hp_fill)

	gold_label = _pill(hud_root, "coin", Vector2(288, 8), 96, C_PAPER)

	info_label = _make_label(13, HORIZONTAL_ALIGNMENT_CENTER)
	info_label.position = Vector2(0, 56)
	info_label.size = Vector2(390, 22)
	hud_root.add_child(info_label)

	# duyuru şeridi
	toast_panel = PanelContainer.new()
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb := UISkin.box(C_SUNNY, 18, 3, 6).duplicate() as StyleBox
	tsb.content_margin_left = 18
	tsb.content_margin_right = 18
	tsb.content_margin_top = 4
	tsb.content_margin_bottom = 6
	toast_panel.add_theme_stylebox_override("panel", tsb)
	hud_root.add_child(toast_panel)
	toast_label = _make_label(18, HORIZONTAL_ALIGNMENT_CENTER)
	toast_panel.add_child(toast_label)
	toast_panel.modulate.a = 0.0

	# alt tepsi
	var panel := Panel.new()
	panel.position = Vector2(0, PANEL_TOP)
	panel.size = Vector2(390, 844 - PANEL_TOP + 20)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var psb := _box_style(C_WOOD, 22, 3, 0)
	psb.border_color = INK
	panel.add_theme_stylebox_override("panel", psb)
	hud_root.add_child(panel)
	var gloss := Panel.new()
	gloss.position = Vector2(10, 4)
	gloss.size = Vector2(370, 18)
	gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gloss.add_theme_stylebox_override("panel", _box_style(Color(1, 1, 1, 0.1), 10, 0, 0))
	panel.add_child(gloss)

	hint_label = _make_label(13, HORIZONTAL_ALIGNMENT_CENTER)
	hint_label.position = Vector2(0, PANEL_TOP + 3)
	hint_label.size = Vector2(390, 22)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hud_root.add_child(hint_label)

	button_row = HBoxContainer.new()
	button_row.position = Vector2(6, PANEL_TOP + 27)
	button_row.size = Vector2(378, 72)
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	button_row.add_theme_constant_override("separation", 6)
	hud_root.add_child(button_row)

	# tepki (emote) düğmesi ve seçenekleri
	var emote_btn := _round_button("emote", Color.WHITE, Vector2(10, PANEL_TOP - 62), 54, func():
		emote_tray.visible = not emote_tray.visible
		if emote_tray.visible:
			_pop(emote_tray, 0.6))
	hud_root.add_child(emote_btn)
	emote_tray = Panel.new()
	emote_tray.position = Vector2(70, PANEL_TOP - 66)
	emote_tray.size = Vector2(4 * 58 + 12, 62)
	emote_tray.add_theme_stylebox_override("panel", _box_style(Color(1, 1, 1, 0.95), 20, 3, 5))
	emote_tray.visible = false
	hud_root.add_child(emote_tray)
	emote_tray.pivot_offset = Vector2(0, 31)
	for i in EMOTES.size():
		var e: Array = EMOTES[i]
		var b := _round_button(e[0], Color(0.92, 0.96, 1.0), Vector2(8 + i * 58, 5), 50, func(): _do_emote(i))
		emote_tray.add_child(b)


## Yuvarlak ikon düğmesi
func _round_button(icon_kind: String, color: Color, pos: Vector2, s: float, on_press: Callable) -> Button:
	var b := Button.new()
	b.position = pos
	b.size = Vector2(s, s)
	b.custom_minimum_size = Vector2(s, s)
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, UISkin.box(color.darkened(0.15) if st == "pressed" else color, int(s / 2.0), 3, 3 if st == "pressed" else 5))
	var icon := UIIcon.new(icon_kind, s * 0.72)
	icon.position = Vector2(s * 0.14, s * 0.1)
	b.add_child(icon)
	_add_press_anim(b)
	b.pressed.connect(func():
		audio.play("click", -6.0)
		on_press.call())
	return b


func _add_press_anim(b: Control) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.pivot_offset = b.size / 2.0
	if b is BaseButton:
		var bb := b as BaseButton
		bb.button_down.connect(func():
			var tw := b.create_tween()
			tw.tween_property(b, "scale", Vector2(0.9, 0.9), 0.06))
		bb.button_up.connect(func():
			var tw := b.create_tween()
			tw.tween_property(b, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


## Belirip büyüyerek açılma animasyonu
func _pop(c: Control, from := 0.5) -> void:
	c.scale = Vector2(from, from)
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _bounce(c: Control) -> void:
	if c == null:
		return
	c.pivot_offset = c.size / 2.0
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(1.18, 1.18), 0.07)
	tw.tween_property(c, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _make_label(font_size: int, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", roundi(font_size * 1.15))  # Boogaloo dar, biraz büyüt
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", maxi(4, int(font_size * 0.32)))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", maxi(2, int(font_size * 0.12)))
	label.add_theme_constant_override("shadow_outline_size", maxi(4, int(font_size * 0.32)))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## Açık zemin üstünde koyu, kenarsız yazı (Stitch: koyu metin açık kart)
func _ink_text(l: Label) -> void:
	l.add_theme_color_override("font_color", INK)
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_constant_override("shadow_outline_size", 0)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))


## Kalın kenarlı, parlak, basınca içe gömülen düğme. İçinde ikon + yazı olabilir.
func _style_button(b: Button, color: Color) -> void:
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var col := color
		if st == "hover":
			col = color.lightened(0.06)
		elif st == "pressed":
			col = color.darkened(0.12)
		elif st == "disabled":
			col = Color(0.42, 0.46, 0.55)
		b.add_theme_stylebox_override(st, UISkin.box(col, 16, 3, 3 if st == "pressed" else 7))
	b.focus_mode = Control.FOCUS_NONE


func _make_button(text: String, color: Color, min_size: Vector2, on_press: Callable, parent: Node = null, font_size := 14, icon_kind := "") -> Button:
	var b := Button.new()
	b.custom_minimum_size = min_size
	b.size = min_size
	b.clip_contents = false
	_style_button(b, color)
	var h := BoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.anchor_right = 1.0
	h.anchor_bottom = 1.0
	h.offset_bottom = -4
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 4)
	b.add_child(h)
	if icon_kind != "":
		var ic := UIIcon.new(icon_kind, minf(min_size.y * 0.55, 34.0))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		b.set_meta("icon", ic)
	var l := _make_label(font_size, HORIZONTAL_ALIGNMENT_CENTER)
	l.text = text
	h.add_child(l)
	b.set_meta("label", l)
	b.set_meta("content", h)
	_add_press_anim(b)
	b.pressed.connect(func():
		audio.play("click", -6.0)
		on_press.call())
	(parent if parent else button_row).add_child(b)
	return b


func _set_btn(b: Button, text: String, enabled := true) -> void:
	if b == null:
		return
	(b.get_meta("label") as Label).text = text
	b.disabled = not enabled
	(b.get_meta("content") as Control).modulate = Color(1, 1, 1, 1.0 if enabled else 0.55)


func _refresh_panel() -> void:
	for c in button_row.get_children():
		button_row.remove_child(c)
		c.queue_free()
	lightning_btn = null
	bait_btn = null
	wave_btn = null
	tower_btns = []

	if armed != "":
		hint_label.text = "Girdap için koridora dokun" if armed == "lightning" else "Yemi atmak için koridora dokun"
		_make_button("İptal", C_CORAL, Vector2(160, 60), func():
			armed = ""
			_refresh_panel(), null, 18)
	elif selected_spot >= 0:
		hint_label.text = "Bir olta seç"
		for kind in Cfg.TOWER_ORDER:
			if not profile.has_tower(kind):   # elmasla açılmayan oltacı kurulamaz
				continue
			var d: Dictionary = Cfg.TOWERS[kind]
			var b := _make_button("%s\n%d" % [d["title"], d["cost"]], C_PAPER, Vector2(58, 68),
				func(): _on_build(kind), null, 13)
			var ic := UIIcon.new("lure", 22)
			ic.tint = d["color"]
			ic.position = Vector2(-6, -10)
			b.add_child(ic)
			_ink_text(b.get_meta("label") as Label)
			tower_btns.append([b, kind])
	elif selected_tower != null:
		var d: Dictionary = selected_tower.data
		hint_label.text = _chance_text(selected_tower.kind)
		var refund := int(float(d["cost"]) * Cfg.SELL_REFUND_RATE)
		_make_button("Topla +%d" % refund, C_GOLD, Vector2(170, 60), func():
			_sell(selected_tower)
			_clear_selection()
			_refresh_panel(), null, 17, "coin")
		_make_button("Kapat", C_FOAM, Vector2(120, 60), func():
			_clear_selection()
			_refresh_panel(), null, 17)
	else:
		hint_label.text = "Kıyıda boş bir yere dokunup olta kur" if arena_mode else "Boş bir sütuna dokunup olta kur"
		lightning_btn = _make_button("Girdap", C_TURQ, Vector2(120, 66), func():
			_clear_selection()
			armed = "lightning"
			_refresh_panel(), null, 15, "whirl")
		bait_btn = _make_button("Yem", C_CORAL, Vector2(120, 66), func():
			_clear_selection()
			armed = "bait"
			_refresh_panel(), null, 15, "bait")
		wave_btn = _make_button("Dalga", C_PLAY, Vector2(120, 66), func():
			start_next_wave()
			_refresh_panel(), null, 15, "wave")
	for b in button_row.get_children():
		_pop(b as Control, 0.7)
	_update_selection_visuals()
	_update_buttons()


## Seçili oltanın canlı başına yakalama ihtimalleri (bonuslar dahil)
func _chance_text(kind: String) -> String:
	var parts: Array = []
	for ck in Cfg.LEVELS[profile.level]["fish"].values():
		var ch := Cfg.catch_chance(kind, ck, int(bonus.get(kind, 0)), profile.tower_level(kind))
		if ch > 0.0:
			parts.append("%s %%%d" % [Cfg.CREATURES[ck]["title"], int(round(ch * 100.0))])
	return "%s: %s" % [Cfg.TOWERS[kind]["title"], " · ".join(parts)]


func _update_buttons() -> void:
	if lightning_btn:
		if lightning_cd > 0.0:
			_set_btn(lightning_btn, "%d sn" % int(ceil(lightning_cd)), false)
		else:
			_set_btn(lightning_btn, "Girdap", true)
	if bait_btn:
		_set_btn(bait_btn, "Yem %d/%d" % [bait_stock, Cfg.BAIT_STOCK_MAX], bait_stock > 0)
	if wave_btn:
		if wave_in_progress:
			_set_btn(wave_btn, "Sürüyor", false)
		else:
			_set_btn(wave_btn, "Dalga %d" % mini(next_wave + 1, Cfg.WAVES.size()), next_wave < Cfg.WAVES.size())
	for entry in tower_btns:
		var d: Dictionary = Cfg.TOWERS[entry[1]]
		var ok := gold >= int(d["cost"])
		var b: Button = entry[0]
		if b.disabled == ok:
			_set_btn(b, "%s\n%d" % [d["title"], d["cost"]], ok)


func _update_hud() -> void:
	var lives_text := "%d/%d" % [lives, Cfg.STARTING_LIVES]
	if lives_label.text != lives_text and lives_label.text != "":
		_bounce(lives_label.get_meta("pill") as Control)
	lives_label.text = lives_text
	hp_fill.size.x = (HP_BAR_W - 2.0) * clampf(float(lives) / float(Cfg.STARTING_LIVES), 0.0, 1.0)
	hp_fill.visible = lives > 0
	gold_label.text = str(gold)
	var shown := next_wave if wave_in_progress else mini(next_wave + 1, Cfg.WAVES.size())
	wave_label.text = "Dalga %d/%d" % [shown, Cfg.WAVES.size()]
	wave_fill.size.x = WAVE_BAR_W * float(next_wave) / float(Cfg.WAVES.size())
	var extra := ""
	if selected_live.size() > 0:
		var names: Array = []
		for id in selected_live:
			names.append(Cfg.LIVE_BAITS[id]["title"])
		extra = "   Canlı yem: " + ", ".join(names)
	info_label.text = "Yakalanan %d%s" % [caught_count, extra]


## Dalga başlarken ekrana gelen Stitch dalga afişi ve "DALGA N" yazısı
func _wave_banner(n: int) -> void:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size = Vector2(240, 200)
	holder.position = Vector2(75, 250)
	holder.pivot_offset = holder.size / 2.0
	ui_root.add_child(holder)
	var img := TextureRect.new()
	var wave_anim := Models.anim_texture("fx_wave_banner")
	img.texture = wave_anim if wave_anim else load("res://art/ui/fx_wave_banner.png")
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.size = holder.size
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(img)
	var l := _make_label(34, HORIZONTAL_ALIGNMENT_CENTER)
	l.text = "DALGA %d" % n
	l.size = Vector2(240, 50)
	l.position = Vector2(0, 75)
	holder.add_child(l)
	holder.scale = Vector2(0.3, 0.3)
	var tw := holder.create_tween()
	tw.tween_property(holder, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.0)
	tw.tween_property(holder, "modulate:a", 0.0, 0.4)
	tw.tween_callback(holder.queue_free)


func show_toast(text: String) -> void:
	toast_label.text = text
	toast_time = 2.7
	toast_panel.reset_size()
	await get_tree().process_frame
	toast_panel.reset_size()
	toast_panel.position = Vector2((390.0 - toast_panel.size.x) / 2.0, 300)
	toast_panel.pivot_offset = toast_panel.size / 2.0
	toast_panel.modulate.a = 1.0
	_pop(toast_panel, 0.3)


func _update_selection_visuals() -> void:
	for i in spot_nodes.size():
		if arena_mode:   # serbest kurulumda yalnızca seçilen yer halkayla görünür
			(spot_nodes[i] as Node3D).visible = i == selected_spot and spot_towers[i] == null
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


# MARK: Tepkiler (emote) ve konuşma balonları

func _do_emote(i: int) -> void:
	emote_tray.visible = false
	var e: Array = EMOTES[i]
	_god_say(e[1], e[0], true)
	audio.play("pop", -6.0, 1.3)


## Tanrının konuşma balonu; force değilse kısa aralıklarla tekrar etmez
func _god_say(text: String, face: String, force := false) -> void:
	if not force and god_say_cd > 0.0:
		return
	god_say_cd = 2.5
	god_hop = 0.5
	_bubble(god, Vector3(1.4, 2.2, 0), text, face, 2.0)


func _bubble(anchor: Node3D, offset: Vector3, text: String, face := "", duration := 1.6) -> void:
	if anchor == null or not anchor.is_inside_tree():
		return
	var panel := PanelContainer.new()
	var sb := _box_style(Color.WHITE, 16, 3, 5)
	sb.content_margin_left = 8
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(h)
	if face != "":
		var ic := UIIcon.new(face, 28)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
	if text != "":
		var l := _make_label(15, HORIZONTAL_ALIGNMENT_CENTER)
		l.text = text
		l.add_theme_color_override("font_color", INK)
		l.add_theme_constant_override("outline_size", 0)
		l.add_theme_constant_override("shadow_outline_size", 0)
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		h.add_child(l)
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(-8, -2), Vector2(8, -2), Vector2(0, 10)])
	tail.color = Color.WHITE
	var tail_line := Line2D.new()
	tail_line.points = PackedVector2Array([Vector2(-8, 0), Vector2(0, 10), Vector2(8, 0)])
	tail_line.width = 3.0
	tail_line.default_color = INK
	tail.add_child(tail_line)
	panel.add_child(tail)
	bubble_layer.add_child(panel)
	var bb := Bubble.new()
	bb.node = panel
	bb.tail = tail
	bb.anchor = anchor
	bb.offset = offset
	bb.duration = duration
	bubbles.append(bb)
	panel.scale = Vector2(0.1, 0.1)
	var tw := panel.create_tween()
	tw.tween_property(panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _update_bubbles(dt: float) -> void:
	var keep: Array = []
	for bb in bubbles:
		bb.t += dt
		if bb.t >= bb.duration or bb.anchor == null or not is_instance_valid(bb.anchor) or not bb.anchor.is_inside_tree():
			bb.node.queue_free()
			continue
		var sp := camera.unproject_position(bb.anchor.global_position + bb.offset)
		var sz: Vector2 = bb.node.size
		bb.node.position = Vector2(clampf(sp.x - sz.x / 2.0, 4.0, 386.0 - sz.x), maxf(sp.y - sz.y - 10.0, 80.0))
		bb.node.pivot_offset = Vector2(sz.x / 2.0, sz.y + 10.0)
		bb.tail.position = Vector2(clampf(sp.x - bb.node.position.x, 14.0, sz.x - 14.0), sz.y - 1.0)
		if bb.t > bb.duration - 0.25:
			bb.node.modulate.a = (bb.duration - bb.t) / 0.25
		keep.append(bb)
	bubbles = keep


## Ekrandaki bir noktadan sayaca uçan küçük ikon (altın, elmas)
func _fly_icon(kind: String, from: Vector2, target: Control, delay := 0.0) -> void:
	if fly_layer == null or target == null:
		return
	var ic := UIIcon.new(kind, 26)
	ic.position = from - Vector2(13, 13)
	ic.modulate.a = 0.0
	fly_layer.add_child(ic)
	var to := target.global_position + target.size / 2.0 - Vector2(13, 13)
	var tw := ic.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(ic, "modulate:a", 1.0, 0.01)
	tw.tween_property(ic, "position", from - Vector2(13, 40), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ic, "position", to, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_bounce(target)
		ic.queue_free())


# MARK: Menü ekranları

func _build_menu_root() -> void:
	menu_root = Control.new()
	menu_root.size = Vector2(390, 844)
	menu_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(menu_root)
	# ana ekran da Stitch menü arka planı (liman), alt ekranlarla aynı yerleşim
	var home_bg := TextureRect.new()
	home_bg.texture = load("res://models/bg_menu.jpg")
	home_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	home_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	home_bg.position = Vector2(0, 62)
	home_bg.size = Vector2(390, 782)
	home_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(home_bg)

	# üst kaynak çubuğu (Stitch: koyu mavi şerit, ahşap marka hapı, beyaz elmas hapı)
	var header := Panel.new()
	header.position = Vector2(-4, -4)
	header.size = Vector2(398, 66)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_stylebox_override("panel", _box_style(C_DEEP, 0, 3, 3))
	menu_root.add_child(header)
	# Stitch logosu: "REIS - Fish Tower Defense"
	var logo_img := TextureRect.new()
	logo_img.texture = load("res://art/ui/logo_reis.png")
	logo_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo_img.position = Vector2(8, 2)
	logo_img.size = Vector2(120, 66)
	logo_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(logo_img)

	diamond_label = _pill(menu_root, "diamond", Vector2(252, 12), 130, C_PAPER)

	# sezon şeridi (Stitch: ahşap pano + sarı rozet); logo değişkeni açılış animasyonu için korunur
	logo = Panel.new()
	logo.position = Vector2(16, 76)
	logo.size = Vector2(358, 68)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.add_theme_stylebox_override("panel", UISkin.box(C_WOOD, 22, 3, 5))
	menu_root.add_child(logo)
	season_label = _make_label(11, HORIZONTAL_ALIGNMENT_LEFT)
	season_label.add_theme_color_override("font_color", C_SUNNY)
	season_label.position = Vector2(16, 6)
	season_label.size = Vector2(240, 18)
	logo.add_child(season_label)
	level_title = _make_label(24, HORIZONTAL_ALIGNMENT_LEFT)
	level_title.position = Vector2(16, 24)
	level_title.size = Vector2(250, 32)
	logo.add_child(level_title)
	# şeride dokununca bölüm seçme ekranı açılır
	var level_hit := Button.new()
	level_hit.flat = true
	level_hit.size = logo.size
	level_hit.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus"]:
		level_hit.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	level_hit.pressed.connect(show_levels)
	logo.add_child(level_hit)
	var best_box := Panel.new()
	best_box.position = Vector2(270, 16)
	best_box.size = Vector2(76, 34)
	best_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	best_box.add_theme_stylebox_override("panel", _box_style(C_SUNNY, 17, 3, 3))
	logo.add_child(best_box)
	var best_star := UIIcon.new("star", 26)
	best_star.position = Vector2(4, 2)
	best_box.add_child(best_star)
	best_label = _make_label(15, HORIZONTAL_ALIGNMENT_CENTER)
	best_label.position = Vector2(26, 0)
	best_label.size = Vector2(48, 30)
	_ink_text(best_label)
	best_box.add_child(best_label)
	logo.pivot_offset = logo.size / 2.0

	# yan düğmeler: günlük ödül ve ses
	gift_btn = _round_button("gift", C_CORAL, Vector2(16, 562), 68, func(): show_daily())
	menu_root.add_child(gift_btn)
	var gl := _make_label(13, HORIZONTAL_ALIGNMENT_CENTER)
	gl.text = "Günlük"
	gl.position = Vector2(4, 632)
	gl.size = Vector2(92, 20)
	menu_root.add_child(gl)
	gift_dot = Panel.new()
	gift_dot.position = Vector2(62, 558)
	gift_dot.size = Vector2(24, 24)
	gift_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gift_dot.add_theme_stylebox_override("panel", _box_style(Color(1, 0.25, 0.3), 12, 3, 3))
	var dl := _make_label(14, HORIZONTAL_ALIGNMENT_CENTER)
	dl.text = "!"
	dl.size = Vector2(24, 22)
	gift_dot.add_child(dl)
	menu_root.add_child(gift_dot)

	sound_btn = _round_button("sound", C_FOAM, Vector2(306, 562), 68, func():
		audio.set_muted(not audio.muted)
		_refresh_menu())
	menu_root.add_child(sound_btn)
	var sl := _make_label(13, HORIZONTAL_ALIGNMENT_CENTER)
	sl.text = "Ses"
	sl.position = Vector2(294, 632)
	sl.size = Vector2(92, 20)
	menu_root.add_child(sl)

	# büyük OYNA düğmesi (Stitch: tam genişlik, sarı-altın)
	play_btn = _make_button("OYNA", C_GOLD, Vector2(358, 76), func(): show_prep(), menu_root, 36)
	play_btn.position = Vector2(16, 662)

	# alt menü (Stitch: koyu mavi çubuk, seçili sekme sarı)
	tab_root = Control.new()
	tab_root.size = Vector2(390, 844)
	tab_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(tab_root)
	var tabs := Panel.new()
	tabs.position = Vector2(-4, 756)
	tabs.size = Vector2(398, 100)
	tabs.add_theme_stylebox_override("panel", _box_style(C_DEEP, 0, 3, 0))
	tab_root.add_child(tabs)
	var specs := [["shop", "Mağaza", "shop"], ["home", "Oyna", "home"], ["bag", "Oltalar", "lure"], ["fish", "Balıklar", "fish"]]
	for i in specs.size():
		var spec: Array = specs[i]
		var id: String = spec[0]
		var b := _make_button(spec[1], C_SUNNY, Vector2(88, 74), func(): _on_tab(id), tabs, 13, spec[2])
		b.position = Vector2(8 + i * 95, 8)
		var content := b.get_meta("content") as BoxContainer
		content.vertical = true
		tab_buttons[id] = b


func _on_tab(id: String) -> void:
	match id:
		"shop":
			show_shop()
		"bag":
			show_bag()
		"fish":
			show_fish()
		_:
			show_menu()


func _set_tab(id: String) -> void:
	for k in tab_buttons.keys():
		var b: Button = tab_buttons[k]
		if k == id:
			_style_button(b, C_SUNNY)
			_ink_text(b.get_meta("label") as Label)
		else:
			# seçili olmayan sekme: kutusuz, beyaz ikon + yazı
			for st in ["normal", "hover", "pressed", "disabled", "focus"]:
				b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
			var l := b.get_meta("label") as Label
			l.add_theme_color_override("font_color", Color.WHITE)
			l.add_theme_constant_override("outline_size", 4)
		b.position.y = 2.0 if k == id else 8.0


func _refresh_menu() -> void:
	diamond_label.text = str(profile.diamonds)
	best_label.text = "%d/3" % int(profile.level_stars[profile.level])
	season_label.text = "SEZON 1 • BÖLÜM %d / %d  (değiştir)" % [profile.level + 1, Cfg.LEVELS.size()]
	level_title.text = Cfg.LEVELS[profile.level]["title"]
	gift_dot.visible = profile.daily_available()
	(gift_btn.get_child(0) as Control).set("wobble", 1.0 if profile.daily_available() else 0.0)
	var ic := sound_btn.get_child(0)
	ic.set("kind", "mute" if audio.muted else "sound")
	(ic as Control).queue_redraw()


func _close_screen() -> void:
	if screen:
		screen.queue_free()
		screen = null


## Karartılmış arka plan + ortada renkli başlıklı kart; içerik kutusunu döndürür
func _open_screen(title: String, card_height := 600.0, head_color := C_DEEP, with_tabs := true) -> VBoxContainer:
	_close_screen()
	screen = Control.new()
	screen.size = Vector2(390, 844)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(screen)
	with_tabs = with_tabs and state == "menu"
	if with_tabs:
		ui_root.move_child(tab_root, -1)
	ui_root.move_child(fly_layer, -1)
	ui_root.move_child(flash_rect, -1)
	if state == "menu":   # Stitch menü arka planı (güneşli liman)
		var bgm := TextureRect.new()
		bgm.texture = load("res://models/bg_menu.jpg")
		bgm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bgm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bgm.position = Vector2(0, 62)   # üst çubuk (logo, elmas) görünsün
		bgm.size = Vector2(390, 782)
		bgm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.add_child(bgm)
	var dim := ColorRect.new()
	dim.color = Color(INK, 0.3 if state == "menu" else 0.6)
	dim.size = Vector2(390, 844)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	screen.add_child(dim)

	var avail_top := 70.0
	var avail_bottom := 750.0 if with_tabs else 844.0
	var card := Panel.new()
	card_height = minf(card_height, avail_bottom - avail_top - 20.0)
	card.position = Vector2(16, avail_top + (avail_bottom - avail_top - card_height) / 2.0 + 10.0)
	card.size = Vector2(358, card_height)
	var sb := _box_style(C_PAPER, 32, 3, 6)
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 6)
	card.add_theme_stylebox_override("panel", sb)
	screen.add_child(card)
	card.pivot_offset = card.size / 2.0
	_pop(card, 0.7)

	var head := Panel.new()
	head.position = Vector2(-6, -18)
	head.size = Vector2(370, 54)
	head.add_theme_stylebox_override("panel", UISkin.box(head_color, 24, 3, 6))
	card.add_child(head)
	var t := _make_label(26, HORIZONTAL_ALIGNMENT_CENTER)
	t.text = title
	t.add_theme_color_override("font_color", C_SUNNY)
	if title.length() > 14:  # uzun başlık sağdaki kapatma düğmesinin altına girmesin
		t.add_theme_font_size_override("font_size", 21)
	t.position = Vector2(0, 2)
	t.size = Vector2(370, 44)
	head.add_child(t)
	if title == "":
		head.visible = false

	var close := _round_button("", C_CORAL, Vector2(316, -26), 46, func():
		if state == "over":
			show_menu()
		else:
			_close_screen()
			if state == "menu":
				_set_tab("home"))
	var x := _make_label(24, HORIZONTAL_ALIGNMENT_CENTER)
	x.text = "X"
	x.size = Vector2(46, 40)
	close.add_child(x)
	card.add_child(close)

	screen_hscroll = null
	var scroll := ScrollContainer.new()   # uzun listeler parmakla kaydırılır (_input)
	scroll.position = Vector2(14, 46)
	scroll.size = Vector2(330, card_height - 60)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	card.add_child(scroll)
	screen_scroll = scroll
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(330, 0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)
	_fit_card.call_deferred(card, box, avail_top, avail_bottom)
	return box


## Kartın boyunu içeriğine göre kısaltıp ortalar
func _fit_card(card: Control, box: Control, top: float, bottom: float) -> void:
	if not is_instance_valid(card) or not is_instance_valid(box):
		return
	var need := box.get_combined_minimum_size().y + 66.0
	var h := clampf(need, 160.0, bottom - top - 20.0)
	card.size.y = h
	(box.get_parent() as Control).size.y = h - 60.0
	card.position.y = top + (bottom - top - h) / 2.0 + 10.0
	card.pivot_offset = card.size / 2.0


func _text(parent: Node, text: String, size := 15, color := INK, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := _make_label(size, align)
	l.text = text
	l.add_theme_color_override("font_color", color)
	if size <= 14:
		l.add_theme_font_override("font", body_font)
		l.add_theme_font_size_override("font_size", size)
	if color.get_luminance() < 0.6:
		l.add_theme_constant_override("outline_size", 0)
		l.add_theme_constant_override("shadow_outline_size", 0)
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(320, 0)
	parent.add_child(l)
	return l


## Mağaza / çanta satırı: ikon kutusu, başlık + açıklama, düğme
func _row(parent: Node, title: String, desc: String, button_text: String, enabled: bool, color: Color, on_press: Callable, icon_kind := "lure", tint := Color.WHITE, btn_icon := "diamond", detail := Callable(), dim := false) -> Button:
	var row := PanelContainer.new()
	var sb := _box_style(Color.WHITE, 14, 3, 5)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 6
	row.add_theme_stylebox_override("panel", sb)
	parent.add_child(row)
	_tap_detail(row, detail)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	row.add_child(h)
	var icon_box := PanelContainer.new()
	icon_box.add_theme_stylebox_override("panel", _box_style(C_FOAM, 10, 2, 2))
	h.add_child(icon_box)
	if icon_kind.begins_with("res://"):   # Stitch resmi (oltacı)
		var tr := TextureRect.new()
		tr.texture = load(icon_kind)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(44, 64)
		if dim:   # kilitli
			tr.modulate = Color(0.25, 0.25, 0.3)
		icon_box.add_child(tr)
	else:
		var ic := UIIcon.new(icon_kind, 38)
		icon_box.add_child(ic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", -2)
	h.add_child(v)
	var tl := _text(v, title, 16, INK)
	tl.custom_minimum_size = Vector2(0, 0)
	var dl := _text(v, desc, 12, C_MUTED)
	dl.custom_minimum_size = Vector2(0, 0)
	var b := _make_button(button_text, color, Vector2(104, 46), on_press, h, 14, btn_icon if enabled or button_text.is_valid_int() else "")
	if not enabled:
		_set_btn(b, button_text, false)
	return b


func show_menu() -> void:
	state = "menu"
	audio.set_music(true)
	hud_root.visible = false
	_close_screen()
	_clear_round()
	menu_root.visible = true
	tab_root.visible = true
	_set_view(true)
	_set_tab("home")
	_refresh_menu()
	for c in [logo, play_btn, gift_btn, sound_btn]:
		_pop(c as Control, 0.6)


func show_daily() -> void:
	_set_tab("home")
	var box := _open_screen("Günlük ödül", 560, C_CORAL)
	_text(box, "Her gün gir, ödüller büyüsün! 7. günden sonra başa döner.", 13, C_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	var today_idx := profile.daily_index()
	var today_cell: Control = null
	for i in Cfg.DAILY_REWARDS.size():
		var r: Dictionary = Cfg.DAILY_REWARDS[i]
		var is_today := i == today_idx
		var done := i < today_idx or (i == today_idx and not profile.daily_available())
		var cell := Panel.new()
		cell.custom_minimum_size = Vector2(78, 96)
		var col := C_SUNNY if is_today and not done else (C_FOAM if done else Color.WHITE)
		cell.add_theme_stylebox_override("panel", _box_style(col, 12, 3, 5))
		grid.add_child(cell)
		var d := _text(cell, "%d. gün" % (i + 1), 12, INK, HORIZONTAL_ALIGNMENT_CENTER)
		d.custom_minimum_size = Vector2(0, 0)
		d.position = Vector2(0, 2)
		d.size = Vector2(78, 18)
		var ic := UIIcon.new("diamond" if r.has("diamonds") else "worm", 36)
		ic.position = Vector2(21, 22)
		cell.add_child(ic)
		var amount := _make_label(14, HORIZONTAL_ALIGNMENT_CENTER)
		amount.text = ("%d" % int(r["diamonds"])) if r.has("diamonds") else ("%d %s" % [int(r["count"]), Cfg.LIVE_BAITS[r["live"]]["title"]])
		amount.position = Vector2(0, 60)
		amount.size = Vector2(78, 30)
		if not r.has("diamonds"):
			amount.text = "%d %s" % [int(r["count"]), Cfg.LIVE_BAITS[r["live"]]["title"]]
			amount.add_theme_font_size_override("font_size", 10)
			amount.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cell.add_child(amount)
		if done:
			var ck := UIIcon.new("check", 26)
			ck.position = Vector2(54, -6)
			cell.add_child(ck)
		if is_today and not done:
			today_cell = cell
			ic.wobble = 1.0
	if profile.daily_available():
		_make_button("Ödülü al", C_PLAY, Vector2(330, 62), func():
			var from := (today_cell.global_position + today_cell.size / 2.0) if today_cell else Vector2(195, 400)
			var got := profile.claim_daily()
			audio.play("coin")
			audio.play("catch", -4.0)
			for k in 6:
				_fly_icon("diamond", from + Vector2(randf_range(-20, 20), randf_range(-10, 10)), diamond_label.get_meta("pill") as Control, k * 0.06)
			show_daily()
			_text(screen.get_child(1).get_child(screen.get_child(1).get_child_count() - 1), "Aldın: " + got, 18, Color(0.95, 0.55, 0.1), HORIZONTAL_ALIGNMENT_CENTER)
			_refresh_menu(), box, 22, "gift")
	else:
		_text(box, "Bugünün ödülünü aldın. Yarın yine gel!", 15, Color(0.2, 0.55, 0.3), HORIZONTAL_ALIGNMENT_CENTER)


func show_shop() -> void:
	_set_tab("shop")
	var box := _open_screen("Mağaza", 660, C_DEEP)
	_text(box, "Sahte yemler: kalıcı, çantada kalır, her turda çalışır", 13, C_MUTED)
	for id in Cfg.LURE_ORDER:
		var l: Dictionary = Cfg.LURES[id]
		var owned := profile.has_lure(id)
		var tower_col: Color = Cfg.TOWERS[l["tower"]]["color"] if Cfg.TOWERS.has(l.get("tower", "")) else Color(0.95, 0.6, 0.2)
		_row(box, l["title"], l["desc"], "Sende" if owned else str(int(l["price"])),
			not owned and profile.diamonds >= int(l["price"]), C_GOLD, func():
				if profile.buy_lure(id):
					audio.play("coin")
				show_shop()
				_refresh_menu(), "res://art/ui/%s.png" % LURE_ICONS.get(id, "lure_rapala"), tower_col, "diamond", func(): _lure_detail(id, show_shop))
	_text(box, "Canlı yemler: tek tur, tur başında seçilir", 13, C_MUTED)
	for id in Cfg.LIVE_ORDER:
		var lb: Dictionary = Cfg.LIVE_BAITS[id]
		_row(box, "%s  x%d" % [lb["title"], profile.live_count(id)], lb["desc"], str(int(lb["price"])),
			profile.diamonds >= int(lb["price"]), C_GOLD, func():
				if profile.buy_live(id):
					audio.play("coin")
				show_shop()
				_refresh_menu(), "worm", Color.WHITE, "diamond", func(): _live_detail(id, show_shop))


func show_bag() -> void:
	_set_tab("bag")
	var box := _open_screen("Oltalar", 680, C_WOOD)
	var bonus := profile.bonuses([])
	for t in Cfg.TOWER_ORDER:
		var td: Dictionary = Cfg.TOWERS[t]
		var fish: Array = []
		for k in Cfg.LEVELS[profile.level]["fish"].values():   # seçili bölümde tutabildikleri
			if Cfg.catch_chance(t, k) > 0.0 and not fish.has(Cfg.CREATURES[k]["title"]):
				fish.append(Cfg.CREATURES[k]["title"])
		var lv := profile.tower_level(t)
		var maxed := lv >= Cfg.MAX_LEVEL
		var cost: int = 0 if maxed else int(Cfg.LEVEL_COST[lv - 1])
		var best := 0
		for k in Cfg.CREATURES.keys():
			best = maxi(best, roundi(Cfg.catch_chance(t, k, int(bonus[t]), lv) * 100.0))
		if not profile.has_tower(t):   # kilitli: önce elmasla açılır
			var price := int(Cfg.TOWER_UNLOCK[t])
			_row(box, "%s  (kilitli)" % td["title"], "Bölümlerde kurmak için %d elmasla aç." % price, str(price), profile.diamonds >= price, C_GOLD, func():
				if profile.buy_tower(t):
					audio.play("coin", -4.0, 1.2)
					_refresh_menu()
					show_bag(), "res://models/fisher_%s_idle.png" % t, Color.WHITE, "diamond", func(): _tower_detail(t), true)
			continue
		_row(box, "%s  Sv.%d" % [td["title"], lv], "En iyi şans %%%d. Bu bölümde: %s" % [best, ", ".join(fish) if not fish.is_empty() else "yok"],
			"MAKS" if maxed else str(cost), not maxed and profile.diamonds >= cost, C_PLAY, func():
				if profile.upgrade_tower(t):
					audio.play("coin", -4.0, 1.2)
					_refresh_menu()
					show_bag(), "res://models/fisher_%s_idle.png" % t, Color.WHITE, "diamond", func(): _tower_detail(t))
	_text(box, "Sahte yemler (her turda otomatik)", 14, C_MUTED)
	if profile.lures.is_empty():
		_text(box, "Henüz sahte yemin yok. Mağazadan alabilirsin.", 13, Color(0.45, 0.5, 0.6))
	for id in profile.lures:
		if Cfg.LURES.has(id):
			var l: Dictionary = Cfg.LURES[id]
			var tower_col: Color = Cfg.TOWERS[l["tower"]]["color"] if Cfg.TOWERS.has(l.get("tower", "")) else Color(0.95, 0.6, 0.2)
			_bag_row(box, "res://art/ui/%s.png" % LURE_ICONS.get(id, "lure_rapala"), Color.WHITE, l["title"], l["desc"], func(): _lure_detail(id, show_bag))
	_text(box, "Canlı yemler", 14, C_MUTED)
	var any := false
	for id in Cfg.LIVE_ORDER:
		if profile.live_count(id) > 0:
			any = true
			_bag_row(box, "worm", Color.WHITE, "%s  x%d" % [Cfg.LIVE_BAITS[id]["title"], profile.live_count(id)], Cfg.LIVE_BAITS[id]["desc"], func(): _live_detail(id, show_bag))
	if not any:
		_text(box, "Canlı yemin yok.", 13, Color(0.45, 0.5, 0.6))


## Bölüm seçme: açılan bölümler yıldızlarıyla, kapalılar kilitli
func show_levels() -> void:
	var box := _open_screen("Bölümler", 640, C_DEEP)
	# Stitch Türkiye haritası üzerinde bölüm noktaları (konumlar Cfg.LEVELS "map", haritaya oranla)
	# yatay Stitch haritası kırpılmadan, kart yüksekliğinde; parmakla yana kaydırılır
	var hs := ScrollContainer.new()
	hs.custom_minimum_size = Vector2(330, 560)
	hs.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	box.add_child(hs)
	screen_hscroll = hs
	var mtex: Texture2D = load("res://art/ui/map_turkey.jpg")
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(560.0 * mtex.get_width() / mtex.get_height(), 560)
	hs.add_child(holder)
	var map := TextureRect.new()
	map.texture = mtex
	map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map.stretch_mode = TextureRect.STRETCH_SCALE
	map.size = holder.custom_minimum_size
	holder.add_child(map)
	var sel_x: float = (Cfg.LEVELS[profile.level]["map"] as Vector2).x * map.size.x
	(func(): if is_instance_valid(hs): hs.scroll_horizontal = int(sel_x - 165.0)).call_deferred()
	for i in Cfg.LEVELS.size():
		var lv: Dictionary = Cfg.LEVELS[i]
		var open := i < profile.level_stars.size()
		var done := open and int(profile.level_stars[i]) > 0
		var p: Vector2 = map.position + lv["map"] * map.size
		var node := TextureButton.new()
		node.texture_normal = load("res://art/ui/map_node_%s.png" % ("done" if done else ("open" if open else "locked")))
		node.ignore_texture_size = true
		node.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		var s := 52.0 if i == profile.level else 40.0
		node.size = Vector2(s, s)
		node.position = p - node.size / 2.0
		node.disabled = not open
		node.pressed.connect(func(): _select_level(i))
		holder.add_child(node)
		var num := _make_label(16, HORIZONTAL_ALIGNMENT_CENTER)
		num.text = str(i + 1)
		num.size = node.size
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.add_child(num)
		var name_l := _make_label(12, HORIZONTAL_ALIGNMENT_CENTER)
		name_l.text = lv["title"] + (("\n%d/3 yıldız" % int(profile.level_stars[i])) if done else "")
		name_l.size = Vector2(110, 34)
		name_l.position = Vector2(maxf(p.x - 55.0, 0.0), p.y + s / 2.0 - 4.0)
		if lv.get("map_label_up", false):   # yakın iki nokta yazıları üst üste binmesin
			name_l.position.y = p.y - s / 2.0 - (34.0 if done else 18.0)
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(name_l)


func _select_level(i: int) -> void:
	profile.level = i
	profile.save()
	_build_level()
	show_menu()


## Keşfedilen balıklar: yakalananlar resmiyle, yakalanmayanlar kara gölge ve "???"
func show_fish() -> void:
	_set_tab("fish")
	var box := _open_screen("Balıklar", 520, C_DEEP)
	var found := 0
	for k in Cfg.CREATURES.keys():
		var n := int(profile.caught.get(k, 0))
		if n > 0:
			found += 1
			_bag_row(box, "res://models/%s.png" % k, Color.WHITE, Cfg.CREATURES[k]["title"], "Yakalanan: %d  •  Ödül: %d altın\n%s" % [n, int(Cfg.CREATURES[k]["reward"]), Cfg.CREATURES[k].get("fact", "")], func(): _fish_detail(k))
		else:
			_bag_row(box, "res://models/%s.png" % k, Color(0, 0, 0, 0.85), "???", "Henüz keşfedilmedi. Yakalayınca açılır.")
	_text(box, "Keşfedilen: %d / %d" % [found, Cfg.CREATURES.size()], 14, C_MUTED, HORIZONTAL_ALIGNMENT_CENTER)


## Satıra dokununca (kaydırma değilse) ayrıntı ekranı açılır
func _tap_detail(row: Control, detail: Callable) -> void:
	if not detail.is_valid():
		return
	row.mouse_filter = Control.MOUSE_FILTER_PASS   # tekerlek/kaydırma listeye geçsin
	row.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and not drag_moved:
			audio.play("click", -6.0)
			detail.call())


## Ayrıntı ekranı: büyük resim, bilgi satırları, Geri
func _show_detail(title: String, img: String, lines: Array, back: Callable) -> void:
	var box := _open_screen(title, 640, C_DEEP)
	var tr := TextureRect.new()
	tr.texture = load(img)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(330, 170)
	box.add_child(tr)
	for ln in lines:
		_text(box, ln, 14, INK if not ln.begins_with("•") else C_MUTED)
	_make_button("Geri", C_FOAM, Vector2(330, 56), back, box, 18)


func _tower_detail(t: String) -> void:
	var td: Dictionary = Cfg.TOWERS[t]
	var lv := profile.tower_level(t)
	var bonus := profile.bonuses([])
	var lines: Array = []
	lines.append("Durum: " + ("açık" if profile.has_tower(t) else "kilitli, açmak için %d elmas" % int(Cfg.TOWER_UNLOCK[t])))
	lines.append("Seviye: %d / %d" % [lv, Cfg.MAX_LEVEL])
	lines.append("Yem: %s" % td["bait"])
	lines.append("Kurma bedeli: %d altın" % int(td["cost"]))
	lines.append("Menzil: %d   •   Atış arası: %.1f sn" % [int(td["range"]), float(td["cooldown"])])
	if td["air"]:
		lines.append("Zıplayan balıkları havada tutabilir")
	if td["slow"]:
		lines.append("Yemin düştüğü yerde balıklar yavaşlar")
	lines.append("Tutabildikleri (yakalama şansı):")
	for k in Cfg.CREATURES.keys():
		var c := roundi(Cfg.catch_chance(t, k, int(bonus[t]), lv) * 100.0)
		if c > 0:
			lines.append("• %s  %%%d" % [Cfg.CREATURES[k]["title"], c])
	_show_detail(td["title"], "res://models/fisher_%s_idle.png" % t, lines, show_bag)


func _lure_detail(id: String, back: Callable) -> void:
	var l: Dictionary = Cfg.LURES[id]
	var tw: String = l.get("tower", "")
	_show_detail(l["title"], "res://art/ui/%s.png" % LURE_ICONS.get(id, "lure_rapala"), [
		l["desc"],
		"Kullanan oltacı: %s" % (Cfg.TOWERS[tw]["title"] if Cfg.TOWERS.has(tw) else "-"),
		"Kalıcıdır, her turda kendiliğinden çalışır.",
		"Durum: " + ("sende" if profile.has_lure(id) else "satın alınmadı, %d elmas" % int(l["price"])),
	], back)


func _live_detail(id: String, back: Callable) -> void:
	var lb: Dictionary = Cfg.LIVE_BAITS[id]
	var names: Array = []
	for tw in lb["towers"]:
		names.append(Cfg.TOWERS[tw]["title"])
	_show_detail(lb["title"], "res://art/icons/fish.png", [
		lb["desc"],
		"Kullanan oltacılar: %s" % ", ".join(names),
		"Tek turluk: tur başında seçilir, 1 adet harcanır.",
		"Elinde: %d   •   Fiyat: %d elmas" % [profile.live_count(id), int(lb["price"])],
	], back)


func _fish_detail(k: String) -> void:
	var c: Dictionary = Cfg.CREATURES[k]
	var lines: Array = [c.get("fact", ""), "Yakalanan: %d   •   Ödül: %d altın" % [int(profile.caught.get(k, 0)), int(c["reward"])]]
	if c.get("bottom", false):
		lines.append("Dipte yürür, yüzeye çıkmaz")
	if c.get("jumps", false):
		lines.append("Sudan zıplar: Surf ve Aji havada tutabilir")
	lines.append("Hangi olta tutar:")
	for t in Cfg.TOWER_ORDER:
		var ch := roundi(Cfg.catch_chance(t, k) * 100.0)
		if ch > 0:
			lines.append("• %s  %%%d" % [Cfg.TOWERS[t]["title"], ch])
	_show_detail(c["title"], "res://models/%s.png" % k, lines, show_fish)


func _bag_row(box: Node, icon_kind: String, tint: Color, title: String, desc: String, detail := Callable()) -> void:
	var row := PanelContainer.new()
	var sb := _box_style(Color.WHITE, 14, 3, 5)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 6
	row.add_theme_stylebox_override("panel", sb)
	box.add_child(row)
	_tap_detail(row, detail)
	var h := HBoxContainer.new()
	row.add_child(h)
	if icon_kind.begins_with("res://"):   # Stitch resmi (olta, balık)
		var tr := TextureRect.new()
		tr.texture = load(icon_kind)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(56, 64)
		tr.modulate = tint
		h.add_child(tr)
	else:
		var ic := UIIcon.new(icon_kind, 38)
		h.add_child(ic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # yoksa yazılar harf harf alt alta kırılıyor
	v.add_theme_constant_override("separation", -2)
	h.add_child(v)
	var tl := _text(v, title, 15, INK)
	tl.custom_minimum_size = Vector2(0, 0)
	var dl := _text(v, desc, 12, C_MUTED)
	dl.custom_minimum_size = Vector2(0, 0)


var prep_choice := {}

func show_prep() -> void:
	_set_tab("home")
	var box := _open_screen("Tur hazırlığı", 300.0 + 64.0 * Cfg.LIVE_ORDER.size(), C_PLAY)
	_text(box, "Bu turda kullanmak istediğin canlı yemleri seç. Seçilen her yemden 1 adet harcanır.", 13, C_MUTED)
	var any := false
	for id in Cfg.LIVE_ORDER:
		var count := profile.live_count(id)
		if count <= 0:
			prep_choice.erase(id)
			continue
		any = true
		var lb: Dictionary = Cfg.LIVE_BAITS[id]
		var on: bool = prep_choice.get(id, false)
		_row(box, "%s  x%d" % [lb["title"], count], lb["desc"], "Seçildi" if on else "Kullan", true,
			C_PLAY if on else C_FOAM, func():
				prep_choice[id] = not prep_choice.get(id, false)
				show_prep(), "worm", Color.WHITE, "check" if on else "")
	if not any:
		_text(box, "Canlı yemin yok. Mağazadan ya da günlük ödülden alabilirsin.", 13, Color(0.45, 0.5, 0.6))
	var chosen: Array = []
	for id in prep_choice.keys():
		if prep_choice[id]:
			chosen.append(id)
	var b := profile.bonuses(chosen)
	var parts: Array = []
	for t in Cfg.TOWER_ORDER:
		if int(b[t]) > 0:
			parts.append("%s +%%%d" % [Cfg.TOWERS[t]["title"], int(b[t])])
	_text(box, "Bu tur bonusların: " + (", ".join(parts) if parts.size() > 0 else "yok"), 14, Color(0.95, 0.55, 0.1))
	_make_button("BAŞLA", C_GOLD, Vector2(330, 70), func():
		prep_choice = {}
		audio.play("wave", -6.0)
		start_round(chosen), box, 28)


## Kamera: menüde tanrıya yakın, oyunda tüm haritayı gören görünüm
func _set_view(home: bool, animate := true) -> void:
	var target_k := 1.0 if home else 0.0
	if view_tween:
		view_tween.kill()
	if not animate or is_demo:
		_apply_view(target_k)
		return
	view_tween = create_tween()
	view_tween.tween_method(_apply_view, view_k, target_k, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _apply_view(k: float) -> void:
	view_k = k
	var game_target := Vector3(0, 0, -1.85)
	var arena: bool = Cfg.LEVELS[profile.level].has("arena")   # arena resminin dışı (ufuk) görünmesin
	var home_target := to3d(GOD_POS + Vector2(0, 165 if arena else 95), TEMPLE_TOP)
	camera.size = lerpf(10.8, 6.4, k)
	var pitch := deg_to_rad(lerpf(60.0, 60.0 if arena else 32.0, k))
	var tgt := game_target.lerp(home_target + Vector3(0, 1.6, 0), k)
	camera.position = tgt + Vector3(0, sin(pitch), cos(pitch)) * 30.0
	camera.look_at(tgt, Vector3.UP)


# MARK: Dokunma

func _screen_to_map(screen_pos: Vector2, height := 0.0) -> Variant:
	var origin := camera.project_ray_origin(screen_pos)
	var normal := camera.project_ray_normal(screen_pos)
	if absf(normal.y) < 0.0001:
		return null
	var t := (height - origin.y) / normal.y
	return to2d(origin + normal * t)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if state != "playing":
		return
	var sp := get_viewport().get_mouse_position()
	var hit: Variant = _screen_to_map(sp)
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
	var top_hit: Variant = _screen_to_map(sp, PILLAR_TOP)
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
			for i in spot_positions.size():
				if spot_towers[i] == null and spot_positions[i].distance_to(q) < 26.0:
					selected_spot = i
					break
			if selected_spot >= 0:
				break
	if arena_mode and selected_tower == null and selected_spot < 0 and in_field:
		if _can_place(p):
			var g := p + _spot_lift()
			for i in spot_positions.size():   # daha önce açılıp boş kalan yeri yeniden kullan
				if spot_towers[i] == null and spot_positions[i].distance_to(g) < 4.0:
					selected_spot = i
			if selected_spot < 0:
				selected_spot = _add_spot(g)
		else:
			show_toast("Buraya olta kurulamaz, kıyıda boş bir yer seç")
	if selected_tower != null or selected_spot >= 0:
		audio.play("click", -8.0)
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
	if spot >= spot_towers.size() or gold < cost or spot_towers[spot] != null:   # arenalarda nokta sayısı değişir
		return
	gold -= cost
	var t := Tower.new(kind, spot, spot_positions[spot])
	t.node = Models.make_tower(kind, t.data)
	t.node.position = to3d(t.pos, PILLAR_TOP)
	t.node.scale = Vector3.ONE * 0.2 * TOWER_SCALE
	actors.add_child(t.node)
	t.fisher = t.node.get_node("Fisher") as Node3D
	t.tip = t.fisher.find_child("RodTip", true, false) as Node3D
	t.seed = randf_range(0.0, 10.0)
	towers.append(t)
	spot_towers[spot] = t
	(spot_nodes[spot] as Node3D).visible = false
	_particles(to3d(t.pos, PILLAR_TOP + 0.1), Color(1, 0.95, 0.8, 0.9), 16, 2.0, 0.5, 4.0, 1.2, 80.0)
	_particles(to3d(t.pos, PILLAR_TOP + 0.6), Color(1, 0.9, 0.5, 1.0), 10, 2.2, 0.55, 1.0, 0.9, 180.0, true)
	_glow(to3d(t.pos, PILLAR_TOP + 0.5), Color(1.0, 0.9, 0.6, 0.8), 2.2, 0.4)
	audio.play("coin", -6.0, 0.8)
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
	audio.play("coin", -4.0)
	_update_hud()


# MARK: Dalgalar

func start_next_wave() -> void:
	if wave_in_progress or next_wave >= Cfg.WAVES.size():
		return
	var queue: Array = []
	for group in Cfg.WAVES[next_wave]:
		for i in int(group["count"]):
			queue.append([float(group["delay"]) + float(i) * float(group["interval"]), Cfg.LEVELS[profile.level]["fish"].get(group["kind"], group["kind"])])
	queue.sort_custom(func(a, b): return a[0] < b[0])
	spawn_queue = queue
	wave_clock = 0.0
	next_wave += 1
	wave_in_progress = true
	audio.play("wave", -4.0)
	_wave_banner(next_wave)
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
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 0.06)
	c.sat_bar = MeshInstance3D.new()
	c.sat_bar.mesh = q
	c.sat_bar.material_override = bar_sat_mat
	c.sat_bar.position = Vector3(0, 0.6, 0)
	c.sat_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.sat_bar.visible = false
	c.node.add_child(c.sat_bar)
	actors.add_child(c.node)
	creatures.append(c)


func _check_wave_end() -> void:
	if not wave_in_progress or spawn_queue.size() > 0 or creatures.size() > 0:
		return
	wave_in_progress = false
	var bonus_gold := Cfg.wave_bonus(next_wave)
	gold += bonus_gold
	audio.play("coin")
	_update_hud()
	if next_wave >= Cfg.WAVES.size():
		end_game(true)
	else:
		show_toast("Dalga %d bitti! +%d altın" % [next_wave, bonus_gold])
		_god_say("Aferin uşaklar, horon tepeyrum!", "laugh", true)


# MARK: Oyun döngüsü

## Menü listelerini parmakla kaydırma: 12 pikselden fazla sürüklenirse liste kayar, bırakınca dokunma iptal
func _input(event: InputEvent) -> void:
	if not is_instance_valid(screen_scroll):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			drag_from = event.position
			drag_scroll0 = screen_scroll.scroll_vertical
			drag_hscroll0 = screen_hscroll.scroll_horizontal if is_instance_valid(screen_hscroll) else 0
			drag_moved = false
			drag_axis = 0
		elif drag_moved:
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		var dv: Vector2 = event.position - drag_from
		if not drag_moved and dv.length() > 12.0 and screen_scroll.get_global_rect().has_point(drag_from):
			drag_moved = true
			var h_ok := is_instance_valid(screen_hscroll) and screen_hscroll.get_global_rect().has_point(drag_from)
			drag_axis = 2 if h_ok and absf(dv.x) > absf(dv.y) else 1
		if drag_axis == 1:
			screen_scroll.scroll_vertical = drag_scroll0 - int(dv.y)
		elif drag_axis == 2:
			screen_hscroll.scroll_horizontal = drag_hscroll0 - int(dv.x)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	clock += dt
	if toast_time > 0.0:
		toast_time -= dt
		toast_panel.modulate.a = clampf(toast_time / 0.5, 0.0, 1.0)
	god_say_cd = maxf(0.0, god_say_cd - dt)
	_update_bubbles(dt)
	if menu_root.visible and logo:
		if play_btn and not play_btn.is_pressed():
			play_btn.pivot_offset = play_btn.size / 2.0
			play_btn.scale = Vector2.ONE * (1.0 + 0.035 * sin(clock * 4.0))
	_update_effects(dt)
	_update_shake(dt)
	_animate_world()

	if state == "playing":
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
	elif state == "menu" and take_shots:
		_run_demo_menu(dt)
	_update_dying(dt)
	_sync_visuals(dt)


func _animate_world() -> void:
	for f in foams:
		var fm := f[0] as MeshInstance3D
		var ph: float = f[1]
		var k := 1.0 + 0.06 * sin(clock * 2.0 + ph)
		fm.scale = Vector3(k, 1, k)
		(fm.material_override as StandardMaterial3D).albedo_color.a = 0.4 + 0.15 * sin(clock * 2.0 + ph)
	for i in seaweeds.size():
		var s: Node3D = seaweeds[i]
		s.rotation.z = sin(clock * 1.6 + i * 0.7) * 0.12
		s.rotation.x = cos(clock * 1.3 + i * 0.5) * 0.08
	if god:
		var dt := get_process_delta_time()
		god_hop = maxf(0.0, god_hop - dt)
		god_shake = maxf(0.0, god_shake - dt)
		var hop := sin((0.5 - god_hop) / 0.5 * PI) * 0.45 if god_hop > 0.0 else 0.0
		god.position.y = TEMPLE_TOP + sin(clock * 1.2) * 0.04 + hop
		god.rotation.z = sin(clock * 40.0) * 0.08 * (god_shake / 0.5) if god_shake > 0.0 else sin(clock * 0.9) * 0.03
		var squash := 1.0 + 0.03 * sin(clock * 2.4)
		god.scale = Vector3(1.3 / sqrt(squash), 1.3 * squash, 1.3 / sqrt(squash))
		var gs := god.get_node("Sprite") as Sprite3D   # güç kullanırken Stitch "strike" pozu
		var gpose: Texture2D = god.get_meta("shock" if god_shake > 0.0 else ("strike" if god_hop > 0.0 else "idle"))
		if gs.texture != gpose:
			gs.texture = gpose
			gs.pixel_size = god.get_meta("sprite_size").y / gpose.get_height()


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
			var was_air: bool = c.airborne
			c.airborne = cycle > 1.7 and not c.eating and c.stun_timer <= 0.0
			c.jump_phase = (cycle - 1.7) / 0.9 if c.airborne else 0.0
			if was_air != c.airborne:
				_particles(to3d(c.pos, WATER_Y), Color(0.9, 0.97, 1.0, 0.9), 8, 1.6, 0.45, 5.0, 1.0, 50.0)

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
		var speed: float = float(c.data["speed"]) * float(Cfg.LEVELS[profile.level]["speed"])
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
			elif c.death_type == "whirl":
				var rel: Vector2 = c.pos - c.death_to
				rel = rel.rotated(dt * 7.0) * maxf(0.0, 1.0 - dt * 2.2)
				c.pos = c.death_to + rel
				c.dir = rel.orthogonal().normalized() if rel.length() > 0.1 else c.dir
			var life := 1.1 if c.death_type == "whirl" else 0.4
			if c.death_t < life:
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
	god_shake = 0.5
	_god_say("Ula, kaçti bu!" if randf() < 0.5 else "Ha bu da oldi mi?", "angry")
	audio.play("gate", -2.0)
	_particles(to3d(c.pos, 1.0), Color(1.0, 0.35, 0.3, 0.9), 14, 2.5, 0.5, 2.0, 1.4)
	_glow(to3d(c.pos, 1.0), Color(1.0, 0.3, 0.25, 0.9), 2.4, 0.4)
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
		# menzildeki, bu oltanın tutabildiği, en önde giden canlı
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
		# resim sağa bakar: hedef soldaysa aynala, misina ucunu da o yana al
		var face_right: bool = best.pos.x >= t.pos.x
		(t.fisher.get_node("Sprite") as Sprite3D).flip_h = not face_right
		t.tip.position.x = absf(t.tip.position.x) * (1.0 if face_right else -1.0)
		t.cooldown = float(t.data["cooldown"]) * (1.0 - 0.03 * (profile.tower_level(t.kind) - 1))
		t.cast_t = 0.35
		t.anim_t = 0.8
		var tip: Vector3 = t.tip_position()
		var b := Bait.new(t, best, to2d(tip), tip.y)
		var r := 1.3 if t.kind == "jig" else 1.0
		b.node = Models.sprite("fx_bait_ball", Models.SPRITE_SIZE["fx_bait_ball"] * r, BaseMaterial3D.BILLBOARD_ENABLED)
		b.node.position = tip
		actors.add_child(b.node)
		baits.append(b)
		audio.play("cast", -18.0, randf_range(0.9, 1.2))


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
	_particles(to3d(b.pos, WATER_Y), Color(0.9, 0.97, 1.0, 0.9), 8, 1.6, 0.45, 5.0, 1.0, 45.0)
	_shockwave(b.pos, 16.0, Color(0.85, 0.95, 1.0, 0.7), 0.35)
	if td["slow"]:
		for c in creatures:
			if not c.dying and c.pos.distance_to(b.pos) < 45.0:
				c.slow_timer = 1.5
		_ring(b.pos, 45.0, Color(1, 1, 0.3, 0.7), 0.45)

	if b.tower.kind == "net":   # ağ: düştüğü yerdeki her balığa ayrı şans
		_fade_sprite("fx_catch_net", to3d(b.pos, WATER_Y - 0.4), 0.7)
		var got := false
		for c in creatures.duplicate():
			if not c.dying and not c.airborne and c.pos.distance_to(b.pos) <= Cfg.NET_RADIUS:
				if randf() < Cfg.catch_chance("net", c.kind, int(bonus.get("net", 0)), profile.tower_level("net")):
					_caught(c, b.tower)
					got = true
		_fade_sprite("fx_ripple", to3d(b.pos, WATER_Y + 0.05), 0.6)
		if not got:
			_float_text("kaçtı", b.pos, Color(1, 1, 1, 0.8), 0.7)
		return

	var target := b.target
	if target == null or target.dying:
		return
	if target.airborne and not td["air"]:
		_float_text("kaçtı", target.pos, Color(1, 1, 1, 0.8))
		return
	var chance := Cfg.catch_chance(b.tower.kind, target.kind, int(bonus.get(b.tower.kind, 0)), profile.tower_level(b.tower.kind))
	if randf() < chance:
		_caught(target, b.tower)
	else:
		_float_text("kaçtı", target.pos, Color(1, 1, 1, 0.8), 0.7)
		target.hop_t = 0.35
		audio.play("miss", -14.0)


func _caught(c: Creature, t: Tower) -> void:
	c.dying = true
	c.death_type = "caught"
	c.death_to = t.pos
	caught_count += 1
	profile.caught[c.kind] = int(profile.caught.get(c.kind, 0)) + 1
	gold += int(c.data["reward"])
	_update_hud()
	_float_text("Yakalandı! +%d" % int(c.data["reward"]), c.pos, COLOR_GOLD)
	t.cheer_t = 0.6
	if randf() < 0.3:
		_bubble(t.fisher, Vector3(0, 1.4, 0), CATCH_LINES[randi() % CATCH_LINES.size()], "laugh" if randf() < 0.5 else "smile", 1.2)
	_fly_icon("coin", camera.unproject_position(to3d(c.pos, 1.0)), gold_label.get_meta("pill") as Control)
	_particles(to3d(c.pos, WATER_Y + 0.1), Color(1.0, 0.9, 0.35, 1.0), 12, 2.8, 0.6, 3.0, 1.0, 180.0, true)
	_glow(to3d(c.pos, WATER_Y + 0.3), Color(1.0, 0.85, 0.4, 0.9), 1.6, 0.35)
	_shockwave(c.pos, 34.0, Color(1.0, 0.95, 0.7, 0.9), 0.4)
	_particles(to3d(c.pos, WATER_Y), Color(0.9, 0.97, 1.0, 0.9), 10, 2.0, 0.5, 6.0, 1.0, 40.0)
	_fade_sprite("fx_fish_jump", to3d(c.pos, WATER_Y + 0.3), 0.6)
	_fade_sprite("fx_catch_star", to3d(c.pos, WATER_Y + 1.1), 0.55)
	audio.play("catch", -6.0)
	audio.play("splash", -12.0)


func _god_kill(c: Creature, label: String, sound := "") -> void:
	c.dying = true
	c.death_type = "burst"
	caught_count += 1
	gold += int(c.data["reward"])
	_update_hud()
	_float_text("%s +%d" % [label, int(c.data["reward"])], c.pos, COLOR_GOLD)
	if sound != "":
		audio.play(sound, -4.0)


# MARK: Görsel senkron

func _yaw(d: Vector2) -> float:
	return atan2(-d.x, -d.y)


func _base_height(c: Creature) -> float:
	return 0.12 if c.data.get("bottom", false) else SWIM_Y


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
				"whirl":
					var wk2 := clampf(c.death_t / 1.1, 0.0, 1.0)
					h = lerpf(h, SWIM_Y - 0.9, wk2 * wk2)
					sc = 1.0 - 0.8 * wk2
					c.model.rotation.y += dt * 12.0
				_:
					sc = 1.0 - 0.9 * k
		c.spawn_t = minf(1.0, c.spawn_t + dt * 3.0)
		if c.spawn_t < 1.0:
			var st: float = c.spawn_t
			sc *= 1.0 + 0.25 * sin(st * PI) if st > 0.5 else st * 2.0
		if c.hop_t > 0.0:
			c.hop_t = maxf(0.0, c.hop_t - dt)
			h += sin((0.35 - c.hop_t) / 0.35 * PI) * 0.5
		var bob := sin(clock * 6.0 + c.wiggle_seed) * 0.05 if not c.dying else 0.0
		c.node.position = to3d(c.pos, h + bob)
		var stretch := 1.0 + 0.08 * sin(clock * 8.0 + c.wiggle_seed)
		if c.eating:
			stretch = 1.0 + 0.18 * sin(clock * 16.0 + c.wiggle_seed)
		var s3 := maxf(sc * CREATURE_SCALE, 0.01)
		c.node.scale = Vector3(s3 / sqrt(stretch), s3 * stretch, s3 / sqrt(stretch))
		if c.dying and c.death_type == "caught":
			c.model.rotation.y += dt * 14.0
		if not c.dying:
			c.model.rotation.y = lerp_angle(c.model.rotation.y, _yaw(c.dir), minf(1.0, dt * 10.0))
			var spr := c.model.get_node_or_null("Sprite") as Sprite3D
			if spr and absf(c.dir.x) > 0.05:   # Stitch balıkları sola bakar
				spr.flip_h = c.dir.x < 0.0   # V8 balık resimleri sağa bakar
			if c.model.has_meta("frames"):   # yüzme animasyonu
				var fr: Array = c.model.get_meta("frames")
				var ftex: Texture2D = fr[int(clock * 8.0 + c.wiggle_seed) % fr.size()]
				if spr and spr.texture != ftex:
					spr.texture = ftex
					spr.pixel_size = float(Models.SPRITE_SIZE[c.kind]) / maxf(ftex.get_width(), ftex.get_height())
		if c.data.get("bottom", false):
			c.model.rotation.z = sin(clock * 9.0 + c.wiggle_seed) * 0.08
		elif c.stun_timer <= 0.0:
			var wiggle := 22.0 if c.eating else 12.0
			c.model.rotation.z = sin(clock * wiggle + c.wiggle_seed) * 0.12
			c.model.rotation.x = -0.6 * cos(c.jump_phase * PI) if c.airborne else 0.0
		c.sat_bar.visible = c.satiety > 0.0 and not c.dying
		if c.sat_bar.visible:
			var sat := clampf(c.satiety / float(c.data["satiety"]), 0.0, 1.0)
			c.sat_bar.scale = Vector3(maxf(sat, 0.01), 1, 1)
			c.sat_bar.position.x = -0.225 * (1.0 - sat)

	for t in towers:
		var g: float = t.grow
		var pop: float = g * (1.0 + 0.3 * sin(g * PI)) if g < 1.0 else 1.0
		t.node.scale = Vector3.ONE * maxf(0.05, pop) * TOWER_SCALE
		t.cast_t = maxf(0.0, t.cast_t - dt)
		t.anim_t = maxf(0.0, t.anim_t - dt)
		t.cheer_t = maxf(0.0, t.cheer_t - dt)
		# atış: geri yaslanıp öne savurma
		var lean := 0.0
		if t.cast_t > 0.0:
			var k: float = 1.0 - t.cast_t / 0.35
			lean = 0.35 * sin(k * PI * 2.0) if k < 0.5 else -0.25 * sin((k - 0.5) * PI * 2.0)
		# atış pozu (Stitch "cast" resmi), boyu bekleme resmiyle aynı kalsın
		var spr := t.fisher.get_node("Sprite") as Sprite3D
		var pose: Texture2D = t.fisher.get_meta("cast" if t.cast_t > 0.0 else "idle")
		if t.fisher.has_meta("frames"):
			var ff: Array = t.fisher.get_meta("frames")
			pose = ff[clampi(int((1.0 - t.anim_t / 0.8) * ff.size()), 0, ff.size() - 1)] if t.anim_t > 0.0 else ff[0]
		if t.cheer_t > 0.0 and t.anim_t <= 0.0 and t.fisher.has_meta("cheer"):   # balık tutunca sevinç pozu
			pose = t.fisher.get_meta("cheer")
		if spr.texture != pose:
			spr.texture = pose
			spr.pixel_size = t.fisher.get_meta("sprite_size").y / pose.get_height()
		var cheer_h := 0.0
		if t.cheer_t > 0.0:
			cheer_h = absf(sin((0.6 - t.cheer_t) / 0.6 * PI * 2.0)) * 0.35
		t.fisher.position.y = cheer_h
		var breathe := 1.0 + 0.025 * sin(clock * 3.0 + t.seed)
		t.fisher.scale = Vector3(1.0, breathe, 1.0)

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

	for pile in piles:
		var fade := clampf(pile.time_left, 0.0, 1.0)
		pile.node.scale = Vector3.ONE * (0.4 + 0.6 * fade)
		pile.node.rotation.y += dt * 0.6



# MARK: Yem atma

func throw_bait(p: Vector2) -> void:
	if bait_stock <= 0:
		return
	bait_stock -= 1
	var fx := Fx.new()
	fx.type = "throw"
	fx.pos = p
	fx.duration = 0.5
	fx.node = Models.sprite("fx_bait_pile", 0.5, BaseMaterial3D.BILLBOARD_ENABLED)
	fx.node.position = god.global_position + Vector3(0, 1.6, 0)
	actors.add_child(fx.node)
	effects.append(fx)
	audio.play("cast", -4.0, 0.7)


func _land_bait(p: Vector2) -> void:
	if state != "playing":
		return
	var pile := Pile.new(p)
	pile.node = Node3D.new()
	pile.node.position = to3d(p, 0.0)
	var r := Cfg.BAIT_PILE_RADIUS / PX
	pile.node.add_child(Models.part(Models.cylinder(r, r, 0.02, 32), Models.unshaded(Color(1.0, 0.6, 0.5, 0.25)), Vector3(0, WATER_Y + 0.03, 0)))
	var heap := Models.sprite("fx_bait_pile", Models.SPRITE_SIZE["fx_bait_pile"])
	heap.position.y = WATER_Y - 0.1
	pile.node.add_child(heap)
	actors.add_child(pile.node)
	piles.append(pile)
	_fade_sprite("fx_splash", to3d(p, WATER_Y - 0.2), 0.5)
	_ring(p, Cfg.BAIT_PILE_RADIUS, Color(1, 0.7, 0.6, 0.8), 0.35)
	_particles(to3d(p, WATER_Y), Color(0.9, 0.97, 1.0, 0.9), 18, 2.4, 0.55, 6.0, 1.3, 40.0)
	audio.play("splash", -2.0)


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
	_god_kill(c, "Çatladı!", "pop")
	if randf() < 0.4:
		_god_say("Doydun mi da?", "laugh")
	_ring(c.pos, 30.0, COLOR_PINK, 0.35)
	_particles(to3d(c.pos, SWIM_Y + 0.3), COLOR_PINK, 20, 3.0, 0.6, 3.0, 1.3)
	_glow(to3d(c.pos, SWIM_Y + 0.4), Color(1.0, 0.5, 0.7, 0.9), 1.8, 0.35)


# MARK: Girdap (asa yeteneği)

func cast_lightning(p: Vector2) -> void:
	if lightning_cd > 0.0:
		return
	lightning_cd = Cfg.LIGHTNING_COOLDOWN
	god_hop = 0.5
	if randf() < 0.5:
		_god_say("Gel bakalum gel!", "wow")

	var start := staff_tip.global_position if staff_tip else to3d(GOD_POS, 5.0)

	# girdap diski
	var fx := Fx.new()
	fx.type = "whirl"
	fx.duration = 1.8
	fx.radius = Cfg.LIGHTNING_RADIUS * 1.25 / PX
	var mi := Models.flat("fx_whirlpool.png", 2.0)
	fx.materials = [mi.material_override]
	mi.position = to3d(p, WATER_Y + 0.06)
	fx.node = mi
	actors.add_child(mi)
	effects.append(fx)

	_fade_sprite("fx_lightning", to3d(p, WATER_Y), 0.6)

	var light := Fx.new()
	light.type = "light"
	light.duration = 0.8
	var omni := OmniLight3D.new()
	omni.light_color = Color(0.3, 0.9, 1.0)
	omni.light_energy = 3.0
	omni.omni_range = 6.0
	omni.position = to3d(p, 1.5)
	light.node = omni
	actors.add_child(omni)
	effects.append(light)

	flash_rect.color = Color(0.6, 0.95, 1, 0.08)
	_glow(start, Color(0.3, 0.95, 1.0, 1.0), 2.2, 0.5)
	_glow(to3d(p, 1.0), Color(0.3, 0.9, 1.0, 0.5), 3.0, 0.5)
	_shockwave(p, Cfg.LIGHTNING_RADIUS * 1.3, Color(0.5, 0.95, 1.0, 1.0), 0.6)
	_particles(to3d(p, WATER_Y), Color(0.9, 1.0, 1.0, 0.95), 36, 3.5, 0.9, 5.0, 1.4, 30.0)
	_particles(to3d(p, 0.8), Color(0.4, 0.95, 1.0, 1.0), 20, 3.0, 0.7, 1.0, 1.0, 180.0, true)
	_shake(0.25)
	audio.play("whirl", 0.0)

	for c in creatures:
		if not c.dying and c.pos.distance_to(p) <= Cfg.LIGHTNING_RADIUS:
			_god_kill(c, "Girdap!")
			c.death_type = "whirl"
			c.death_to = p


# MARK: Efektler

## Stitch efekt resmi: kısa süre görünüp söner
func _fade_sprite(file: String, pos: Vector3, duration: float) -> void:
	var fx := Fx.new()
	fx.type = "fade"
	fx.duration = duration
	fx.node = Models.sprite(file, Models.SPRITE_SIZE[file], BaseMaterial3D.BILLBOARD_ENABLED)
	var afr := Models.anim_frames(file)   # Stitch efekt animasyonu varsa süre boyunca oynar
	if not afr.is_empty():
		fx.node.set_meta("frames", afr)
	fx.node.position = pos
	actors.add_child(fx.node)
	effects.append(fx)


## Tek seferlik parçacık patlaması
func _particles(pos: Vector3, color: Color, amount: int, speed: float, lifetime: float, gravity: float, size := 1.0, spread := 180.0, sparkle := false) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = 0.95
	p.mesh = spark_mesh if sparkle else particle_mesh
	p.direction = Vector3.UP
	p.spread = spread
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -gravity, 0)
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size * 1.4
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	p.color = color
	p.position = pos
	actors.add_child(p)
	p.emitting = true
	get_tree().create_timer(lifetime + 0.3).timeout.connect(p.queue_free)


func _float_text(text: String, p: Vector2, color: Color, scale_factor := 1.0) -> void:
	var fx := Fx.new()
	fx.type = "text"
	fx.duration = 0.8
	var label := Label3D.new()
	label.text = text
	label.font_size = int(44 * scale_factor)
	label.font = ui_font
	label.outline_modulate = INK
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
	n.add_child(Models.part(Models.torus(0.92, 1.0), m))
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
				lbl.modulate.a = 1.0 - k * k
				lbl.outline_modulate.a = 1.0 - k * k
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
			"whirl":
				var wk: float = minf(1.0, fx.t / 0.3) * minf(1.0, (fx.duration - fx.t) / 0.5)
				var ws: float = fx.radius * (0.6 + 0.4 * minf(1.0, fx.t / 0.3))
				fx.node.scale = Vector3(ws, 1, ws)
				(fx.materials[0] as StandardMaterial3D).albedo_color.a = wk
				fx.node.rotation.y = -fx.t * 9.0
			"fade":
				if fx.node.has_meta("frames"):
					var efr: Array = fx.node.get_meta("frames")
					var es := fx.node.get_node("Sprite") as Sprite3D
					var etex: Texture2D = efr[clampi(int(k * efr.size()), 0, efr.size() - 1)]
					if es.texture != etex:
						var sz: float = es.pixel_size * maxf(es.texture.get_width(), es.texture.get_height())
						es.texture = etex
						es.pixel_size = sz / maxf(etex.get_width(), etex.get_height())
				(fx.node.get_node("Sprite") as Sprite3D).modulate.a = 1.0 - k * k
				fx.node.scale = Vector3.ONE * (0.7 + 0.5 * sqrt(k))
			"glow":
				var gs: float = fx.radius * (0.5 + 0.7 * sqrt(k))
				fx.node.scale = Vector3(gs, gs, gs)
				(fx.materials[0] as StandardMaterial3D).albedo_color.a = 1.0 - k
			"shock":
				var sr: float = fx.radius * (0.2 + 0.9 * (1.0 - pow(1.0 - k, 3.0)))
				fx.node.scale = Vector3(sr, 1, sr)
				(fx.materials[0] as StandardMaterial3D).albedo_color.a = (1.0 - k) * 0.9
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
	if state != "playing":
		return
	state = "over"
	armed = ""
	_clear_selection()
	_refresh_panel()

	var stars := 0
	var earned := Cfg.LOSS_DIAMONDS
	if won:
		stars = 3 if lives >= 18 else (2 if lives >= 10 else 1)
		earned = int(Cfg.STAR_DIAMONDS[stars])
		profile.best_stars = maxi(profile.best_stars, stars)
		profile.level_stars[profile.level] = maxi(int(profile.level_stars[profile.level]), stars)
		if profile.level + 1 < Cfg.LEVELS.size() and profile.level_stars.size() == profile.level + 1:
			profile.level_stars.append(0)   # sonraki bölüm açıldı
	profile.diamonds += earned
	profile.save()
	audio.play("win" if won else "lose")

	_god_say("Helal olsun uşaklar!" if won else "Ula, bir dahakine!", "laugh" if won else "sad", true)
	# Stitch "Bölüm tamamlandı" ekranı: yıldızlar, koyu mavi başlık şeridi, ödül kutuları, TEKRAR / MENÜ
	var box := _open_screen("BÖLÜM TAMAMLANDI!" if won else "GEÇİT DÜŞTÜ", 470, C_DEEP if won else C_CORAL)
	var star_row := HBoxContainer.new()
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 10)
	star_row.custom_minimum_size = Vector2(330, 96)
	box.add_child(star_row)
	for i in 3:
		var big := i == 1
		var s := 84.0 if big else 68.0
		var holder := Panel.new()
		holder.custom_minimum_size = Vector2(s, s)
		holder.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if big else Control.SIZE_SHRINK_END
		holder.add_theme_stylebox_override("panel", UISkin.box((C_GOLD if big else C_SUNNY) if i < stars else Color("D6DBDC"), int(s / 2.0), 3, 4))
		star_row.add_child(holder)
		var empty := UIIcon.new("star_empty", s * 0.8)
		empty.position = Vector2(s * 0.1, s * 0.06)
		holder.add_child(empty)
		if i < stars:
			var st := UIIcon.new("star", s * 0.8)
			st.position = empty.position
			st.pivot_offset = Vector2(s * 0.4, s * 0.4)
			st.scale = Vector2.ZERO
			holder.add_child(st)
			var tw := st.create_tween()
			tw.tween_interval(0.35 + i * 0.35)
			tw.tween_callback(func(): audio.play("coin", -4.0, 1.0 + i * 0.15))
			tw.tween_property(st, "scale", Vector2(1.3, 1.3), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(st, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_text(box, "%s • %d dalga" % [Cfg.LEVELS[profile.level]["title"], Cfg.WAVES.size()], 13, C_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_text(box, "Kazanılan Ödüller", 20, INK, HORIZONTAL_ALIGNMENT_CENTER)
	var reward := HBoxContainer.new()
	reward.alignment = BoxContainer.ALIGNMENT_CENTER
	reward.add_theme_constant_override("separation", 8)
	box.add_child(reward)
	for spec in [["diamond", "+%d" % earned, "Elmas"], ["fish", str(caught_count), "Yakalanan"], ["heart", str(lives), "Tapınak Canı"]]:
		var tile := PanelContainer.new()
		tile.custom_minimum_size = Vector2(102, 0)
		var tsb := _box_style(Color("F0F8FA"), 18, 3, 3)
		tsb.content_margin_top = 6
		tsb.content_margin_bottom = 6
		tile.add_theme_stylebox_override("panel", tsb)
		reward.add_child(tile)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 0)
		tile.add_child(v)
		var ic := UIIcon.new(spec[0], 38)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var n := _text(v, spec[1], 18, INK, HORIZONTAL_ALIGNMENT_CENTER)
		n.custom_minimum_size = Vector2(0, 0)
		var cap := _text(v, spec[2], 11, C_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		cap.custom_minimum_size = Vector2(0, 0)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	box.add_child(actions)
	var has_next := won and profile.level + 1 < Cfg.LEVELS.size()
	var bw := 102.0 if has_next else 159.0
	_make_button("TEKRAR", C_CORAL, Vector2(bw, 62), show_prep, actions, 17 if has_next else 20)
	_make_button("MENÜ", C_GOLD, Vector2(bw, 62), show_menu, actions, 17 if has_next else 20, "" if has_next else "home")
	if has_next:   # bölüm geçişi: sonraki bölümün dünyasını kur, hazırlık ekranına geç
		_make_button("SONRAKİ", C_PLAY, Vector2(bw, 62), func():
			profile.level += 1
			profile.save()
			_build_level()
			show_prep(), actions, 17)

	if is_demo:
		print("DEMO_RESULT %s lives=%d gold=%d wave=%d towers=%d caught=%d" % ["won" if won else "lost", lives, gold, next_wave, towers.size(), caught_count])
		if not take_shots:
			_quit()
		else:
			await get_tree().create_timer(1.8).timeout
			_take_shot("end", true)


# MARK: Demo modu

## Ekran görüntüsü modunda menü ekranlarını sırayla açıp görüntü alır
func _run_demo_menu(dt: float) -> void:
	demo_menu_clock += dt
	var steps := [
		[1.0, func(): _take_shot("menu", false)],
		[1.3, func(): show_daily()],
		[1.8, func(): _take_shot("daily", false)],
		[2.0, func(): show_shop()],
		[2.5, func(): _take_shot("shop", false)],
		[2.7, func(): show_prep()],
		[2.9, func():
			prep_choice = {"karides": true}
			show_prep()],
		[3.4, func(): _take_shot("prep", false)],
		[3.7, func(): start_round(["karides"])],
	]
	while demo_menu_step < steps.size() and demo_menu_clock >= steps[demo_menu_step][0]:
		var f: Callable = steps[demo_menu_step][1]
		demo_menu_step += 1
		f.call()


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
	if take_shots and demo_clock >= 2.0 and demo_clock - dt < 2.0:
		_do_emote(1)
	if take_shots and leader != null and demo_clock >= 32.8 and demo_clock - dt < 32.8:
		lightning_cd = 0.0
		cast_lightning(leader.pos)
	if take_shots and shot_times.size() > 0 and demo_clock >= shot_times[0]:
		var shot_name := "t%d" % int(shot_times.pop_front())
		_take_shot(shot_name, false)
	if demo_log_clock >= 5.0:
		demo_log_clock = 0.0
		print("DEMO t=%.0f wave=%d lives=%d gold=%d towers=%d creatures=%d caught=%d" % [demo_clock, next_wave, lives, gold, towers.size(), _living_count(), caught_count])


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
		_quit()


## Çıkmadan önce sesleri durdurur; çalan ogg akışları çıkışta "kaynak hâlâ kullanımda" hatası vermesin
func _quit() -> void:
	if audio and audio.has_method("stop_all"):
		audio.stop_all()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()
