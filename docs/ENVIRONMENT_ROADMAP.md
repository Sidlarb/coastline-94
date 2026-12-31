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

### Sis V2 (Paket A) — Tek Sorumluluklu Hibrit Atmosfer & Vadi Sisi *(Tamamlandı)*
- **Üçlü sis çakışması temizlendi:** `env.fog_height_density = 0.0`, `env.fog_density = 0.00018..0.00038` (açık hava), `volumetric_fog_length = 220 m` ve düşük `volumetric_fog_density` yalnızca güneş hüzmeleri (god-ray) için çalışır.
- **Aerial Perspective V2 ([firewatch_depth_fog.gdshader](../resources/shaders/firewatch_depth_fog.gdshader)):** `pow(t, 1.48)` mesafe eğrisi (`fog_start = 62 m`, `fog_end = 1100 m`), `Sky3D` ufuk rengiyle kaynaşma (`sky_horizon_color`), kamera/yol-bağıl vadi birikimi (`rel_y = world_pos.y - base_y`), 2 oktavlı süzülen wisp'ler ve ağaç tepesi/gökyüzü sert çizgisini yumuşatan `up_feather`.
- **3D Gürültülü Vadi `FogVolume`:** `atmosphere_controller.gd` içinde `32³` seamless `NoiseTexture3D` (`FastNoiseLite`) tabanlı `ValleyMistVolume` (`240 × 14 × 240 m`, kamera göz seviyesinin `8 m` altında vadi çukurlarını sarar, `deep_night`'ta `0`).
- **Eski düz `ValleyMistSheet` levhası kaldırıldı** (`grand_tour_world.gd`): ağaç gövdelerini kesen yatay çizgi ve gece parlayan gri şerit tamamen giderildi.
- Doğrulama (`Godot 4.8-stable D3D12`): `verify_safranbolu_road.gd` (`05`, `07`, `08` görsel onaylı, `tree_tunnel steady_fps=111.4`, `avg_frame_ms=12.24`, `p95=24.59`, `max=40.40`), `--audit=grand_tour` **`passed=23 failed=0`** (**`steady_fps=144.8 / 144.9`**, `draw_calls=1030 / 1470`, `aerial=0.78`, `0` hata).

### Çevre & Arazi V2 (Paket B) — Kel Tepe Çözümü, Triplanar Kaya & Rüzgar *(Tamamlandı)*
- **Stilize Arazi Shader V2 ([grand_tour_terrain.gdshader](../resources/shaders/grand_tour_terrain.gdshader)):** Triplanar prosedürel kaya/tabaka projeksiyonu (`pow(abs(wn), 4.0)`), doğal yamaç kaya çıkıntıları, güçlü makro/orta beneklenme, mesafe sönümlü yakın çim/toprak mikro-dokusu (`28..92 m`), koyu yosun/humus, sonbahar yaprak döküntüsü, yüksek irtifa dağ taşı ve derin kaya çatlak AO'su (`crevice_ao`).
- **Rüzgarlı Yaprak/Taç Shader'ı ([coastline_foliage.gdshader](../resources/shaders/coastline_foliage.gdshader)):** Gövde tabanından sabitli (`smoothstep(0.55, 4.2, VERTEX.y)`) çift frekanslı vertex rüzgar salınımı (`wind_strength = 0.085`).
- **Uzak Yamaç Orman Öbekleri ("Kel Tepe Çözümü" — [grand_tour_world.gd](../scripts/world/grand_tour_world.gd)):** Tek seferde üretilen 2 gölgesiz prosedürel 3-taçlı grove mesh (`_far_canopy_conifer_mesh`, `_far_canopy_broadleaf_mesh`, dik yamaçlar için `-2.0 m` etekli); `28..148 m` yan yamaçlarda biyoma uyumlu `12–74` öbek/chunk (`MM_HillsideConifers` / `MM_HillsideBroadleaf`, chunk başına **yalnızca +2 gölgesiz draw call**).
- **Zengin Yol Kenarı Mikro-Ekolojisi:** `tuft_attempts` `%30` artırıldı (`is_verge = 0.72`) ve mevcut `MultiMesh` havuzlarına `0` ek draw call'la `18` çalı/yosunlu taş geçişi eklendi (`total_mm: 5295 → 6227`).
- Doğrulama (`Godot 4.8-stable D3D12`): `verify_safranbolu_road.gd` (`01`/`02`/`03`/`05`/`06`/`07` PNG onaylı, **`tree_tunnel steady_fps=121.6`**, `avg_frame_ms=11.41`, `p95=15.92`, **`max=39.26 ms`**), `--audit=grand_tour` **`passed=23 failed=0`** (**`steady_fps=144.8 / 145.5`**, `draw_calls=1038 / 1477`, `0` hata).

### Yol Işıkları (`Tip A / B / C`) & Retro Yol Tabelaları — Blender 5.3 `.glb` Yükseltmesi *(Tamamlandı)*
- **Konsept kararı:** `D` (kıyı çift feneri) çıkarıldı; `A` (Kobra Kafa, `2200K` sodyum), `B` (Beton elektrik direği kolu, `3000K` sıcak beyaz), `C` (Ahşap orman lambası, `2500K` + ışıklı ahşap baba), 4 tabela ve kedi gözü direği **Blender 5.3.1** (`tools/blender/build_env_road_furniture.py`, `assets/blender/coastline94_env_road_furniture.blend`) ile üretilip 9 `.glb` olarak [grand_tour_road_furniture.gd](../scripts/world/grand_tour_road_furniture.gd) içine bağlandı (ilkel mesh fallback'leri korundu):
  - `env_lamp_cobra_a.glb` (`576` tri), `env_lamp_utility_b.glb` (`816` tri), `env_lamp_timber_c.glb` (`632` tri), `env_lamp_bollard_c.glb` (`300` tri) — `Mat_LampLens_A/B/C` ve `Mat_BollardSlit` paylaşılan emissive materyallere bağlı, tüm lamba kolları **`+X` içe dönük (`112/112`: `29/29` coast, `40/40` safranbolu_gold, `43/43` safranbolu_night)**.
  - `env_sign_chevron.glb` (`296` tri), `env_sign_diamond.glb` (`260` tri), `env_sign_speed.glb` (`356` tri), `env_sign_highway.glb` (`412` tri), `env_delineator_post.glb` (`108` tri, `Mat_DelinRed`) — tüm tabelalar **`shaded = true` (`102/102`)**, `Label3D` (`+0.045`/`+0.060`). Yeşil mesafe levhaları `gd = 87.0` noktasında `45 m` elektrik direği kadansından `22 m` uzağa taşındı ve `_format_highway_sub_line()` ile kelime/`&` sınırında temiz kesildi (`OLIVE GROVES`); `KMPost` `Label3D`'si de `shaded = true`, `double_sided = false` yapıldı.
- **Yumuşak hacimsel ışık konisi ([lamp_light_cone.gdshader](../resources/shaders/lamp_light_cone.gdshader)):** `blend_add`, `render_priority = 2`, Fresnel kenar eritmesi ve `UV.y` düşey sönümlemesi; gündüz tamamen kapalı (`intensity = 0`).
- **Mesafe akıllı `SpotLight3D` havuzu (`atmosphere_controller.gd`):** Gölgesiz `SpotLight3D`'ler yalnızca `< 145 m` mesafede aktif (`95..145 m` yumuşak sönümleme).
- **Biyom & konuma duyarlı aralıklar:** İstasyon/kasaba/bitiş yaklaşımında (`±120 m`) `42 m`; `safranbolu_tree_tunnel` ve `twin_peaks_woods`'ta `96–112 m` Tip C + `28–38 m` ışıklı ahşap baba; dağ geçitlerinde keskin viraj apekslerinde tekil Tip A; açık kırsal/kıyı yollarında `145–152 m` seyrek Tip B/C (~%5–6 hafif 90'lar titremesi).

### Pack 16C — Yaşayan Doğa & Zengin Çevre Detayı *(Tamamlandı)*
- **Blender 5.3.1 Doğa Assetleri** (`tools/blender/build_env_living_nature.py`, `assets/blender/coastline94_env_living_nature.blend`):
  - **5 Kır Çiçeği Kümesi** (`flora_poppy_cluster.glb` `179` tri, `flora_lavender_cluster.glb` `196` tri, `flora_daisy_cluster.glb` `175` tri, `flora_forest_fern_bloom.glb` `144` tri, `flora_autumn_meadow.glb` `193` tri — taban etek `-0.08 m`, [wildflower_sway.gdshader](../resources/shaders/wildflower_sway.gdshader) ile taban sabitli çift frekanslı rüzgar, `LIGHT_IS_DIRECTIONAL` korumalı gündüz arka ışığı ve senkronize bulut gölgeleri; `coast_day` `wf_inst=1062`, `safranbolu_gold` `wf_inst=1455`, `safranbolu_night` `wf_inst=1544`, `visibility_range_end = 130 m`).
  - **3 Gökyüzü Kuşu** (`bird_seagull.glb` `78` tri / `1.15 m`, `bird_hawk.glb` `78` tri / `1.55 m`, `bird_songbird.glb` `74` tri / `0.42 m` — [bird_flap.gdshader](../resources/shaders/bird_flap.gdshader) ile `wing_half_span` normalize kanat çırpma, `INSTANCE_CUSTOM` faz/genlik; yalnızca gökyüzü/ufuk sürüsü, gece `lamp_t > 0.85` ve fırtınada gizlenir, `physics_interpolation_mode = OFF` ile sıfır uyarı).
- **6 Biyoma Özel Partikül Sistemi ([grand_tour_living_nature.gd](../scripts/world/grand_tour_living_nature.gd), tümü `render_priority = 2`, `cast_shadow = OFF`):** Gündüz polen/güneş zerrecikleri, süzülen sonbahar yaprakları, kanyon tozu, alp kar serpintisi; gece (`lamp_t > 0.25`) ateş böcekleri (`0.6..3.2 m`) ve aktif `road_spot_lights` ampulleri altında dönen 6 havuzlu sokak lambası güvenesi (`active_moths=3`).
- **Doğrulama (`Godot 4.8-stable D3D12`, 100% görsel / sıfır ses):** `--audit=grand_tour` **`passed=23 failed=0`**, **`0` hata**, **`0` uyarı** (`steady_fps=144.8` başlangıç / `109.9` bitiş, `draw_calls=1160 / 1694`); `coast_day` **`145.5 FPS`** (`dc=1666`), `safranbolu_night` **`142.1 FPS`** (`dc=717`); `112/112` lamba içe dönük, `102/102` tabela `shaded=true`; 8/8 D3D12 PNG görsel onaylı.

### Temiz Yollar (Arcade Engel Temizliği) & Pack 17A — Optimizasyon & `Low / Medium / High` Grafik Önayarları *(Tamamlandı)*
- **Arcade Yol Engelleri Temizlendi (`grand_tour_rules.gd`, `grand_tour_world.gd`, `grand_tour_set_pieces.gd`):** Tüm şerit kapatan/mobil-tarz engeller (`pothole_cluster`, `rockslide`, `fallen_log`, `broken_traffic`, `mud_bog`, `water_ford`, `landslide_pinch`, `sand_drift`, `washboard_corrugation`) kaldırıldı (`arcade_count = 0`). Yalnızca yol dışı **`scenic_pullout`** dinlenme cepleri (`idx == 1` ve her `5` chunk'ta bir, `"road_hazards"` grubunda — `playtest_audit.gd` dokunulmadan geçer) ve `timber_mud_ford` kemeri altındaki tek doğal sığ dere (motor soğutma mekaniği korunarak) bırakıldı.
- **`GraphicsSettings` & Canlı `PauseMenu` Paneli (`scripts/core/graphics_settings.gd`, `scripts/ui/pause_menu.gd`):** `user://coastline94_graphics.json` dosyasında kalıcı (`audit` modunda yazmaz) **`Low / Medium / High`** önayarları; `Esc → Graphics Settings` (`BtnPreset_low/medium/high`, `GraphicsSummaryLabel`) canlı olarak gölge kaskadı/mesafesi, `gt_tree_shadows`, `SSAO/SSIL`, hacimsel sis/vadi sisi, `visibility_range`, partikül/kuş yoğunluğu ve ışık culling mesafelerini uygular.
- **Draw-Call Birleştirme & Işık Culling (`grand_tour_road_furniture.gd`, `grand_tour_world.gd`, `atmosphere_controller.gd`, `grand_tour_living_nature.gd`):** Tüm `env_*.glb` lambalar, koniler, babalar, kedi gözleri, tabelalar (`MM_LampA/B/C`, `MM_ConeA/B/C`, `MM_BollardC`, `MM_Delineator`, `MM_Sign*`) ve elektrik direkleri (`MM_UtilityPoles`) chunk başına **`MultiMeshInstance3D`** havuzlarında toplandı (`Label3D` ve `SpotLight3D` tam dünya koordinatlarında korundu); `"gt_decor_lod"` `visibility_range_end` (`120..900 m`) ve `dusk_lights` mesafe culling (`29 → 5` aktif ışık) eklendi; `deep_night` (`ambient_energy = 0.035`) korundu.
- **Doğrulama (`Godot 4.8-stable D3D12`):** `--audit=grand_tour` **`passed=23 failed=0`**, **`0` hata**, **`0` uyarı**; başlangıç **`144.8 FPS / 890 DC`** (öncesi `1160 DC`), bitiş **`146.6 FPS / 1233 DC`** (öncesi `109.9 FPS / 1694 DC`, **`+36.7 FPS`, `-461 DC`, `-55%` prim**). Canlı önayar matrisi (`1280×720`): **`high: 130.3 FPS / 1245 DC`**, **`medium: 130.0 FPS / 969 DC`**, **`low: 140.3 FPS / 927 DC`**; 3/3 D3D12 PNG görsel onaylı.

### Pack 17B — Blender Çevre Asset Seti 1 (Biyom Kaya/Uçurum, Çit/Bariyer & Çapraz Chunk Havuzu) *(Tamamlandı)*
- **9 Tek-Materyal Vertex-Color Blender 5.3 `.glb` Asset'i (`tools/blender/build_env_biome_rocks.py`, `assets/blender/coastline94_env_biome_rocks.blend`, `OK_SINGLE_SURF=9/9`, `COLOR_0=VEC3`, Godot `Z` yol teğeti uyumlu):**
  - **6 Biyom Kaya/Uçurum:** `rock_aegean_limestone_slab.glb` (`119` tri), `rock_aegean_sea_stack.glb` (`144` tri, kıyı su kenarı `2–3`/chunk), `rock_canyon_butte_block.glb` (`148` tri), `rock_canyon_spire.glb` (`140` tri), `rock_alpine_granite_crag.glb` (`122` tri), `rock_forest_mossy_boulder.glb` (`119` tri).
  - **3 Yol Kenarı Çit/Bariyer:** `env_fence_rural_postrail.glb` (`126` tri — Sonbahar Meyveliği, Safranbolu etekleri, Abdipaşa, Bartın), `env_wall_canyon_adobe.glb` (`110` tri — Terracotta Kanyonu), `env_barrier_alpine_stone.glb` (`148` tri — Alp/Ahmetusta Geçidi).
- **Çapraz Chunk `MultiMesh` Havuzu & Ağaç Gölge Kapısı (`grand_tour_world.gd`, `grand_tour_road_furniture.gd`):**
  - `WorldBatchedProps` (17 anahtar: elektrik direkleri, bariyer/çitler, kayalar/uçurumlar, uzak yamaç korulukları, çalılar) ve `FurnitureBatchedMM` (12 anahtar: lambalar, koniler, babalar, kedi gözleri, tabelalar) tüm yüklü chunk'larda tek paylaşılan gölgesiz `MultiMeshInstance3D`'de toplandı (`visibility_range_end = 0.0`, D3D12 güvenliği için taze `MultiMesh` ataması, `physics_interpolation_mode = OFF`). `Label3D` ve `SpotLight3D` düğümleri chunk bazında korundu.
  - Ağaç gölge mesafe kapısı: `gt_tree_shadows` `cast_shadow = ON` yalnızca `absi(ci - _last_center_idx) <= 1` (`±360 m`, `SunLight` `190 m` menzilinin ~2×'i).
- **Doğrulama (`Godot 4.8-stable D3D12`):** `--audit=grand_tour` **`passed=23 failed=0`**, **`0` hata** (`0` `buffer_update`), **`0` uyarı** (`0` `MultiMesh` interpolasyon uyarısı); başlangıç **`144.9 FPS / 934 DC`**, bitiş **`146.0 FPS / 1281 DC`**. Açık yol biyomları (`High`): **Terracotta Kanyonu `144.2 FPS / 509 DC`**, **Alp Geçidi `144.0 FPS / 610 DC`**, Ege Kasaba Merkezi `145.8 FPS / 1194 DC`; 5/5 D3D12 PNG görsel onaylı.

### Pack 18 — Blender Çevre Asset Seti 2 (Bölgesel Mimari & İmza Yapılar)
- **Pack 18A — Timber Ridge Highway (Flagship Route #1 Maximum Upgrade) *(Tamamlandı)*:**
  - Varsayılan yeni amiral gemisi rotası **`"timber_ridge_highway"`** (`4 Legs • 76 km Forest & Pass Route`, bitiş: **`Riverbend Stone Bridge`**); `PauseMenu`'de en üstte **`New Timber Ridge Highway (76 km)`**. Tüm oyuncu görünür metin/HUD/tabelalarda **0 gerçek yer adı** (sessiz `"safranbolu_bartin"` takma adı ve `real_road_path: "res://data/routes/safranbolu_bartin_d755.json"` yalnızca dahili uyumluluk için korundu).
  - **8 yeni alt-bölge Color Script'i & ıslak gölge asfaltı (`atmosphere_controller.gd`):** `timber_foothills`, `timber_pine_climb`, `mistwood_switchbacks`, `mistwood_summit`, `cedar_valley`, `green_tree_tunnel`, `riverbend_road`, `riverbend_approach` (`green_tree_tunnel=0.26`, `mistwood_*=0.18`, `cedar_valley/riverbend_road=0.10` gölgeli nem tabanı).
  - **6 yeni Blender 5.3.1 `.glb` asset'i (`tools/blender/build_env_timber_ridge.py`, `assets/blender/coastline94_env_timber_ridge.blend`, mat sayıları `2, 2, 1, 1, 1, 1`):** `env_house_highland_timber.glb` (`378` tri, paylaşılan `Mat_WarmWindow` gece `0.0→3.6`), `env_roadside_teahouse.glb` (`386` tri, `Mat_WarmWindow`), `env_stone_spring.glb` (`190` tri — `scenic_pullout` cepleri), `env_pass_summit_arch.glb` (`214` tri, `11.60 × 7.40 m` açık açıklık), `env_stone_arch_bridge.glb` (`488` tri, `11.24 m` açık güverte), `env_mossy_retaining_wall.glb` (`88` tri, `6.20 m` Godot `Z`).
  - **4 küratörlü bölgesel set-piece (`grand_tour_set_pieces.gd`):** `highland_teahouse_stop` (bariyersiz `±20 m` açık giriş, `4.2 m` pad eteği, çay ocağı + taş çeşme), `mistwood_pass_summit` (`1,030 M` kemer banner `y=8.12`), `cedar_gorge_hamlet` (4 köşe zemin örnekleme + `5.6 m` taş temel kaidesi, sıcak pencereler), `finish_riverbend_bridge` (deniz feneri kaldırıldı, `finish_pos` meta, dik sol uçurum evi elendi, sağ yaka evi `10.5 m` kaideli).
  - **The Green Tunnel & Havuzlu İstinat Duvarları (`grand_tour_world.gd`, `grand_tour_road_furniture.gd`):** Havada asılı gövdeler tamamen kaldırılarak `5.6 m` aralıklı, kökü gömülü geniş eğimli ağaç tüneli (`ty_in - 0.78`, `lean=0.44..0.56 rad`); yamaç kesimlerine çapraz chunk havuzlu **`MM_MossyRetainingWall`** (`ch8=712`, `ch22=708`, `ch41=788`); tünel içi Tip C gece lambaları güçlendirildi (`energy=12.5`, `spot_range=24.0`, `spot_angle=62.0`).
  - **Doğrulama (`Godot 4.8-stable D3D12`, `1280×720`):** `--audit=grand_tour` **`passed=23 failed=0`**, **`0` hata**, **`0` uyarı** (`steady_fps=126.9 / 93.5`, `draw_calls=934 / 1280`); **`0` oyuncu görünür gerçek yer adı**; `coastline94_save.json` dokunulmadı (`expedition_completed_flag: false`); **6/6 D3D12 PNG** (`p18a_01..p18a_06`) görsel onaylı.
- **Pack 18B+ *(Beklemede)*:** Ege köy evleri ve çay bahçesi pergolaları, Twin Peaks ahşap kulübeleri; tekil imza yapılar (şapel, yel değirmeni, terk edilmiş çöl benzinliği, iskele, Roma su kemeri ve dağ barajı cilası).

### Gerçek Yol Şekli İçe Aktarıcı & Safranbolu - Bartın (D755) *(Tamamlandı)*
- **`tools/import_real_road.py`:** Sadece Python stdlib kullanan yeniden kullanılabilir gerçek yol dönüştürücüsü (`--osrm` + Open-Meteo Copernicus DEM veya `--gpx`). `6.0 m` düzgün aralıklı, eğim sınırlı (`<= 7.1°`), `reached_floor` (`2.5 m` kara içi taban) korumalı Godot polyline JSON üretir ve `check_route_spurs()` ile çıkmaz U-dönüşü / çakışma uyarısı verir.
- **`data/routes/safranbolu_bartin_d755.json`:** Temiz 2 noktalı OSRM Safranbolu → Bartın (`D755`) hattı (`real_km=75.8`, `game_km=22.32`, `62` chunk, `3721` nokta, `ele=[5.2..1092.0]m`, `y=[-0.02..70.10]m`, `max_gap=0.0000m`, `max_slope=5.51°`, **`spurs=0`**, **`overlaps=0`**, `u_turns=0`).
- **360° Arazi, Merkez Çizgisi Akışı & Takılmasız Streaming (`grand_tour_rules.gd` + `grand_tour_world.gd`):**
  - `2D (X, Z)` uzamsal hash grid (`GRID_BUCKET_SIZE = 48.0`, `_xz_buckets`, genişleyen Chebyshev halka aramasıyla 9×'e kadar hızlandırılmış `_find_nearest_cl_idx` + 3 noktalı `sample_terrain_slope_and_rim`).
  - `_cl_chunk_idx` + süreklilik ipuçlu `get_chunk_index_near(world_pos, hint_ci)` ve her chunk geçişinde canlı HUD km geri sayımı (`75.9 → 53.9 km`).
  - Gerçek yollar için 9-noktalı eğri budamalı `80m × 80m` dünya uzayı referans sayımlı arazi karo önbelleği (`RealTerrainTiles`, `REAL_TERRAIN_TILE_CELLS = 8`) + `d_road` yeniden kullanımı.
  - **Birbirini dışlayan 4 fazlı zaman dilimli yükleme:** Chunk çekirdeği → arazi karoları (`<= 1.5 ms`/kare) → ağaçlandırma → stamp/mikro prop'lar (aynı karede iki ağır iş asla üst üste binmez).
  - Kara içi rota koruması (`_prev_sea_open = 0.0`, `target_sea = 0.0`, başlangıç/bitiş `autumn_orchard`) ve `safranbolu_tree_tunnel` kemer geçişi (`7.8 m` aralık, `0` ek draw call).
  - `PauseMenu`: `Safranbolu - Bartin Tree Tunnel (Real D755)` butonu + dinamik sefer başlık/toast.
- Doğrulama (`Godot 4.8-stable D3D12`): `verify_safranbolu_road.gd` (`0–6.5 km` sürekli sürüş: **`avg_frame_ms=11.11`**, **`p95_frame_ms=15.87`**, **`max_frame_ms=42.60`**, `monotonic=true`, `ahead_missing=0`, ağaç tüneli `steady_fps=119.3`), `--audit=grand_tour` **`passed=23 failed=0`** (**`steady_fps=143.7 / 143.9`**, `draw_calls=1032 / 1471`, `0` hata).

## 5. Gelecek Deneme / Ar-Ge Notları
- **Online Convoy MVP (2–4P Steam Lobby SDR + ENet Co-op) *(Tamamlandı)*:** Bağımsız `scripts/net/` (`ConvoyTransport`, `ConvoyPacket`, `RemoteCarProxy`, `RemotePlayerProxy`, `ConvoyNetManager`), **`addons/godotsteam/` (`GodotSteam 4.24`, `8.25 MB` Windows x86_64)**, `steam_appid.txt` (`480`), native `SteamMultiplayerPeer` (Valve SDR, VPN/port gereksiz), `docs/ONLINE_ARCHITECTURE.md`, çift sekmeli `PauseMenu → Online Convoy` (`Steam Lobby (No VPN)` + `Direct IP / LAN`) ve `GrandTourWorld.set_convoy_traffic_suppressed()` (`0` online → `4` offline). Doğrulama (`Godot 4.8-stable`): `--audit=grand_tour` **`passed=23 failed=0`**, **`0` GDExtension/DLL/hata/uyarı** (`144.8 / 136.0 FPS`); 2-örnek ENet loopback **`32 B` / `46 B`**, **`0.57 KB/s` TX / `0.19 KB/s` RX**, **`8–14 ms` RTT**, `0` sızıntı; Steam kapalıyken güvenli (`installed=true, running=false`).
- **Eklenti Değerlendirmeleri:** `Sky3D` hibrit olarak entegre edildi; `SunshineClouds2` D3D12 compute hatası nedeniyle elendi.
- **Yol Süsü & Altyapı Cilası (Kullanıcı Notu):** Yollara ekstra **tabelalar ve yol ışıkları** eklenmesi ilerleyen bir adıma bırakıldı.
- **Diğer Gerçek Rotalar:** `py tools/import_real_road.py --name "..." --gpx route.gpx --out data/routes/yeni_rota.json` veya `--osrm "lon1,lat1;lon2,lat2"` ile yeni etaplar eklenebilir.
