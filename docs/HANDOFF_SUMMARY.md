# Coastline '94 — Devir Özeti (Handoff)

> Son güncelleme: 2026-12-28. Bu dosyayı yeni sohbetin başında okut; tüm bağlam burada.

## 1. Proje Kimliği
- **Oyun:** *Coastline '94*: retro low-poly, 1990'lar havasında, rahat (cozy) ve sonsuz bir yolculuk/araba sürüşü oyunu. Ege sahil yolları ile Twin Peaks tarzı küçük kasaba atmosferinin karışımı. İlham kaynakları: *My Summer Car* (rahatlık, fiziksel etkileşim, biraz sıkıntılı karakter), *Grand Tour* (inişli çıkışlı, komik, rezil olunabilen yolculuk).
- **Motor:** Godot **4.8-stable** (`Forward Plus`, `Jolt Physics`) + Blender **5.3.1** (Steam).
- **Proje klasörü:** `c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94`
- ⚠️ **ASLA dokunma:** `c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\yeni-oyun-projesi` (ayrı bir proje, Carcosa Duel). Oradaki `AGENTS.md` kuralları Coastline '94 için geçerli değil.
- **Oyun içi dil:** %100 **İngilizce**. **Sohbet dili:** kısa ve öz **Türkçe**.
- **Kod stili:** GDScript **statik tipli** ve **tab girintili**.

## 2. Araç Yolları ve Çalıştırma Kuralları
- **Godot:** `C:\Users\mehme\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`
- **GitHub:** `https://github.com/Sidlarb/coastline-94.git` (`main` branch). Seans başında `git pull --rebase origin main` sonrası `docs/AGENT_SYNC.md` (dosya kilitleri + mesaj panosu) okunur; *"seans bitti"* / *"repoya gönder"* denildiğinde `docs/AGENT_SYNC.md` ve `docs/HANDOFF_SUMMARY.md` güncellenir → `commit` → `git pull --rebase origin main` → `git push origin main` uygulanır (çakışma olursa durup kullanıcıya bildirilir).
- **Blender:** `C:\Program Files (x86)\Steam\steamapps\common\Blender\blender.exe`
- PowerShell'de tırnaklı exe yollarının başına `&` koy. Godot ve Blender komutları **sandbox dışında** çalışmalı (`BypassSandbox: true`); sandbox `coastline-94` klasörüne erişemiyor.
- Blender'dan yeni `.glb` dışa aktardıktan sonra, preload etmeden önce **mutlaka** şunu çalıştır:
  `& "<godot>" --headless --import --quit --path "<coastline-94>"`
- **Blender çalıştırma:** `& "<blender>" --background --python "<script.py>"`
- **GPU denetimi (ana doğrulama):**
  `& "<godot>" --path "<coastline-94>" -- --audit=grand_tour --out="C:\Users\mehme\.gemini\antigravity\brain\<conv-id>\scratch\<klasör>"`
  - Diğer preset: `--audit=roadtrip_playtest` (otonom sürüş testi).
  - Beklenen: `failed=0`, `0` script/motor hatası, `steady_fps >= 120`.
- **Görsel öz-denetim zorunlu:** Render alınan Blender/Godot PNG'leri rapor vermeden önce mutlaka incelenmeli.
- Denetim ekran görüntüleri ve geçici dosyalar proje klasörüne değil, sohbetin `scratch\` klasörüne yazılır.

## 3. Bilinen Godot Tuzakları (önceden yaşandı)
- GDScript 4'te `var x: Array[String] = [..] if cond else [..]` üçlü ifadesi **tipsiz Array** döndürür ve çalışma zamanında hata verir. Önce varsayılanı ata, sonra `if` ile değiştir.
- Chunk inşa fonksiyonları node ağaca eklenmeden çalışır: `global_position` değil, `root.position` kullan (`!is_inside_tree()` hatası).
- `MultiMesh`: `use_colors = true` ayarı `instance_count`'tan **önce** yapılmalı.
- Denetimde chunk akışı `car.global_position`'a bağlı: `force_stream_around()` çağrısından önce arabayı hedefe taşı.
- Beşik çatı (gable roof): `-Z` levhasında `rotation.x` negatif, `+Z` levhasında pozitif olmalı.
- Yeni şeffaf VFX / partikül / sis materyallerinde `render_priority >= 1` kullan (vurgu/overlay materyallerinde `2` kullanılıyor).
- Uzak ve büyük dekor mesh'lerinde `cast_shadow = SHADOW_CASTING_SETTING_OFF` kullan (120–144 FPS koruması).

## 4. Şu Ana Kadar Tamamlananlar (özet)
### Temel oynanış ve araç
- Birinci şahıs karakter (yürüme, koşma, zıplama) ve arabaya fiziksel etkileşim: kapı, bagaj, kaput, torpido, el freni (fareyle çekilen kol), radyo, kabin tavan lambası, analog gösterge paneli (hız, devir, yakıt, sıcaklık), pusula, sileceklar, dörtlüler.
- **Araç Fiziği v2:** Raycast süspansiyon, anti-roll bar, Pacejka-lite lastik modeli ve sürtünme çemberi, RWD/FWD/AWD (değiştirilebilir), 4 ileri otomatik şanzıman, tork eğrisi, gerçekçi yük aktarımı (fren yapınca burun dalar, kalkışta kalkar). Ancak abartınca kayan, dengeli bir savrulma ayarı.
- Motor ısısı hıza değil yavaş gitmeye ve aşınmaya bağlı; hız artınca ısınma kaldırıldı. Yokuş çıkmak zorlar, yokuş inişte araç hızlanır.
- Yakıt bitebilir; arabayı **elle itme** var: arkadan/önden veya sol kapıyı açıp direksiyonu tutarak itme (titreme sorunu düzeltildi).
- Araç kurtarma tuşu (yoldan uçunca yola geri koyma).
- Kargo: Kutuları elle taşıma, fareyle döndürme (`R+Fare`, tekerlek, `Q` ile düzeltme, sağ tık ile fırlatma), bagaja yerleştirme, kırılgan kargo, iş panosu ve teslimat bölgeleri.
- Seçilen objenin parlaması (highlight); bakış ve raycast hedefleme düzeltmeleri.
- Cep sistemi ve kötü alışkanlıklar: el feneri `[F]`, sigara `[G]`, termos kahve `[J]`, içki `[K]`, yorgunluk/enerji, sarhoşluk, araçta kestirme, motelde uyuma.
- Fiziksel yakıt pompası ve oto yıkama (hortumu/tabancayı elde tutarak), bidon, alet çantasıyla yol kenarı tamiri, yol arızaları.

### Görsel ve araç tasarımı
- **Araç:** Volvo 240 tarzı station wagon (Blender, `tools/blender/build_wagon.py`), boya aşınma/kir shader'ı, değiştirilebilir boya ve jant, fuzzy dice, sticker, gösterge süsü, rally sis farı barı, port bagaj.
- **Trafik:** 6 farklı low-poly araç (sedan, pickup, van, hatchback, camper, flatbed); direksiyonlu, tepki veren basit fizik.
- **Atmosfer:** Gün/gece döngüsü, hava durumu (güneşli, sisli, yağmur, fırtına), turuncuya çalan sıcak ışıklar, belirlenmiş renk paleti, exponential + aerial perspective sis, ufuk dağ silüetleri, bulutlar.
- **Sesler:** Prosedürel motor sesi (4 bant), yol/çakıl/ıslak zemin, rüzgar, savrulma, ortam sesleri (okyanus, çam rüzgarı, cırcır böcekleri), radyo ve kasetler, menü.

### Dünya (Grand Tour — prosedürel sonsuz yol)
- Sınırlı yarımada yerine **kurallarla kendi kendine oluşan sonsuz yolculuk** (`scripts/world/grand_tour_rules.gd`, `grand_tour_world.gd`). Seed tabanlı ve deterministik (`world_seed = 1994`). Chunk akışı `[-2 .. +5]`.
- **6 biyom:** `aegean_coast`, `coastal_lagoon`, `terracotta_canyon`, `twin_peaks_woods`, `autumn_orchard`, `alpine_pass`. İklim uzayı (yükseklik/kuraklık), açıklık `O(s)`, denizin sağa/sola geçmesi (water side flip), iç bölgeler tamamen karada.
- Clothoid yol cümleleri (saç tokası virajlar, S-şikan, viyadük, tünel ve kaya galerisi, servis yaklaşımı), C1 sürekli yükseklik, kesintisiz arazi (`max_seam_dy = 0.121m`).
- Manzara noktaları (deniz feneri koyu, yangın kulesi, kırmızı kaya kemeri, yel değirmeni, sazlık iskelesi), 18 farklı mikro sahne (vignette), parametrik bölgesel evler, Blender Flora Pack 5 ağaçları, MultiMesh bitki DNA'sı.
- Servis durakları: benzinlik + mini market, motel + Pinecrest diner, liman tavernası, ankesörlü telefon (yalnızca bulunduğun durakta çalar), iş panosu, parça tezgahı, oto yıkama.
- **Pack 11C:** Ege çay bahçeleri ve kavşak kasaba meydanları, aerial sis.
- **Roadbook / Harita (`[Tab]`):** GPS ve konum işareti yok, sadece yollar ve şematik roadbook (oyuncu yerini kendisi anlamalı).
- Harita editörü `[F4]` (yol çizme, viraj, otomatik bağlanma, geri alma `Ctrl+Z`).
- Kayıt/yükleme sistemi (`autoloads/game_state.gd`, `user://coastline94_save.json`).

### Son seansın işleri (2026-12-27)
1. **Pack 12A — Motor ve Performans Fiziksel Montaj** (tamamlandı, `23/23 PASS`, ~145 FPS):
   - Blender: `tools/blender/build_pack12_engine_parts.py` → `assets/models/part_turbo_manifold.glb`, `part_alu_radiator.glb`, `part_gearbox_5spd.glb`, `part_sport_exhaust.glb`.
   - Parçayı tezgahtan satın al, eline al, arabaya götür, doğru yuvaya `[E]` ile tak:
     - Kaput altı `InteractEngineSlot`: `engine`, `radiator`, `gearbox`
     - Arka tampon altı `InteractExhaustSlot`: `exhaust`. Elinde egzoz varken arka itme alanı geçici olarak kapanır.
     - Yanlış yuvaya takmaya çalışınca uyarı verir, parçayı düşürmez. Eşleşen yuvada titreşen sarı işaret (beacon) yanar.
   - Etkiler (`car_controller.gd` → `_recalculate_performance_stats()`, takma sırasından bağımsız):
     - **Twin-Carb Turbo (\$120):** 275 Nm, 6500 RPM, +5 m/s son hız
     - **Alu Radiator (\$75):** 1.65x soğutma, 0.72x motor aşınması
     - **5-Speed Gearbox (\$110):** `[3.55, 2.38, 1.68, 1.24, 0.94]`, +3 m/s son hız, 0.86x yakıt tüketimi
     - **Sport Exhaust (\$95):** +14 Nm (turboyla toplam 289 Nm), daha tok ses, gaz kesince burble ve egzoz patlaması (`audio_manager.gd`, `exhaust_level`)
   - Tezgahta artık 7 parça var: headlights, tires, suspension, engine, radiator, gearbox, exhaust.
   - `GameState.installed_upgrades` yeni anahtarları kaydediyor.
2. **Hata düzeltmeleri:**
   - `grand_tour_vignettes.gd:535` tipli dizi üçlü ifadesi hatası düzeltildi.
   - Çay bahçesi ve kasaba meydanında arazinin terasın üstüne taşması ve park halindeki aracı gömmesi düzeltildi: `_cl_town_y`, düz konum seçimi (24 m'de ≤ 1.4 m eğim), arazinin teras seviyesinin altına kazılması, yoldan girişi kolaylaştıran giriş apronu.
3. **Test kolaylığı:** `game_state.gd` içinde `DEV_INFINITE_MONEY = true` (para ≥ \$99,999 ve harcayınca azalmaz). `[F9]` ile +\$5,000. **Yayın öncesi `false` yapılmalı.**
4. **Pack 13 — Atmosfer, Shader, Bitki Örtüsü ve Çevre İnandırıcılığı Yenilemesi** (4 aşama + final optimizasyon, tamamlandı):
   - **Gökyüzü, Işık & Ufuk:** `coastline_sky.gdshader` (Rayleigh/Mie gradyan, güneş diski/halesi, alan-bükümlü quintic `gnoise` kümülüs/sirüs bulutları, yıldızlar), `coastline_horizon.gdshader` (3 katmanlı 96 segment organik ufuk dağları), `TONE_MAPPER_FILMIC` + 1990'lar Kodachrome renk dengesi, `sun_up = smoothstep(-0.10, 0.24, elev)` ile aydınlık öğleden sonra (`16:30–17:45`), mavi/indigo gökyüzü sekmesi (`AMBIENT_SOURCE_SKY`) ile zifiri siyah gölgelerin kaldırılması. Eski 7-segment uçan daire bulutlar kaldırıldı (`SkyClouds` grubu korundu).
   - **Okyanus & Vadi Sisi:** `aegean_ocean.gdshader` (Reverse-Z gökyüzü koruması ile beyaz kesikli ufuk çizgisinin kaldırılması, domain-warped 6 katmanlı Ege dalga normalleri, güneş ışıltı yolu, radyal ufuk geçişi ve kıyı köpük AA), `coastline_valley_mist.gdshader` (`render_priority = 1`, Reverse-Z yumuşak derinlik geçişli sürüklenen vadi sisi).
   - **Yol, Arazi & Mimari Shader'ları (sıfır karelenme):** `coastline_road.gdshader` (`road_kind` 0–4: asfalt, toprak yol, çakıl banket, viyadük, otopark; canlı yağmur ıslaklığı/su birikintileri), `grand_tour_terrain.gdshader` (3-tap FBM mikro-rölyef normal bump + alan-bükümlü jeolojik katmanlar), `coastline_arch.gdshader` (kireç sıva, ahşap, taş duvar, meydan parke, kumtaşı, temel AO). Tümünde `mod`'suz ve `normalize`'sız hızlı **quintic gradient noise (`hash22` + `gnoise`)** ve döndürülmüş oktavlar kullanılarak `09`, `15`, `19`, `20`, `23` karelerindeki ızgara/karelenme izleri %100 giderildi.
   - **Yaşayan Kasabalar & Bitki Örtüsü:** Kavşak meydanlarındaki açık siyah çatı alınlığı `_add_gable_prism()` ile kapatıldı, teras evlere yan cephe pencereleri ve denizlikler eklendi, meydanlara taş bordür ve pişmiş toprak zeytin saksıları konuldu, `MM_GroundCover` yukarı yönelimli normallerle (`(0, 0.94, 0)`) yumuşak yabani ot kümeleri olarak yenilendi.
   - **Doğrulama (RTX 3050 Ti, `--disable-vsync`, `0` shader/script/motor hatası):**
     - `grand_tour`: **`passed=23 failed=0`**, **`steady_fps=268.9` (`avg_ms=3.72`, başlangıçta `352.0 FPS`)**, `draw_calls=1150`, `primitives=234685`, `max_seam_dy=0.143m`, `total_mm=1940`.
     - `roadtrip_playtest`: **`km=1.96`, `sec=115.0`, `impacts=0`, `offroad=0`, `stuck=0`**, `avg_fps=70.3` (chunk akışı ve ekran görüntüsü kayıtları dahil, 3 biyom ve 6 vignette sorunsuz geçildi).
   - **Ek:** Ege sahil tepeleri daha doğal Akdeniz yeşiline çekildi (`c_coast_verge`, `c_olive`), `coast_hor` serinletildi, `AlpineRockGallery` (`tun_mat`) `ao_strength = 0.08` yapıldı.
5. **Hata Düzeltmeleri & Pack 13B — Kural Tabanlı Prosedürel Ekoloji** (tamamlandı):
   - **Pergola / Trafik / Ufuk:** Çay bahçesi ve kasaba meydanındaki park araçları direk/lamba çakışmasından kurtarıldı (`grand_tour_towns.gd`). `TrafficCar.rebind_curve()` ve `_pick_safe_wrap_dist()` ile trafik araçlarının chunk geçişlerinde silinip önde peydah olması veya dibinde kaybolması giderildi (`traffic_car.gd`, `grand_tour_world.gd`). Ufuk dağları sürekli takip edecek şekilde `2200–3350m` dışına taşındı ve `coastline_horizon.gdshader` `v_local_pos` koordinatına sabitlendi.
   - **Prosedürel Ekoloji (`grand_tour_rules.gd`, `grand_tour_world.gd`):** `sample_terrain_slope_and_rim()` ve `dist_to_nearest_road_xz()` eklendi. Büyük ağaçlar için eğim (`<= 23°`), uçurum dudağı (`max_drop <= 1.35`, `relief <= 2.0`) ve lagün geçidi kuralları getirildi. **Ebeveyn–çocuk ekolojik paketler** kuruldu (her ağaç/kaya kendi çalı, ince yapraklı ot, küçük taş ve fidan/talus kümesiyle doğar). `_build_ground_cover_mesh()` 9 ince yapraklı doğal çimen kümesine, `_build_reed_cover_mesh()` 7 saplı kıyı sazlığına (`MM_CoastalReeds`) dönüştürüldü.
   - **Doğrulama:** `grand_tour` (`c94_ecology2`): **`passed=23 failed=0`**, **`steady_fps=128.8` (`avg_ms=7.77`, `c94_ecology` tek başına `220.3–284.5 FPS`)**, **`total_mm=5224` (`avg_mm=653.0`)**. `roadtrip_playtest`: `km=2.08`, `offroad=0`, `stuck=0`, `avg_fps=73.8` (`impacts=2` — otonom sürücüde sollama mantığı yok).
6. **Pack 14A — Yönetilen Grand Tour Sefer Omurgası: 5 Etaplı "Coast to Cape" (220 km Ölçekli)** (tamamlandı):
   - **Sefer Kataloğu (`scripts/world/expedition_catalog.gd`):** Deterministik `(expedition_id, world_seed)` yapısında veri odaklı katalog. İki mod:
     - **`coast_to_cape` (varsayılan):** 148 chunk (`53.37` gerçek km, `1:4` ölçekle **~213–220 km**), **5 sıralı etap**: *Southern Aegean Coast → Red Canyon Highway → Twin Peaks Timberlands → High Alpine Pass → Northern Lagoon & Cape*, etaplara göre değişen yakıt aralığı ve hava havuzu. Gelecek Pack 14B/14C imza sahne slotları (`ancient_aqueduct`, `quarry_bypass`, `timber_mud_ford`, `alpine_dam_wall`, `landslide_gallery`, `finish_cape_lighthouse`) rezerve edildi.
     - **`endless_highway`:** Mevcut serbest sonsuz sürüş modu aynen korundu.
   - **Varış Noktası & Final:** Chunk `147` sonunda **North Cape Lighthouse** taş meydanı, büyük çift taraflı **FINISH** kemeri, 1.25x deniz feneri, banklar ve taş ateş halkası; `28m` içine girildiğinde otomatik tamamlanma + **Grand Tour Karnesi** (`scripts/ui/expedition_scorecard.gd`: süre, mesafe, yakıt, teslimat, motor kondisyonu, hararet, tamir, saplanma ve ödül rozeti).
   - **UI & Kayıt:** `GameState` sefer istatistiklerini ve `expedition_id`'yi kaydediyor (aktif sahnenin `expedition_id`'si yazılıyor). `HudController` sol üste etap satırı ekledi. `RoadbookOverlay` ölçekli KM, etap başlığı ve **FINISH** çağrı etiketi gösteriyor (**sıfır GPS** korundu). `PauseMenu` içinde iki yeni mod başlatma butonu eklendi.
   - **Doğrulama:**
     - Sonsuz mod gerileme (`grand_tour`, `--disable-vsync`): **`passed=23 failed=0`**, **`steady_fps=220.2`** (`avg_ms=4.54`, başlangıçta `312.7 FPS`), sıfır hata.
     - `coast_to_cape` 148 chunk doğrulaması: `count=148`, `after_empty=true`, `legs=5`, `max_gap=0.0000m`, `max_slope=5.82deg`, `fin_ok=true`, `stops=18`, `fin_end_km=53.37`, `rb_fin_km=53.34`.

7. **Pack 14B — Yol Zorluk Fiziği (Çamur, Sığ Geçit, Heyelan) & Finish Kemeri Cilası** (tamamlandı):
   - **Shader'lar:** `resources/shaders/road_mud_bog.gdshader` (organik kenar geçişli, parlak tekerlek izli ıslak çamur birikintisi) ve `resources/shaders/road_water_ford.gdshader` (`render_priority = 1`, akıntılı yarı saydam dere geçişi ve köpük şeritleri).
   - **Yol Tehlikeleri (`scripts/world/road_hazard.gd`):** `spawn_mud_bog`, `spawn_water_ford` (koyu ıslak çakıl yatak + derinlik direkleri) ve `spawn_landslide_pinch` (organik kaya/scree yığınları + kırmızı-beyaz bariyerler, açık şeritte `>= 3.8m` geçiş). Uyarı tabelaları tehlikenin `24–26m` gerisinde ve direkler metne binmiyor. `woods_covered_bridge` üstüne geniş yol tehlikesi binmesi engellendi.
   - **Araç Fiziği (`scripts/vehicle/car_controller.gd`):** `surface_mud` ve `surface_water_ford` raycast algılaması, viskoz çamur sürüklenmesi, tekerlek batması, **AWD + Lastik + Süspansiyon** avantajı, saplanma uyarısı ve `expedition_stuck_count`, su geçişinde hidrodinamik sürüklenme, hızlı girişte motor öksürmesi (`_sputter_timer`), yavaş geçişte çamur durulama, sıçrama `GPUParticles3D` ve ıslak ses bayrağı.
   - **Finish Kemeri Cilası (`grand_tour_world.gd`):** Direkler `±5.5m`, kiriş `12.2m`, kırmızı pankart `10.8m`, `pixel_size = 0.0074` ile yazı panonun içinde temiz marjla oturuyor.
   - **Doğrulama:**
     - `MUD_TEST chunk=63 wheels=4 in_mud=true dirt_gain=0.098 v_rwd=3.80 v_awd=11.79` (**AWD + yükseltme ~3.1x hız avantajı**).
     - `FORD_TEST chunk=59 in_ford_fast=true wheels=4 sputter_fast=1.15 in_ford_slow=true sputter_slow=0.00 dirt_start=0.72 dirt_end=0.661`.
8. **Pack 14C — 5 İmza Set-Piece & El Yapımı Doğa Damgaları** (tamamlandı):
   - **Set-Piece Modülü (`scripts/world/grand_tour_set_pieces.gd`):** `expedition_catalog.gd` içindeki kalan 5 özel slot dolduruldu (`147` Finish Feneri önceden hazırdı):
     - Chunk `14` (`ancient_aqueduct`): 9 kemerli kireçtaşı Roma su kemeri (eğimli voussoir kemer blokları, orta açıklık `~13m`, yel değirmeni fonu, `"ANCIENT AQUEDUCT"` tabelası).
     - Chunk `44` (`quarry_bypass`): Basamaklı terracotta taş ocağı, döner vinç, kırma eleme hunisi, kesme bloklar ve bypass varilleri.
     - Chunk `72` (`timber_mud_ford`): Çamur bataklığı → ahşap geçit kemeri → dere geçişi kombinasyonu, sedir tomruk yığınları ve `repair_kit` ganimeti.
     - Chunk `104` (`alpine_dam_wall`): Özel vadi + rezervuar arazi oyması (`flags |= 32`), 12 payandalı yüksek beton baraj duvarı, ikiz su alma kulesi ve buzul mavisi baraj gölü.
     - Chunk `116` (`landslide_gallery`): `AlpineRockGallery` içine çökmüş beton tavan plakası, 6 kaya bloğu, uyarı ışıkları ve açık tek şerit.
   - **Doğa Damgaları (`scripts/world/grand_tour_stamps.gd`):** Her biyoma özel, eğim/uçurum korumalı (`slope <= 18°`, kıyı marjı `>= OCEAN_Y + 2.4m`) el yapımı küçük çevre hikayeleri (zeytin terası, lagün bağlama kazıkları, kumtaşı dikiti, yosunlu devrik kütük, alpin taş yığını ve kar çiti).
   - **Roadbook (`scripts/ui/roadbook_overlay.gd`):** Sıfır GPS ilkesi korunarak `M/W/L` renkli tehlike rozetleri ve altın çerçeveli `*` Set-Piece işaretleri eklendi.
   - **Doğrulama (`--disable-vsync`, 0 script/motor hatası):**
     - `grand_tour`: **`passed=23 failed=0`**, **`steady_fps=201.0–315.7 FPS`** (`avg_ms=4.98`, `draw_calls=1245`, `primitives=317091`).
     - `roadtrip_playtest`: **`km=2.09`, `sec=115.0`, `fuel_burned=2.82L`, `cond_drop=2.4`, `avg_fps=72.6`, `offroad=0`, `stuck=0`**.
     - Sefer sürekliliği: `chunks=148`, `max_gap=0.0000m`, `set_pieces_in_rb=1`.

9. **Pack 15A — 90 Chunk Yoğun Sefer, Viyadük/Tünel Tekrarı Kaldırma, Su Geçidi Fix & İlk 2 Etap Zorluğu** (tamamlandı):
   - **Sıkılaştırılmış Sefer (`expedition_catalog.gd`):** `"coast_to_cape"` **148 → 90 chunk** (`5 × 18` chunk, `display_scale = 6.5`, `~210 km` ölçek) olarak yoğunlaştırıldı; set-piece slotları `{9: ancient_aqueduct, 27: quarry_bypass, 45: timber_mud_ford, 62: alpine_dam_wall, 68: landslide_gallery, 89: finish_cape_lighthouse}` olarak güncellendi.
   - **Viyadük/Tünel Tekrarı Önleme (`grand_tour_rules.gd`):** Sefer modunda `bridge_cd = 13`, `tunnel_cd = 12` (ayrıca `idx >= 10` köprü şartı ve köprüden sonra min `4` chunk tünel boşluğu). Doğrulama: **bridges `[0, 2, 1, 1, 0]`, tunnels `[0, 1, 0, 2, 0]`** (etap başına maks 2).
   - **Su Geçidi (`water_ford`) & Çamur Trimesh Fix (`road_hazard.gd`, `grand_tour_rules.gd`):** Düz kutu yatak ve havada asılı `58m` su plakası kaldırıldı; eğimli yollarda oluşmaması için **eğim koruması** (`|dy| <= 0.45m / 18m`, düz nokta yoksa `mud_bog`/`washboard_corrugation`'a düşer) eklendi. Su şeridi `SurfaceTool` ile yol ve hendek kenarına oturtuldu (dağa tırmanma ve havada kalma bitti). Tüm yüzey overlay collider'ları Godot **CW** sarımlı `ConcavePolygonShape3D` (`backface_collision = true`) trimesh'e geçirildi.
   - **Yeni 1–2. Etap Zorlukları (`road_sand_drift.gdshader`, `road_washboard.gdshader`, `car_controller.gd`, `grand_tour_rules.gd`, `roadbook_overlay.gd`):**
     - `sand_drift` (`surface_sand`): gevşek kum sürüklenmesi, düşük tutuş, **AWD + Lastik** avantajı ve hızlı tozlanma.
     - `washboard_corrugation` (`surface_washboard`): `> 49 km/h` hızda süspansiyon titremesi, direksiyon gezinmesi, kırılgan kargo sarsıntısı ve `suspension_thump` SFX.
     - Dar teknik yol cümleleri: `coastal_cliff_tight` (`6.8m`), `canyon_switchback_gorge` (`6.8m`), `forest_logging_track` (`7.2m`).
   - **Doğrulama (`--disable-vsync`, 0 script/motor hatası):**
     - `EXP90`: `chunks=90 max_gap=0.0000m bridges=[0, 2, 1, 1, 0] tunnels=[0, 1, 0, 2, 0] fords=6 max_ford_dy=0.153m sand=3 wash=19 leg1_haz=23 leg2_haz=27`.
     - Trimesh fizik testleri: `FORD=4 wheels`, `WASHBOARD=4 wheels`, `SAND=4 wheels (dirt_gain=0.029)`.
     - `grand_tour`: **`passed=23 failed=0`**, **`steady_fps=189.6–261.3 FPS`**; `roadtrip_playtest`: **`km=2.10 offroad=0 stuck=0 avg_fps=71.8`**.

10. **Pack 15B — Etap 1 (Ege) & Etap 2 (Kızıl Kanyon) 3'lü Alt-Bölge (3-Act) Mimarisi** (tamamlandı):
    - **6 Alt-Bölge (`expedition_catalog.gd`, `grand_tour_rules.gd`):** Her iki etap *Başlangıç → Zirve → Çıkış* kurgusuna bölündü; iklim/kuraklık (`1C` uzaklaşan deniz `1.0 → 0.0`, `2C` yumuşayan kuraklık `0.82 → 0.56`), açıklık (`2B` kanyon darlığı `0.16..0.26`), yol genişlikleri/kaplamaları, flora DNA'sı ve tehlike havuzları (`canyon_red_wash` kum sürüklenmesi dahil) alt-bölgeye göre değişiyor:
      - Etap 1 (Ege): `aegean_olive_villages` (`0..5`), `aegean_cliff_balcony` (`6..11`), `aegean_limestone_creek` (`12..17`).
      - Etap 2 (Kızıl Kanyon): `canyon_desert_flats` (`18..23`), `canyon_slot_narrows` (`24..29`), `canyon_red_wash` (`30..35`).
    - **5 Yeni Vignette (`grand_tour_vignettes.gd`):** `aegean_cliff_overlook` (mavi kubbeli şapel & uçurum terası), `aegean_dry_creek_arch` (kuru kireçtaşı menfez kemeri), `canyon_abandoned_gas` (terk edilmiş çöl benzinliği & salvage), `canyon_rock_overhang` (kesintisiz yontulmuş kırmızı kaya rafı; asfalt ve banket tam açık, direk/tel yok), `canyon_dry_riverbed` (sel uyarı levhası, sürüklenmiş kütük & kayalar).
    - **İmza Vignette Garantisi & Canlı HUD/Tabelalar (`grand_tour_rules.gd`, `grand_tour_world.gd`):** Alt-bölge vignette imleci `0`'dan başlatıldı ve kasaba (`town`) chunk'larında ilerlemesi durdurularak her alt-bölgenin ilk uygun chunk'ında imza vignette'in (`CH07` `aegean_cliff_overlook`, `CH20` `canyon_abandoned_gas` dahil) çıkması sağlandı. `get_region_name_at()` canlı alt-bölge adını HUD'a veriyor; giriş tabelalarına alt-bölge adı önceliği (`font_size = 24`, `pixel_size = 0.0062`) verildi (ör. `CH06`: `"LIMESTONE CLIFF BALCONY"`).
    - **Arazi & Görsel Düzeltmeleri:**
      - `grand_tour_stamps.gd:167`: Ağaç dışı chunk inşasında `to_global()` (`!is_inside_tree()`) hatası `pos + Basis(Vector3.UP, yaw) * o_off` ile giderildi (**0 motor/script hatası**).
      - `grand_tour_world.gd`: `RedRockArch` her iki ayak altında arazi yüksekliğini örnekleyip 6 yüzlü konik kumtaşı sütunlarla zemine oturtuldu (havada kalan ayak bitti). `canyon_abandoned_gas` önündeki ve `canyon_rock_overhang` altındaki taş duvar/elektrik direği çakışmaları atlandı.
    - **Doğrulama (`0` script/motor hatası, `expedition_completed_flag = false`):**
      - `verify_pack15b.gd`: `max_gap=0.0000m`, `sz_count=6`, `HUD_REGION_CH6=Limestone Cliff Balcony`, 6/6 PNG görsel onaylı (`15b_01`–`15b_06`, `15b_04` kaya çıkıntısı asfalt/banket geçişi temiz).
      - `grand_tour`: **`passed=23 failed=0`**, `draw_calls=1224`, `primitives=318633` (solo koşuda dizüstü güç/30 FPS sınırı nedeniyle `steady_fps=31.0–31.9`; önceki aynı Pack 15B koduyla `206.6–254.3 FPS`).

11. **Pack 15C — Etap 3 (Orman), Etap 4 (Alpler) & Etap 5 (Lagün) 3'lü Alt-Bölge Mimarisi & Yoğun Twin Peaks Orman Duvarları** (tamamlandı):
    - **9 Yeni Alt-Bölge (`expedition_catalog.gd`, `grand_tour_rules.gd`):** Seferin tamamı artık **15 sıralı alt-bölgeye** (`5 etap × 3 perde`) sahip:
      - Etap 3 (Twin Peaks): `woods_autumn_foothills` (`36..41`), `woods_deep_redwoods` (`42..47`, açıklık `0.16..0.26`), `woods_misty_creek_climb` (`48..53`).
      - Etap 4 (Yüksek Alpler): `alpine_timberline_climb` (`54..59`), `alpine_slate_summit` (`60..65`), `alpine_descent_gorge` (`66..71`).
      - Etap 5 (Kuzey Lagün & Burun): `lagoon_reed_estuary` (`72..77`), `lagoon_timber_causeway` (`78..83`), `lagoon_cape_headland` (`84..89`, finish `89` meydanı korundu).
    - **5 Yeni Vignette (`grand_tour_vignettes.gd`):** `woods_sawmill_yard` (`8.8m` derin taş temel, açık kereste sundurması, şerit testere, kütük yığınları, `salvage`), `woods_misty_hollow` (ikiz taş menfez duvarı, sarı sis dikmeleri, yosunlu devrik kütükler ve dev sekoya/çam çerçevesi), `alpine_snow_shed` (6 segmentli beton çığ yarım-galerisi, açık kolonad, eğimli kar çatısı, tavan lambaları, sıfır direk/tel çakışması), `lagoon_boat_dock` (`deck_y = max(OCEAN_Y + 0.85, road_y - 0.15)` ile `28m` açık suya uzanan iskele, kayıkhane, `OCEAN_Y`'nin altına inen derin kazıklar, kayık ve şamandıralar), `cape_weather_station` (iki cepheli mavi kapı/pencereli istasyon, `9.5m` radar kulesi ve radom).
    - **Twin Peaks Orman Duvarı & Ekoloji (`grand_tour_world.gd`):** `woods_deep_redwoods` ve `woods_misty_creek_climb` için mevcut `MultiMesh` kovalarını kullanan (0 ek draw call!) sürekli 2 sıralı yol kenarı `redwood`/`pine` duvar geçişi (`1b`) eklendi; `woods_deep_redwoods` açıklık elemesi kapatıldı, `woods_sawmill_yard` alanı ağaçlardan temizlendi, `lagoon_reed_estuary` sazlık taraması `75 → 110`'a çıkarıldı. `alpine_snow_shed`, `woods_sawmill_yard`, `lagoon_boat_dock` ve `cape_weather_station` için direk/bariyer/micro-landmark atlama kuralları eklendi.
    - **Doğrulama (`0` script/motor hatası, `expedition_completed_flag = false`):**
      - `verify_pack15c.gd`: `max_gap=0.0000m`, `sz_count=15`, tüm canlı `HUD_REGION` metinleri doğrulandı (`CH36..CH84`), 6/6 PNG görsel onaylı (`15c_01`–`15c_06`).
      - `grand_tour`: **`passed=23 failed=0`**, **`steady_fps=259.2` (`avg_ms=3.86`, başlangıçta `357.0 FPS`)**, `draw_calls=1224`, `primitives=318633`.

## 5. Önemli Dosyalar
| Alan | Dosya |
|---|---|
| Durum / kayıt / para | `autoloads/game_state.gd` |
| Ses | `autoloads/audio_manager.gd` |
| Araç | `scripts/vehicle/car_controller.gd`, `scenes/vehicle/car.tscn` |
| Parça / yuva | `scripts/vehicle/upgrade_part.gd`, `scripts/vehicle/interactable_part.gd`, `scripts/world/parts_shop_item.gd` |
| Oyuncu | `scripts/player/player_controller.gd` |
| Dünya kuralları | `scripts/world/grand_tour_rules.gd`, `scripts/world/expedition_catalog.gd` |
| Dünya inşası | `scripts/world/grand_tour_world.gd`, `grand_tour_vignettes.gd`, `grand_tour_towns.gd`, `grand_tour_architecture.gd`, `grand_tour_set_pieces.gd`, `grand_tour_stamps.gd`, `road_hazard.gd` |
| Atmosfer | `scripts/world/atmosphere_controller.gd` |
| Shader'lar | `resources/shaders/coastline_sky.gdshader`, `coastline_horizon.gdshader`, `coastline_valley_mist.gdshader`, `coastline_road.gdshader`, `coastline_arch.gdshader`, `aegean_ocean.gdshader`, `grand_tour_terrain.gdshader`, `road_mud_bog.gdshader`, `road_water_ford.gdshader`, `road_sand_drift.gdshader`, `road_washboard.gdshader` |
| Trafik | `scripts/world/traffic_car.gd` |
| Roadbook | `scripts/ui/roadbook_overlay.gd`, `scripts/ui/expedition_scorecard.gd` |
| Denetim / test | `tools/playtest_audit.gd` (`_run_grand_tour_audit`) |
| Blender scriptleri | `tools/blender/*.py`, `assets/blender/*.blend` |
| Multiplayer tasarımı | `docs/MULTIPLAYER_ARCHITECTURE.md` |
| Ajan senkronizasyonu | `docs/AGENT_SYNC.md`, `AGENTS.md` |

## 6. Kalıcı Tasarım Kararları
- Oyuncuyu yavaşlatan şey motor değil, **trafik, virajlar ve eğimler** olmalı. Motor zamanla arızalanabilir ama bu hıza bağlı olmamalı.
- Sürüş hissi güçlü olmalı ama arcade havası korunmalı. Kazalar ve komik anlar olmalı ama oyuncuyu bıktıracak zorluk olmamalı.
- Haritada konum işareti yok. Keşif ve "yavaş yavaş bir yere varma" hissi esas.
- Sigara, içki ve termos tamamen oyuncunun keyfine bırakılmış, isteğe bağlı anlar. Karakter biraz sıkıntılı, *My Summer Car* tipi.
- Karakterler yüzsüz, silik silüetler.
- Oyunun ana satış noktası güzel, prosedürel manzaralar.
- Yeni konseptlerde oyuna eklemeden önce alternatif konsept görselleri ve storyboard hazırlanmalı (kullanıcı tercihi).
- **Multiplayer (sadece tasarım, ertelendi):** 2–4 kişilik co-op konvoy, ENet (LAN/IP) ve ileride GodotSteam, hibrit otorite. Tek oyunculu kodu senkronizasyona uygun tut: deterministik seed, durumu `GameState` sinyalleriyle yönet, görselleri input'tan ayır.

## 7. Sıradaki Planlar
1. **Pack 15 (A/B/C) tamamlandı — Tüm 5 etap × 3 alt-bölge (toplam 15 alt-bölge) ve 90 chunk yoğun sefer hazır.**
2. **Sıradaki — Araç Yükseltme Sistemi (Pack 12B+):**
   - Çekme halatı / **vinç (winch)**, port bagaj yükleme, çeki demiri & römork, yardımcı yakıt deposu.
3. **Sonraki aşama:** 3 kişilik `ENet` Online Co-op.
4. **Yayın öncesi:** `DEV_INFINITE_MONEY = false` yap.

## 8. Yeni Sohbete Başlangıç Mesajı Önerisi
> "`coastline-94/docs/HANDOFF_SUMMARY.md` dosyasını oku ve Coastline '94 üzerinde kaldığımız yerden devam edelim. `yeni-oyun-projesi` klasörüne kesinlikle dokunma."
