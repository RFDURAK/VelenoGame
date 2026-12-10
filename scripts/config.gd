extends RefCounted
## Prototip için tüm denge sayıları burada. Ayar yaparken yalnızca bu dosyayı değiştirmek yeterli.

const SCENE_SIZE := Vector2(390, 844)
const STARTING_LIVES := 20
const STARTING_GOLD := 250
const SELL_REFUND_RATE := 0.7

# Şimşek asası (kurallar sonra belirlenecek; şimdilik 30 sn bekleme)
const LIGHTNING_COOLDOWN := 30.0
const LIGHTNING_RADIUS := 75.0
const LIGHTNING_DAMAGE := 3          # kaç "yakalama" değerinde hasar
const LIGHTNING_STUN := 1.2

# Yem atma (kurallar sonra belirlenecek)
const BAIT_STOCK_MAX := 3
const BAIT_REGEN_TIME := 8.0
const BAIT_PILE_DURATION := 3.0
const BAIT_PILE_RADIUS := 48.0

# Yakalama şansı seviyeleri (tasarım dokümanı)
const HIGH := 0.8
const MEDIUM := 0.5
const LOW := 0.2
const NEVER := 0.0

## Oltalar (kuleler)
## power: başarılı yakalamada canlıdan düşen can
## air: havadaki (zıplayan) canlıyı yakalayabilir mi
## slow: yemin düştüğü yerdeki canlıları yavaşlatır mı (Spin)
const TOWER_ORDER := ["lrf", "surf", "spin", "jig", "aji"]
const TOWERS := {
	"lrf":  {"title": "LRF",  "bait": "küçük silikon", "cost": 70,  "range": 105.0, "cooldown": 0.55, "power": 1, "bait_speed": 420.0, "air": false, "slow": false, "color": Color(0.95, 0.55, 0.20)},
	"surf": {"title": "Surf", "bait": "kum kurdu",     "cost": 110, "range": 185.0, "cooldown": 1.6,  "power": 2, "bait_speed": 320.0, "air": true,  "slow": false, "color": Color(0.85, 0.25, 0.30)},
	"spin": {"title": "Spin", "bait": "döner kaşık",   "cost": 90,  "range": 125.0, "cooldown": 1.0,  "power": 1, "bait_speed": 420.0, "air": false, "slow": true,  "color": Color(0.90, 0.85, 0.30)},
	"jig":  {"title": "Jig",  "bait": "metal jig",     "cost": 120, "range": 115.0, "cooldown": 1.3,  "power": 2, "bait_speed": 300.0, "air": false, "slow": false, "color": Color(0.60, 0.65, 0.75)},
	"aji":  {"title": "Aji",  "bait": "mikro jig",     "cost": 100, "range": 120.0, "cooldown": 0.8,  "power": 1, "bait_speed": 420.0, "air": true,  "slow": false, "color": Color(0.55, 0.35, 0.85)},
}

## Su canlıları
## hp: kaç yakalama gerektiği; satiety: kaç saniye yem yerse çatlar
const CREATURES := {
	"hamsi":    {"title": "Hamsi",      "hp": 1, "speed": 55.0,  "reward": 3,  "satiety": 4.0, "jumps": false, "size": 8.0,  "color": Color(0.70, 0.80, 0.90)},
	"istavrit": {"title": "İstavrit",   "hp": 1, "speed": 105.0, "reward": 6,  "satiety": 4.0, "jumps": false, "size": 10.0, "color": Color(0.40, 0.75, 0.55)},
	"yengec":   {"title": "Yengeç",     "hp": 4, "speed": 32.0,  "reward": 12, "satiety": 6.0, "jumps": false, "size": 12.0, "color": Color(0.90, 0.35, 0.25)},
	"ucan":     {"title": "Uçan balık", "hp": 1, "speed": 75.0,  "reward": 5,  "satiety": 4.0, "jumps": true,  "size": 11.0, "color": Color(0.35, 0.55, 0.95)},
}

## Tasarım dokümanındaki yakalama tablosu: CATCH[olta][canlı]
const CATCH := {
	"lrf":  {"hamsi": HIGH,   "istavrit": MEDIUM, "yengec": NEVER,  "ucan": LOW},
	"surf": {"hamsi": LOW,    "istavrit": LOW,    "yengec": MEDIUM, "ucan": MEDIUM},
	"spin": {"hamsi": MEDIUM, "istavrit": HIGH,   "yengec": NEVER,  "ucan": LOW},
	"jig":  {"hamsi": NEVER,  "istavrit": LOW,    "yengec": HIGH,   "ucan": NEVER},
	"aji":  {"hamsi": MEDIUM, "istavrit": HIGH,   "yengec": NEVER,  "ucan": HIGH},
}

## Dalgalar: her dalga bir grup listesi (canlı, sayı, aralık sn, başlangıç gecikmesi sn)
const WAVES := [
	[{"kind": "hamsi", "count": 8, "interval": 1.0, "delay": 0.0}],
	[{"kind": "hamsi", "count": 14, "interval": 0.7, "delay": 0.0}],
	[{"kind": "hamsi", "count": 8, "interval": 0.8, "delay": 0.0},
	 {"kind": "istavrit", "count": 6, "interval": 1.0, "delay": 3.0}],
	[{"kind": "hamsi", "count": 10, "interval": 0.7, "delay": 0.0},
	 {"kind": "yengec", "count": 4, "interval": 2.5, "delay": 2.0}],
	[{"kind": "istavrit", "count": 8, "interval": 0.8, "delay": 0.0},
	 {"kind": "ucan", "count": 7, "interval": 1.2, "delay": 2.0}],
	[{"kind": "hamsi", "count": 16, "interval": 0.5, "delay": 0.0},
	 {"kind": "istavrit", "count": 8, "interval": 0.9, "delay": 3.0},
	 {"kind": "yengec", "count": 5, "interval": 2.0, "delay": 5.0},
	 {"kind": "ucan", "count": 8, "interval": 1.0, "delay": 8.0}],
]


static func wave_bonus(wave_number: int) -> int:
	return 20 + wave_number * 5


static func catch_chance(tower_kind: String, creature_kind: String) -> float:
	return CATCH[tower_kind][creature_kind]
