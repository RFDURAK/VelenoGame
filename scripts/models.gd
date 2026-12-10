extends RefCounted
## 3D model fabrikası.
##
## Her varlık için önce res://models/<isim>.glb aranır. Varsa o model kullanılır,
## yoksa burada basit şekillerden (low-poly) yapılmış yer tutucu model kurulur.
## Model isimleri ve kuralları için models/README.md dosyasına bak.

const MODEL_DIR := "res://models/"

static var _materials := {}


# MARK: Yardımcılar

static func mat(color: Color, roughness := 0.8, emission := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [color.to_html(), roughness, emission]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	_materials[key] = m
	return m


static func unshaded(color: Color, no_depth := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = no_depth
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func part(mesh: Mesh, material: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	return mi


static func sphere(r: float, segments := 8, rings := 5) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = segments
	s.rings = rings
	return s


static func cylinder(top: float, bottom: float, h: float, segments := 8) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = segments
	c.rings = 1
	return c


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func prism(size: Vector3) -> PrismMesh:
	var p := PrismMesh.new()
	p.size = size
	return p


## Özel model varsa onu yükler (yoksa null)
static func custom(model_name: String) -> Node3D:
	var path := MODEL_DIR + model_name + ".glb"
	if ResourceLoader.exists(path):
		var scene: PackedScene = load(path)
		if scene:
			return scene.instantiate() as Node3D
	return null


# MARK: Canlılar (model -Z yönüne bakar, boyu yaklaşık 0.5-0.8 birim)

static func make_creature(kind: String, data: Dictionary) -> Node3D:
	var root := Node3D.new()
	var model := custom(kind)
	if model == null:
		match kind:
			"yengec":
				model = _crab(data["color"])
			"ucan":
				model = _fish(data["color"], 0.42, true)
			"istavrit":
				model = _fish(data["color"], 0.36, false)
			_:
				model = _fish(data["color"], 0.28, false)
	model.name = "Model"
	root.add_child(model)
	return root


static func _fish(color: Color, length: float, winged: bool) -> Node3D:
	var n := Node3D.new()
	var body_mat := mat(color, 0.5)
	var belly := mat(color.lightened(0.45), 0.5)
	var fin_mat := mat(color.darkened(0.25), 0.6)
	# gövde: -Z yönünde uzamış küre
	n.add_child(part(sphere(length * 0.5, 8, 5), body_mat, Vector3.ZERO, Vector3.ZERO, Vector3(0.55, 0.6, 1.0)))
	n.add_child(part(sphere(length * 0.42, 8, 4), belly, Vector3(0, -length * 0.08, -length * 0.05), Vector3.ZERO, Vector3(0.5, 0.45, 0.95)))
	# kuyruk
	n.add_child(part(prism(Vector3(length * 0.55, length * 0.45, 0.04)), fin_mat, Vector3(0, 0, length * 0.62), Vector3(-90, 0, 90)))
	# sırt yüzgeci
	n.add_child(part(prism(Vector3(length * 0.35, length * 0.22, 0.03)), fin_mat, Vector3(0, length * 0.3, 0.02), Vector3(0, 90, 0)))
	# gözler
	var eye_white := mat(Color.WHITE, 0.3)
	var eye_black := mat(Color(0.05, 0.05, 0.08), 0.3)
	for side in [-1.0, 1.0]:
		n.add_child(part(sphere(length * 0.09, 6, 4), eye_white, Vector3(side * length * 0.22, length * 0.08, -length * 0.3)))
		n.add_child(part(sphere(length * 0.05, 6, 3), eye_black, Vector3(side * length * 0.27, length * 0.09, -length * 0.33)))
		if winged:
			var wing := part(prism(Vector3(length * 0.9, length * 0.6, 0.03)), mat(Color(0.9, 0.97, 1.0, 0.85), 0.3),
				Vector3(side * length * 0.45, length * 0.05, -length * 0.05), Vector3(90, 0, side * 70.0))
			wing.name = "Wing"
			n.add_child(wing)
	return n


static func _crab(color: Color) -> Node3D:
	var n := Node3D.new()
	var shell := mat(color, 0.6)
	var dark := mat(color.darkened(0.3), 0.7)
	n.add_child(part(sphere(0.3, 8, 4), shell, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(1.2, 0.55, 0.95)))
	for side in [-1.0, 1.0]:
		# bacaklar
		for j in 3:
			var z := -0.08 + float(j) * 0.11
			n.add_child(part(box(Vector3(0.32, 0.04, 0.04)), dark, Vector3(side * 0.38, 0.05, z), Vector3(0, 0, side * -25.0)))
		# kollar ve kıskaçlar
		n.add_child(part(box(Vector3(0.05, 0.05, 0.22)), dark, Vector3(side * 0.24, 0.12, -0.3), Vector3(0, side * 25.0, 0)))
		n.add_child(part(sphere(0.12, 7, 4), shell, Vector3(side * 0.3, 0.15, -0.45), Vector3.ZERO, Vector3(0.8, 0.7, 1.1)))
		# göz sapları
		n.add_child(part(cylinder(0.02, 0.02, 0.16, 5), dark, Vector3(side * 0.08, 0.27, -0.2)))
		n.add_child(part(sphere(0.045, 6, 3), mat(Color(0.05, 0.05, 0.08), 0.3), Vector3(side * 0.08, 0.36, -0.2)))
	return n


# MARK: Olta kulesi (kaya sütun + platform + oltacı)

## Döndürülen düğümde "Fisher" (hedefe döner) ve onun altında "RodTip" bulunur.
static func make_tower(kind: String, data: Dictionary) -> Node3D:
	var root := Node3D.new()
	var model := custom("tower_" + kind)
	if model != null:
		model.name = "Fisher"
		root.add_child(model)
		if model.find_child("RodTip", true, false) == null:
			var tip := Marker3D.new()
			tip.name = "RodTip"
			tip.position = Vector3(0, 1.6, -1.1)
			model.add_child(tip)
		return root

	var color: Color = data["color"]
	var fisher := Node3D.new()
	fisher.name = "Fisher"
	root.add_child(fisher)

	# ahşap platform
	fisher.add_child(part(cylinder(0.42, 0.42, 0.1, 8), mat(Color(0.55, 0.38, 0.22), 0.9), Vector3(0, 0.05, 0)))
	# gövde, kafa, şapka
	var skin := mat(Color(0.96, 0.78, 0.62), 0.7)
	fisher.add_child(part(cylinder(0.14, 0.2, 0.42, 8), mat(color, 0.6), Vector3(0, 0.31, 0)))
	fisher.add_child(part(sphere(0.13, 8, 5), skin, Vector3(0, 0.62, 0)))
	fisher.add_child(part(cylinder(0.24, 0.24, 0.03, 10), mat(color.darkened(0.35), 0.7), Vector3(0, 0.72, 0)))
	fisher.add_child(part(cylinder(0.08, 0.13, 0.13, 8), mat(color.darkened(0.35), 0.7), Vector3(0, 0.8, 0)))
	# kol ve olta (ileri, -Z yönüne uzanır)
	fisher.add_child(part(box(Vector3(0.07, 0.07, 0.25)), mat(color, 0.6), Vector3(0.12, 0.42, -0.12), Vector3(20, 0, 0)))
	var rod := part(cylinder(0.012, 0.025, 1.3, 5), mat(Color(0.2, 0.15, 0.1), 0.5), Vector3(0.14, 0.75, -0.55), Vector3(-55, 0, 0))
	fisher.add_child(rod)
	fisher.add_child(part(cylinder(0.05, 0.05, 0.05, 8), mat(Color(0.75, 0.75, 0.8), 0.3), Vector3(0.14, 0.42, -0.08), Vector3(0, 0, 90)))
	var tip := Marker3D.new()
	tip.name = "RodTip"
	tip.position = Vector3(0.14, 1.12, -1.08)
	fisher.add_child(tip)

	# olta adı (ekrana dönük)
	var label := Label3D.new()
	label.text = data["title"]
	label.font_size = 40
	label.pixel_size = 0.006
	label.outline_size = 10
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = Vector3(0, 1.15, 0)
	label.modulate = Color.WHITE
	root.add_child(label)
	return root


## Kulelerin durduğu kaya sütun (su yüzeyinin biraz üstüne çıkar)
static func make_pillar(top_y: float) -> Node3D:
	var model := custom("pillar")
	if model != null:
		return model
	var n := Node3D.new()
	var rock := mat(Color(0.48, 0.45, 0.42), 0.95)
	n.add_child(part(cylinder(0.48, 0.62, top_y, 7), rock, Vector3(0, top_y / 2.0, 0)))
	n.add_child(part(cylinder(0.5, 0.48, 0.08, 7), mat(Color(0.58, 0.55, 0.5), 0.95), Vector3(0, top_y - 0.04, 0)))
	n.add_child(part(sphere(0.18, 6, 3), mat(Color(0.3, 0.6, 0.35), 0.9), Vector3(0.45, top_y * 0.55, 0.2), Vector3.ZERO, Vector3(1, 0.6, 1)))
	return n


# MARK: Tanrı ve geçit

## Döndürülen düğümde "StaffTip" bulunur (şimşeğin çıktığı yer).
static func make_god() -> Node3D:
	var root := Node3D.new()
	var model := custom("god")
	if model != null:
		root.add_child(model)
		if root.find_child("StaffTip", true, false) == null:
			var t := Marker3D.new()
			t.name = "StaffTip"
			t.position = Vector3(0.9, 3.4, 0)
			root.add_child(t)
		return root

	var robe := mat(Color(0.12, 0.32, 0.72), 0.6)
	var gold := mat(Color(0.98, 0.78, 0.25), 0.3)
	var skin := mat(Color(0.95, 0.8, 0.66), 0.7)
	var white := mat(Color(0.97, 0.97, 1.0), 0.8)
	# gövde (elbise)
	root.add_child(part(cylinder(0.32, 0.75, 1.6, 9), robe, Vector3(0, 0.8, 0)))
	root.add_child(part(cylinder(0.78, 0.78, 0.12, 9), gold, Vector3(0, 0.06, 0)))
	root.add_child(part(box(Vector3(1.15, 0.1, 0.55)), gold, Vector3(0, 1.45, 0)))
	# kollar
	root.add_child(part(cylinder(0.1, 0.13, 0.75, 7), robe, Vector3(-0.55, 1.15, 0), Vector3(0, 0, -25)))
	root.add_child(part(cylinder(0.1, 0.13, 0.7, 7), robe, Vector3(0.6, 1.2, 0), Vector3(0, 0, 40)))
	# kafa, sakal, taç
	root.add_child(part(sphere(0.3, 10, 6), skin, Vector3(0, 1.95, 0)))
	root.add_child(part(sphere(0.3, 8, 5), white, Vector3(0, 1.72, -0.08), Vector3.ZERO, Vector3(0.95, 1.2, 0.8)))
	root.add_child(part(sphere(0.32, 8, 5), white, Vector3(0, 2.07, 0.06), Vector3.ZERO, Vector3(1.05, 0.7, 1.0)))
	for i in 5:
		var a := deg_to_rad(-60.0 + i * 30.0)
		root.add_child(part(prism(Vector3(0.14, 0.26, 0.06)), gold, Vector3(sin(a) * 0.27, 2.35, -cos(a) * 0.27)))
	root.add_child(part(cylinder(0.3, 0.3, 0.07, 10), gold, Vector3(0, 2.24, 0)))
	# asa
	root.add_child(part(cylinder(0.04, 0.05, 3.0, 6), gold, Vector3(0.9, 1.5, 0)))
	var bolt := Node3D.new()
	bolt.position = Vector3(0.9, 3.2, 0)
	bolt.add_child(part(prism(Vector3(0.22, 0.35, 0.08)), mat(Color(1.0, 0.9, 0.3), 0.2, 3.0), Vector3(0.03, 0.12, 0), Vector3(0, 0, 160)))
	bolt.add_child(part(prism(Vector3(0.2, 0.35, 0.08)), mat(Color(1.0, 0.9, 0.3), 0.2, 3.0), Vector3(-0.03, -0.12, 0), Vector3(0, 0, -20)))
	root.add_child(bolt)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.9, 0.5)
	light.light_energy = 1.5
	light.omni_range = 3.0
	light.position = Vector3(0.9, 3.3, 0.3)
	root.add_child(light)
	var t := Marker3D.new()
	t.name = "StaffTip"
	t.position = Vector3(0.9, 3.4, 0)
	root.add_child(t)
	return root


static func make_temple() -> Node3D:
	var model := custom("temple")
	if model != null:
		return model
	var n := Node3D.new()
	var stone := mat(Color(0.82, 0.8, 0.74), 0.9)
	var dark := mat(Color(0.62, 0.6, 0.55), 0.9)
	n.add_child(part(cylinder(2.2, 2.5, 1.2, 10), dark, Vector3(0, 0.6, 0)))
	n.add_child(part(cylinder(1.9, 2.1, 0.3, 10), stone, Vector3(0, 1.35, 0)))
	for i in 6:
		var a := deg_to_rad(i * 60.0 + 30.0)
		var p := Vector3(cos(a) * 1.7, 2.1, sin(a) * 1.4)
		if p.z > 0.6:
			continue  # öndeki sütunlar görüşü kapatmasın
		n.add_child(part(cylinder(0.14, 0.17, 1.5, 7), stone, p))
		n.add_child(part(box(Vector3(0.4, 0.12, 0.4)), stone, p + Vector3(0, 0.8, 0)))
	return n


static func make_gate() -> Node3D:
	var model := custom("gate")
	if model != null:
		return model
	var n := Node3D.new()
	var gold := mat(Color(0.98, 0.8, 0.3), 0.35)
	var stone := mat(Color(0.85, 0.83, 0.76), 0.85)
	for side in [-1.0, 1.0]:
		n.add_child(part(cylinder(0.16, 0.2, 1.9, 7), stone, Vector3(side * 0.85, 0.95, 0)))
		n.add_child(part(box(Vector3(0.45, 0.14, 0.45)), gold, Vector3(side * 0.85, 1.93, 0)))
	n.add_child(part(box(Vector3(2.2, 0.22, 0.35)), gold, Vector3(0, 2.1, 0)))
	n.add_child(part(prism(Vector3(0.5, 0.35, 0.3)), gold, Vector3(0, 2.38, 0)))
	# kalkan parıltısı
	var shield := part(box(Vector3(1.5, 1.7, 0.03)), unshaded(Color(0.6, 0.9, 1.0, 0.25)), Vector3(0, 0.95, 0))
	shield.name = "Shield"
	n.add_child(shield)
	return n


# MARK: Çevre süsleri

static func make_rock(rng: RandomNumberGenerator) -> Node3D:
	var model := custom("rock")
	if model != null:
		return model
	var n := Node3D.new()
	var shade := rng.randf_range(0.35, 0.55)
	var c := Color(shade, shade * 0.95, shade * 0.88)
	var s := rng.randf_range(0.22, 0.42)
	n.add_child(part(sphere(s, 6, 3), mat(c, 0.95), Vector3(0, s * 0.5, 0),
		Vector3(rng.randf_range(0, 40), rng.randf_range(0, 360), 0), Vector3(1.0, rng.randf_range(0.8, 1.6), 0.9)))
	return n


static func make_coral(rng: RandomNumberGenerator) -> Node3D:
	var model := custom("coral")
	if model != null:
		return model
	var n := Node3D.new()
	var palette := [Color(1.0, 0.45, 0.5), Color(1.0, 0.6, 0.3), Color(0.75, 0.4, 0.9), Color(1.0, 0.8, 0.35)]
	var c: Color = palette[rng.randi() % palette.size()]
	var m := mat(c, 0.7)
	var branches := rng.randi_range(2, 4)
	for i in branches:
		var h := rng.randf_range(0.35, 0.8)
		var a := rng.randf_range(-25, 25)
		var b := rng.randf_range(-25, 25)
		var br := part(cylinder(0.04, 0.07, h, 6), m, Vector3(rng.randf_range(-0.12, 0.12), h / 2.0, rng.randf_range(-0.12, 0.12)), Vector3(a, 0, b))
		n.add_child(br)
		n.add_child(part(sphere(0.08, 6, 3), m, br.position + Vector3(sin(deg_to_rad(-b)) * h / 2.0, h / 2.0, sin(deg_to_rad(a)) * h / 2.0)))
	return n


static func make_seaweed(rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	var m := mat(Color(0.25, rng.randf_range(0.55, 0.75), 0.35), 0.8)
	for i in rng.randi_range(2, 3):
		var h := rng.randf_range(0.5, 0.9)
		n.add_child(part(box(Vector3(0.06, h, 0.02)), m, Vector3(rng.randf_range(-0.1, 0.1), h / 2.0, rng.randf_range(-0.1, 0.1)),
			Vector3(rng.randf_range(-15, 15), rng.randf_range(0, 180), rng.randf_range(-15, 15))))
	return n
