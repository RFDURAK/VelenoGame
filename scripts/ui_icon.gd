extends Control
## Arayüz ikonları: Stitch resimleri (res://art/icons/<isim>.png).

const DIR := "res://art/icons/"
## Oyundaki eski adlar -> Stitch dosya adı
const ALIAS := {"bolt": "lightning", "bait": "worm", "whirl": "whirlpool", "sound": "sound_on",
	"mute": "sound_off", "smile": "emote_smile", "laugh": "emote_laugh", "angry": "emote_angry",
	"wow": "emote_wow", "sad": "emote_sad", "emote": "emote_smile"}

var kind := "diamond":
	set(v):
		kind = v
		queue_redraw()
var tint := Color.WHITE   # eski arayüzden kalan alan; resimler kendi renginde çizilir
var wobble := 0.0         # >0 ise hafifçe sallanır (dikkat çekmek için)
var _t := 0.0
static var _cache := {}   # çizim komutu dokuyu tutmaz; dokular burada canlı kalmalı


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


func _draw() -> void:
	if kind == "":
		return
	var path: String = DIR + ALIAS.get(kind, kind) + ".png"
	if not ResourceLoader.exists(path):
		push_warning("Stitch ikonu yok: " + path)
		return
	if not _cache.has(path):
		_cache[path] = load(path)
	var tex: Texture2D = _cache[path]
	# en-boy oranını koruyarak kutuya ortala
	var s := minf(size.x / tex.get_width(), size.y / tex.get_height())
	var d := Vector2(tex.get_width(), tex.get_height()) * s
	draw_texture_rect(tex, Rect2((size - d) / 2.0, d), false)
