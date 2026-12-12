extends RefCounted
## Sahne nesneleri: hepsi Stitch resimleri (res://models/<isim>.png).
##
## Her nesne, tabanı y=0'da duran ve kameraya dönük bir karttır (2.5D).
## Resimlerin listesi ve kuralları için models/README.md dosyasına bak.

const MODEL_DIR := "res://models/"

## Resimlerin oyundaki boyu (uzun kenar, birim). Olta resimleri kendi sütunuyla gelir.
const SPRITE_SIZE := {"hamsi": 0.55, "istavrit": 0.65, "ucan": 0.7, "yengec": 0.75,
	"kefal": 0.75, "karagoz": 0.65, "zargana": 0.9, "mezgit": 0.65, "lufer": 0.85, "iskorpit": 0.65, "barbunya": 0.6,
	"palamut": 0.9, "kalkan": 0.9, "cipura": 0.7, "kalamar": 0.8, "murekkep": 0.7, "levrek": 0.85, "ahtapot": 0.85,
	"denizanasi": 0.75, "lahos": 1.0, "orfoz": 1.15, "balon": 0.7, "trakonya": 0.65, "vatoz": 1.0, "muren": 1.0,
	"god": 2.5, "temple": 4.6, "pillar": 1.15, "fisher": 2.0, "env_gate": 2.6,
	"env_rock": 0.8, "env_coral": 0.75, "env_seaweed": 0.8, "env_starfish": 0.35, "env_shell": 0.32,
	"fx_bait_ball": 0.22, "fx_bait_pile": 0.9, "fx_lightning": 3.2, "fx_splash": 1.2, "fx_catch_net": 1.3, "fx_catch_star": 0.9, "fx_fish_jump": 1.3, "fx_ripple": 0.9, "fx_coin_burst": 1.1,
	"env_harbor_boat": 1.3, "env_harbor_pier_posts": 1.0, "env_harbor_buoy": 0.6, "env_harbor_crate": 0.7,
	"env_rocky_lighthouse": 1.8, "env_rocky_rocks": 0.9, "env_rocky_mussels": 0.7, "env_rocky_urchin": 0.45,
	"env_deep_anchor": 0.9, "env_deep_chest": 0.7, "env_deep_jellyfish": 0.7, "env_deep_kelp": 0.9}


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
		var tex: Texture2D = m.albedo_texture   # dik resim kare döşenip ezilmesin
		m.uv1_scale = Vector3(tile, tile, tile * tex.get_width() / float(tex.get_height()))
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
static func sprite(file: String, size: float, billboard := BaseMaterial3D.BILLBOARD_FIXED_Y, by_height := false) -> Node3D:
	var tex: Texture2D = load(MODEL_DIR + file + ".png")
	var n := Node3D.new()
	var s := Sprite3D.new()
	s.name = "Sprite"
	s.texture = tex
	s.pixel_size = size / (float(tex.get_height()) if by_height else maxf(tex.get_width(), tex.get_height()))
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


## Canlı: yukarıdan bakan kamerada ince görünmesin diye tam karşıya döner. Balık resimleri sağa bakar.
static func make_creature(kind: String, _data: Dictionary) -> Node3D:
	var root := Node3D.new()
	var model := sprite(kind, SPRITE_SIZE[kind], BaseMaterial3D.BILLBOARD_ENABLED)
	model.name = "Model"
	# Stitch animasyon kareleri (models/anim/TÜR_0..7, 1 saniyelik döngü) varsa oyun sırayla gösterir
	var frames := anim_frames(kind)
	if not frames.is_empty():
		model.set_meta("frames", frames)
	root.add_child(model)
	return root


## Oltacı: tulumlu balıkçı ("Fisher"), atarken "cast" resmine geçer. Misina "RodTip"ten çıkar.
## Resimler sağa bakar; oyun hedefe göre aynalar.
## Stitch animasyon kareleri (V9, tarayıcıda oynatılıp 8 kareye bölündü); yoksa boş
static func anim_frames(name: String) -> Array:
	var out: Array = []
	if ResourceLoader.exists(MODEL_DIR + "anim/%s_0.png" % name):
		for k in 8:   # V11 poz sayfalarından 4 kare, eski V9 animasyonları 8 kare
			if not ResourceLoader.exists(MODEL_DIR + "anim/%s_%d.png" % [name, k]):
				break
			out.append(load(MODEL_DIR + "anim/%s_%d.png" % [name, k]))
	return out


## 1 saniyelik Stitch animasyonu arayüz resmi olarak (TextureRect için)
static func anim_texture(name: String) -> AnimatedTexture:
	var frames := anim_frames(name)
	if frames.is_empty():
		return null
	var at := AnimatedTexture.new()
	at.frames = frames.size()
	at.speed_scale = 1.0
	for k in frames.size():
		at.set_frame_texture(k, frames[k])
		at.set_frame_duration(k, 0.125)
	return at


static func make_tower(kind: String, _data: Dictionary) -> Node3D:
	var root := Node3D.new()
	var model := sprite("fisher_%s_idle" % kind, SPRITE_SIZE["fisher"], BaseMaterial3D.BILLBOARD_FIXED_Y, true)
	model.name = "Fisher"
	model.set_meta("idle", load(MODEL_DIR + "fisher_%s_idle.png" % kind))
	model.set_meta("cast", load(MODEL_DIR + "fisher_%s_cast.png" % kind))
	if ResourceLoader.exists(MODEL_DIR + "fisher_%s_cheer.png" % kind):
		model.set_meta("cheer", load(MODEL_DIR + "fisher_%s_cheer.png" % kind))
	# V11 pozları ortak tuvalde (kamış payı boşluk): boy, karakterin görünen kısmına göre
	var spr := model.get_node("Sprite") as Sprite3D
	var used := spr.texture.get_image().get_used_rect().size.y
	if used > 0:
		spr.pixel_size = SPRITE_SIZE["fisher"] / used
		spr.position.y = spr.texture.get_height() * spr.pixel_size / 2.0
		model.set_meta("sprite_size", Vector2(spr.texture.get_width(), spr.texture.get_height()) * spr.pixel_size)
	var frames := anim_frames("fisher_" + kind)   # Stitch atış animasyonu: 0 bekleme, ortası atış
	if not frames.is_empty():
		model.set_meta("frames", frames)
	root.add_child(model)
	var ss: Vector2 = model.get_meta("sprite_size")
	var tip := Marker3D.new()
	tip.name = "RodTip"
	tip.position = Vector3(ss.y * 0.25, ss.y * 0.9, 0)
	model.add_child(tip)
	return root


## Olta kurulabilen boş taş sütun
static func make_pillar(top_y: float) -> Node3D:
	return sprite("pillar", top_y)


## Tanrı: "StaffTip" üç çatalın ucu (sağ üst; tanrı 180° dönük durur).
static func make_god() -> Node3D:
	var root := _sized("god")
	root.set_meta("idle", load(MODEL_DIR + "god.png"))
	root.set_meta("strike", load(MODEL_DIR + "god_strike.png"))
	root.set_meta("shock", load(MODEL_DIR + ("god_shock.png" if ResourceLoader.exists(MODEL_DIR + "god_shock.png") else "god_strike.png")))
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


# MARK: Çevre süsleri (bölümün listesinden rastgele)

static func make_decor(rng: RandomNumberGenerator, files: Array) -> Node3D:
	var file: String = files[rng.randi() % files.size()]
	var base := file.trim_suffix("_1").trim_suffix("_2").trim_suffix("_3")
	var n := sprite(file, float(SPRITE_SIZE.get(base, 0.8)) * rng.randf_range(0.8, 1.2))
	if file.contains("seaweed") or file.contains("kelp"):
		n.name = "Seaweed"   # dalgalansın
	return n
