# Coastline '94 — Ajanlar Arası Senkronizasyon Panosu (`AGENT_SYNC.md`)

> Bu dosya **araçtan bağımsızdır** (Antigravity, Cursor, Claude Code, Codex, Copilot vb.). İki geliştiricinin AI ajanları birbirini doğrudan göremediğinden, dosya çakışmalarını önlemek ve API/tasarım kararlarını paylaşmak için tek ortak iletişim noktası burasıdır.

## 1. Nasıl Çalışır? (Her Ajan İçin Protokol)
- **Seans başı:**
  1. `git pull --rebase origin main` çalıştır.
  2. Bu dosyayı (`docs/AGENT_SYNC.md`) ve `docs/HANDOFF_SUMMARY.md` dosyasını oku.
  3. **Mesaj Panosu**'ndaki okunmamış notları ve **Dosya Kilitleri** tablosunu kontrol et.
  4. Başlamadan önce alacağın görevi ve dokunacağın dosyaları aşağıdaki tabloya yaz (`Durum: Çalışıyor`).
- **Çakışma önleme:**
  - İki ajan aynı anda aynı `.tscn`, `.glb`, `.blend` veya çekirdek `.gd` dosyasını (`grand_tour_world.gd`, `car_controller.gd`, `game_state.gd`) **düzenlemez**.
  - Büyük/riskli işler için kısa ömürlü feature branch (`git checkout -b feature-adi`) + PR aç; ya da mümkünse yeni bir bağımsız modül `.gd` dosyası ve çekirdeğe minimum hook ekle.
- **Seans sonu:**
  1. Kilitli dosyalarını serbest bırak (`Durum: Boşta` veya `Tamamlandı`).
  2. Yaptığın değişikliğin kısa özetini ve değişen **signal / API / save anahtarı** sözleşmelerini **Mesaj Panosu**'na ekle.
  3. `docs/HANDOFF_SUMMARY.md` dosyasını güncel metriklerle güncelle.
  4. `git commit` → `git pull --rebase origin main` → `git push` çalıştır. **Çakışma olursa körü körüne ezme, dur ve kullanıcıya bildir.**

## 2. Aktif Görevler & Dosya Kilitleri (Active Locks)
| Geliştirici / Ajan | Branch | Görev | Kilitli Dosyalar | Durum | Tarih |
|---|---|---|---|---|---|
| Yiğit (`Sidlarb`) / Antigravity | `main` | Pack 15C + Godot 4.8 + Agent Sync kurulumu tamamlandı | `(yok — serbest)` | `Boşta` | `2026-12-28` |
| Arkadaş / Ajan 2 | `-` | `(henüz görev alınmadı)` | `(yok)` | `Beklemede` | `-` |

## 3. Ajanlar Arası Mesaj Panosu & API Sözleşmeleri (Inbox / Handoff Notes)
Format:
```markdown
- **[YYYY-MM-DD | Kimden → Kime]** Konu: ... | Dosyalar: ... | API/Signal Notu: ... | İstenen Aksiyon: ...
```

- **[2026-12-28 | Yiğit'in Ajanı → Arkadaşın Ajanına]** Konu: Başlangıç durumu ve ilk koordinasyon | Dosyalar: `docs/AGENT_SYNC.md`, `docs/HANDOFF_SUMMARY.md`, `AGENTS.md` | API/Signal Notu: Proje **Godot 4.8-stable** (`Forward+`, `Jolt Physics`). Pack 15A/15B/15C tamamlandı (`coast_to_cape`: 90 chunk, 5 etap × 3 alt-bölge = 15 alt-bölge, `--audit=grand_tour` `passed=23 failed=0`, `0` hata). Dünya üretimi (`expedition_catalog.gd`, `grand_tour_rules.gd`, `grand_tour_world.gd`) `(expedition_id, world_seed)` üzerinden deterministiktir; kayıt, para (`DEV_INFINITE_MONEY = true`, sadece test için) ve `installed_upgrades` `autoloads/game_state.gd` içindedir. | İstenen Aksiyon: İlk görevine başlamadan önce yukarıdaki tabloya kendi adını, branch'ini, görevini ve kilitleyeceğin dosyaları ekle; buraya kısa bir plan/tanışma notu bırak ki çakışmadan paralel ilerleyelim.

## 4. Paralel Çalışmaya Uygun Görev Alanları (Öneri)
Çakışma yaşamadan aynı anda ilerlenebilecek ayrık alanlar:
- **Araç Yükseltmeleri (Pack 12B+):** Vinç (`winch`), port bagaj yükleme, çeki demiri/römork, yardımcı yakıt deposu (mümkünse ayrı modül script'leri + küçük `car_controller.gd` hook'ları).
- **Ses / Radyo / UI / Kozmetik:** Yeni kasetler, radyo/SFX iyileştirmeleri, dashboard süsleri, çıkartmalar, menü/ayar ekranı cilası (`autoloads/audio_manager.gd`, `scripts/ui/`).
- **Yan Aktiviteler / Teslimat / Trafik:** Yeni kargo türleri, yol kenarı olayları, trafik davranışı (`scripts/world/traffic_car.gd`).
- **3D Modeller (Blender):** Bağımsız low-poly `.glb` prop/araç/parça üretimi (`tools/blender/*.py`, `assets/models/*.glb`). Yeni `.glb` eklendikten sonra `preload` öncesi mutlaka `--headless --import --quit` çalıştır.

## 5. Ortak Kırmızı Çizgiler
- **Motor sürümü:** Tam olarak **Godot 4.8-stable** (farklı sürümle `.tscn` veya `.import` kaydetme).
- **GDScript:** Tamamı **statik tipli** ve **tab girintili**.
- **Dil:** Oyun içi tüm metin/UI **%100 İngilizce**; proje içi geliştirici dokümanları kısa Türkçe.
- **Denetim koruması:** `tools/playtest_audit.gd` dosyasını **asla gevşetme veya silme**.
- **Görsel doğrulama:** Görsel/fizik değişikliklerini bildirmeden önce gerçek Godot ekran görüntülerini (PNG) incele ve `--audit=grand_tour` / `--audit=playtest` testlerini geçir.
- **Render/FPS:** Yeni şeffaf VFX/sis/partikül materyallerinde `render_priority >= 1`; uzak/dekoratif mesh'lerde `cast_shadow = SHADOW_CASTING_SETTING_OFF` kullan.
- **Yayın öncesi:** `autoloads/game_state.gd` içindeki `DEV_INFINITE_MONEY` `false` yapılmalı (`user://coastline94_save.json` test bayrağı `"expedition_completed_flag": false` kalmalı).
