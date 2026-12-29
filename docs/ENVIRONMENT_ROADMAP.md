# Coastline '94 — Çevre, Işıklandırma & Optimizasyon Yol Haritası

> Oluşturulma: 2026-12-29 · Sahibi: **Yiğit (`Sidlarb`)** · Koordinasyon: [`docs/AGENT_SYNC.md`](AGENT_SYNC.md)

## 1. Hedef Görsel Kimlik
- **Stilize 90'lar Kartpostal + Sinematik Kontrast** (*Firewatch* / *Art of Rally* / 90'lar Kodachrome):
  - **AgX** tonemap ile sıcak güneş vurguları ve serin gökyüzü gölgeleri arasında yüksek okunabilirlik.
  - Keskin güneş-gölge kontrastı, ağaçlardan yola ve araziye düşen gerçek gölgeler, canlı altın saatler.
  - 15 alt-bölgeye özel ışık/sis/renk derecelendirmesi ve gece zifiri karanlığında sıcak ışık havuzları (Hamza'nın `deep_night` ayarına tam uyumlu).

## 2. Performans & Optimizasyon Hedefi
- **Referans GPU (RTX 3050 Ti):** **120+ FPS** (`steady_fps`), hedef **`< 800` draw call**.
- **Grafik Önayarları:** `PauseMenu` içinde `Low / Medium / High` (`scripts/core/graphics_settings.gd`, ayarlar `user://coastline94_graphics.json` dosyasında — `autoloads/game_state.gd` ile çakışmaz).
- **Kırmızı çizgiler:** Şeffaf VFX/sis materyallerinde `render_priority >= 1`; uzak/dekoratif mesh'lerde `cast_shadow = SHADOW_CASTING_SETTING_OFF`; `tools/playtest_audit.gd` asla gevşetilmez.

## 3. 2 Kişilik İş Bölümü Sınırları
| Alan | Geliştirici | Birincil Dosyalar |
|---|---|---|
| **Çevre, Işık, Atmosfer & Optimizasyon** | **Yiğit (`Sidlarb`)** | `scenes/grand_tour.tscn`, `scripts/world/atmosphere_controller.gd`, `resources/shaders/*`, `scripts/world/grand_tour_*.gd`, `scripts/core/graphics_settings.gd` *(yeni)*, `scripts/ui/pause_menu.gd` *(yalnızca grafik ayarı UI bloğu)*, `tools/blender/build_env_*.py` *(yeni)* |
| **Araçlar & Mekanikler** | **Hamza (`hamzairgin`)** | `scripts/vehicle/*`, `scenes/vehicle/*`, `scripts/world/starter_garage.gd`, `autoloads/game_state.gd`, araç Blender script'leri (`build_wagon.py`, `build_engine_bay.py`, `build_touring_sedan.py`, `build_compact_4x4.py`, `build_starter_garage.py`, `build_pack12_engine_parts.py`) |

## 4. Aşamalı 6 Paket Yol Haritası

### Pack 16A — Gündüz Işıklandırma, AgX, Gölge Kaskadları & Bulut Gölgeleri *(Tamamlandı)*
- `Environment.TONE_MAPPER_AGX` + `Kodachrome` kontrast/doygunluk dengesi (`tonemap_exposure`, `tonemap_white = 6.0`).
- `SunLight`: 4-split gölge kaskadları (`SHADOW_PARALLEL_4_SPLITS`, `190m`), yumuşak `light_angular_distance` ve temiz `bias/normal_bias`.
- 9 ana ağaç `MultiMesh` türünde (`gt_tree_shadows` grubu) gerçek güneş gölgesi; çalı/ot/kaya gölgesiz kalır.
- Stilize Forward+ `SSAO` (`ssao_radius = 1.35`, `ssao_intensity = 1.45` — gece otomatik yumuşar).
- Arazi, yol ve mimari shader'larda dünya koordinatına senkronize **hareketli bulut gölgeleri** ve temizlenmiş temel temas AO'su.
- `deep_night` (`ambient_energy = 0.035`) korunur; zifiri gecede güneş gölge geçişi kapatılarak FPS kazanılır.
- Doğrulama: `passed=23 failed=0`, **`steady_fps=229.6` (başlangıç) / `183.5` (8 chunk)**, `draw_calls=1031 / 1451`, `0` hata.

### Pack 16B — Lighting V2: Sinematik Stilize Işıklandırma *(Tamamlandı)*
Araştırma temelli 5 teknik tek pakette:
1. ***Firewatch* Çok Renkli Derinlik Sisi (`firewatch_depth_fog.gdshader`):** Ekran derinliğini 3 duraklı renk rampasına (`near → mid → far`) + güneş saçılımına bağlayan post-process atmosfer derinliği.
2. **Prosedürel 3D Kodachrome LUT (`color_script_lut.gd`):** `16×16×16` `ImageTexture3D` split-toning (serin gölgeler, canlı orta tonlar, sıcak altın vurgular; zifiri siyahı kaldırmaz).
3. **Forward+ Volumetric Fog God Rays:** `volumetric_fog_enabled = true` (`temporal_reprojection`, düşük `sky_affect = 0.0`), `SunLight.light_volumetric_fog_energy`.
4. **SSIL Renk Sekmesi:** Dinamik chunk akışıyla %100 uyumlu Screen-Space Indirect Lighting (`ssil_enabled = true`, gece otomatik yumuşar).
5. ***Breath of the Wild* Ağaç/Çalı Shader'ı (`coastline_foliage.gdshader`):** Küresel normal yumuşatma, güneş arkadan vurduğunda yaprak ışıldaması (`backlight`), Fresnel rim ve senkronize bulut gölgeleri.
- **15 Alt-Bölge & 6 Biyom Color Script:** `atmosphere_controller.gd` içinde yumuşak geçişli ışık/sis/gökyüzü/sekme paleti + gece yanan sıcak kasaba pencereleri (`set_night_window_factor()`).
- Doğrulama: `passed=23 failed=0`, **`steady_fps=205.6` (başlangıç) / `169.6` (8 chunk)**, `draw_calls=1032 / 1454`, `0` hata.

### Pack 16B+ — Hibrit `Sky3D` + Lighting V2 Entegrasyonu *(Tamamlandı)*
- Deneysel testte `SunshineClouds2` (D3D12 `0x8007000e` hatası, Vulkan `85.9 FPS`, 27 RID sızıntısı) elendi; **`Sky3D`** (`addons/sky_3d/shaders/SkyMaterial.gdshader`, `0` hata, sıfır sızıntı) doğrudan `main` dalına hibrit olarak bağlandı.
- `scenes/grand_tour.tscn`: `SkyMaterial.gdshader` (çeyrek çözünürlük 3D kümülüs, sirüs, gerçek Ay dokusu ve Samanyolu) + gölgesiz `MoonLight` (`LIGHT1_DIRECTION`, 0 ek gölge draw call).
- `atmosphere_controller.gd`: Gerçek 24 saatlik güneş yayı (`LIGHT0_DIRECTION` gece ufuk altına iner), `dusk_cloud_dim` ile pürüzsüz alacakaranlık/gece bulut sönümlemesi ve 15 alt-bölge Color Script senkronizasyonu.
- Doğrulama (`Godot 4.8-stable D3D12`, `--disable-vsync`): `passed=23 failed=0`, **`steady_fps=235.5` (başlangıç) / `182.0` (8 chunk)**, `draw_calls=1032 / 1454`, `0` hata/uyarı.

### Pack 16C — Yaşayan Doğa & Zengin Çevre Detayı
- Ağaç, ot ve kıyı sazlığı için hafif vertex rüzgar salınımı.
- Gökyüzünde kuş/martı sürüleri (özellikle Ege kıyısı & lagün).
- Biyoma özel atmosfer partikülleri: Alplerde kar, Kanyonda sıcak toz, ormanda/baharda polen.
- Dik yamaçlarda kaya yüzeyi shader geçişi ve yol-arazi kenar yumuşatmasının zenginleştirilmesi.
- Kasaba/iskele canlılığı: rüzgarda sallanan çamaşır/tente/bayraklar ve kıyı detayları.

### Pack 17A — Optimizasyon & `Low / Medium / High` Grafik Önayarları
- `scripts/core/graphics_settings.gd` + `PauseMenu` grafik ayar bölümü (`Low / Medium / High`, `user://coastline94_graphics.json`).
- Gölge çözünürlüğü, `SSAO`, ağaç gölge grubu (`gt_tree_shadows`), görüş mesafesi (`visibility_range`), ayna güncelleme ve partikül yoğunluğu kontrolü.
- Draw-call birleştirme (hedef `< 800`), `dusk_lights` mesafe culling/sönümlendirme, chunk streaming akıcılık iyileştirmesi.

### Pack 17B — Blender Çevre Asset Seti 1 (Yüksek Tekrarlı Temel Parçalar)
- Biyoma özel low-poly kaya/uçurum blokları (Ege kireçtaşı, Kanyon kumtaşı, Alpler graniti).
- Tekrarlı yol mobilyaları: retro sokak lambası, elektrik direği, tabela çeşitleri, taş duvar ve ahşap çit parçaları (`tools/blender/build_env_*.py`).

### Pack 18 — Blender Çevre Asset Seti 2 (Bölgesel Mimari & İmza Yapılar)
- Ege köy evleri ve çay bahçesi pergolaları, Twin Peaks ahşap kulübeleri.
- Tekil imza yapılar: şapel, yel değirmeni, terk edilmiş çöl benzinliği, iskele, Roma su kemeri ve dağ barajı cilası.

### Gerçek Yol Şekli İçe Aktarıcı & Safranbolu - Bartın (D755) *(Tamamlandı)*
- **`tools/import_real_road.py`:** Sadece Python stdlib kullanan yeniden kullanılabilir gerçek yol dönüştürücüsü (`--osrm` + Open-Meteo Copernicus DEM veya `--gpx`). `6.0 m` düzgün aralıklı, eğim sınırlı (`<= 7.1°`) ve `reached_floor` (`2.5 m` kara içi taban) korumalı Godot polyline JSON üretir.
- **`data/routes/safranbolu_bartin_d755.json`:** Gerçek Safranbolu → Ahmetusta Geçidi (1,030 m) → Ovacuma → Doğal Ağaç Tüneli → Abdipaşa → Bartın (`D755`) hattı (`real_km=98.7`, `game_km=28.44`, `79` chunk, `4741` nokta, `ele=[14.2..1287.1]m`, `y=[0.00..93.55]m`, `max_gap=0.0000m`, `max_slope=6.54°`).
- **360° Arazi & Gerçek Yol Desteği (`grand_tour_rules.gd` + `grand_tour_world.gd`):**
  - `2D (X, Z)` uzamsal hash grid (`GRID_BUCKET_SIZE = 48.0`, `_xz_buckets`, `_fork_xz_buckets`, `±4` + dış köşe `±6` yedek tarama).
  - Gerçek yollar için `80m × 80m` dünya uzayı referans sayımlı arazi karo önbelleği (`RealTerrainTiles`, `REAL_TERRAIN_TILE_CELLS = 8`) — Doğu-Batı / saç tokası kıvrımlarında sıfır boşluk, sıfır Z-fighting.
  - Kara içi rota koruması (`_prev_sea_open = 0.0`, `target_sea = 0.0`, başlangıç/bitiş biyomları `autumn_orchard`).
  - `safranbolu_tree_tunnel` alt-bölgesinde karşılıklı eğimli ağaç tüneli kemeri (`7.8 m` aralık, `0` ek draw call) + 8 alt-bölgeye özel Color Script / volumetric god rays.
  - `PauseMenu`: `Safranbolu - Bartin Tree Tunnel (Real D755)` butonu + dinamik sefer başlık/toast.
- Doğrulama (`Godot 4.8-stable D3D12`): `verify_safranbolu_road.gd` 6/6 ekran görüntüsü onaylı (**`tree_tunnel steady_fps=120.9`**, `draw_calls=962`), `--audit=grand_tour` **`passed=23 failed=0`** (**`steady_fps=140.9 / 144.7`**, `draw_calls=1032 / 1451`, `0` hata).

## 5. Gelecek Deneme / Ar-Ge Notları
- **Eklenti Değerlendirmeleri:** `Sky3D` hibrit olarak entegre edildi; `SunshineClouds2` D3D12 compute hatası nedeniyle elendi.
- **Yol Süsü & Altyapı Cilası (Kullanıcı Notu):** Yollara ekstra **tabelalar ve yol ışıkları** eklenmesi ilerleyen bir adıma bırakıldı.
- **Diğer Gerçek Rotalar:** `py tools/import_real_road.py --name "..." --gpx route.gpx --out data/routes/yeni_rota.json` veya `--osrm "lon1,lat1;lon2,lat2"` ile yeni etaplar eklenebilir.
