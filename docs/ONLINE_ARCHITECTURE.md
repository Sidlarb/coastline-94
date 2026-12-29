# Online Convoy Mimarisi (2–4 Oyuncu • Steam SDR & ENet UDP)

Bu doküman Yiğit ve Hamza için *Coastline '94* Online Convoy (co-op konvoy) altyapısının teknik özetidir.

## Temel İlkeler & İzolasyon
- **Sıfır çakışma:** Hamza'nın araç/garaj/radyo dosyalarına (`scripts/vehicle/*`, `scenes/vehicle/*`, `scripts/world/starter_garage.gd`), `autoloads/audio_manager.gd`, `autoloads/game_state.gd`, `project.godot` ve `tools/playtest_audit.gd` dosyalarına **hiç dokunulmamıştır**.
- **Kalıcı yönetici:** `ConvoyNetManager.get_or_create(tree)` düğümü `/root/ConvoyNetManager` yolunda `SceneTree.root` altına eklenir; route/seed değişip `grand_tour.tscn` yeniden yüklendiğinde bağlantı kopmaz.
- **Çift taşıma katmanı (`ConvoyTransport`):** Hem **GodotSteam 4.24 `SteamMultiplayerPeer` (Valve SDR, AppID `480` Spacewar — sıfır VPN / sıfır port / sıfır IP)** hem de **Direct ENet UDP (`24594`)** aynı `@rpc` + `ConvoyPacket` hattını paylaşır.
- **Trafik baskılama:** Online konvoy aktifken NPC trafik arabaları `GrandTourWorld.set_convoy_traffic_suppressed(true)` ile temizlenir; bağlantı kesilince geri açılır.

## Dosya Yapısı (`scripts/net/` & `addons/godotsteam/`)
| Dosya | Sınıf / Görev |
|---|---|
| `addons/godotsteam/` | GodotSteam 4.24 GDExtension (yalnızca Windows x64, **8.25 MB**) |
| `steam_appid.txt` | Test AppID: **`480`** (*Spacewar*) |
| `convoy_transport.gd` | `ConvoyTransport` (`ENetMultiplayerPeer` + `SteamMultiplayerPeer` sarmalayıcısı, RTT ms, TX/RX KB/s ölçümü) |
| `convoy_packet.gd` | `ConvoyPacket` (`StreamPeerBuffer` binary codec, little-endian, sınır ve NaN/Inf korumalı) |
| `remote_car_proxy.gd` | `RemoteCarProxy` (`AnimatableBody3D`, gerçek Blender GLB'ler, boya/far/fren/dörtlü/kapı-kaput-bagaj animasyonu, tekerlek dönüş/yön, buhar VFX, prosedürel 3D çift ton korna, nametag + mesafe, güvenli tampon çarpışma `Area3D`) |
| `remote_player_proxy.gd` | `RemotePlayerProxy` (`Node3D`, `npc_mechanic.glb` avatarı, yürüyüş bob, gerçek `SpotLight3D` fener, nametag + mesafe; yalnızca `on_foot == true` iken görünür) |
| `convoy_net_manager.gd` | `ConvoyNetManager` (RPC relay, adaptif 20/4 Hz gönderim, dünya/saat/hava senkronizasyonu, `regroup_to_friend()`, `CanvasLayer` HUD hapı) |

> **Korna Notu:** `CarController` içinde henüz yerel bir korna tuşu bulunmadığı için `ConvoyNetManager` araç sürerken geçici olarak **`[X]`** tuşunu (UI focus yokken) senkronize konvoy kornası olarak gönderir. İleride `CarController`'a korna eklendiğinde tek satırla bağlanabilir.

## İkili Paket Formatı (`ConvoyPacket`)
Araçtayken **32 byte**, yaya iken **46 byte** (little-endian `StreamPeerBuffer`):

| Alan | Tip | Boyut | Açıklama |
|---|---|---|---|
| `pos` | `3× float32` | 12 B | Araç dünya konumu |
| `vel` | `3× int16` | 6 B | Hız (`×100`, clamped `±327.67 m/s`) |
| `rot_euler` | `3× int16` | 6 B | Euler açıları (`×10000`, `[-π, π]` sarılı) |
| `steer_i8` | `int8` | 1 B | Direksiyon açısı (`×100`) |
| `flags_u16` | `uint16` | 2 B | `headlight_mode`(2b), `braking`, `hazards`, `door_l`, `door_r`, `hood`, `trunk`, `on_foot`, `overheat_steam`, `horn`, `flashlight`, `spec_idx`(2b: `0=wagon, 1=touring_sedan, 2=compact_4x4`) |
| `paint_rgb` | `3× uint8` | 3 B | Aktif araç boya rengi |
| `seq_u16` | `uint16` | 2 B | Sıra numarası (wrap-around korumalı) |
| *(Yaya ek)* `player_pos` | `3× float32` | 12 B | Sürücü dünya konumu (yalnızca `on_foot`) |
| *(Yaya ek)* `player_yaw_i16` | `int16` | 2 B | Sürücü yönü (`×10000`, `[-π, π]`) |

## Bant Genişliği Bütçesi
Adaptif gönderim hızı: hareket/direksiyon/fren/korna/dörtlü varken **20 Hz**, park halinde **4 Hz**.
- **Hareket halinde (20 Hz):** `20 × 32 B = 640 B/s` ham payload (**~0.6–0.9 KB/s** UDP/ENet başlığı dahil)
- **Park halinde (4 Hz):** `4 × 32 B = 128 B/s` ham payload (**~0.15 KB/s**)
- **Ölçülen gerçek değer (2-örnekli ENet loopback + D3D12):** **`0.38–0.56 KB/s` TX / `0.15–0.69 KB/s` RX** (`24–43 ms` yerleşmiş localhost RTT; tek oyunculu `23/23` regresyon temiz, trafik `0` online → `4` offline).
- **Dünya/saat/hava senkronu (`rx_world_sync`):** 5 saniyede bir veya değişimde güvenilir RPC (`reliable`).
- **Tampon dokunuşu (`rx_bump_impulse`):** İmpuls `<= 1400.0` ve delta-V `<= 2.6 m/s` sınırıyla Jolt fizik patlamaları engellenir.

## Steam ile Nasıl Bağlanılır? (`AppID 480` • Valve SDR — Önerilen)
**Sıfır VPN, sıfır port yönlendirme, sıfır IP girişi.** *(Proje kökünde `steam_appid.txt = 480` mevcuttur; Steam istemcisi açık olmalıdır.)*

1. **Steam'i Açın:** Hem Yiğit hem Hamza arka planda kendi Steam hesaplarıyla giriş yapmış ve Steam arkadaşı olmalıdır.
2. **Host Oluştur:** Oyunda `[Esc] → Online Convoy (Co-op) → Host Steam Lobby` (arkadaşlara özel `LOBBY_TYPE_FRIENDS_ONLY`, max 4 oyuncu).
3. **Davet Et / Katıl:** Host `Invite Steam Friend` butonuna basıp Steam Overlay üzerinden davet gönderir (ya da `Lobby ID` paylaşılır; arkadaşınız `Join Steam Lobby` veya `+connect_lobby <id>` ile doğrudan Valve SDR üzerinden katılır).

> **Çevrimdışı Güvenlik:** Steam kapalıysa oyun **çökmez** ve `restartAppIfNecessary` çağırmaz; yalnızca `get_steam_status()` içinde `"Steam client is not running."` döner ve Direct ENet UDP kesintisiz çalışır.

## Alternatif: Direct ENet UDP (LAN / Tailscale / Radmin VPN)
Varsayılan port: **UDP `24594`** (en fazla 4 oyuncu: 1 Host + 3 Client).

1. **Aynı Ağ (LAN):**
   - Host: `Pause Menu → Online Convoy (Co-op) → Host Convoy` (port `24594`).
   - Client: Host'un yerel IPv4 adresini (`ipconfig`, örn. `192.168.1.42`) yazıp `Join Convoy`.
2. **İnternet Üzerinden (Tailscale veya Radmin VPN):**
   - Her iki oyuncu ücretsiz **Tailscale** veya **Radmin VPN** kurup aynı özel ağa katılır.
   - Host'un sanal VPN IP adresini (örn. `100.x.x.x` veya `26.x.x.x`) Client `Host IP / VPN` kutusuna girer ve `Join Convoy` tıklar. Port yönlendirme gerekmez!
3. **Buluşma / Rota Eşitleme:**
   - Client bağlandığında Host'un `expedition_id` ve `world_seed` değerleri farklıysa otomatik olarak aynı harita/rotaya geçer ve `time_of_day` / `weather_mode` eşitlenir.
   - Uzakta kalırsanız `Pause Menu → Online Convoy → Regroup to Friend` ile arkadaşınızın ~8 m arkasına ışınlanabilirsiniz.

## `SteamMultiplayerPeer` Detayları
GodotSteam 4.24 (`windows.debug/release.x86_64`) üzerinde `SteamMultiplayerPeer` yerel olarak mevcuttur:
- `host_with_lobby(lobby_id)` ve `connect_to_lobby(lobby_id)` kullanılır (`no_delay = true`, `server_relay = true`).
- `ConvoyPacket`, `RemoteCarProxy`, `RemotePlayerProxy` ve `ConvoyNetManager` içindeki tüm `@rpc` akışı (`rx_state_packet`, `rx_world_sync`, `rx_hello`, `rx_peer_name`, `rx_bump_impulse`) ENet ve Steam SDR üzerinde **birebir aynı** çalışır.
