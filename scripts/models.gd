extends RefCounted
## Sahne nesneleri: hepsi Stitch resimleri (res://models/<isim>.png).
##
## Her nesne, tabanı y=0'da duran ve kameraya dönük bir karttır (2.5D).
## Resimlerin listesi ve kuralları için models/README.md dosyasına bak.

const MODEL_DIR := "res://models/"

## Resimlerin oyundaki boyu (uzun kenar, birim). Olta resimleri kendi sütunuyla gelir.
const SPRITE_SIZE := {"hamsi": 0.55, "istavrit": 0.65, "ucan": 0.7, "yengec": 0.75,
	"god": 2.5, "temple": 4.6, "pillar": 1.15, "tower": 3.0, "env_gate": 2.6,
	"env_rock": 0.8, "env_coral": 0.75, "env_seaweed": 0.8, "env_starfish": 0.35, "env_shell": 0.32,
	"fx_bait_ball": 0.22, "fx_bait_pile": 0.9, "fx_lightning": 3.2, "fx_splash": 1.2}


# MARK: Malzemeler ve şekiller (yol, halka, misina gibi oyun geometrisi için)

static func unshaded(color: Color, no_depth := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = no_depth
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Stitch dokusuyla ışıksız malzeme (tile > 0 ise dünya koordinatında döşenir)
static func textured(file: String, color := Color.WHITE, tile := 0.0) -> StandardMaterial3D:
	var m := unshaded(color)
	m.albedo_texture = load(MODEL_DIR + file)
	if file.ends_with(".jpg"):   # zemin dokuları opak
		m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED if color.a >= 1.0 else BaseMaterial3D.TRANSPARENCY_ALPHA
	if tile > 0.0:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * tile
		m.texture_repeat = true
	return m


## Yere yatık (yukarı bakan) resimli kare
static func flat(file: String, size: float, color := Color.WHITE) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.orientation = PlaneMesh.FACE_Y
	var mi := part(q, textured(file, color))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func part(mesh: Mesh, material: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	return mi


static func cylinder(top: float, bottom: float, h: float, segments := 12) -> CylinderMesh:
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


static func torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 24
	t.ring_segments = 8
	return t


# MARK: Stitch kartları

## Resmi tabanı y=0'da, kameraya dönük duran bir kart yapar. Kart "Sprite" adlı çocuktur.
static func sprite(file: String, size: float, billboard := BaseMaterial3D.BILLBOARD_FIXED_Y) -> Node3D:
	var tex: Texture2D = load(MODEL_DIR + file + ".png")
	var n := Node3D.new()
	var s := Sprite3D.new()
	s.name = "Sprite"
	s.texture = tex
	s.pixel_size = size / maxf(tex.get_width(), tex.get_height())
	s.position.y = tex.get_height() * s.pixel_size / 2.0
	s.billboard = billboard
	s.shaded = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	n.add_child(s)
	n.set_meta("sprite_size", Vector2(tex.get_width(), tex.get_height()) * s.pixel_size)
	return n


static func _sized(file: String, key := "") -> Node3D:
	return sprite(file, SPRITE_SIZE[key if key != "" else file])


## Canlı: yukarıdan bakan kamerada ince görünmesin diye tam karşıya döner. Balık resimleri sola bakar.
static func make_creature(kind: String, _data: Dictionary) -> Node3D:
	var root := Node3D.new()
	var model := sprite(kind, SPRITE_SIZE[kind], BaseMaterial3D.BILLBOARD_ENABLED)
	model.name = "Model"
	root.add_child(model)
	return root


## Olta: "Fisher" (hedefe döner) ve misinanın çıktığı "RodTip" (resmin tepesi).
static func make_tower(kind: String, _data: Dictionary) -> Node3D:
	var root := Node3D.new()
	var model := _sized("tower_" + kind, "tower")
	model.name = "Fisher"
	root.add_child(model)
	var tip := Marker3D.new()
	tip.name = "RodTip"
	tip.position = Vector3(0, model.get_meta("sprite_size").y * 0.97, 0)
	model.add_child(tip)
	return root


## Olta kurulabilen boş taş sütun
static func make_pillar(top_y: float) -> Node3D:
	return sprite("pillar", top_y)


## Tanrı: "StaffTip" üç çatalın ucu (sağ üst; tanrı 180° dönük durur).
static func make_god() -> Node3D:
	var root := _sized("god")
	var ss: Vector2 = root.get_meta("sprite_size")
	var t := Marker3D.new()
	t.name = "StaffTip"
	t.position = Vector3(-ss.x * 0.36, ss.y * 0.98, 0)
	root.add_child(t)
	return root


static func make_temple() -> Node3D:
	var n := _sized("temple")
	n.get_node("Sprite").position.z = -1.2   # tanrı tapınağın önünde dursun
	return n


static func make_gate() -> Node3D:
	return _sized("env_gate")


# MARK: Çevre süsleri (her türün birkaç Stitch çeşidi var)

static func make_rock(rng: RandomNumberGenerator) -> Node3D:
	return _variant(rng, "env_rock", 3)


static func make_coral(rng: RandomNumberGenerator) -> Node3D:
	return _variant(rng, "env_coral", 3)


static func make_seaweed(rng: RandomNumberGenerator) -> Node3D:
	var n := _variant(rng, "env_seaweed", 2)
	n.name = "Seaweed"
	return n


static func make_starfish(rng: RandomNumberGenerator) -> Node3D:
	return _sized("env_starfish") if rng.randf() < 0.6 else _sized("env_shell")


static func _variant(rng: RandomNumberGenerator, base: String, count: int) -> Node3D:
	var n := sprite("%s_%d" % [base, rng.randi_range(1, count)], SPRITE_SIZE[base] * rng.randf_range(0.8, 1.2))
	return n
