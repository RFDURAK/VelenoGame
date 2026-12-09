# Veleno (çalışma adı)

Su yüzeyinde duran, şimşek asalı bir deniz tanrısının su altı koridorlarını olta kuleleriyle koruduğu bir kule savunma oyunu. iOS için Swift + SpriteKit ile yazılıyor.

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
- Görseller placeholder (basit şekiller ve emoji).

Tüm denge sayıları `VelenoGame/GameConfig.swift` dosyasında.

## Nasıl çalıştırılır

iOS uygulamaları yalnızca macOS'taki Xcode ile derlenip simülatörde ya da iPhone'da çalıştırılabilir.

1. Mac'te App Store'dan **Xcode 16** veya üstünü kur.
2. Depoyu klonla ve `VelenoGame.xcodeproj` dosyasını aç.
3. Üstteki cihaz menüsünden bir iPhone simülatörü seç ve ▶ (Cmd+R) ile çalıştır.
4. Kendi iPhone'unda denemek için: iPhone'u kabloyla bağla, Xcode > Settings > Accounts'tan Apple ID ile giriş yap, hedefin *Signing & Capabilities* sekmesinde Team olarak kendi hesabını seç. Ücretsiz Apple ID ile 7 gün geçerli kurulum yapılabilir; 99$'lık geliştirici hesabı TestFlight için gerekir.

Mac yoksa: kiralık bulut Mac (ör. MacinCloud) kullanılabilir. Her push'ta GitHub Actions kodu bir macOS sunucusunda derler (`.github/workflows/ios-build.yml`), böylece en azından kodun derlendiği her zaman kontrol edilir.

## Kontroller

- Boş `+` noktasına dokun → alttan olta seç.
- Kurulu oltaya dokun → menzili görünür, "Topla" ile sat.
- ▶ Dalga ile sıradaki dalgayı başlat.
