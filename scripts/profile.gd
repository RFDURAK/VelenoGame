extends RefCounted
## Oyuncunun kalıcı verisi: elmas, çanta (sahte yemler, canlı yemler), günlük ödül.
## user://save.json dosyasına yazılır.

const Cfg = preload("res://scripts/config.gd")
const SAVE_PATH := "user://save.json"

var diamonds := Cfg.STARTING_DIAMONDS
var lures: Array = []          # sahip olunan sahte yem id'leri
var live: Dictionary = {}      # canlı yem id -> adet
var daily_last := ""           # son ödül alınan gün (YYYY-MM-DD)
var daily_streak := 0          # art arda kaç gün alındı
var best_stars := 0
var caught: Dictionary = {}    # canlı id -> toplam yakalanan (keşfedilen balıklar)
var level_stars: Array = [0]     # açılan her bölümün en iyi yıldızı (uzunluğu = açılan bölüm sayısı)
var level := 0                  # seçili bölüm
var tower_levels: Dictionary = {}   # olta türü -> seviye (1..MAX_LEVEL)
var towers_owned: Array = []   # elmasla açılan oltacılar


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	diamonds = int(data.get("diamonds", diamonds))
	lures = data.get("lures", [])
	live = data.get("live", {})
	for k in live.keys():
		live[k] = int(live[k])
	daily_last = str(data.get("daily_last", ""))
	daily_streak = int(data.get("daily_streak", 0))
	best_stars = int(data.get("best_stars", 0))
	level_stars = data.get("level_stars", [best_stars])
	if level_stars.is_empty():
		level_stars = [0]
	for i in level_stars.size():
		level_stars[i] = int(level_stars[i])
	level = clampi(int(data.get("level", 0)), 0, level_stars.size() - 1)
	tower_levels = data.get("tower_levels", {})
	towers_owned = data.get("towers_owned", [])
	caught = data.get("caught", {})
	for k in caught.keys():
		caught[k] = int(caught[k])


func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"diamonds": diamonds, "lures": lures, "live": live,
		"daily_last": daily_last, "daily_streak": daily_streak, "best_stars": best_stars, "caught": caught, "level_stars": level_stars, "level": level, "tower_levels": tower_levels, "towers_owned": towers_owned,
	}))


static func today() -> String:
	return Time.get_date_string_from_system()


static func yesterday() -> String:
	var t := Time.get_unix_time_from_system() - 86400.0
	return Time.get_date_string_from_unix_time(int(t))


func daily_available() -> bool:
	return daily_last != today()


## Bugünkü ödülün sırası (0..6)
func daily_index() -> int:
	var streak := daily_streak if daily_last == yesterday() else 0
	return streak % Cfg.DAILY_REWARDS.size()


## Günlük ödülü verir, ödülün açıklamasını döndürür
func claim_daily() -> String:
	if not daily_available():
		return ""
	var idx := daily_index()
	var reward: Dictionary = Cfg.DAILY_REWARDS[idx]
	var parts: Array = []
	if reward.has("diamonds"):
		diamonds += int(reward["diamonds"])
		parts.append("%d elmas" % int(reward["diamonds"]))
	if reward.has("live"):
		var id: String = reward["live"]
		live[id] = live_count(id) + int(reward["count"])
		parts.append("%d %s" % [int(reward["count"]), Cfg.LIVE_BAITS[id]["title"]])
	daily_streak = idx + 1
	daily_last = today()
	save()
	return " + ".join(parts)


func has_lure(id: String) -> bool:
	return id in lures


func live_count(id: String) -> int:
	return int(live.get(id, 0))


func buy_lure(id: String) -> bool:
	var price: int = Cfg.LURES[id]["price"]
	if has_lure(id) or diamonds < price:
		return false
	diamonds -= price
	lures.append(id)
	save()
	return true


func buy_live(id: String) -> bool:
	var price: int = Cfg.LIVE_BAITS[id]["price"]
	if diamonds < price:
		return false
	diamonds -= price
	live[id] = live_count(id) + 1
	save()
	return true


func use_live(id: String) -> bool:
	if live_count(id) <= 0:
		return false
	live[id] = live_count(id) - 1
	save()
	return true


## Sahip olunan sahte yemlerden ve bu tur seçilen canlı yemlerden gelen bonus (olta -> yüzde puan)
func bonuses(selected_live: Array) -> Dictionary:
	var b := {}
	for t in Cfg.TOWER_ORDER:
		b[t] = 0
	for id in lures:
		if Cfg.LURES.has(id):
			var l: Dictionary = Cfg.LURES[id]
			b[l["tower"]] += int(l["bonus"])
	for id in selected_live:
		var lb: Dictionary = Cfg.LIVE_BAITS[id]
		for t in lb["towers"]:
			b[t] += int(lb["bonus"])
	return b


func has_tower(kind: String) -> bool:
	return int(Cfg.TOWER_UNLOCK.get(kind, 0)) == 0 or towers_owned.has(kind)


## Kilitli oltacıyı elmasla açar; başarılıysa true
func buy_tower(kind: String) -> bool:
	var price := int(Cfg.TOWER_UNLOCK.get(kind, 0))
	if has_tower(kind) or diamonds < price:
		return false
	diamonds -= price
	towers_owned.append(kind)
	save()
	return true


func tower_level(kind: String) -> int:
	return int(tower_levels.get(kind, 1))


## Oltacıyı bir seviye yükseltir (elmas yeterse); başarılıysa true
func upgrade_tower(kind: String) -> bool:
	var lv := tower_level(kind)
	if lv >= Cfg.MAX_LEVEL:
		return false
	var cost: int = Cfg.LEVEL_COST[lv - 1]
	if diamonds < cost:
		return false
	diamonds -= cost
	tower_levels[kind] = lv + 1
	save()
	return true
