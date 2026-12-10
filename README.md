# Veleno (çalışma adı)

Su yüzeyinde duran, şimşek asalı bir deniz tanrısının su altı koridorlarını olta kuleleriyle koruduğu bir kule savunma oyunu. **Android** için **Godot 4** (GDScript) ile yazılıyor.

Tasarım dokümanı: https://claude.ai/artifact/6nb6Fyk2YY6jN8MXek4QQ4

## Prototip (v0.2) neleri içeriyor

- **Sempatik arayüz (v0.3):** Kalın kenarlı, basınca esneyen oyuncak düğmeler; kodla çizilen ikonlar (`scripts/ui_icon.gd`); alt sekme çubuğu (Mağaza, Ana sayfa, Çanta); menüde kamera tanrıya yaklaşır; açılan kartlar zıplayarak gelir; yakalanan her canlıdan altın sayaca uçar; günlük ödülde elmaslar uçar; oyun sonunda yıldızlar tek tek çıkar.
- **Tepkiler ve animasyon (v0.3):** Oyunda sol alttaki baloncuk düğmesiyle tepki (Harika!, Hahaha!, Grr!, Vay!) gönderilir, tanrı konuşma balonuyla söyler. Tanrı geçide biri girince kızar, dalga bitince sevinir; oltacılar atışta savurur, yakalayınca zıplar ve bazen konuşur; canlılar doğarken belirir, yüzerken esner, yemden kaçınca sıçrar, yakalanınca döner.
- **Ana menü:** Oyna, Günlük ödül, Mağaza, Çanta, Ses aç/kapa. İlerleme telefonda kaydedilir (`user://save.json`).
- **Yakalama ihtimali:** Canlıların canı yok. Her olta belirli canlıları tutar ve her atışta rastgele bir yakalama ihtimali vardır (örn. LRF hamsi %40, Surf yengeç %50). Bir canlı birden fazla oltada tutulabilir. Olta seçiliyken her canlının ihtimali ekranda yazar. Tablo: `scripts/config.gd` içindeki `CATCH`.
- **Sahte yemler (kalıcı):** Mağazadan elmasla alınır, çantada kalır, her turda kendi oltasının ihtimalini artırır (örn. Surf rapala: Surf %50 -> %60).
- **Canlı yemler (tek tur):** Mağazadan alınır, tur başında seçilir, o tur ilgili oltalara ek ihtimal verir ve harcanır.
- **Günlük ödül:** 7 günlük seri; elmas ve canlı yem verir. Bir gün atlanırsa seri baştan başlar.
- **Elmas:** Kazanınca yıldız sayısına göre 10/20/30, kaybedince 3 elmas.
- Tek harita, 6 dalga; 4 su canlısı: Hamsi, İstavrit, Yengeç, Uçan balık. 5 olta: LRF, Surf, Spin, Jig, Aji.
- **Girdap (üç çatallı asa):** butona bas, koridorda bir yere dokun; alandaki canlılar girdaba çekilip yakalanır, 30 sn bekleme.
- **Yem at:** canlılar yem yığınında durup yer; doyma çubuğu dolan canlı çatlar. Stok 3, her 8 sn'de 1 yenilenir.
- **Görünüm:** 3D eğik kamera, çizgi film tarzı (toon) gölgelendirme ve dış hatlar, detaylı yer tutucu modeller, parçacık efektleri (su sıçraması, yakalama, şimşek, kabarcıklar), sallanan yosunlar.
- **Sesler:** Atış, suya düşme, yakalama, kaçırma, şimşek, para, dalga, kazanma/kaybetme efektleri, deniz ambiyansı ve basit müzik. Hepsi kodla üretiliyor; `sounds/<isim>.wav` veya `.ogg` koyunca gerçek ses kullanılır (isimler `scripts/audio.gd` içinde).
- Modeller: `models/` klasörüne aynı isimle `.glb` koyunca gerçek model kullanılır (bkz. `models/README.md`).

Tüm denge sayıları ve mağaza fiyatları `scripts/config.gd`, oyun ve menüler `scripts/game.gd`, kayıt `scripts/profile.gd`, sesler `scripts/audio.gd`, yer tutucu modeller `scripts/models.gd` dosyasında.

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
