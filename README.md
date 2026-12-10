# Veleno (çalışma adı)

Su yüzeyinde duran, şimşek asalı bir deniz tanrısının su altı koridorlarını olta kuleleriyle koruduğu bir kule savunma oyunu. **Android** için **Godot 4** (GDScript) ile yazılıyor.

Tasarım dokümanı: https://claude.ai/artifact/6nb6Fyk2YY6jN8MXek4QQ4

## Prototip (v0.1) neleri içeriyor

- Tek harita, kıvrımlı tek koridor, dikey ekran.
- 6 dalga; 4 su canlısı: Hamsi, İstavrit, Yengeç, Uçan balık (zıplarken yalnızca Aji ve Surf yakalar).
- 5 olta kulesi: LRF, Surf, Spin, Jig, Aji. Yem mermidir; her atışta tasarım dokümanındaki tabloya göre yakalama şansı vardır (Yüksek %80, Orta %50, Düşük %20, yakalayamaz).
  - Spin'in döner kaşığı düştüğü yerdeki canlıları yavaşlatır.
  - Surf ve Jig başarılı atışta 2 "can" götürür.
- Can (20) ve altın (250 başlangıç, öldürme ödülü, dalga bonusu). Oltalar %70 iadeyle toplanabilir.
- **Şimşek asası:** butona bas, koridorda bir yere dokun. Alan hasarı + kısa sersemletme, 30 sn bekleme.
- **Yem at:** butona bas, koridorda bir yere dokun. Canlılar yem yığınında durup yer; doyma çubuğu (pembe) dolan canlı çatlar. Stok 3, her 8 sn'de 1 yenilenir.
- **3D görünüm:** eğik kamera, ışık ve gölge, sığ lagün suyu, kum koridor, kayalar ve mercanlar. Canlılar, oltacılar, tanrı ve tapınak şimdilik basit şekillerden yapılmış low-poly yer tutucular; `models/` klasörüne aynı isimle `.glb` koyunca gerçek model kullanılır (bkz. `models/README.md`).

Tüm denge sayıları `scripts/config.gd`, 3D sahne ve oyun `scripts/game.gd`, yer tutucu modeller `scripts/models.gd` dosyasında.

## Bilgisayarda (Windows) oynamak

1. https://godotengine.org/download/windows/ adresinden **Godot 4.7** (standart sürüm, .NET değil) indir. Kurulum yok; zip'i açıp `Godot_v4.7...exe` dosyasını çalıştır.
2. GitHub'da depo sayfasında **Code > Download ZIP** ile projeyi indirip bir klasöre aç (ya da `git clone`).
3. Godot açılınca **Import** de, klasördeki `project.godot` dosyasını seç.
4. Proje açılınca sağ üstteki ▶ (F5) ile oyna. Fare tıklaması dokunma gibi çalışır.

### Yeni sürümü almak

- ZIP ile indirdiysen: Godot'u kapat, eski klasörü sil (ya da yeniden adlandır), GitHub'da doğru dalı seçip **Code > Download ZIP** ile tekrar indir, aynı yere aç ve Godot'ta yeniden Import et.
- Git kullanıyorsan: klasörde `git pull` yeterli.

## Telefonda (Android) oynamak

Her değişiklikte GitHub Actions bir APK üretir (`.github/workflows/android.yml`).

1. Depoda **Actions** sekmesinde en son yeşil "Android" çalışmasını aç.
2. Sayfanın altındaki **veleno-apk** dosyasını indir ve zip'ten `veleno.apk` dosyasını çıkar.
3. APK'yı telefona at (kablo, Google Drive vb.), telefonda dosyaya dokun. "Bilinmeyen kaynaklardan yüklemeye izin ver" sorulursa izin ver.

Bu APK debug imzalıdır; yalnızca test içindir. Google Play için ileride kalıcı bir imza anahtarı ve AAB çıktısı gerekecek.

## Kontroller

- Boş `+` noktasına dokun → alttan olta seç.
- Kurulu oltaya dokun → menzili görünür, "Topla" ile sat.
- "Dalga başlat" ile sıradaki dalgayı başlat.
