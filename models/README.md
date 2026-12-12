# Görseller (sadece Stitch)

Oyundaki bütün karakter, nesne, zemin, efekt ve ikon görselleri Stitch'ten gelir. Kodla çizilen görsel yoktur.

- `models/*.png`: sahnedeki karakterler ve nesneler. Her biri kameraya dönük bir kart olarak gösterilir (2.5D).
  - Karakterler: `god`, `temple`, `hamsi`, `istavrit`, `ucan`, `yengec`, `pillar`
  - Oltacılar: `fisher_TÜR_idle` (bekler) ve `fisher_TÜR_cast` (atar); TÜR = lrf, surf, spin, jig, aji, net. Resimler sağa bakar.
  - Bölüm süsleri: `env_harbor_*`, `env_rocky_*`, `env_deep_*` (hangi bölümde ne çıkacağı `scripts/config.gd` içindeki `LEVELS`)
  - Sahne: `env_gate`, `env_rock_1..3`, `env_coral_1..3`, `env_seaweed_1..2`, `env_starfish`, `env_shell`
  - Efektler: `fx_bait_ball`, `fx_bait_pile`, `fx_build_spot`, `fx_lightning`, `fx_splash`, `fx_whirlpool` (`fx_catch_net` henüz kullanılmıyor)
- `models/tex_*.jpg`: zemin dokuları. Her bölüm için `tex_seabed_*` (deniz tabanı) ve `tex_channel_*` (balıkların yüzdüğü su kanalı), ayrıca su yüzeyi
- `art/icons/*.png`: arayüz ikonları ve tanrının emoji yüzleri

Kurallar:

- Resimler Stitch sayfalarından kesilir ve gri arka planı silinir. Bir resmi değiştirmek için aynı isimle yenisini koymak yeterli.
- Balık resimleri sola bakmalı. Oyun gittikleri yöne göre aynalar.
- Boyutlar `scripts/models.gd` içindeki `SPRITE_SIZE` ile ayarlanır.
