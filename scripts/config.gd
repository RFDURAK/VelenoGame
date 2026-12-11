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
	"hamsi":    {"title": "Hamsi",      "speed": 62.0,  "reward": 3,  "satiety": 4.0, "jumps": false, "color": Color(0.45, 0.62, 0.9), "fact": "Karadeniz'in simgesi; kışın kıyıya sürüyle gelir."},
	"istavrit": {"title": "İstavrit",   "speed": 115.0, "reward": 6,  "satiety": 4.0, "jumps": false, "color": Color(0.3, 0.78, 0.4), "fact": "Hızlı sürü balığı; çapari ve LRF ile her mevsim tutulur."},
	"yengec":   {"title": "Yengeç",     "speed": 37.0,  "reward": 12, "satiety": 6.0, "jumps": false, "bottom": true, "color": Color(0.90, 0.35, 0.25), "fact": "Yan yan yürür; kıskaçlarına dikkat!"},
	"ucan":     {"title": "Uçan balık", "speed": 85.0,  "reward": 5,  "satiety": 4.0, "jumps": true,  "color": Color(0.2, 0.45, 1.0), "fact": "Yüzgeçleriyle suyun üstünde metrelerce süzülebilir."},
	# Sezon 1'in diğer bölümlerinde çıkan canlılar. catch: o canlı için olta başına yakalama yüzdesi.
	# bottom: dipte yürür/yatar; fact: Balıklar ekranında keşfedilince gösterilen gerçek bilgi.
	"kefal":      {"title": "Kefal",       "speed": 70.0,  "reward": 6,  "satiety": 4.0, "jumps": false, "catch": {"lrf": 35, "net": 50, "aji": 20, "surf": 20}, "fact": "Limanlarda sürüyle dolaşır; ekmek hamuru ve ince takımla tutulur."},
	"karagoz":    {"title": "Karagöz",     "speed": 65.0,  "reward": 9,  "satiety": 4.0, "jumps": false, "catch": {"lrf": 30, "surf": 35, "net": 25}, "fact": "Kayalık diplerde yaşar; teke karidesi ve boru kurduna gelir."},
	"zargana":    {"title": "Zargana",     "speed": 125.0, "reward": 7,  "satiety": 4.0, "jumps": true,  "catch": {"aji": 40, "spin": 30, "surf": 25}, "fact": "Uzun gagalı yüzey balığı; eskiden iğnesiz ipek ipliğiyle tutulurdu."},
	"mezgit":     {"title": "Mezgit",      "speed": 60.0,  "reward": 5,  "satiety": 4.0, "jumps": false, "catch": {"lrf": 35, "surf": 30, "jig": 20, "net": 40}, "fact": "Karadeniz'in kış balığı; çapari ve kurt yemiyle bolca tutulur."},
	"lufer":      {"title": "Lüfer",       "speed": 120.0, "reward": 10, "satiety": 4.0, "jumps": false, "catch": {"spin": 45, "surf": 35, "jig": 25, "lrf": 15}, "fact": "Boğaz'ın efsanesi; sonbaharda hamsi peşinde gelir. Küçüğüne çinekop denir."},
	"iskorpit":   {"title": "İskorpit",    "speed": 45.0,  "reward": 10, "satiety": 5.0, "jumps": false, "bottom": true, "catch": {"jig": 40, "lrf": 25}, "fact": "Dikenleri zehirlidir! Batarsa yarayı dayanılabilir sıcak suda tut, buz koyma."},
	"barbunya":   {"title": "Barbunya",    "speed": 55.0,  "reward": 8,  "satiety": 4.0, "jumps": false, "catch": {"surf": 40, "lrf": 30, "net": 35}, "fact": "Bıyıklarıyla kumu eşeleyerek yem arar."},
	"palamut":    {"title": "Palamut",     "speed": 130.0, "reward": 12, "satiety": 4.0, "jumps": false, "catch": {"spin": 40, "jig": 40, "surf": 30}, "fact": "Sonbaharda Karadeniz'den Marmara'ya göç eder; çapari ve kaşıkla tutulur."},
	"kalkan":     {"title": "Kalkan",      "speed": 35.0,  "reward": 25, "satiety": 6.0, "jumps": false, "bottom": true, "catch": {"surf": 45, "jig": 25}, "fact": "Kumun içine gömülen yassı balık; avı 15 Nisan-15 Haziran arası yasaktır."},
	"cipura":     {"title": "Çipura",      "speed": 60.0,  "reward": 12, "satiety": 4.0, "jumps": false, "catch": {"surf": 40, "lrf": 25, "net": 30}, "fact": "Alnındaki altın bantla tanınır; teke karidesine bayılır."},
	"kalamar":    {"title": "Kalamar",     "speed": 90.0,  "reward": 15, "satiety": 4.0, "jumps": false, "catch": {"aji": 40, "jig": 30, "lrf": 25}, "fact": "Geceleri ışığa gelir; karides şekilli egi ile tutulur."},
	"murekkep":   {"title": "Mürekkep balığı", "speed": 55.0, "reward": 14, "satiety": 5.0, "jumps": false, "catch": {"jig": 30, "aji": 30, "lrf": 25}, "fact": "Tehlikede mürekkep püskürtür. Halk arasında sübye de denir."},
	"levrek":     {"title": "Levrek",      "speed": 80.0,  "reward": 14, "satiety": 4.0, "jumps": false, "catch": {"spin": 45, "surf": 30, "lrf": 25}, "fact": "Köpüklü kıyıların avcısı; maket balık (rapala) ile tutulur."},
	"ahtapot":    {"title": "Ahtapot",     "speed": 40.0,  "reward": 18, "satiety": 6.0, "jumps": false, "bottom": true, "catch": {"jig": 40, "surf": 15}, "fact": "Sekiz kollu ve çok zeki; avı 15 Nisan-31 Ekim arası yasaktır."},
	"denizanasi": {"title": "Denizanası",  "speed": 30.0,  "reward": 2,  "satiety": 3.0, "jumps": false, "catch": {"net": 40}, "fact": "Yakar! Değen yeri tatlı suyla değil deniz suyuyla yıka."},
	"lahos":      {"title": "Lahos",       "speed": 45.0,  "reward": 30, "satiety": 6.0, "jumps": false, "catch": {"jig": 35, "surf": 20}, "fact": "İri bir orfoz akrabası; 1 Haziran-31 Ağustos arası avı yasaktır."},
	"orfoz":      {"title": "Orfoz",       "speed": 40.0,  "reward": 40, "satiety": 7.0, "jumps": false, "catch": {"jig": 35, "surf": 15}, "fact": "Koruma altında! Gerçekte avı tamamen yasak; oyunda tutup geri bırakıyoruz."},
	"balon":      {"title": "Balon balığı", "speed": 70.0, "reward": 20, "satiety": 4.0, "jumps": false, "catch": {"spin": 30, "jig": 30, "net": 20}, "fact": "Çok zehirli, asla yenmez! İstilacı olduğu için devlet tutulan her birine ödül verir."},
	"trakonya":   {"title": "Trakonya",    "speed": 50.0,  "reward": 9,  "satiety": 4.0, "jumps": false, "bottom": true, "catch": {"surf": 35, "lrf": 25, "jig": 25}, "fact": "Sırt dikeni zehirlidir; batarsa sıcak su, sonra doktor."},
	"vatoz":      {"title": "Vatoz",       "speed": 40.0,  "reward": 22, "satiety": 6.0, "jumps": false, "bottom": true, "catch": {"surf": 40, "jig": 25}, "fact": "Kuyruğundaki diken batarsa sıcak suda tut ve doktora git."},
	"muren":      {"title": "Müren",       "speed": 45.0,  "reward": 20, "satiety": 5.0, "jumps": false, "catch": {"jig": 30, "surf": 25}, "fact": "Kaya kovuklarında yaşar; ısırığı sert olduğundan elle tutulmaz."},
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

## Bölümler (sezon 1): Türkiye'nin ünlü balık noktaları. Hepsi aynı yolu kullanır; zemin, kanal, süsler,
## balık hızı ve canlılar değişir. fish: WAVES içindeki canlı -> o bölümde onun yerine çıkan canlı.
const BEACH := ["env_rock_1", "env_rock_2", "env_rock_3", "env_coral_1", "env_coral_2", "env_coral_3", "env_seaweed_1", "env_seaweed_2", "env_starfish", "env_shell"]
const HARBOR := ["env_harbor_boat", "env_harbor_buoy", "env_harbor_crate", "env_harbor_pier_posts", "env_rock_1", "env_seaweed_1", "env_shell"]
const ROCKY := ["env_rocky_lighthouse", "env_rocky_mussels", "env_rocky_rocks", "env_rocky_urchin", "env_rock_2", "env_seaweed_2"]
const DEEP := ["env_deep_anchor", "env_deep_chest", "env_deep_jellyfish", "env_deep_kelp", "env_coral_3"]
const LEVELS := [
	{"title": "Sinop Kıyısı", "map": Vector2(0.516, 0.089), "arena": "arena_1_sinop.jpg", "arena_px": Vector2(768, 1376), "arena_rect": Rect2(-62.5, -167, 515, 1082),
		"path_px": [Vector2(-30, 1300), Vector2(80, 1270), Vector2(130, 1230), Vector2(150, 1160), Vector2(175, 1100), Vector2(250, 1062), Vector2(380, 1060), Vector2(480, 1040), Vector2(520, 990), Vector2(510, 930), Vector2(450, 890), Vector2(300, 862), Vector2(240, 830), Vector2(232, 780), Vector2(245, 735), Vector2(300, 702), Vector2(420, 695), Vector2(520, 680), Vector2(550, 640), Vector2(520, 590), Vector2(430, 555), Vector2(390, 500), Vector2(385, 420), Vector2(385, 340)],
		"spots_px": [Vector2(93, 1195), Vector2(260, 1140), Vector2(385, 1140), Vector2(568, 1092), Vector2(185, 1000), Vector2(450, 975), Vector2(605, 905), Vector2(515, 830), Vector2(155, 780), Vector2(325, 795), Vector2(320, 640), Vector2(462, 640), Vector2(612, 640), Vector2(298, 480), Vector2(470, 480), Vector2(580, 520)],
		 "seabed": "tex_seabed.jpg", "channel": "tex_channel_beach.jpg", "bg": Color(0.06, 0.25, 0.38), "speed": 1.0, "decor": BEACH,
	 "fish": {"hamsi": "hamsi", "istavrit": "istavrit", "yengec": "yengec", "ucan": "ucan"}},
	{"title": "Galata Köprüsü", "map": Vector2(0.196, 0.208), "arena": "arena_2_galata.jpg", "arena_px": Vector2(768, 1376), "arena_rect": Rect2(-62.5, -167, 515, 1082),
		"path_px": [Vector2(297, 1180), Vector2(297, 1130), Vector2(318, 1070), Vector2(338, 1010), Vector2(381, 950), Vector2(427, 890), Vector2(465, 830), Vector2(481, 770), Vector2(474, 730), Vector2(435, 670), Vector2(369, 610), Vector2(304, 550), Vector2(276, 490), Vector2(288, 430), Vector2(324, 390), Vector2(410, 330), Vector2(462, 290), Vector2(480, 255)],
		"spots_px": [Vector2(426, 1107), Vector2(209, 1032), Vector2(288, 881), Vector2(521, 955), Vector2(360, 782), Vector2(595, 780), Vector2(521, 594), Vector2(291, 694), Vector2(394, 479), Vector2(162, 505), Vector2(184, 380)],
		 "seabed": "tex_seabed_harbor.jpg", "channel": "tex_channel_beach.jpg", "bg": Color(0.07, 0.22, 0.32), "speed": 1.05, "decor": HARBOR,
	 "fish": {"hamsi": "kefal", "istavrit": "istavrit", "yengec": "karagoz", "ucan": "zargana"}},
	{"title": "Rumeli Kavağı", "map": Vector2(0.222, 0.160), "map_label_up": true, "arena": "arena_3_rumeli.jpg", "arena_px": Vector2(768, 1376), "arena_rect": Rect2(-62.5, -167, 515, 1082),
		"path_px": [Vector2(305, 1376), Vector2(305, 1250), Vector2(305, 1130), Vector2(317, 1050), Vector2(381, 990), Vector2(472, 930), Vector2(507, 870), Vector2(497, 810), Vector2(437, 750), Vector2(363, 710), Vector2(296, 670), Vector2(270, 610), Vector2(281, 570), Vector2(347, 510), Vector2(396, 470), Vector2(421, 430), Vector2(401, 370), Vector2(391, 310)],
		"spots_px": [Vector2(420, 1250), Vector2(190, 1250), Vector2(419, 1136), Vector2(190, 1123), Vector2(215, 995), Vector2(310, 899), Vector2(551, 1013), Vector2(619, 893), Vector2(596, 752), Vector2(505, 657), Vector2(380, 591), Vector2(211, 748), Vector2(156, 627), Vector2(189, 499), Vector2(271, 423), Vector2(535, 435)],
		 "seabed": "tex_seabed_rocky.jpg", "channel": "tex_channel_beach.jpg", "bg": Color(0.06, 0.2, 0.3), "speed": 1.1, "decor": ROCKY,
	 "fish": {"hamsi": "mezgit", "istavrit": "lufer", "yengec": "iskorpit", "ucan": "zargana"}},
	{"title": "Anadolu Hisarı", "map": Vector2(0.262, 0.200), "arena": "arena_3_anadolu.jpg", "arena_px": Vector2(768, 1376), "arena_rect": Rect2(-62.5, -167, 515, 1082),
		"path_px": [Vector2(381, 1376), Vector2(381, 1250), Vector2(384, 1150), Vector2(409, 1070), Vector2(457, 990), Vector2(486, 910), Vector2(486, 850), Vector2(459, 770), Vector2(402, 710), Vector2(348, 650), Vector2(341, 610), Vector2(355, 550), Vector2(371, 510), Vector2(380, 430), Vector2(383, 330)],
		"spots_px": [Vector2(266, 1248), Vector2(497, 1167), Vector2(270, 1132), Vector2(304, 1022), Vector2(560, 1039), Vector2(598, 933), Vector2(373, 886), Vector2(557, 710), Vector2(317, 788), Vector2(446, 590), Vector2(226, 601), Vector2(258, 486), Vector2(494, 437)],
		 "seabed": "tex_seabed_rocky.jpg", "channel": "tex_channel_beach.jpg", "bg": Color(0.06, 0.2, 0.3), "speed": 1.12, "decor": ROCKY,
	 "fish": {"hamsi": "istavrit", "istavrit": "palamut", "yengec": "karagoz", "ucan": "lufer"}},
	{"title": "Çanakkale Boğazı", "map": Vector2(0.084, 0.300), "map_label_up": true, "arena": "arena_4_canakkale.jpg", "arena_px": Vector2(768, 1376), "arena_rect": Rect2(-62.5, -167, 515, 1082),
		"path_px": [Vector2(190, 1376), Vector2(180, 1300), Vector2(200, 1200), Vector2(260, 1150), Vector2(400, 1130), Vector2(520, 1100), Vector2(530, 1030), Vector2(450, 990), Vector2(300, 980), Vector2(220, 950), Vector2(230, 880), Vector2(330, 860), Vector2(480, 860), Vector2(540, 820), Vector2(520, 760), Vector2(420, 740), Vector2(280, 720), Vector2(230, 660), Vector2(270, 600), Vector2(380, 600), Vector2(500, 600), Vector2(560, 570), Vector2(550, 500), Vector2(470, 460), Vector2(400, 420), Vector2(385, 350)],
		"spots_px": [Vector2(595, 460), Vector2(266, 533), Vector2(476, 547), Vector2(173, 594), Vector2(609, 632), Vector2(346, 651), Vector2(192, 724), Vector2(453, 811), Vector2(584, 874), Vector2(316, 917), Vector2(206, 1011), Vector2(589, 994), Vector2(452, 1068), Vector2(599, 1129)],
		 "seabed": "tex_seabed.jpg", "channel": "tex_channel_beach.jpg", "bg": Color(0.06, 0.24, 0.36), "speed": 1.15, "decor": BEACH,
	 "fish": {"hamsi": "barbunya", "istavrit": "palamut", "yengec": "kalkan", "ucan": "ucan"}},
	{"title": "Cunda Adası", "map": Vector2(0.069, 0.423), "arena": "arena_5_cunda.jpg", "arena_px": Vector2(768, 1376), "arena_rect": Rect2(-62.5, -167, 515, 1082),
		"path_px": [Vector2(225, 1320), Vector2(230, 1260), Vector2(250, 1150), Vector2(290, 1060), Vector2(400, 1010), Vector2(500, 980), Vector2(540, 920), Vector2(510, 860), Vector2(440, 830), Vector2(340, 810), Vector2(270, 780), Vector2(240, 720), Vector2(300, 670), Vector2(420, 650), Vector2(490, 610), Vector2(520, 560), Vector2(470, 520), Vector2(350, 510), Vector2(270, 470), Vector2(230, 410), Vector2(300, 390), Vector2(385, 370)],
		"spots_px": [Vector2(178, 514), Vector2(496, 477), Vector2(605, 549), Vector2(275, 569), Vector2(396, 606), Vector2(242, 648), Vector2(606, 663), Vector2(180, 717), Vector2(527, 728), Vector2(397, 766), Vector2(555, 836), Vector2(184, 844), Vector2(265, 905), Vector2(400, 945), Vector2(619, 930), Vector2(578, 1067), Vector2(406, 1140)],
		 "seabed": "tex_seabed_harbor.jpg", "channel": "tex_channel_beach.jpg", "bg": Color(0.07, 0.24, 0.34), "speed": 1.2, "decor": HARBOR,
	 "fish": {"hamsi": "cipura", "istavrit": "kalamar", "yengec": "murekkep", "ucan": "zargana"}},
	{"title": "Bodrum", "map": Vector2(0.102, 0.749), "arena": "arena_6_bodrum.jpg", "arena_px": Vector2(768, 1376), "arena_rect": Rect2(-62.5, -167, 515, 1082),
		"path_px": [Vector2(100, 1250), Vector2(120, 1200), Vector2(160, 1130), Vector2(220, 1070), Vector2(330, 1050), Vector2(480, 1050), Vector2(570, 1020), Vector2(580, 950), Vector2(520, 900), Vector2(380, 890), Vector2(230, 890), Vector2(170, 860), Vector2(170, 800), Vector2(230, 750), Vector2(380, 730), Vector2(520, 710), Vector2(590, 670), Vector2(600, 600), Vector2(560, 550), Vector2(470, 560), Vector2(420, 600), Vector2(350, 645), Vector2(230, 640), Vector2(180, 590), Vector2(210, 530), Vector2(300, 510), Vector2(370, 480), Vector2(385, 420), Vector2(385, 350)],
		"spots_px": [Vector2(290, 420), Vector2(471, 430), Vector2(143, 475), Vector2(606, 512), Vector2(275, 573), Vector2(505, 631), Vector2(150, 658), Vector2(501, 766), Vector2(268, 827), Vector2(597, 856), Vector2(494, 967), Vector2(186, 1013), Vector2(282, 1135)],
		 "seabed": "tex_seabed_rocky.jpg", "channel": "tex_channel_beach.jpg", "bg": Color(0.05, 0.22, 0.34), "speed": 1.25, "decor": ROCKY,
	 "fish": {"hamsi": "karagoz", "istavrit": "levrek", "yengec": "ahtapot", "ucan": "ucan"}},
	{"title": "Kaş", "map": Vector2(0.240, 0.866), "arena": "arena_7_kas.jpg", "arena_px": Vector2(768, 1376), "arena_rect": Rect2(-62.5, -167, 515, 1082),
		"path_px": [Vector2(190, 1140), Vector2(230, 1090), Vector2(300, 1020), Vector2(400, 960), Vector2(490, 920), Vector2(530, 860), Vector2(520, 790), Vector2(460, 750), Vector2(350, 720), Vector2(260, 680), Vector2(230, 610), Vector2(260, 550), Vector2(330, 500), Vector2(380, 450), Vector2(385, 400)],
		"spots_px": [Vector2(290, 460), Vector2(186, 517), Vector2(457, 507), Vector2(144, 628), Vector2(334, 613), Vector2(452, 665), Vector2(191, 724), Vector2(568, 725), Vector2(296, 777), Vector2(424, 830), Vector2(615, 834), Vector2(326, 892), Vector2(218, 951), Vector2(568, 945), Vector2(479, 1010), Vector2(374, 1061)],
		 "seabed": "tex_seabed_deep.jpg", "channel": "tex_channel_beach.jpg", "bg": Color(0.03, 0.08, 0.2), "speed": 1.3, "decor": DEEP,
	 "fish": {"hamsi": "denizanasi", "istavrit": "kalamar", "yengec": "lahos", "ucan": "orfoz"}},
	{"title": "Antalya Körfezi", "map": Vector2(0.294, 0.781), "arena": "arena_8_antalya.jpg", "arena_px": Vector2(768, 1376), "arena_rect": Rect2(-62.5, -167, 515, 1082),
		"path_px": [Vector2(195, 1290), Vector2(200, 1220), Vector2(220, 1130), Vector2(290, 1060), Vector2(420, 1010), Vector2(520, 970), Vector2(540, 900), Vector2(480, 840), Vector2(350, 800), Vector2(250, 760), Vector2(230, 690), Vector2(300, 650), Vector2(440, 620), Vector2(530, 580), Vector2(540, 510), Vector2(470, 460), Vector2(390, 420), Vector2(370, 350)],
		"spots_px": [Vector2(276, 404), Vector2(490, 391), Vector2(604, 476), Vector2(426, 552), Vector2(190, 616), Vector2(548, 672), Vector2(341, 733), Vector2(168, 820), Vector2(616, 865), Vector2(428, 916), Vector2(165, 1015), Vector2(595, 1008), Vector2(478, 1084), Vector2(332, 1116)],
		 "seabed": "tex_seabed_deep.jpg", "channel": "tex_channel_beach.jpg", "bg": Color(0.03, 0.06, 0.16), "speed": 1.35, "decor": DEEP,
	 "fish": {"hamsi": "trakonya", "istavrit": "balon", "yengec": "vatoz", "ucan": "muren"}},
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
	var row: Dictionary = CREATURES[creature_kind].get("catch", {})
	var base: int = int(row.get(tower_kind, 0)) if not row.is_empty() else int(CATCH[tower_kind].get(creature_kind, 0))
	if base <= 0:
		return 0.0
	var mult: float = LEVEL_MULT[clampi(level, 1, MAX_LEVEL) - 1]
	return clampf(float(base) * mult + float(bonus), 0.0, float(MAX_CHANCE)) / 100.0


# MARK: Kalıcı ekonomi (elmas, çanta, günlük ödül)

## Bölüm sonu elmas ödülü (yıldız sayısına göre)
const STAR_DIAMONDS := {1: 10, 2: 20, 3: 30}
const LOSS_DIAMONDS := 3
const STARTING_DIAMONDS := 100
## Oltacı kilitleri (elmas). 0 = baştan açık. Kilitli oltacı bölümlerde kurulamaz.
const TOWER_UNLOCK := {"lrf": 0, "surf": 0, "spin": 80, "jig": 120, "aji": 160, "net": 220}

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
