extends RefCounted
## 3D model fabrikası.
##
## Her varlık için önce res://models/<isim>.glb aranır. Varsa o model kullanılır,
## yoksa burada basit şekillerden yapılmış stilize yer tutucu model kurulur.
## Model isimleri ve kuralları için models/README.md dosyasına bak.

const MODEL_DIR := "res://models/"
const ToonShader = preload("res://shaders/toon.gdshader")
const OutlineShader = preload("res://shaders/outline.gdshader")

static var _materials := {}
static var _outline: ShaderMaterial


# MARK: Malzemeler

## Stilize (toon) malzeme. Saydam renkler için standart malzeme döner.
static func mat(color: Color, _roughness := 0.8, emission := 0.0) -> Material:
	var key := "t|%s|%.2f" % [color.to_html(), emission]
	if _materials.has(key):
		return _materials[key]
	var m: Material
	if color.a < 1.0:
		var s := StandardMaterial3D.new()
		s.albedo_color = color
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.roughness = 0.4
		if emission > 0.0:
			s.emission_enabled = true
			s.emission = color
			s.emission_energy_multiplier = emission
		m = s
	else:
		var t := ShaderMaterial.new()
		t.shader = ToonShader
		t.set_shader_parameter("albedo", color)
		t.set_shader_parameter("emission_strength", emission)
		m = t
	_materials[key] = m
	return m


## Dış hatlı toon malzeme (karakterler için)
static func omat(color: Color, emission := 0.0) -> Material:
	var key := "o|%s|%.2f" % [color.to_html(), emission]
	if _materials.has(key):
		return _materials[key]
	if _outline == null:
		_outline = ShaderMaterial.new()
		_outline.shader = OutlineShader
	var t := ShaderMaterial.new()
	t.shader = ToonShader
	t.set_shader_parameter("albedo", color)
	t.set_shader_parameter("emission_strength", emission)
	t.next_pass = _outline
	_materials[key] = t
	return t


static func unshaded(color: Color, no_depth := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = no_depth
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


# MARK: Şekiller

static func part(mesh: Mesh, material: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	return mi


static func sphere(r: float, segments := 12, rings := 7) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = segments
	s.rings = rings
	return s


static func cylinder(top: float, bottom: float, h: float, segments := 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = segments
	c.rings = 1
	return c


static func capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 12
	c.rings = 4
	return c


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func prism(size: Vector3) -> PrismMesh:
	var p := PrismMesh.new()
	p.size = size
	return p


static func torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 24
	t.ring_segments = 8
	return t


## Özel model varsa onu yükler (yoksa null)
static func custom(model_name: String) -> Node3D:
	var path := MODEL_DIR + model_name + ".glb"
	if ResourceLoader.exists(path):
		var scene: PackedScene = load(path)
		if scene:
			return scene.instantiate() as Node3D
	return null


# MARK: Canlılar (model -Z yönüne bakar)

static func make_creature(kind: String, data: Dictionary) -> Node3D:
	var root := Node3D.new()
	var model := custom(kind)
	if model == null:
		match kind:
			"yengec":
				model = _crab(data["color"])
			"ucan":
				model = _fish(data["color"], 0.42, "ucan")
			"istavrit":
				model = _fish(data["color"], 0.36, "istavrit")
			_:
				model = _fish(data["color"], 0.3, "hamsi")
	model.name = "Model"
	root.add_child(model)
	return root


static func _fish(color: Color, length: float, kind: String) -> Node3D:
	var n := Node3D.new()
	var back := omat(color.darkened(0.25))
	var body := omat(color)
	var belly := omat(color.lightened(0.6))
	var fin := omat(color.darkened(0.4))
	# gövde (sırt, yan, karın katmanları)
	n.add_child(part(sphere(length * 0.5), body, Vector3.ZERO, Vector3.ZERO, Vector3(0.5, 0.62, 1.0)))
	n.add_child(part(sphere(length * 0.46), back, Vector3(0, length * 0.07, length * 0.02), Vector3.ZERO, Vector3(0.38, 0.45, 0.92)))
	n.add_child(part(sphere(length * 0.42), belly, Vector3(0, -length * 0.1, -length * 0.04), Vector3.ZERO, Vector3(0.42, 0.35, 0.85)))
	if kind == "istavrit":
		# yan çizgi
		n.add_child(part(box(Vector3(length * 0.52, length * 0.05, length * 0.8)), omat(Color(1.0, 0.85, 0.3)), Vector3(0, 0.0, length * 0.05)))
	# çatal kuyruk
	for s in [-1.0, 1.0]:
		n.add_child(part(prism(Vector3(length * 0.28, length * 0.42, 0.035)), fin,
			Vector3(0, s * length * 0.14, length * 0.62), Vector3(-90 + s * 35.0, 0, 90)))
	# sırt ve yan yüzgeçler
	n.add_child(part(prism(Vector3(length * 0.4, length * 0.24, 0.03)), fin, Vector3(0, length * 0.3, 0.02), Vector3(0, 90, 0)))
	for s in [-1.0, 1.0]:
		n.add_child(part(prism(Vector3(length * 0.18, length * 0.22, 0.025)), fin,
			Vector3(s * length * 0.24, -length * 0.06, -length * 0.08), Vector3(0, 90, s * 60.0)))
	# gözler
	var eye_white := mat(Color.WHITE)
	var eye_black := mat(Color(0.03, 0.03, 0.06))
	for s in [-1.0, 1.0]:
		n.add_child(part(sphere(length * 0.1, 10, 6), eye_white, Vector3(s * length * 0.2, length * 0.09, -length * 0.3)))
		n.add_child(part(sphere(length * 0.055, 8, 5), eye_black, Vector3(s * length * 0.26, length * 0.1, -length * 0.34)))
		if kind == "ucan":
			var wing := part(prism(Vector3(length * 1.0, length * 0.7, 0.03)), omat(Color(0.88, 0.95, 1.0)),
				Vector3(s * length * 0.45, length * 0.06, -length * 0.05), Vector3(90, 0, s * 70.0))
			wing.name = "Wing"
			n.add_child(wing)
	return n


static func _crab(color: Color) -> Node3D:
	var n := Node3D.new()
	var shell := omat(color)
	var top := omat(color.lightened(0.15))
	var dark := omat(color.darkened(0.3))
	n.add_child(part(sphere(0.3), shell, Vector3(0, 0.13, 0), Vector3.ZERO, Vector3(1.25, 0.55, 0.95)))
	n.add_child(part(sphere(0.22), top, Vector3(0, 0.2, 0.02), Vector3.ZERO, Vector3(1.1, 0.4, 0.8)))
	for side in [-1.0, 1.0]:
		for j in 3:
			var z := -0.08 + float(j) * 0.11
			n.add_child(part(capsule(0.025, 0.36), dark, Vector3(side * 0.4, 0.07, z), Vector3(0, 0, side * 65.0)))
		n.add_child(part(capsule(0.035, 0.26), dark, Vector3(side * 0.24, 0.13, -0.3), Vector3(70, side * 25.0, 0)))
		n.add_child(part(sphere(0.12), shell, Vector3(side * 0.3, 0.16, -0.46), Vector3.ZERO, Vector3(0.85, 0.7, 1.15)))
		n.add_child(part(prism(Vector3(0.1, 0.14, 0.05)), dark, Vector3(side * 0.3, 0.17, -0.58), Vector3(90, 0, 0)))
		n.add_child(part(cylinder(0.02, 0.02, 0.16, 6), dark, Vector3(side * 0.08, 0.28, -0.2)))
		n.add_child(part(sphere(0.05, 8, 5), mat(Color.WHITE), Vector3(side * 0.08, 0.37, -0.2)))
		n.add_child(part(sphere(0.03, 6, 4), mat(Color(0.03, 0.03, 0.06)), Vector3(side * 0.08, 0.38, -0.24)))
	return n


# MARK: Olta kulesi (sütun üstünde oltacı)

const HATS := {"lrf": "cap", "surf": "wide", "spin": "beanie", "jig": "helmet", "aji": "bandana"}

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

	var wood := omat(Color(0.55, 0.36, 0.2))
	var skin := omat(Color(0.98, 0.78, 0.6))
	var cloth := omat(color)
	var dark := omat(color.darkened(0.45))
	var boots := omat(Color(0.2, 0.18, 0.2))
	# ahşap platform ve kova
	fisher.add_child(part(cylinder(0.44, 0.44, 0.1, 10), wood, Vector3(0, 0.05, 0)))
	fisher.add_child(part(cylinder(0.11, 0.09, 0.16, 10), omat(Color(0.35, 0.55, 0.75)), Vector3(0.28, 0.18, 0.18)))
	# bacaklar ve botlar
	for s in [-1.0, 1.0]:
		fisher.add_child(part(capsule(0.06, 0.3), dark, Vector3(s * 0.08, 0.27, 0)))
		fisher.add_child(part(box(Vector3(0.11, 0.07, 0.17)), boots, Vector3(s * 0.08, 0.13, -0.03)))
	# gövde ve yelek
	fisher.add_child(part(capsule(0.16, 0.42), cloth, Vector3(0, 0.55, 0)))
	fisher.add_child(part(box(Vector3(0.3, 0.2, 0.05)), dark, Vector3(0, 0.56, 0.15)))
	# kafa
	fisher.add_child(part(sphere(0.13), skin, Vector3(0, 0.86, 0)))
	fisher.add_child(part(sphere(0.02, 6, 4), mat(Color(0.05, 0.05, 0.08)), Vector3(-0.05, 0.88, -0.12)))
	fisher.add_child(part(sphere(0.02, 6, 4), mat(Color(0.05, 0.05, 0.08)), Vector3(0.05, 0.88, -0.12)))
	_hat(fisher, HATS.get(kind, "cap"), color)
	# kollar
	fisher.add_child(part(capsule(0.05, 0.3), cloth, Vector3(0.17, 0.62, -0.1), Vector3(-60, 0, 10)))
	fisher.add_child(part(capsule(0.05, 0.28), cloth, Vector3(-0.15, 0.6, -0.08), Vector3(-45, 0, -15)))
	# olta ve makara
	fisher.add_child(part(cylinder(0.012, 0.028, 1.4, 6), omat(Color(0.15, 0.12, 0.1)), Vector3(0.14, 0.88, -0.62), Vector3(-55, 0, 0)))
	fisher.add_child(part(cylinder(0.055, 0.055, 0.05, 12), omat(Color(0.8, 0.8, 0.85)), Vector3(0.18, 0.58, -0.2), Vector3(0, 0, 90)))
	var tip := Marker3D.new()
	tip.name = "RodTip"
	tip.position = Vector3(0.14, 1.28, -1.18)
	fisher.add_child(tip)

	# olta adı (ekrana dönük)
	var label := Label3D.new()
	label.text = data["title"]
	label.font_size = 40
	label.pixel_size = 0.006
	label.outline_size = 10
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = Vector3(0, 1.3, 0)
	root.add_child(label)
	return root


static func _hat(parent: Node3D, style: String, color: Color) -> void:
	var hm := omat(color.darkened(0.3))
	match style:
		"wide":
			parent.add_child(part(cylinder(0.27, 0.27, 0.03, 14), omat(Color(0.95, 0.85, 0.55)), Vector3(0, 0.95, 0)))
			parent.add_child(part(cylinder(0.1, 0.14, 0.12, 12), omat(Color(0.95, 0.85, 0.55)), Vector3(0, 1.02, 0)))
		"beanie":
			parent.add_child(part(sphere(0.14), hm, Vector3(0, 0.93, 0), Vector3.ZERO, Vector3(1, 0.8, 1)))
			parent.add_child(part(sphere(0.05, 8, 5), omat(Color.WHITE), Vector3(0, 1.06, 0)))
		"helmet":
			parent.add_child(part(sphere(0.15), omat(Color(0.95, 0.8, 0.2)), Vector3(0, 0.92, 0), Vector3.ZERO, Vector3(1, 0.75, 1)))
			parent.add_child(part(sphere(0.04, 8, 5), mat(Color(1, 1, 0.8), 0.5, 2.5), Vector3(0, 0.96, -0.14)))
		"bandana":
			parent.add_child(part(cylinder(0.135, 0.135, 0.06, 14), hm, Vector3(0, 0.92, 0)))
			parent.add_child(part(prism(Vector3(0.08, 0.12, 0.03)), hm, Vector3(0, 0.9, 0.15), Vector3(90, 0, 0)))
		_:
			parent.add_child(part(sphere(0.14), hm, Vector3(0, 0.93, 0), Vector3.ZERO, Vector3(1, 0.6, 1)))
			parent.add_child(part(box(Vector3(0.18, 0.02, 0.14)), hm, Vector3(0, 0.92, -0.15)))


## Kulelerin durduğu kaya sütun (su yüzeyinin biraz üstüne çıkar)
static func make_pillar(top_y: float) -> Node3D:
	var model := custom("pillar")
	if model != null:
		return model
	var n := Node3D.new()
	var rock := mat(Color(0.5, 0.46, 0.42))
	var rock2 := mat(Color(0.42, 0.39, 0.36))
	n.add_child(part(cylinder(0.48, 0.64, top_y, 8), rock, Vector3(0, top_y / 2.0, 0)))
	n.add_child(part(cylinder(0.5, 0.48, 0.08, 8), mat(Color(0.6, 0.56, 0.5)), Vector3(0, top_y - 0.04, 0)))
	n.add_child(part(sphere(0.25, 8, 5), rock2, Vector3(-0.42, 0.2, 0.25), Vector3.ZERO, Vector3(1, 0.8, 1)))
	n.add_child(part(sphere(0.18, 8, 5), mat(Color(0.3, 0.62, 0.35)), Vector3(0.45, top_y * 0.6, 0.2), Vector3.ZERO, Vector3(1, 0.55, 1)))
	n.add_child(part(sphere(0.12, 8, 5), mat(Color(0.35, 0.7, 0.4)), Vector3(-0.3, top_y * 0.75, 0.38), Vector3.ZERO, Vector3(1, 0.5, 1)))
	return n


# MARK: Hazır (.glb) modelleri oyuna uydurma

## Tanrı modelinin asa dahil toplam boyu (birim) ve yüz yönü düzeltmesi.
## AI ile üretilen modeller +Z'ye bakar; oyun -Z bekler, o yüzden 180 derece.
const GOD_HEIGHT := 3.6
const GOD_YAW_DEG := 180.0


## Modeli verilen boya ölçekler, tabanını y=0'a, ortasını x=z=0'a getirir.
static func _fit_model(model: Node3D, height: float, yaw_deg := 0.0) -> void:
	model.rotation_degrees.y = yaw_deg
	var box := _bounds(model, model.transform)
	if box.size.y <= 0.0001:
		return
	var k := height / box.size.y
	model.scale = Vector3.ONE * k
	box = _bounds(model, model.transform)
	var c := box.get_center()
	model.position -= Vector3(c.x, box.position.y, c.z)


## Düğüm altındaki tüm meshlerin, verilen dönüşümle birleşik sınır kutusu.
static func _bounds(node: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [[node, xf]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var t: Transform3D = item[1]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var b: AABB = t * (n as MeshInstance3D).mesh.get_aabb()
			out = b if first else out.merge(b)
			first = false
		for ch in n.get_children():
			if ch is Node3D:
				stack.append([ch, t * (ch as Node3D).transform])
			else:
				stack.append([ch, t])
	return out


## Modelin en yüksek köşe noktası (ebeveyn uzayında). Asa ucu genelde burasıdır.
static func _highest_point(model: Node3D) -> Vector3:
	var best := Vector3(0, -INF, 0)
	var stack: Array = [[model, model.transform]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var t: Transform3D = item[1]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mesh: Mesh = (n as MeshInstance3D).mesh
			for si in mesh.get_surface_count():
				var verts: PackedVector3Array = mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
				for v in verts:
					var w: Vector3 = t * v
					if w.y > best.y:
						best = w
		for ch in n.get_children():
			if ch is Node3D:
				stack.append([ch, t * (ch as Node3D).transform])
			else:
				stack.append([ch, t])
	return best if best.y > -INF else Vector3(0.9, 3.4, 0)


# MARK: Tanrı, tapınak ve geçit

## Döndürülen düğümde "StaffTip" bulunur (şimşeğin çıktığı yer).
static func make_god() -> Node3D:
	var root := Node3D.new()
	var model := custom("god")
	if model != null:
		_fit_model(model, GOD_HEIGHT, GOD_YAW_DEG)
		root.add_child(model)
		if root.find_child("StaffTip", true, false) == null:
			var t := Marker3D.new()
			t.name = "StaffTip"
			t.position = _highest_point(model)
			root.add_child(t)
		if root.find_child("Bolt", true, false) == null:
			# asa ucundaki parıltı (yer tutucudaki gibi); oyun bunu nabız gibi büyütüp küçültür
			var orb := Node3D.new()
			orb.name = "Bolt"
			orb.position = (root.get_node("StaffTip") as Node3D).position + Vector3(0, -0.35, 0)
			var light := OmniLight3D.new()
			light.light_color = Color(0.3, 0.95, 1.0)
			light.light_energy = 1.4
			light.omni_range = 2.5
			orb.add_child(light)
			root.add_child(orb)
		return root

	# Deniz tanrısı: yaşlı ama kaslı, Karadenizli balıkçı amca.
	# Balıkçı tulumu (göğüs önlüklü), çıplak kaslı kollar, beyaz saç ve sakal,
	# altın + turkuaz süsler, parlayan turkuaz üç çatallı asa.
	var skin := omat(Color(0.62, 0.36, 0.2))
	var skin_dark := omat(Color(0.5, 0.28, 0.15))
	var hair := omat(Color(0.96, 0.96, 0.98))
	var overall := omat(Color(0.03, 0.3, 0.36))
	var overall_dark := omat(Color(0.02, 0.2, 0.25))
	var boots := omat(Color(0.16, 0.2, 0.24))
	var shirt := omat(Color(0.95, 0.93, 0.86))
	var gold := omat(Color(1.0, 0.76, 0.28))
	var gem := omat(Color(0.25, 0.95, 0.95), 1.2)
	var dark := mat(Color(0.08, 0.06, 0.06))

	# çizmeler ve bacaklar (tulum)
	for sx in [-1.0, 1.0]:
		root.add_child(part(cylinder(0.17, 0.2, 0.42, 12), boots, Vector3(sx * 0.2, 0.21, 0)))
		root.add_child(part(cylinder(0.2, 0.2, 0.06, 12), boots, Vector3(sx * 0.2, 0.43, 0)))
		root.add_child(part(box(Vector3(0.3, 0.12, 0.36)), boots, Vector3(sx * 0.2, 0.06, -0.08)))
		root.add_child(part(capsule(0.19, 0.6), overall, Vector3(sx * 0.2, 0.72, 0)))
	# gövde: tulumun içinde göbekli, geniş gövde
	root.add_child(part(cylinder(0.5, 0.44, 0.75, 16), overall, Vector3(0, 1.22, 0)))
	root.add_child(part(sphere(0.48, 16, 9), overall, Vector3(0, 1.0, -0.03), Vector3.ZERO, Vector3(1, 0.8, 1)))
	# atlet (tulumun üstünden görünen göğüs ve omuz kısmı)
	root.add_child(part(cylinder(0.42, 0.5, 0.34, 16), shirt, Vector3(0, 1.73, 0)))
	root.add_child(part(sphere(0.43, 16, 9), shirt, Vector3(0, 1.88, 0), Vector3.ZERO, Vector3(1.15, 0.45, 0.9)))
	# tulumun göğüs önlüğü, askılar, altın düğmeler, turkuaz taş
	root.add_child(part(box(Vector3(0.56, 0.5, 0.1)), overall, Vector3(0, 1.66, -0.4)))
	root.add_child(part(box(Vector3(0.4, 0.2, 0.04)), overall_dark, Vector3(0, 1.62, -0.46)))
	for sx in [-1.0, 1.0]:
		root.add_child(part(box(Vector3(0.1, 0.06, 0.95)), overall, Vector3(sx * 0.23, 1.98, 0), Vector3(-8, 0, 0)))
		root.add_child(part(sphere(0.055, 10, 6), gold, Vector3(sx * 0.2, 1.88, -0.46)))
	root.add_child(part(sphere(0.07, 6, 4), gem, Vector3(0, 1.66, -0.49), Vector3(0, 45, 0), Vector3(1, 1.4, 0.6)))
	root.add_child(part(cylinder(0.51, 0.51, 0.08, 16), gold, Vector3(0, 0.88, 0)))

	# kaslı kollar (omuz, pazı, ön kol, yumruk) + altın kolluk ve turkuaz taş
	for sx in [-1.0, 1.0]:
		root.add_child(part(sphere(0.21, 12, 8), skin, Vector3(sx * 0.55, 1.86, 0)))
	# sol kol: bele dayalı
	root.add_child(part(capsule(0.15, 0.55), skin, Vector3(-0.72, 1.6, 0.02), Vector3(0, 0, -25)))
	root.add_child(part(sphere(0.17, 12, 8), skin_dark, Vector3(-0.73, 1.62, -0.08), Vector3.ZERO, Vector3(1, 1.2, 0.9)))
	root.add_child(part(torus(0.14, 0.2), gold, Vector3(-0.76, 1.48, 0.02), Vector3(0, 0, -25)))
	root.add_child(part(sphere(0.05, 6, 4), gem, Vector3(-0.8, 1.49, -0.15)))
	root.add_child(part(capsule(0.14, 0.5), skin, Vector3(-0.62, 1.2, -0.05), Vector3(0, 0, 45)))
	root.add_child(part(sphere(0.15, 12, 8), skin, Vector3(-0.47, 1.04, -0.08)))
	# sağ kol: asayı tutuyor
	root.add_child(part(capsule(0.15, 0.55), skin, Vector3(0.72, 1.68, -0.05), Vector3(0, 0, 30)))
	root.add_child(part(sphere(0.17, 12, 8), skin_dark, Vector3(0.72, 1.7, -0.14), Vector3.ZERO, Vector3(1, 1.2, 0.9)))
	root.add_child(part(torus(0.14, 0.2), gold, Vector3(0.78, 1.55, -0.05), Vector3(0, 0, 30)))
	root.add_child(part(sphere(0.05, 6, 4), gem, Vector3(0.8, 1.56, -0.2)))
	root.add_child(part(capsule(0.14, 0.5), skin, Vector3(0.9, 1.5, -0.15), Vector3(-40, 0, -10)))
	root.add_child(part(sphere(0.16, 12, 8), skin, Vector3(0.95, 1.35, -0.32)))

	# kafa (iri), kulaklar, burun
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 2.32, -0.02)
	root.add_child(head)
	head.add_child(part(sphere(0.36, 16, 10), skin, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.05, 1)))
	for sx in [-1.0, 1.0]:
		head.add_child(part(sphere(0.08, 8, 5), skin_dark, Vector3(sx * 0.35, 0.0, 0.02), Vector3.ZERO, Vector3(0.6, 1, 1)))
	head.add_child(part(sphere(0.1, 10, 6), skin_dark, Vector3(0, -0.02, -0.36), Vector3.ZERO, Vector3(1, 0.9, 1.1)))
	# gözler: kısık, şakacı; kalın beyaz kaşlar
	for sx in [-1.0, 1.0]:
		head.add_child(part(sphere(0.05, 8, 5), dark, Vector3(sx * 0.13, 0.08, -0.32), Vector3.ZERO, Vector3(1, 0.7, 0.6)))
		head.add_child(part(box(Vector3(0.17, 0.06, 0.08)), hair, Vector3(sx * 0.14, 0.17, -0.31), Vector3(0, 0, sx * -12)))
	# geriye taranmış beyaz saç ve at kuyruğu
	head.add_child(part(sphere(0.37, 16, 10), hair, Vector3(0, 0.06, 0.1), Vector3(-10, 0, 0), Vector3(1.04, 0.75, 1.0)))
	for sx in [-1.0, 1.0]:
		head.add_child(part(sphere(0.14, 10, 6), hair, Vector3(sx * 0.3, 0.12, 0.12), Vector3.ZERO, Vector3(0.8, 1.1, 1.3)))
	head.add_child(part(sphere(0.12, 10, 6), hair, Vector3(0, 0.3, -0.22), Vector3.ZERO, Vector3(1.6, 0.6, 1)))
	head.add_child(part(capsule(0.08, 0.4), hair, Vector3(0, -0.05, 0.4), Vector3(-30, 0, 0)))
	# gür sakal ve bıyık
	head.add_child(part(sphere(0.3, 14, 8), hair, Vector3(0, -0.24, -0.16), Vector3.ZERO, Vector3(1.05, 1.0, 0.8)))
	head.add_child(part(prism(Vector3(0.36, 0.34, 0.26)), hair, Vector3(0, -0.5, -0.2), Vector3(180, 0, 0)))
	for sx in [-1.0, 1.0]:
		head.add_child(part(capsule(0.05, 0.24), hair, Vector3(sx * 0.1, -0.1, -0.36), Vector3(0, 0, sx * 70)))

	# turkuaz, parlayan üç çatallı asa
	var glow := omat(Color(0.2, 0.95, 1.0), 1.6)
	var staff := Node3D.new()
	staff.name = "Staff"
	staff.position = Vector3(0.97, 0, -0.32)
	root.add_child(staff)
	staff.add_child(part(cylinder(0.045, 0.045, 3.2, 8), glow, Vector3(0, 1.6, 0)))
	staff.add_child(part(cylinder(0.09, 0.07, 0.12, 10), gold, Vector3(0, 2.92, 0)))
	staff.add_child(part(prism(Vector3(0.14, 0.55, 0.05)), glow, Vector3(0, 3.45, 0)))
	for sx in [-1.0, 1.0]:
		staff.add_child(part(cylinder(0.03, 0.03, 0.3, 6), glow, Vector3(sx * 0.18, 3.05, 0), Vector3(0, 0, sx * -60)))
		staff.add_child(part(prism(Vector3(0.1, 0.35, 0.04)), glow, Vector3(sx * 0.3, 3.3, 0)))
	# hilal halkası
	staff.add_child(part(torus(0.36, 0.42), glow, Vector3(0, 3.1, 0), Vector3(90, 0, 0), Vector3(1, 1, 0.55)))
	var orb := Node3D.new()
	orb.name = "Bolt"
	orb.position = Vector3(0, 3.1, 0)
	orb.add_child(part(sphere(0.11, 6, 4), gem))
	staff.add_child(orb)
	var light := OmniLight3D.new()
	light.light_color = Color(0.3, 0.95, 1.0)
	light.light_energy = 1.6
	light.omni_range = 3.0
	light.position = Vector3(0, 3.1, -0.3)
	staff.add_child(light)
	var t := Marker3D.new()
	t.name = "StaffTip"
	t.position = Vector3(0, 3.7, 0)
	staff.add_child(t)
	return root


static func make_temple() -> Node3D:
	var model := custom("temple")
	if model != null:
		return model
	var n := Node3D.new()
	var stone := mat(Color(0.66, 0.7, 0.78))
	var dark := mat(Color(0.42, 0.46, 0.55))
	var trim := mat(Color(0.95, 0.72, 0.25))
	# taban ve basamaklar
	n.add_child(part(cylinder(2.3, 2.6, 1.0, 16), dark, Vector3(0, 0.5, 0)))
	n.add_child(part(cylinder(2.05, 2.25, 0.28, 16), stone, Vector3(0, 1.14, 0)))
	n.add_child(part(torus(1.98, 2.12), trim, Vector3(0, 1.28, 0)))
	n.add_child(part(cylinder(1.2, 1.2, 0.04, 24), mat(Color(0.3, 0.55, 0.85)), Vector3(0, 1.29, 0.1)))
	n.add_child(part(box(Vector3(1.6, 0.25, 0.8)), stone, Vector3(0, 1.0, 2.2)))
	n.add_child(part(box(Vector3(1.6, 0.25, 0.6)), stone, Vector3(0, 0.75, 2.6)))
	# sütunlar (arkada yarım çember)
	for i in 7:
		var a := deg_to_rad(180.0 + i * 30.0)
		var p := Vector3(cos(a) * 1.75, 2.05, sin(a) * 1.45)
		n.add_child(part(cylinder(0.14, 0.17, 1.5, 10), stone, p))
		n.add_child(part(box(Vector3(0.38, 0.12, 0.38)), trim, p + Vector3(0, 0.8, 0)))
		n.add_child(part(box(Vector3(0.36, 0.1, 0.36)), stone, p - Vector3(0, 0.78, 0)))
	# yosun ve mercan
	n.add_child(part(sphere(0.3, 8, 5), mat(Color(0.3, 0.62, 0.35)), Vector3(-2.2, 0.5, 0.8), Vector3.ZERO, Vector3(1.2, 0.6, 1)))
	n.add_child(part(sphere(0.22, 8, 5), mat(Color(1.0, 0.5, 0.55)), Vector3(2.2, 0.6, 0.6), Vector3.ZERO, Vector3(1, 0.8, 1)))
	return n


static func make_gate() -> Node3D:
	var model := custom("gate")
	if model != null:
		return model
	var n := Node3D.new()
	var gold := omat(Color(1.0, 0.8, 0.3))
	var stone := omat(Color(0.75, 0.7, 0.62))
	for side in [-1.0, 1.0]:
		n.add_child(part(cylinder(0.17, 0.21, 1.9, 10), stone, Vector3(side * 0.85, 0.95, 0)))
		n.add_child(part(box(Vector3(0.46, 0.14, 0.46)), gold, Vector3(side * 0.85, 1.93, 0)))
		n.add_child(part(box(Vector3(0.46, 0.14, 0.46)), gold, Vector3(side * 0.85, 0.07, 0)))
	n.add_child(part(box(Vector3(2.25, 0.24, 0.38)), gold, Vector3(0, 2.1, 0)))
	n.add_child(part(prism(Vector3(0.55, 0.38, 0.3)), gold, Vector3(0, 2.4, 0)))
	n.add_child(part(sphere(0.09, 10, 6), mat(Color(0.5, 0.9, 1.0), 0.3, 2.0), Vector3(0, 2.38, -0.17)))
	var shield := part(box(Vector3(1.5, 1.75, 0.03)), unshaded(Color(0.6, 0.9, 1.0, 0.25)), Vector3(0, 0.95, 0))
	shield.name = "Shield"
	n.add_child(shield)
	return n


# MARK: Çevre süsleri

static func make_rock(rng: RandomNumberGenerator) -> Node3D:
	var model := custom("rock")
	if model != null:
		return model
	var n := Node3D.new()
	var shade := rng.randf_range(0.38, 0.55)
	var c := Color(shade, shade * 0.95, shade * 0.88)
	var s := rng.randf_range(0.22, 0.42)
	n.add_child(part(sphere(s, 7, 4), mat(c), Vector3(0, s * 0.5, 0),
		Vector3(rng.randf_range(0, 40), rng.randf_range(0, 360), 0), Vector3(1.0, rng.randf_range(0.8, 1.5), 0.9)))
	if rng.randf() < 0.5:
		n.add_child(part(sphere(s * 0.55, 7, 4), mat(c.darkened(0.15)), Vector3(s * 0.8, s * 0.3, s * 0.3)))
	return n


static func make_coral(rng: RandomNumberGenerator) -> Node3D:
	var model := custom("coral")
	if model != null:
		return model
	var n := Node3D.new()
	var palette := [Color(1.0, 0.45, 0.5), Color(1.0, 0.6, 0.3), Color(0.75, 0.4, 0.9), Color(1.0, 0.8, 0.35), Color(0.4, 0.85, 0.9)]
	var c: Color = palette[rng.randi() % palette.size()]
	var m := mat(c)
	var tip_m := mat(c.lightened(0.3))
	var branches := rng.randi_range(3, 5)
	for i in branches:
		var h := rng.randf_range(0.35, 0.8)
		var a := rng.randf_range(-28, 28)
		var b := rng.randf_range(-28, 28)
		var br := part(cylinder(0.04, 0.075, h, 8), m, Vector3(rng.randf_range(-0.12, 0.12), h / 2.0, rng.randf_range(-0.12, 0.12)), Vector3(a, 0, b))
		n.add_child(br)
		n.add_child(part(sphere(0.075, 8, 5), tip_m, br.position + Vector3(sin(deg_to_rad(-b)) * h / 2.0, h / 2.0, sin(deg_to_rad(a)) * h / 2.0)))
	return n


static func make_seaweed(rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.name = "Seaweed"
	var m := mat(Color(0.25, rng.randf_range(0.6, 0.8), 0.35))
	for i in rng.randi_range(2, 4):
		var h := rng.randf_range(0.5, 1.0)
		n.add_child(part(box(Vector3(0.07, h, 0.025)), m, Vector3(rng.randf_range(-0.1, 0.1), h / 2.0, rng.randf_range(-0.1, 0.1)),
			Vector3(rng.randf_range(-15, 15), rng.randf_range(0, 180), rng.randf_range(-15, 15))))
	return n


static func make_starfish(rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	var c: Color = [Color(1.0, 0.55, 0.3), Color(0.95, 0.35, 0.45), Color(1.0, 0.8, 0.3)][rng.randi() % 3]
	var m := mat(c)
	for i in 5:
		var a := i * TAU / 5.0
		n.add_child(part(prism(Vector3(0.1, 0.22, 0.04)), m, Vector3(sin(a) * 0.1, 0.03, cos(a) * 0.1), Vector3(-90, rad_to_deg(a), 0)))
	n.add_child(part(sphere(0.06, 8, 4), m, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.5, 1)))
	return n
