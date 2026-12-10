extends Control
## Kodla çizilen, sempatik arayüz ikonları (resim dosyası gerektirmez).
## Türler: diamond, coin, heart, bolt, bait, fish, gift, bag, shop, sound, mute,
## star, star_empty, wave, home, check, lock, smile, laugh, angry, wow, sad, emote, lure, worm

var kind := "diamond"
var outline := Color(0.08, 0.1, 0.2)
var tint := Color.WHITE   # bazı ikonlarda ana renk
var wobble := 0.0         # >0 ise hafifçe sallanır (dikkat çekmek için)
var _t := 0.0


func _init(k := "diamond", s := 32.0) -> void:
	kind = k
	custom_minimum_size = Vector2(s, s)
	size = Vector2(s, s)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if wobble > 0.0:
		_t += delta
		pivot_offset = size / 2.0
		rotation = sin(_t * 6.0) * 0.12 * wobble
		scale = Vector2.ONE * (1.0 + 0.06 * wobble * sin(_t * 12.0))


func _poly(pts: PackedVector2Array, fill: Color, line := 0.0) -> void:
	var w := (line if line > 0.0 else maxf(2.0, size.x * 0.07))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, outline, w, true)
	draw_colored_polygon(pts, fill)


func _circle(c: Vector2, r: float, fill: Color) -> void:
	draw_circle(c, r + maxf(1.5, size.x * 0.05), outline)
	draw_circle(c, r, fill)


func _star_points(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		var rr := r if i % 2 == 0 else r * 0.48
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts


func _face(c: Vector2, r: float, base: Color, mood: String) -> void:
	_circle(c, r, base)
	draw_circle(c + Vector2(-r * 0.35, -r * 0.55), r * 0.22, Color(1, 1, 1, 0.45))
	var eye := Color(0.1, 0.08, 0.12)
	var ey := c.y - r * 0.15
	match mood:
		"laugh":
			draw_arc(Vector2(c.x - r * 0.35, ey), r * 0.14, PI, TAU, 8, eye, 3.0)
			draw_arc(Vector2(c.x + r * 0.35, ey), r * 0.14, PI, TAU, 8, eye, 3.0)
			var m := PackedVector2Array()
			for i in 9:
				var a := float(i) / 8.0 * PI
				m.append(c + Vector2(cos(a) * r * 0.5, r * 0.15 + sin(a) * r * 0.45))
			draw_colored_polygon(m, Color(0.55, 0.12, 0.15))
		"angry":
			draw_line(Vector2(c.x - r * 0.6, ey - r * 0.35), Vector2(c.x - r * 0.15, ey - r * 0.12), eye, 3.0)
			draw_line(Vector2(c.x + r * 0.6, ey - r * 0.35), Vector2(c.x + r * 0.15, ey - r * 0.12), eye, 3.0)
			draw_circle(Vector2(c.x - r * 0.35, ey + r * 0.05), r * 0.11, eye)
			draw_circle(Vector2(c.x + r * 0.35, ey + r * 0.05), r * 0.11, eye)
			draw_arc(c + Vector2(0, r * 0.65), r * 0.35, PI * 1.15, PI * 1.85, 8, eye, 3.0)
		"wow":
			draw_circle(Vector2(c.x - r * 0.35, ey), r * 0.13, eye)
			draw_circle(Vector2(c.x + r * 0.35, ey), r * 0.13, eye)
			draw_circle(c + Vector2(0, r * 0.42), r * 0.2, Color(0.55, 0.12, 0.15))
		"sad":
			draw_circle(Vector2(c.x - r * 0.35, ey), r * 0.11, eye)
			draw_circle(Vector2(c.x + r * 0.35, ey), r * 0.11, eye)
			draw_arc(c + Vector2(0, r * 0.7), r * 0.35, PI * 1.15, PI * 1.85, 8, eye, 3.0)
			draw_circle(Vector2(c.x + r * 0.42, ey + r * 0.3), r * 0.1, Color(0.4, 0.75, 1.0))
		_:
			draw_circle(Vector2(c.x - r * 0.35, ey), r * 0.11, eye)
			draw_circle(Vector2(c.x + r * 0.35, ey), r * 0.11, eye)
			draw_arc(c + Vector2(0, r * 0.05), r * 0.5, PI * 0.2, PI * 0.8, 10, eye, 3.0)
	draw_circle(Vector2(c.x - r * 0.62, c.y + r * 0.2), r * 0.13, Color(1, 0.45, 0.5, 0.5))
	draw_circle(Vector2(c.x + r * 0.62, c.y + r * 0.2), r * 0.13, Color(1, 0.45, 0.5, 0.5))


func _draw() -> void:
	var s := size.x
	var c := size / 2.0
	match kind:
		"diamond":
			var pts := PackedVector2Array([Vector2(s * 0.5, s * 0.1), Vector2(s * 0.9, s * 0.4), Vector2(s * 0.5, s * 0.92), Vector2(s * 0.1, s * 0.4)])
			_poly(pts, Color(0.35, 0.85, 1.0))
			draw_colored_polygon(PackedVector2Array([Vector2(s * 0.5, s * 0.14), Vector2(s * 0.82, s * 0.4), Vector2(s * 0.5, s * 0.4)]), Color(0.75, 0.97, 1.0))
			draw_colored_polygon(PackedVector2Array([Vector2(s * 0.18, s * 0.42), Vector2(s * 0.5, s * 0.42), Vector2(s * 0.5, s * 0.86)]), Color(0.2, 0.6, 0.95))
		"coin":
			_circle(c, s * 0.4, Color(1.0, 0.8, 0.2))
			draw_circle(c, s * 0.28, Color(1.0, 0.68, 0.1))
			draw_rect(Rect2(c.x - s * 0.05, c.y - s * 0.17, s * 0.1, s * 0.34), Color(1.0, 0.92, 0.5))
			draw_circle(c + Vector2(-s * 0.18, -s * 0.18), s * 0.07, Color(1, 1, 1, 0.7))
		"heart":
			var pts := PackedVector2Array()
			for i in 32:
				var t := float(i) / 32.0 * TAU
				var x := 16.0 * pow(sin(t), 3)
				var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
				pts.append(c + Vector2(x, y + 1.5) * s / 38.0)
			_poly(pts, Color(1.0, 0.3, 0.4))
			draw_circle(c + Vector2(-s * 0.18, -s * 0.15), s * 0.08, Color(1, 1, 1, 0.6))
		"bolt":
			var pts := PackedVector2Array([Vector2(0.58, 0.05), Vector2(0.2, 0.55), Vector2(0.46, 0.55), Vector2(0.36, 0.95), Vector2(0.8, 0.4), Vector2(0.54, 0.4), Vector2(0.7, 0.05)])
			for i in pts.size():
				pts[i] = pts[i] * s
			_poly(pts, Color(1.0, 0.92, 0.3))
		"bait", "worm":
			var col := Color(1.0, 0.55, 0.6) if kind == "worm" else Color(0.95, 0.5, 0.4)
			for i in 5:
				var p := Vector2(s * (0.2 + i * 0.15), c.y + sin(i * 1.3) * s * 0.15)
				_circle(p, s * 0.13, col)
			draw_circle(Vector2(s * 0.8, c.y + sin(4 * 1.3) * s * 0.15 - s * 0.03), s * 0.035, Color(0.1, 0.08, 0.12))
		"fish":
			var body := tint if tint != Color.WHITE else Color(0.4, 0.7, 1.0)
			_poly(PackedVector2Array([Vector2(s * 0.62, c.y), Vector2(s * 0.92, c.y - s * 0.22), Vector2(s * 0.92, c.y + s * 0.22)]), body.darkened(0.15))
			var e := PackedVector2Array()
			for i in 20:
				var a := float(i) / 20.0 * TAU
				e.append(Vector2(s * 0.42 + cos(a) * s * 0.32, c.y + sin(a) * s * 0.22))
			_poly(e, body)
			draw_circle(Vector2(s * 0.24, c.y - s * 0.04), s * 0.07, Color.WHITE)
			draw_circle(Vector2(s * 0.23, c.y - s * 0.04), s * 0.04, Color(0.1, 0.08, 0.12))
		"lure":
			var body := tint if tint != Color.WHITE else Color(0.95, 0.6, 0.2)
			var e := PackedVector2Array()
			for i in 20:
				var a := float(i) / 20.0 * TAU
				e.append(Vector2(c.x + cos(a) * s * 0.36, c.y * 0.9 + sin(a) * s * 0.17))
			_poly(e, body)
			draw_circle(Vector2(c.x - s * 0.2, c.y * 0.86), s * 0.06, Color.WHITE)
			draw_line(Vector2(c.x, c.y * 0.9 + s * 0.17), Vector2(c.x, s * 0.88), outline, 2.5)
			draw_arc(Vector2(c.x + s * 0.08, s * 0.8), s * 0.08, 0, PI, 8, outline, 2.5)
			draw_line(Vector2(c.x - s * 0.36, c.y * 0.9), Vector2(s * 0.04, c.y * 0.9), outline, 2.0)
		"gift":
			_poly(PackedVector2Array([Vector2(s * 0.14, s * 0.4), Vector2(s * 0.86, s * 0.4), Vector2(s * 0.86, s * 0.9), Vector2(s * 0.14, s * 0.9)]), Color(0.95, 0.45, 0.3))
			_poly(PackedVector2Array([Vector2(s * 0.08, s * 0.28), Vector2(s * 0.92, s * 0.28), Vector2(s * 0.92, s * 0.44), Vector2(s * 0.08, s * 0.44)]), Color(1.0, 0.6, 0.4))
			draw_rect(Rect2(s * 0.44, s * 0.28, s * 0.12, s * 0.62), Color(1.0, 0.88, 0.3))
			_circle(Vector2(s * 0.38, s * 0.2), s * 0.09, Color(1.0, 0.88, 0.3))
			_circle(Vector2(s * 0.62, s * 0.2), s * 0.09, Color(1.0, 0.88, 0.3))
		"bag":
			draw_arc(Vector2(c.x, s * 0.35), s * 0.17, PI, TAU, 12, outline, 4.0)
			_poly(PackedVector2Array([Vector2(s * 0.18, s * 0.35), Vector2(s * 0.82, s * 0.35), Vector2(s * 0.9, s * 0.9), Vector2(s * 0.1, s * 0.9)]), Color(0.65, 0.42, 0.85))
			draw_rect(Rect2(s * 0.3, s * 0.5, s * 0.4, s * 0.08), Color(0.85, 0.7, 1.0))
		"shop":
			_poly(PackedVector2Array([Vector2(s * 0.12, s * 0.45), Vector2(s * 0.88, s * 0.45), Vector2(s * 0.88, s * 0.9), Vector2(s * 0.12, s * 0.9)]), Color(0.95, 0.9, 0.8))
			for i in 4:
				var x0 := s * (0.08 + i * 0.21)
				_poly(PackedVector2Array([Vector2(x0, s * 0.2), Vector2(x0 + s * 0.21, s * 0.2), Vector2(x0 + s * 0.21, s * 0.42), Vector2(x0, s * 0.42)]),
					Color(0.95, 0.35, 0.35) if i % 2 == 0 else Color.WHITE, 2.0)
			draw_rect(Rect2(s * 0.4, s * 0.6, s * 0.2, s * 0.3), Color(0.4, 0.6, 0.95))
		"sound", "mute":
			_poly(PackedVector2Array([Vector2(s * 0.12, s * 0.38), Vector2(s * 0.3, s * 0.38), Vector2(s * 0.52, s * 0.18), Vector2(s * 0.52, s * 0.82), Vector2(s * 0.3, s * 0.62), Vector2(s * 0.12, s * 0.62)]), Color(0.9, 0.95, 1.0))
			if kind == "sound":
				draw_arc(Vector2(s * 0.5, c.y), s * 0.2, -0.9, 0.9, 10, Color.WHITE, 3.0)
				draw_arc(Vector2(s * 0.5, c.y), s * 0.34, -0.9, 0.9, 10, Color.WHITE, 3.0)
			else:
				draw_line(Vector2(s * 0.62, s * 0.35), Vector2(s * 0.88, s * 0.65), Color(1, 0.35, 0.35), 4.0)
				draw_line(Vector2(s * 0.88, s * 0.35), Vector2(s * 0.62, s * 0.65), Color(1, 0.35, 0.35), 4.0)
		"star":
			_poly(_star_points(c + Vector2(0, s * 0.03), s * 0.45), Color(1.0, 0.82, 0.2))
			draw_circle(c + Vector2(-s * 0.1, -s * 0.08), s * 0.07, Color(1, 1, 1, 0.7))
		"star_empty":
			_poly(_star_points(c + Vector2(0, s * 0.03), s * 0.45), Color(0.25, 0.3, 0.45))
		"whirl":
			var pts := PackedVector2Array()
			for i in 60:
				var t := float(i) / 59.0
				var a := t * TAU * 2.6
				var rr := s * (0.06 + 0.38 * t)
				pts.append(c + Vector2(cos(a), sin(a) * 0.8) * rr)
			draw_polyline(pts, outline, 8.0, true)
			draw_polyline(pts, Color(0.45, 0.95, 1.0), 4.5, true)
			draw_circle(c, s * 0.07, Color(0.1, 0.3, 0.5))
		"wave":
			for i in 3:
				var y := s * (0.3 + i * 0.22)
				var pts := PackedVector2Array()
				for j in 13:
					var x := s * (0.1 + j * 0.067)
					pts.append(Vector2(x, y + sin(j * 0.9) * s * 0.06))
				draw_polyline(pts, outline, 6.0, true)
				draw_polyline(pts, Color(0.5, 0.9, 1.0), 3.0, true)
		"home":
			_poly(PackedVector2Array([Vector2(c.x, s * 0.12), Vector2(s * 0.9, s * 0.48), Vector2(s * 0.1, s * 0.48)]), Color(1.0, 0.5, 0.35))
			_poly(PackedVector2Array([Vector2(s * 0.2, s * 0.48), Vector2(s * 0.8, s * 0.48), Vector2(s * 0.8, s * 0.88), Vector2(s * 0.2, s * 0.88)]), Color(1.0, 0.92, 0.75))
			draw_rect(Rect2(s * 0.42, s * 0.62, s * 0.16, s * 0.26), Color(0.55, 0.35, 0.2))
		"check":
			_circle(c, s * 0.42, Color(0.3, 0.8, 0.4))
			draw_polyline(PackedVector2Array([Vector2(s * 0.28, s * 0.52), Vector2(s * 0.44, s * 0.68), Vector2(s * 0.74, s * 0.34)]), Color.WHITE, 5.0, true)
		"lock":
			draw_arc(Vector2(c.x, s * 0.42), s * 0.18, PI, TAU, 12, outline, 5.0)
			_poly(PackedVector2Array([Vector2(s * 0.22, s * 0.42), Vector2(s * 0.78, s * 0.42), Vector2(s * 0.78, s * 0.88), Vector2(s * 0.22, s * 0.88)]), Color(0.75, 0.75, 0.8))
		"emote":
			var pts := PackedVector2Array()
			for i in 24:
				var a := float(i) / 24.0 * TAU
				pts.append(Vector2(c.x + cos(a) * s * 0.4, s * 0.44 + sin(a) * s * 0.32))
			pts.insert(6, Vector2(s * 0.28, s * 0.95))
			_poly(pts, Color.WHITE)
			_face(Vector2(c.x, s * 0.44), s * 0.22, Color(1.0, 0.85, 0.35), "smile")
		"smile", "laugh", "angry", "wow", "sad":
			var col := {"smile": Color(1.0, 0.85, 0.35), "laugh": Color(1.0, 0.8, 0.3), "angry": Color(1.0, 0.45, 0.35), "wow": Color(0.6, 0.85, 1.0), "sad": Color(0.6, 0.75, 1.0)}
			_face(c, s * 0.42, col[kind], kind)
