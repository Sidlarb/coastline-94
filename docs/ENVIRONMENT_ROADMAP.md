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

### Yol Işıkları (`Tip A / B / C`) & Retro Yol Tabelaları *(Tamamlandı)*
- **Konsept kararı:** `D` (kıyı çift feneri) çıkarıldı; `A` (Kobra Kafa, `2200K` sodyum), `B` (Beton elektrik direği kolu, `3000K` sıcak beyaz) ve `C` (Ahşap orman lambası, `2500K` + ışıklı ahşap babalar) şimdilik Godot içi prosedürel olarak [grand_tour_road_furniture.gd](../scripts/world/grand_tour_road_furniture.gd) içinde üretildi.
- **Yumuşak hacimsel ışık konisi ([lamp_light_cone.gdshader](../resources/shaders/lamp_light_cone.gdshader)):** `blend_add`, `render_priority = 2`, Fresnel kenar eritmesi ve `UV.y` düşey sönümlemesi; gündüz tamamen kapalı (`intensity = 0`).
- **Mesafe akıllı `SpotLight3D` havuzu (`atmosphere_controller.gd`):** Gölgesiz `SpotLight3D`'ler yalnızca `< 145 m` mesafede aktif (`95..145 m` yumuşak sönümleme, `40` ışıktan yalnızca `6` aktif!); ampul parlaması ve koni uzaktan görünür.
- **Biyom & konuma duyarlı aralıklar:** İstasyon/kasaba/bitiş yaklaşımında (`±120 m`) `42 m`; `safranbolu_tree_tunnel` ve `twin_peaks_woods`'ta `96–112 m` Tip C + `28–38 m` ışıklı ahşap baba; dağ geçitlerinde keskin viraj apekslerinde tekil Tip A; açık kırsal/kıyı yollarında `145–152 m` seyrek Tip B/C (~%5–6 hafif 90'lar titremesi).
- **Retro Yol Tabelaları (`%100` İngilizce, `shaded = true`):** Eğri yarıçapından otomatik sarı-siyah şevronlar (`>>>`/`<<<`), kırmızı-beyaz kedi gözü direkleri, `SHARP CURVE`/`STEEP GRADE` sarı eşkenar uyarılar, `50/70/90` hız tabelaları ve dinamik yeşil mesafe levhaları (`BARTIN 70 km`, `NORTH CAPE ... km`).
- Doğrulama (`Godot 4.8-stable D3D12`): `verify_road_furniture.gd` 5/5 PNG onaylı (**`night_tree_tunnel steady_fps=118.2`**, `spots_total=40`, `spots_active=6`, `0` hata), `--audit=grand_tour` **`passed=23 failed=0`** (`0` hata; son audit koşusunda arka planda açık ayrı bir `Godot_v4.8-stable_win64` penceresi GPU'yu paylaştığından `6.6 FPS` ölçüldü).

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
- **Eklenti Değerlendirmeleri:** `Sky3D` hibrit olarak entegre edildi; `SunshineClouds2` D3D12 compute hatası nedeniyle elendi.
- **Yol Süsü & Altyapı Cilası (Kullanıcı Notu):** Yollara ekstra **tabelalar ve yol ışıkları** eklenmesi ilerleyen bir adıma bırakıldı.
- **Diğer Gerçek Rotalar:** `py tools/import_real_road.py --name "..." --gpx route.gpx --out data/routes/yeni_rota.json` veya `--osrm "lon1,lat1;lon2,lat2"` ile yeni etaplar eklenebilir.
