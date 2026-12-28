# Coastline '94 — Araç Fiziği Anayasası

> Bu doküman *Coastline '94* aracının tüm süspansiyon, ağırlık transferi, direksiyon, yüzey tutuşu ve kaza fiziği kararlarını kalıcı olarak tanımlar. Yapılan her araç fiziği değişikliği aşağıdaki kurallara uymak ve `tools/playtest_audit.gd` testlerinden geçmek zorundadır.

---

## 1. Hedef Sürüş Hissi: "Cozy-Chill + Emergent Komedi"
- **Normal sürüş (40–75 km/h, asfalt):** Akıcı, yormayan, güvenli ve canlı bir 90'lar station wagon hissi.
- **Zorlanan sürüş (yüksek hızda keskin viraj, tümsek, kum banket):** Ağırlık transferi, esnek gövde yatması ve kayma belirginleşir; oyuncu hata yaparsa eğlenceli/komik kazalar yaşanabilir.
- **Motor ve hız ilişkisi:** Hızlanmak motoru aşırı ısıtmaz veya yapay olarak yavaşlatmaz. Oyuncuyu doğal olarak yavaşlatan şeyler viraj, eğim, yük ağırlığı, zemin ve trafiktir.

---

## 2. Asla Ters Dönmeyecek Temel Fizik Yasaları (`r × F`)

Tüm boyuna ve yanal lastik kuvvetleri **mutlaka ağırlık merkezinin (`center_of_mass.y`) ALTINDAN** uygulanır:

| Durum | Fiziksel Tepki | Doğrulama Koşulu |
|-------|---------------|------------------|
| **Kalkış (*Squat*)** | Arka süspansiyon çöker, **burun kalkar** | `(-global_basis.z).y` artar |
| **Fren (*Brake Dive*)** | Ön süspansiyon çöker, **burun öne dalar** | `(-global_basis.z).y` azalır |
| **Viraj (*Outward Roll*)** | Sola dönerken gövde sağa (dışa), sağa dönerken sola (dışa) yatar | `global_basis.y.dot(flat_right) > 0` (sola dönüşte) |

---

## 3. Süspansiyon, Denge ve Yüzey Tutuşu
- **Süspansiyon (Asimetrik Amortisör):** Yumuşak ve ifadeli 90'lar station wagon yayları (`spring_stiffness = 14800`) ile asimetrik **Bump / Rebound** sönümleme:
  - **Sıkışma (*Bump*):** `bump_damping = 1950` — çukurları, kalkış çökmelerini ve fren dalışlarını canlı hissettirir.
  - **Açılma (*Rebound*):** `rebound_damping = 3050` — yayların zıplayıp sekmesini engeller, ağır bagaj yükünde oturaklı sönüm sağlar.
  - **Yükseltme (*Ağır Yük Yayları*):** `spring_stiffness = 17600`, `bump_damping = 2350`, `rebound_damping = 3550`, `anti_roll_stiffness = 4900`.
- **Denge Çubuğu (*Anti-Roll Bar*):** Orta sertlik (`anti_roll_stiffness = 3800`, clamp `±3200 N`) — normal virajda devrilmez, çok zorlandığında komik yatmalara ve kazalara açıktır.
- **Yüzeyler:**
  - `surface_asphalt` (yol ve istasyon alanları): tam tutuş (`mu = 1.0`), düşük yuvarlanma direnci.
  - `surface_dirt` (kum / çakıl banketler): daha gevşek tutuş (`mu = 0.68`, Arazi Lastiği ile `+0.24`), yüksek yuvarlanma direnci — bankete düşmek arabayı canlı şekilde sallar.
  - Yağmurda asfalt tutuşu `×0.86`, toprak/banket tutuşu `-0.12` (taban `0.50`) olarak düşer.
- **Direksiyon:** Oturaklı ve doğal (`max_steer_angle = 0.54 rad`, `0.38..1.0` hız ölçeği), viraj çıkışında kendini rahatça toplar (`steer_rate = 6.8 / 10.0`, `angular_damp = 0.62`).

---

## 4. Çekiş & Kaza Kurtarma Sigortası
- **Değiştirilebilir Çekiş (`V`):** Normal/hafif dönüşlerde sakin ve oturaklıdır; **eşik kapılı `push_factor`** (`smoothstep(0.22, 0.44, |steer|) * smoothstep(7.0, 16.0, speed)`) sayesinde yalnızca yüksek hızda sert direksiyon ve gazla *abarttığında* her çekiş karakteri belirginleşir:
  - **`RWD` (Arkadan İtiş — Sert Virajda *Oversteer*):** Sert dönüş + gazda (`>0.25`) arka tutuş yumuşakça sönümlenir (`1.0 - push_factor * drive_ratio * 0.34`, alt sınır `0.64`), ön `×(1 + 0.06 * push_factor)`.
  - **`FWD` (Önden Çekiş — Sert Virajda *Understeer*):** Sert dönüş + gazda ön tutuş açılır (`1.0 - push_factor * drive_ratio * 0.40`, alt sınır `0.58`), arka `×(1 + 0.10 * push_factor)`; gazı bırakınca ön hemen içe toplar.
  - **`AWD` (4x4 — Dengeli Ralli Tutuşu):** `45/55` tork dağılımı, dört teker dengesi (`×1.05`, hafif `0.10` washout, alt sınır `0.86`) ve toprak/yağmurda `+0.08` ekstra tutuş.
- **Hafif Anti-Spin:** Aşırı savrulmada (`|yaw_rate| > 1.65`) nazikçe devreye girer (`185.0`).
- **Devrilme Kurtarma:** Araba devrilip durduğunda içeride **`[R]`** tuşuyla kolayca düzeltilir — kazalar komik kalır, oyuncuyu asla bıktırmaz.

---

## 5. Araç Fiziği v2 — 3 Modüllü Geri Besleme Mimarisi (*Wassimulator* Referanslı)

*Wassim Alhajomar — "Programming Vehicles in Games" (BSC 2025)* mimarisi temel alınarak üç modül birbirini sürekli besleyecek şekilde kurgulanmıştır:

### Modül 1: Motor & Şanzıman (Çift Yönlü Geri Besleme)
- **Tork Eğrisi (`_sample_engine_torque`):** Sabit kuvvet yerine RPM'e bağlı parçalı doğrusal tork eğrisi:
  - **Stok (2.0L Wagon):** `peak_engine_torque = 210 Nm`, `redline_rpm = 6000 RPM` (tepe tork `3800 RPM`).
  - **Çift Karbüratör Yükseltmesi:** `peak_engine_torque = 265 Nm`, `redline_rpm = 6400 RPM` (tepe tork `4300 RPM`, üst devirlerde daha canlı).
  - **Motor Aşınması:** Sadece `engine_condition < 20%` altında hafif güç düşüşü (`0.78..1.0`); hız veya sıcaklık kaynaklı yapay yavaşlatma **kesinlikle yoktur**.
- **Dişli Oranları:** 4 ileri `gear_ratios = [3.55, 2.38, 1.72, 1.32]`, geri `3.15`, son dişli `final_drive_ratio = 3.90`, aktarma verimi `0.84`.
- **RPM Tabanlı Otomatik Vites:** Gaz açıklığına göre vites büyütme (`3650..4750 RPM`) ve küçültme (`1850..2350 RPM`) eşikleri, yumuşak tork konvertörlü geçiş (`0.09s`, `%55` tork korunumu), `0.38s` geçiş bekleme süresi ve toprak patinajında gereksiz erken vites büyütmeyi önleyen `eval_rpm` koruması.
- **Çift Yönlü Senkronizasyon (*Chase the Target*):** Tahrikli tekerleklerin ortalama açısal hızı (`_wheel_omega`) motor devrini (`engine_rpm`) besler. Canlı RPM değeri doğrudan `AudioManager` motor sesi perdesine ve HUD göstergesine bağlıdır.

### Modül 2: Lastik Modeli (*Slip Angle* + Pacejka-Lite)
- **Gerçek Kayma Açısı:** `slip_angle = atan2(lat_vel, max(|long_vel|, 2.0))`.
- **Tepe Noktalı Pacejka-Lite Eğrisi:** `-sin(C * atan(B * slip_angle)) * max_lat_f` (`pacejka_b = 7.0`, `pacejka_c = 1.48`). Oturaklı baz değerler `front_mu_lat = 1.16`, `rear_mu_lat = 1.18`, `front_mu_long = 1.14`, `rear_mu_long = 1.14`, el freni `0.32`.
- **Düşük Hız Kararlılığı:** `1.8..3.2 m/s` bandında doğrusal sönümlemeli düşük hız tutuşundan Pacejka eğrisine yumuşak geçiş yapılır (`0` hızda titreşim olmaz).
- **Tekerlek Başı Dönüş (`_wheel_omega[0..3]`):** Aşırı torkta patinaj, sert frende kısmi kilitlenme, havalandığında boşta devirlenme ve bağımsız görsel tekerlek dönüşü.
- **Yükseltilmiş Tutuş (*Arazi Lastikleri*):** `front_mu_lat = 1.26`, `rear_mu_lat = 1.16`, `front_mu_long = 1.24`, `rear_mu_long = 1.20`, `dirt_mu_bonus = +0.26`.

### Modül 3: Sürtünme Çemberi (*Friction Circle / Combined Slip*)
- **Tek Tutuş Elipsi:** Her lastikte boylamasına (`raw_long_f / max_long_f`) ve yanal (`raw_lat_f / max_lat_f`) kuvvetler `sqrt(nx² + ny²) <= 1.0` sınırına normalize edilir.
- **Doğal Sürüş Karakteri:** Yapay `cornering_under_power` çarpanları kaldırılmıştır. RWD virajda gaza yüklenince arkadan doğal kayar (*oversteer*), FWD önden açılır (*understeer*), AWD dengeli çeker.
- **Fren Dengesi:** Ön `%62` / arka `%38` (`0.31 / 0.19` tekerlek başı) fren dağılımı ve boşta hafif motor freni.

### Otomatik Doğrulama Kriterleri (`tools/playtest_audit.gd`)
1. `accel_nose_lifts_squat` — kalkışta burun kalkışı
2. `left_turn_leans_outward` — sola virajda dışa yatma
3. `brake_nose_dives` — frende burun dalışı
4. `auto_gear_upshifted` — RPM tabanlı vites büyütme
5. `v2_rpm_feedback_active` — canlı RPM > `2400`
6. `v2_slip_angle_active` — gerçek kayma açısı > `0.04 rad`
7. `v2_wheel_omega_and_fc` — tekerlek dönüşü > `20 rad/s` ve sürtünme çemberi devrede (`fc_clamped=true`)
8. `no_speed_overheat`, `chase_cam_zero_jitter`, `car_stable_upright`
