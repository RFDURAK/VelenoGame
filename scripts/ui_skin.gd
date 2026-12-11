extends RefCounted
## Kodla üretilen arayüz dokuları: renk geçişli, parlak, kalın kenarlı düğme ve panel kutuları,
## yumuşak parlama ve yıldız parçacık dokuları. Resim dosyası gerektirmez.

const INK := Color("0A1931")

static var _cache := {}


static func _rr_dist(p: Vector2, center: Vector2, half: Vector2, r: float) -> float:
	var q := (p - center).abs() - half + Vector2(r, r)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r


## Yuvarlak köşeli, üstten alta renk geçişli, üstte parlama şeridi ve altta koyu "dudak" olan kutu
static func box(color: Color, radius := 16, border := 3, lip := 7, gloss := true) -> StyleBox:
	var key := "%s|%d|%d|%d|%s" % [color.to_html(), radius, border, lip, gloss]
	if _cache.has(key):
		return _cache[key]
	var stitch := _stitch_box(color, lip)
	if stitch:
		_cache[key] = stitch
		return stitch
	var w := maxi(64, radius * 2 + border * 2 + 8)
	var h := w + lip
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var r := float(radius)
	var full_c := Vector2(w / 2.0, h / 2.0)
	var full_h := Vector2(w / 2.0, h / 2.0)
	var face_h := h - lip
	var face_c := Vector2(w / 2.0, face_h / 2.0)
	var face_half := Vector2(w / 2.0 - border, face_h / 2.0 - border)
	var top_col := color.lightened(0.22)
	var bot_col := color.darkened(0.06)
	var lip_col := color.darkened(0.38)
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var d_out := _rr_dist(p, full_c, full_h, r)
			if d_out > 0.5:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var a_out := clampf(0.5 - d_out, 0.0, 1.0)
			var rf := maxf(r - border, 2.0)
			var d_face := _rr_dist(p, face_c, face_half, rf)
			var d_body := _rr_dist(p, full_c, Vector2(w / 2.0 - border, h / 2.0 - border), rf)
			var col: Color
			if d_face <= 0.0:
				var t := clampf((p.y - border) / maxf(face_h - border * 2.0, 1.0), 0.0, 1.0)
				col = top_col.lerp(bot_col, t)
				if gloss:
					var gh := (face_h - border * 2.0) * 0.42
					var gy := p.y - border
					var inset := _rr_dist(p, Vector2(w / 2.0, border + 3.0 + gh / 2.0), Vector2(w / 2.0 - border - 5.0, gh / 2.0), maxf(rf - 4.0, 3.0))
					if inset < 0.0:
						col = col.lerp(Color.WHITE, 0.16 + 0.14 * (1.0 - clampf(gy / gh, 0.0, 1.0)))
				col = INK.lerp(col, clampf(-d_face, 0.0, 1.0))
			elif d_body <= 0.0 and p.y > face_h * 0.5:
				col = lip_col
			else:
				col = INK
			col.a *= a_out
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	var m := float(radius + border)
	sb.texture_margin_left = m
	sb.texture_margin_right = m
	sb.texture_margin_top = m
	sb.texture_margin_bottom = m + lip
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4 + lip
	_cache[key] = sb
	return sb


## Ortası beyaz, kenara doğru saydamlaşan yumuşak daire
static func soft_dot(size := 64) -> ImageTexture:
	var key := "soft%d" % size
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size / 2.0, size / 2.0)
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) / (size / 2.0)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## Dört kollu parıltı yıldızı
static func spark(size := 64) -> ImageTexture:
	var key := "spark%d" % size
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size / 2.0, size / 2.0)
	for y in size:
		for x in size:
			var p := (Vector2(x + 0.5, y + 0.5) - c) / (size / 2.0)
			var core := clampf(1.0 - p.length() * 2.2, 0.0, 1.0)
			var arms := clampf(1.0 - absf(p.x) * 9.0, 0.0, 1.0) * clampf(1.0 - absf(p.y), 0.0, 1.0)
			arms = maxf(arms, clampf(1.0 - absf(p.y) * 9.0, 0.0, 1.0) * clampf(1.0 - absf(p.x), 0.0, 1.0))
			var a := clampf(core + arms, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## Halka (şok dalgası) dokusu
static func ring(size := 128) -> ImageTexture:
	var key := "ring%d" % size
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size / 2.0, size / 2.0)
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) / (size / 2.0)
			var a := clampf(1.0 - absf(d - 0.85) / 0.13, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## Stitch arayüz görselleri (art/ui): rengi en yakın Stitch düğmesine veya paneline eşler.
## Düğme resmi küçültülüp 9 parçalı (StyleBoxTexture) kullanılır; köşeler bozulmadan her boya uyar.
const UI_DIR := "res://art/ui/"

static func _stitch_file(color: Color) -> String:
	if color.s < 0.2:
		return "ui_panel_paper" if color.v > 0.8 else "ui_btn_grey_disabled"
	if color.h > 0.04 and color.h < 0.13 and color.v < 0.6:
		return "ui_panel_wood"
	if color.h < 0.04 or color.h > 0.9:
		return "ui_btn_red"
	if color.h < 0.17:
		return "ui_btn_yellow" if color.h > 0.09 else "ui_btn_red"
	if color.h < 0.45:
		return "ui_btn_green"
	return "ui_btn_blue"


static func _stitch_box(color: Color, lip: int) -> StyleBox:
	var file := _stitch_file(color)
	var path := UI_DIR + file + ".png"
	if not ResourceLoader.exists(path):
		return null
	var sb := StitchBox.new()
	sb.tex = load(path)
	var w := float(sb.tex.get_width())
	var h := float(sb.tex.get_height())
	var panel := file.begins_with("ui_panel")
	# kenar payı resim pikselinde; ekranda kaç birim olacağı (ui) ayrı: resim küçültülmez, keskin kalır
	sb.src_margin = Vector2(w * 0.12, h * 0.12) if panel else Vector2(h * 0.5, h * 0.45)
	sb.ui_margin = Vector2(22, 22) if panel else Vector2(20, 18)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4 + lip
	if lip <= 3 and not panel:   # basılı hali biraz koyu
		sb.tint = Color(0.85, 0.85, 0.85)
	return sb


## Tam çözünürlüklü 9 parçalı çizim. StyleBoxTexture kenar payını hem resimde hem ekranda aynı
## kullandığı için büyük resmi küçültmek gerekiyordu (bulanık); bu sınıf ikisini ayırır.
class StitchBox extends StyleBox:
	@export var tex: Texture2D   # @export: duplicate() kopyalasın
	@export var src_margin := Vector2(20, 20)
	@export var ui_margin := Vector2(20, 20)
	@export var tint := Color.WHITE

	func _draw(ci: RID, rect: Rect2) -> void:
		var sz := tex.get_size()
		var um := Vector2(minf(ui_margin.x, rect.size.x / 2.0), minf(ui_margin.y, rect.size.y / 2.0))
		# orta parça için köşenin hemen yanındaki ince şerit: kenarın ortasındaki süsler (kurdele vb.) uzamasın
		var sx := [0.0, src_margin.x, src_margin.x + 2.0, sz.x - src_margin.x, sz.x]
		var sy := [0.0, src_margin.y, src_margin.y + 2.0, sz.y - src_margin.y, sz.y]
		var si := [0, 1, 3]   # kaynak: sol/üst, ince orta şerit, sağ/alt
		var dx := [rect.position.x, rect.position.x + um.x, rect.end.x - um.x, rect.end.x]
		var dy := [rect.position.y, rect.position.y + um.y, rect.end.y - um.y, rect.end.y]
		for j in 3:
			for i in 3:
				var d := Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j])
				if d.size.x <= 0.0 or d.size.y <= 0.0:
					continue
				var a: int = si[i]
				var b: int = si[j]
				var ae: int = a + 1 if i != 1 else 2
				var be: int = b + 1 if j != 1 else 2
				if i == 2: ae = 4
				if j == 2: be = 4
				RenderingServer.canvas_item_add_texture_rect_region(ci, d, tex.get_rid(), Rect2(sx[a], sy[b], sx[ae] - sx[a], sy[be] - sy[b]), tint)
