extends Node2D
## Tek haritalık oynanabilir prototip.
## Düzen (dikey ekran, 390x844): üstte su yüzeyinde duran tanrı ve koridorun sonundaki geçit,
## ortada su altı koridoru, altta kontrol paneli.
## Görseller placeholder: her şey _draw() içinde basit şekillerle çiziliyor.

const Cfg = preload("res://scripts/config.gd")

# MARK: Harita (y aşağı doğru artar)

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
const SURFACE_Y := 99.0
const GOD_POS := Vector2(195, 69)
const STAFF_TIP := Vector2(222, 22)

const COLOR_DEEP := Color(0.05, 0.25, 0.42)
const COLOR_SURFACE := Color(0.35, 0.75, 0.90)
const COLOR_SAND := Color(0.80, 0.70, 0.48)
const COLOR_SAND_EDGE := Color(0.45, 0.38, 0.25)
const COLOR_GOLD := Color(0.95, 0.82, 0.35)
const COLOR_PINK := Color(1.0, 0.45, 0.65)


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
	var jump_clock := 0.0
	var dying := false
	var death_type := ""     # "caught", "burst", "gate"
	var death_t := 0.0
	var death_to := Vector2.ZERO

	func _init(k: String) -> void:
		kind = k
		data = Cfg.CREATURES[k]
		hp = data["hp"]
		max_hp = hp
		jump_clock = randf_range(0.0, 1.5)


class Tower:
	var kind: String
	var data: Dictionary
	var spot: int
	var pos: Vector2
	var cooldown := 0.0
	var aim := -PI / 2.0
	var grow := 0.0

	func _init(k: String, spot_index: int, p: Vector2) -> void:
		kind = k
		data = Cfg.TOWERS[k]
		spot = spot_index
		pos = p

	func tip() -> Vector2:
		return pos + Vector2.from_angle(aim) * 26.0


class Bait:
	var tower: Tower
	var target: Creature
	var pos: Vector2
	var dest: Vector2

	func _init(t: Tower, c: Creature) -> void:
		tower = t
		target = c
		pos = t.tip()
		dest = c.pos


class Pile:
	var pos: Vector2
	var time_left: float
	var crumbs: Array = []

	func _init(p: Vector2) -> void:
		pos = p
		time_left = Cfg.BAIT_PILE_DURATION
		for i in 7:
			crumbs.append([Vector2(randf_range(-14, 14), randf_range(-14, 14)), randf_range(2.0, 4.0)])


class Fx:
	var type: String        # "text", "ring", "bolt", "flash"
	var pos := Vector2.ZERO
	var text := ""
	var color := Color.WHITE
	var t := 0.0
	var duration := 0.6
	var radius := 0.0
	var points := PackedVector2Array()


# MARK: Durum

var seg_lengths: Array = []
var path_total := 0.0

var spot_towers: Array = []   # her inşa noktası için Tower ya da null
var towers: Array = []
var creatures: Array = []
var baits: Array = []
var piles: Array = []
var effects: Array = []
var bubbles: Array = []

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

# Demo modu (otomatik test için: "-- --demo" argümanı)
var is_demo := false
var demo_clock := 0.0
var demo_bait_thrown := false
var demo_log_clock := 0.0
const DEMO_PLAN := [[1, "lrf"], [2, "lrf"], [6, "surf"], [9, "jig"], [5, "spin"], [10, "aji"], [13, "lrf"], [12, "surf"]]


# MARK: Kurulum

func _ready() -> void:
	randomize()
	is_demo = "--demo" in OS.get_cmdline_user_args()
	for i in range(PATH_POINTS.size() - 1):
		var l: float = PATH_POINTS[i].distance_to(PATH_POINTS[i + 1])
		seg_lengths.append(l)
		path_total += l
	for i in 25:
		bubbles.append([Vector2(randf_range(0, 390), randf_range(SURFACE_Y, PANEL_TOP)), randf_range(1.5, 4.0), randf_range(3.0, 6.0)])
	_build_ui()
	reset_game()


func reset_game() -> void:
	spot_towers = []
	for i in SPOT_POSITIONS.size():
		spot_towers.append(null)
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
	show_toast("Kıyıya olta kur, sonra dalgayı başlat!")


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

	lives_label = _make_label(20, HORIZONTAL_ALIGNMENT_LEFT)
	lives_label.position = Vector2(12, 8)
	lives_label.size = Vector2(150, 30)
	ui.add_child(lives_label)

	gold_label = _make_label(20, HORIZONTAL_ALIGNMENT_RIGHT)
	gold_label.position = Vector2(228, 8)
	gold_label.size = Vector2(150, 30)
	ui.add_child(gold_label)

	wave_label = _make_label(15, HORIZONTAL_ALIGNMENT_LEFT)
	wave_label.position = Vector2(12, 36)
	wave_label.size = Vector2(150, 24)
	ui.add_child(wave_label)

	toast_label = _make_label(16, HORIZONTAL_ALIGNMENT_CENTER)
	toast_label.position = Vector2(0, 112)
	toast_label.size = Vector2(390, 28)
	ui.add_child(toast_label)

	var panel := ColorRect.new()
	panel.color = Color(0.10, 0.10, 0.16, 0.95)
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
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	label.add_theme_constant_override("outline_size", 4)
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
		sb.set_corner_radius_all(10)
		sb.set_border_width_all(2)
		sb.border_color = Color(1, 1, 1, 0.8)
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.45))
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
		hint_label.text = "Boş bir noktaya dokunup olta kur"
		lightning_btn = _make_button("Şimşek", Color(0.30, 0.30, 0.75), Vector2(118, 60), func():
			_clear_selection()
			armed = "lightning"
			_refresh_panel())
		bait_btn = _make_button("Yem at", Color(0.70, 0.40, 0.35), Vector2(118, 60), func():
			_clear_selection()
			armed = "bait"
			_refresh_panel())
		wave_btn = _make_button("Dalga", Color(0.20, 0.55, 0.35), Vector2(118, 60), func():
			start_next_wave()
			_refresh_panel())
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


# MARK: Dokunma

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if game_over:
		return
	var p := to_local(get_global_mouse_position())
	var in_field := p.y > SURFACE_Y and p.y < PANEL_TOP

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
	for t in towers:
		if t.pos.distance_to(p) < 24.0:
			selected_tower = t
			break
	if selected_tower == null:
		for i in SPOT_POSITIONS.size():
			if spot_towers[i] == null and SPOT_POSITIONS[i].distance_to(p) < 24.0:
				selected_spot = i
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
	towers.append(t)
	spot_towers[spot] = t
	_update_hud()


func _sell(t: Tower) -> void:
	if t == null:
		return
	gold += int(float(t.data["cost"]) * Cfg.SELL_REFUND_RATE)
	spot_towers[t.spot] = null
	towers.erase(t)
	baits = baits.filter(func(b): return b.tower != t)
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
		var c := Creature.new(entry[1])
		var s := sample_path(0.0)
		c.pos = s[0]
		c.dir = s[1]
		creatures.append(c)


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
	queue_redraw()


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
			if c.death_t < 0.35:
				alive.append(c)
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
	_shake(4.0)
	_update_hud()
	if lives <= 0:
		lives = 0
		_update_hud()
		end_game(false)


func _update_towers(dt: float) -> void:
	for t in towers:
		t.grow = minf(1.0, t.grow + dt * 7.0)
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
		t.aim = (best.pos - t.pos).angle()
		t.cooldown = float(t.data["cooldown"])
		baits.append(Bait.new(t, best))


func _update_baits(dt: float) -> void:
	var remaining: Array = []
	for b in baits:
		if b.target != null and not b.target.dying:
			b.dest = b.target.pos
		var d: float = b.pos.distance_to(b.dest)
		var step: float = float(b.tower.data["bait_speed"]) * dt
		if d <= maxf(step, 6.0):
			b.pos = b.dest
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
		_ring(b.pos, 45.0, Color(1, 1, 0.3, 0.6), 0.4)

	var target := b.target
	if target == null or target.dying:
		return
	if target.airborne and not td["air"]:
		_float_text("kaçtı", target.pos, Color(1, 1, 1, 0.7))
		return
	if randf() < Cfg.catch_chance(b.tower.kind, target.kind):
		target.hp -= int(td["power"])
		if target.hp <= 0:
			_caught(target, b.tower)
		else:
			_float_text("takıldı!", target.pos, Color.YELLOW)
	else:
		_float_text("kaçtı", target.pos, Color(1, 1, 1, 0.7))


func _caught(c: Creature, t: Tower) -> void:
	c.dying = true
	c.death_type = "caught"
	c.death_to = t.pos
	gold += int(c.data["reward"])
	_update_hud()
	_float_text("+%d" % int(c.data["reward"]), c.pos, Color.YELLOW)


func _kill(c: Creature, label: String) -> void:
	c.dying = true
	c.death_type = "burst"
	gold += int(c.data["reward"])
	_update_hud()
	_float_text("%s +%d" % [label, int(c.data["reward"])], c.pos, Color.YELLOW)


# MARK: Yem atma

func throw_bait(p: Vector2) -> void:
	if bait_stock <= 0:
		return
	bait_stock -= 1
	var fx := Fx.new()
	fx.type = "throw"
	fx.pos = p
	fx.duration = 0.45
	effects.append(fx)


func _land_bait(p: Vector2) -> void:
	if game_over:
		return
	piles.append(Pile.new(p))


func _update_piles(dt: float) -> void:
	var remaining: Array = []
	for pile in piles:
		pile.time_left -= dt
		if pile.time_left > 0.0:
			remaining.append(pile)
	piles = remaining


func _burst(c: Creature) -> void:
	_kill(c, "Çatladı!")
	_ring(c.pos, 30.0, COLOR_PINK, 0.3)


# MARK: Şimşek asası

func cast_lightning(p: Vector2) -> void:
	if lightning_cd > 0.0:
		return
	lightning_cd = Cfg.LIGHTNING_COOLDOWN

	var bolt := Fx.new()
	bolt.type = "bolt"
	bolt.duration = 0.37
	bolt.points.append(STAFF_TIP)
	var segments := 9
	for i in range(1, segments):
		var t := float(i) / segments
		var q := STAFF_TIP.lerp(p, t)
		q.x += randf_range(-18, 18)
		bolt.points.append(q)
	bolt.points.append(p)
	effects.append(bolt)

	var flash := Fx.new()
	flash.type = "flash"
	flash.duration = 0.3
	effects.append(flash)

	_ring(p, Cfg.LIGHTNING_RADIUS, Color(0.7, 0.85, 1.0, 0.8), 0.45)
	_shake(10.0)

	for c in creatures:
		if not c.dying and c.pos.distance_to(p) <= Cfg.LIGHTNING_RADIUS:
			c.hp -= Cfg.LIGHTNING_DAMAGE
			c.stun_timer = Cfg.LIGHTNING_STUN
			if c.hp <= 0:
				_kill(c, "Şimşek!")


# MARK: Efektler

func _float_text(text: String, p: Vector2, color: Color) -> void:
	var fx := Fx.new()
	fx.type = "text"
	fx.text = text
	fx.pos = p + Vector2(0, -14)
	fx.color = color
	effects.append(fx)


func _ring(p: Vector2, r: float, color: Color, duration: float) -> void:
	var fx := Fx.new()
	fx.type = "ring"
	fx.pos = p
	fx.radius = r
	fx.color = color
	fx.duration = duration
	effects.append(fx)


func _update_effects(dt: float) -> void:
	var remaining: Array = []
	for fx in effects:
		fx.t += dt
		if fx.t >= fx.duration:
			if fx.type == "throw":
				_land_bait(fx.pos)
			continue
		remaining.append(fx)
	effects = remaining


func _shake(power: float) -> void:
	shake_power = power
	shake_time = 0.2


func _update_shake(dt: float) -> void:
	if shake_time > 0.0:
		shake_time -= dt
		position = Vector2(randf_range(-shake_power, shake_power), randf_range(-shake_power, shake_power))
	else:
		position = Vector2.ZERO


# MARK: Oyun sonu

func end_game(won: bool) -> void:
	if game_over:
		return
	game_over = true
	armed = ""
	_clear_selection()
	_refresh_panel()

	overlay = ColorRect.new()
	(overlay as ColorRect).color = Color(0, 0, 0, 0.65)
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(390, 844)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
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
	if leader != null and lightning_cd <= 0.0 and _living_count() >= 4 and demo_clock > 10.0:
		cast_lightning(leader.pos)
	if demo_log_clock >= 5.0:
		demo_log_clock = 0.0
		print("DEMO t=%.0f wave=%d lives=%d gold=%d towers=%d creatures=%d piles=%d" % [demo_clock, next_wave, lives, gold, towers.size(), _living_count(), piles.size()])


# MARK: Çizim

func _draw() -> void:
	var font := ThemeDB.fallback_font

	# derin su ve yüzey
	draw_rect(Rect2(-20, SURFACE_Y, 430, PANEL_TOP - SURFACE_Y + 20), COLOR_DEEP)
	draw_rect(Rect2(-20, -20, 430, SURFACE_Y + 20), COLOR_SURFACE)
	var wave_pts := PackedVector2Array()
	var off := sin(clock * 3.0) * 6.0
	for i in 41:
		var x := float(i) * 10.0 - 10.0 + off
		wave_pts.append(Vector2(x, SURFACE_Y - absf(sin(x * PI / 20.0)) * 5.0))
	draw_polyline(wave_pts, Color.WHITE, 2.0, true)

	for bub in bubbles:
		var bp: Vector2 = bub[0]
		var y := bp.y - fmod(clock * 40.0 / float(bub[2]), 40.0)
		draw_arc(Vector2(bp.x, y), bub[1], 0, TAU, 12, Color(1, 1, 1, 0.25), 1.0)

	# koridor
	var pts := PackedVector2Array(PATH_POINTS)
	draw_polyline(pts, COLOR_SAND_EDGE, 56.0)
	for p in PATH_POINTS:
		draw_circle(p, 28.0, COLOR_SAND_EDGE)
	draw_polyline(pts, COLOR_SAND, 46.0)
	for p in PATH_POINTS:
		draw_circle(p, 23.0, COLOR_SAND)

	# geçit
	var gate_c: Vector2 = PATH_POINTS[PATH_POINTS.size() - 1] + Vector2(0, -6)
	var gate_rect := Rect2(gate_c - Vector2(35, 11), Vector2(70, 22))
	draw_rect(gate_rect, COLOR_GOLD)
	draw_rect(gate_rect, Color.WHITE, false, 2.0)
	draw_string(font, gate_c + Vector2(-35, 5), "GEÇİT", HORIZONTAL_ALIGNMENT_CENTER, 70, 12, Color(0.3, 0.2, 0.05))

	_draw_god()

	# inşa noktaları
	for i in SPOT_POSITIONS.size():
		if spot_towers[i] != null:
			continue
		var sp: Vector2 = SPOT_POSITIONS[i]
		draw_circle(sp, 20.0, Color(0.85, 0.78, 0.55, 0.35))
		var sel := i == selected_spot
		draw_arc(sp, 20.0, 0, TAU, 32, Color.YELLOW if sel else Color(1, 1, 1, 0.55), 3.0 if sel else 2.0, true)
		draw_string(font, sp + Vector2(-10, 6), "+", HORIZONTAL_ALIGNMENT_CENTER, 20, 18, Color(1, 1, 1, 0.7))

	# yem yığınları
	for pile in piles:
		var a := clampf(pile.time_left, 0.2, 1.0)
		draw_circle(pile.pos, Cfg.BAIT_PILE_RADIUS, Color(0.9, 0.6, 0.5, 0.18 * a))
		draw_arc(pile.pos, Cfg.BAIT_PILE_RADIUS, 0, TAU, 40, Color(1, 0.7, 0.6, 0.5 * a), 1.5, true)
		for cr in pile.crumbs:
			draw_circle(pile.pos + cr[0], cr[1], Color(0.85, 0.45, 0.35, a))

	# canlılar
	for c in creatures:
		_draw_creature(c)

	# kuleler
	for t in towers:
		_draw_tower(t, font)

	# yemler ve misinalar
	for b in baits:
		draw_line(b.tower.tip(), b.pos, Color(1, 1, 1, 0.55), 1.0, true)
		draw_circle(b.pos, 4.0 if b.tower.kind == "jig" else 3.0, b.tower.data["color"])
		draw_arc(b.pos, 4.0 if b.tower.kind == "jig" else 3.0, 0, TAU, 10, Color.WHITE, 1.0)

	# efektler
	for fx in effects:
		var k: float = fx.t / fx.duration
		match fx.type:
			"text":
				var col: Color = fx.color
				col.a *= 1.0 - k
				draw_string(font, fx.pos + Vector2(-60, -22.0 * k), fx.text, HORIZONTAL_ALIGNMENT_CENTER, 120, 12, col)
			"ring":
				var col: Color = fx.color
				col.a *= 1.0 - k
				var r: float = fx.radius * (0.3 + 0.7 * minf(1.0, k * 3.0))
				draw_circle(fx.pos, r, Color(col.r, col.g, col.b, col.a * 0.25))
				draw_arc(fx.pos, r, 0, TAU, 40, col, 2.0, true)
			"bolt":
				var a := 1.0 - k
				draw_polyline(fx.points, Color(0.6, 0.8, 1.0, 0.7 * a), 9.0, true)
				draw_polyline(fx.points, Color(1, 1, 1, a), 3.0, true)
			"flash":
				draw_rect(Rect2(-20, -20, 430, 900), Color(1, 1, 1, 0.45 * (1.0 - k)))
			"throw":
				var from := GOD_POS + Vector2(0, 10)
				var q: Vector2 = from.lerp(fx.pos, k)
				var r := 6.0 * (1.0 + 0.8 * sin(k * PI))
				draw_circle(q, r, Color(0.85, 0.45, 0.35))
				draw_arc(q, r, 0, TAU, 16, Color.WHITE, 1.0)


func _draw_god() -> void:
	var bob := sin(clock * 1.3) * 3.0
	var g := GOD_POS + Vector2(0, bob)
	var robe := PackedVector2Array([g + Vector2(-18, 0), g + Vector2(18, 0), g + Vector2(6, -36), g + Vector2(-6, -36)])
	draw_colored_polygon(robe, Color(0.15, 0.35, 0.75))
	draw_polyline(PackedVector2Array([robe[0], robe[1], robe[2], robe[3], robe[0]]), Color.WHITE, 1.5)
	draw_circle(g + Vector2(0, -45), 9.0, Color(0.95, 0.82, 0.68))
	draw_circle(g + Vector2(0, -39), 6.0, Color.WHITE)
	draw_line(g + Vector2(27, 2), g + Vector2(27, -44), Color(0.95, 0.80, 0.30), 3.0)
	var glow := 0.75 + 0.25 * sin(clock * 5.0)
	var bolt := PackedVector2Array([
		g + Vector2(29, -58), g + Vector2(23, -49), g + Vector2(28, -49), g + Vector2(24, -40),
		g + Vector2(33, -52), g + Vector2(28, -52), g + Vector2(32, -58),
	])
	draw_colored_polygon(bolt, Color(1, 0.9, 0.2, glow))


func _draw_creature(c: Creature) -> void:
	var size: float = c.data["size"]
	var col: Color = c.data["color"]
	var alpha := 1.0
	var sc := 1.0
	if c.dying:
		var k := clampf(c.death_t / 0.35, 0.0, 1.0)
		alpha = 1.0 - k
		match c.death_type:
			"caught":
				sc = 1.0 - 0.8 * k
			"burst":
				sc = 1.0 + 0.8 * k
			_:
				sc = 1.0 - 0.7 * k
	col.a = alpha
	var p := c.pos
	if c.airborne:
		draw_set_transform(p + Vector2(0, size * 0.5), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, size, Color(0, 0, 0, 0.3 * alpha))
		p += Vector2(0, -10)
		sc *= 1.35

	var angle := c.dir.angle()
	if c.kind == "yengec":
		draw_set_transform(p, 0.0, Vector2(sc, sc))
		for side in [-1.0, 1.0]:
			for j in 3:
				var y := -5.0 + float(j) * 5.0
				draw_line(Vector2(side * size * 0.6, y), Vector2(side * size * 1.25, y + 4.0), col.darkened(0.3), 2.0)
			draw_circle(Vector2(side * size * 0.9, -size * 0.9), size * 0.38, col.darkened(0.1))
		draw_circle(Vector2.ZERO, size * 0.85, col)
		draw_circle(Vector2(-3, -4), 1.6, Color(0, 0, 0, alpha))
		draw_circle(Vector2(3, -4), 1.6, Color(0, 0, 0, alpha))
	else:
		draw_set_transform(p, angle, Vector2(sc, sc))
		var tail := PackedVector2Array([Vector2(-size * 0.8, 0), Vector2(-size * 1.6, -size * 0.6), Vector2(-size * 1.6, size * 0.6)])
		draw_colored_polygon(tail, col.darkened(0.2))
		if c.kind == "ucan":
			var wing_col := Color(1, 1, 1, 0.85 * alpha)
			draw_colored_polygon(PackedVector2Array([Vector2(2, 0), Vector2(-6, -size * 1.3), Vector2(-2, 0)]), wing_col)
			draw_colored_polygon(PackedVector2Array([Vector2(2, 0), Vector2(-6, size * 1.3), Vector2(-2, 0)]), wing_col)
		draw_set_transform(p, angle, Vector2(sc, sc * 0.5))
		draw_circle(Vector2.ZERO, size, col)
		draw_set_transform(p, angle, Vector2(sc, sc))
		draw_circle(Vector2(size * 0.5, -size * 0.15), 1.5, Color(0, 0, 0, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if c.dying:
		return
	# can ve doyma çubukları
	var bw := 26.0
	var top := p + Vector2(-bw / 2.0, -size - 8.0)
	if c.max_hp > 1:
		draw_rect(Rect2(top, Vector2(bw, 3)), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(top, Vector2(bw * float(maxi(c.hp, 0)) / c.max_hp, 3)), Color(0.3, 0.9, 0.4))
	if c.satiety > 0.0:
		var sat := minf(c.satiety / float(c.data["satiety"]), 1.0)
		draw_rect(Rect2(top + Vector2(0, -5), Vector2(bw * sat, 3)), COLOR_PINK)


func _draw_tower(t: Tower, font: Font) -> void:
	var s := 0.2 + 0.8 * t.grow
	if t == selected_tower:
		draw_circle(t.pos, float(t.data["range"]), Color(1, 1, 1, 0.08))
		draw_arc(t.pos, float(t.data["range"]), 0, TAU, 64, Color(1, 1, 1, 0.6), 1.5, true)
	draw_circle(t.pos, 18.0 * s, t.data["color"])
	draw_arc(t.pos, 18.0 * s, 0, TAU, 32, Color.WHITE, 2.0, true)
	draw_line(t.pos, t.tip(), Color(0.15, 0.15, 0.15), 2.5, true)
	draw_string(font, t.pos + Vector2(-25, 4), t.data["title"], HORIZONTAL_ALIGNMENT_CENTER, 50, 11, Color.WHITE)
