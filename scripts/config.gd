extends RefCounted
## Tüm denge sayıları burada. Ayar yaparken yalnızca bu dosyayı değiştirmek yeterli.

const SCENE_SIZE := Vector2(390, 844)
const STARTING_LIVES := 20
const STARTING_GOLD := 210
const SELL_REFUND_RATE := 0.7

# Girdap (asa yeteneği): alandaki tüm canlıları içine çeker ve yakalar (kurallar sonra belirlenecek)
const LIGHTNING_COOLDOWN := 30.0
const LIGHTNING_RADIUS := 75.0
const LIGHTNING_STUN := 1.2

# Yem atma (tanrının yeteneği)
const BAIT_STOCK_MAX := 3
const BAIT_REGEN_TIME := 8.0
const BAIT_PILE_DURATION := 3.0
const BAIT_PILE_RADIUS := 48.0

## Oltalar. Her atış bir "yakalama denemesi"dir; canlıların canı yoktur.
## air: havadaki (zıplayan) canlıyı tutabilir mi; slow: yemin düştüğü yeri yavaşlatır mı
const TOWER_ORDER := ["lrf", "surf", "spin", "jig", "aji", "net"]
const TOWERS := {
	"lrf":  {"title": "LRF",  "bait": "küçük silikon", "cost": 70,  "range": 105.0, "cooldown": 0.7,  "bait_speed": 420.0, "air": false, "slow": false, "color": Color(0.95, 0.55, 0.20)},
	"surf": {"title": "Surf", "bait": "kum kurdu",     "cost": 110, "range": 185.0, "cooldown": 1.5,  "bait_speed": 320.0, "air": true,  "slow": false, "color": Color(0.85, 0.25, 0.30)},
	"spin": {"title": "Spin", "bait": "döner kaşık",   "cost": 90,  "range": 125.0, "cooldown": 1.0,  "bait_speed": 420.0, "air": false, "slow": true,  "color": Color(0.90, 0.85, 0.30)},
	"jig":  {"title": "Jig",  "bait": "metal jig",     "cost": 120, "range": 115.0, "cooldown": 1.2,  "bait_speed": 300.0, "air": false, "slow": false, "color": Color(0.60, 0.65, 0.75)},
	"aji":  {"title": "Aji",  "bait": "mikro jig",     "cost": 100, "range": 120.0, "cooldown": 0.85, "bait_speed": 420.0, "air": true,  "slow": false, "color": Color(0.55, 0.35, 0.85)},
	"net":  {"title": "Ağ",   "bait": "serpme ağ",     "cost": 130, "range": 95.0,  "cooldown": 2.2,  "bait_speed": 300.0, "air": false, "slow": false, "color": Color(0.10, 0.40, 0.40)},
}

## Su canlıları. Canları yok: bir başarılı atışta yakalanırlar.
## satiety: kaç saniye yem yerse çatlar
const CREATURES := {
	"hamsi":    {"title": "Hamsi",      "speed": 62.0,  "reward": 3,  "satiety": 4.0, "jumps": false, "color": Color(0.45, 0.62, 0.9)},
	"istavrit": {"title": "İstavrit",   "speed": 115.0, "reward": 6,  "satiety": 4.0, "jumps": false, "color": Color(0.3, 0.78, 0.4)},
	"yengec":   {"title": "Yengeç",     "speed": 37.0,  "reward": 12, "satiety": 6.0, "jumps": false, "color": Color(0.90, 0.35, 0.25)},
	"ucan":     {"title": "Uçan balık", "speed": 85.0,  "reward": 5,  "satiety": 4.0, "jumps": true,  "color": Color(0.2, 0.45, 1.0)},
}

## Yakalama tablosu: her atışta tutma ihtimali (yüzde). 0 = bu olta o canlıyı tutamaz.
## Aynı canlıyı birden çok olta tutabilir.
const CATCH := {
	"lrf":  {"hamsi": 40, "istavrit": 35, "yengec": 0,  "ucan": 20},
	"surf": {"hamsi": 25, "istavrit": 30, "yengec": 50, "ucan": 40},
	"spin": {"hamsi": 35, "istavrit": 50, "yengec": 0,  "ucan": 20},
	"jig":  {"hamsi": 0,  "istavrit": 25, "yengec": 55, "ucan": 0},
	"aji":  {"hamsi": 35, "istavrit": 45, "yengec": 0,  "ucan": 55},
	"net":  {"hamsi": 55, "istavrit": 45, "yengec": 30, "ucan": 0},
}
const MAX_CHANCE := 95

## Ağ: düştüğü yerin bu yarıçapındaki (piksel) bütün balıklara ayrı ayrı şans tanır
const NET_RADIUS := 48.0

## Bölümler (sezon 1). Hepsi aynı yolu kullanır; zemin, kanal, süsler ve balık hızı değişir.
const LEVELS := [
	{"title": "Karadeniz Kıyısı", "seabed": "tex_seabed.jpg", "channel": "tex_channel_beach.jpg", "bg": Color(0.06, 0.25, 0.38), "speed": 1.0,
	 "decor": ["env_rock_1", "env_rock_2", "env_rock_3", "env_coral_1", "env_coral_2", "env_coral_3", "env_seaweed_1", "env_seaweed_2", "env_starfish", "env_shell"]},
	{"title": "Liman", "seabed": "tex_seabed_harbor.jpg", "channel": "tex_channel_harbor.jpg", "bg": Color(0.07, 0.22, 0.32), "speed": 1.1,
	 "decor": ["env_harbor_boat", "env_harbor_buoy", "env_harbor_crate", "env_harbor_pier_posts", "env_rock_1", "env_seaweed_1", "env_shell"]},
	{"title": "Kayalık Sahil", "seabed": "tex_seabed_rocky.jpg", "channel": "tex_channel_rocky.jpg", "bg": Color(0.06, 0.2, 0.3), "speed": 1.2,
	 "decor": ["env_rocky_lighthouse", "env_rocky_mussels", "env_rocky_rocks", "env_rocky_urchin", "env_rock_2", "env_seaweed_2"]},
	{"title": "Derin Deniz", "seabed": "tex_seabed_deep.jpg", "channel": "tex_channel_deep.jpg", "bg": Color(0.03, 0.06, 0.16), "speed": 1.3,
	 "decor": ["env_deep_anchor", "env_deep_chest", "env_deep_jellyfish", "env_deep_kelp", "env_coral_3"]},
]

## Dalgalar: her dalga bir grup listesi (canlı, sayı, aralık sn, başlangıç gecikmesi sn)
const WAVES := [
	[{"kind": "hamsi", "count": 10, "interval": 0.9, "delay": 0.0}],
	[{"kind": "hamsi", "count": 16, "interval": 0.6, "delay": 0.0}],
	[{"kind": "hamsi", "count": 10, "interval": 0.7, "delay": 0.0},
	 {"kind": "istavrit", "count": 8, "interval": 0.9, "delay": 3.0}],
	[{"kind": "hamsi", "count": 12, "interval": 0.6, "delay": 0.0},
	 {"kind": "yengec", "count": 6, "interval": 2.0, "delay": 2.0}],
	[{"kind": "istavrit", "count": 10, "interval": 0.7, "delay": 0.0},
	 {"kind": "ucan", "count": 9, "interval": 1.0, "delay": 2.0}],
	[{"kind": "hamsi", "count": 20, "interval": 0.45, "delay": 0.0},
	 {"kind": "istavrit", "count": 10, "interval": 0.8, "delay": 3.0},
	 {"kind": "yengec", "count": 7, "interval": 1.6, "delay": 5.0},
	 {"kind": "ucan", "count": 10, "interval": 0.9, "delay": 8.0}],
]


static func wave_bonus(wave_number: int) -> int:
	return 20 + wave_number * 5


## Bonuslar dahil yakalama ihtimali (0..1)
## Oltacı seviyeleri: yakalama şansı = CATCH tablosu x seviye çarpanı (+ yem bonusu).
## Seviye 1'de şans düşüktür; elmasla yükseltildikçe artar, atış süresi de %3 kısalır.
const MAX_LEVEL := 10
const LEVEL_MULT := [0.40, 0.48, 0.56, 0.64, 0.72, 0.80, 0.88, 0.96, 1.04, 1.12]
const LEVEL_COST := [60, 90, 140, 210, 310, 460, 680, 1000, 1450]   # seviye i -> i+1 (elmas)

static func catch_chance(tower_kind: String, creature_kind: String, bonus := 0, level := 1) -> float:
	var base: int = CATCH[tower_kind][creature_kind]
	if base <= 0:
		return 0.0
	var mult: float = LEVEL_MULT[clampi(level, 1, MAX_LEVEL) - 1]
	return clampf(float(base) * mult + float(bonus), 0.0, float(MAX_CHANCE)) / 100.0


# MARK: Kalıcı ekonomi (elmas, çanta, günlük ödül)

## Bölüm sonu elmas ödülü (yıldız sayısına göre)
const STAR_DIAMONDS := {1: 10, 2: 20, 3: 30}
const LOSS_DIAMONDS := 3
const STARTING_DIAMONDS := 100

## Günlük ödül: art arda giriş günlerine göre (7. günden sonra başa döner)
const DAILY_REWARDS := [
	{"diamonds": 20},
	{"diamonds": 25},
	{"live": "karides", "count": 2},
	{"diamonds": 35},
	{"live": "kum_kurdu", "count": 2},
	{"diamonds": 50},
	{"diamonds": 80, "live": "boru_kurdu", "count": 2},
]

## Sahte yemler: bir kez alınır, çantada kalır ve her turda otomatik kullanılır.
## bonus: o oltanın tüm yakalama ihtimallerine eklenen yüzde puan.
const LURE_ORDER := ["parlak_silikon", "surf_rapala", "altin_kasik", "agir_jig", "fosforlu_jig"]
const LURES := {
	"parlak_silikon": {"title": "Parlak silikon", "tower": "lrf",  "bonus": 10, "price": 150, "desc": "LRF her atış +%10"},
	"surf_rapala":    {"title": "Surf rapala",    "tower": "surf", "bonus": 10, "price": 200, "desc": "Surf her atış +%10"},
	"altin_kasik":    {"title": "Altın kaşık",    "tower": "spin", "bonus": 10, "price": 180, "desc": "Spin her atış +%10"},
	"agir_jig":       {"title": "Ağır jig",       "tower": "jig",  "bonus": 10, "price": 220, "desc": "Jig her atış +%10"},
	"fosforlu_jig":   {"title": "Fosforlu jig",   "tower": "aji",  "bonus": 10, "price": 190, "desc": "Aji her atış +%10"},
}

## Canlı yemler: adetle alınır, tur başında seçilirse o tur boyunca geçerlidir ve 1 adet harcanır.
const LIVE_ORDER := ["karides", "kum_kurdu", "boru_kurdu"]
const LIVE_BAITS := {
	"karides":    {"title": "Karides",    "towers": ["lrf", "aji"],  "bonus": 15, "price": 20, "desc": "Bu tur LRF ve Aji +%15"},
	"kum_kurdu":  {"title": "Kum kurdu",  "towers": ["surf"],        "bonus": 15, "price": 15, "desc": "Bu tur Surf +%15"},
	"boru_kurdu": {"title": "Boru kurdu", "towers": ["jig", "spin"], "bonus": 15, "price": 25, "desc": "Bu tur Jig ve Spin +%15"},
}
