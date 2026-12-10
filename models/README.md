# 3D modeller

Oyun her varlık için önce bu klasörde aynı isimli bir `.glb` dosyası arar. Bulursa onu kullanır, bulamazsa kodda basit şekillerden yapılmış yer tutucu modeli gösterir. Yani bir modeli değiştirmek için dosyayı buraya doğru isimle koymak yeterli; kod değişmez.

| Dosya | Ne | Boyut (yaklaşık) |
|---|---|---|
| `hamsi.glb` | Hamsi | 0.3 birim boy |
| `istavrit.glb` | İstavrit | 0.4 birim |
| `yengec.glb` | Yengeç | 0.7 birim genişlik |
| `ucan.glb` | Uçan balık | 0.45 birim |
| `tower_lrf.glb`, `tower_surf.glb`, `tower_spin.glb`, `tower_jig.glb`, `tower_aji.glb` | Oltacılar (sütunun üstünde duran figür + olta) | 1 birim boy |
| `pillar.glb` | Oltacının durduğu kaya sütun | 1.15 birim yükseklik, 1 birim çap |
| `god.glb` | Deniz tanrısı | 2.5 birim boy |
| `temple.glb` | Tanrının durduğu tapınak | 4-5 birim çap, 1.5 birim yükseklik |
| `gate.glb` | Koridor sonundaki geçit | 2 birim genişlik |
| `rock.glb`, `coral.glb` | Süs kayası ve mercan | 0.5 birim |

Kurallar:

- 1 birim ≈ bir koridor genişliği. Modelin tabanı y=0'da olmalı.
- Canlılar ve oltacılar **-Z yönüne** (Godot'nun "ileri" yönü) bakmalı; oyun onları gittikleri ya da attıkları yöne çevirir.
- Oltacı modelinde olta ucunu `RodTip` adlı boş bir düğümle işaretlersen misina oradan çıkar. Yoksa varsayılan bir nokta kullanılır.
- Tanrı modelinde asa ucunu `StaffTip` ile işaretlersen şimşek oradan çıkar.
- Dosyayı Godot editörü açıkken bu klasöre sürükle; Godot onu otomatik içe aktarır.

## Ücretsiz model kaynakları (ticari kullanım serbest, CC0)

- Kenney: https://kenney.nl/assets (3D kategorisi)
- Quaternius: https://quaternius.com
- Poly Pizza: https://poly.pizza (her modelin lisansını ayrıca kontrol et)

Indirdiğin modelin lisansını bir satırla bu dosyanın altına not et.
