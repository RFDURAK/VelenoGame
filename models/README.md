# Görseller (sadece Stitch)

Oyundaki bütün karakter, nesne, zemin, efekt ve ikon görselleri Stitch'ten gelir. Kodla çizilen görsel yoktur.

- `models/*.png`: sahnedeki karakterler ve nesneler. Her biri kameraya dönük bir kart olarak gösterilir (2.5D).
  - Karakterler: `god`, `temple`, `hamsi`, `istavrit`, `ucan`, `yengec`, `tower_lrf/surf/spin/jig/aji`, `pillar`
  - Sahne: `env_gate`, `env_rock_1..3`, `env_coral_1..3`, `env_seaweed_1..2`, `env_starfish`, `env_shell`
  - Efektler: `fx_bait_ball`, `fx_bait_pile`, `fx_build_spot`, `fx_lightning`, `fx_splash`, `fx_whirlpool` (`fx_catch_net` henüz kullanılmıyor)
- `models/tex_*.jpg`: zemin dokuları (deniz tabanı, kumlu yol, su yüzeyi)
- `art/icons/*.png`: arayüz ikonları ve tanrının emoji yüzleri

Kurallar:

- Resimler Stitch sayfalarından kesilir ve gri arka planı silinir. Bir resmi değiştirmek için aynı isimle yenisini koymak yeterli.
- Balık resimleri sola bakmalı. Oyun gittikleri yöne göre aynalar.
- Olta resimleri kendi taş sütunuyla gelir. Olta kurulunca o noktadaki boş sütun gizlenir.
- Boyutlar `scripts/models.gd` içindeki `SPRITE_SIZE` ile ayarlanır.
