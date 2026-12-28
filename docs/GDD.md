# Coastline '94 — Oyun Tasarım Dokümanı (GDD)

> **Sürüm:** v0.1 (Faz 0 — Konsept & Faz 1 Prototip Kilidi)  
> **Motor:** Godot 4.7 (`Forward Plus`, `Jolt Physics`)  
> **Hedef Tarz:** Retro Low-Poly / Analog 90'lar Cozy-Sim Road Trip  

---

## 1. Oyun Kimliği (High Concept)

**Coastline '94**, *My Summer Car*'ın arabanla baş başa kalma, özgürlük ve dokunsallık hissini; daha rahat ve affedici bir **duraktan durağa yolculuk** döngüsüyle birleştiren birinci şahıs (isteğe bağlı 3. şahıs sürüş kameralı) bir araba sürüş ve kargo oyunudur.

Oyuncu, sabit bir ev veya üs olmadan kendi eski 90'lar station wagon / hatchback aracıyla yola çıkar:
- **Güneşli Ege sahil yolları:** Turkuaz körfez manzarası, zeytinlikler, beyaz taş duvarlar ve kıvrımlı sıcak asfalt.
- **90'lar Amerika / *Twin Peaks* kasabaları:** İçeriye ve yükseğe tırmandıkça sisli çam ormanları, ahşap telefon direkleri, kırmızı neon tabelalı moteller ve uykulu yol üstü lokantaları (*diner*).

---

## 2. Dört Temel Sütun (Core Pillars)

1. **Araban Senin Evin:** Sabit bir üs yok. Bagaj, arka koltuk, torpido ve (ileride) tavan sepeti senin yaşayan alanındır.
2. **Dokunsal Rahatlık (Simülasyon Seviyesi ~2.5):**
   - Kargoları menüden değil, **bagajı açıp fiziksel olarak yerleştirirsin**.
   - Yakıtı benzin pompasından doğrudan doldurursun; kaputu açıp ana parçaları **tak-çıkar** yöntemiyle değiştirirsin.
   - Cezalandırıcı hayatta kalma stresi yerine keyifli yol ritüelleri (motelde sabahlamak, kahve molası, radyo/kaset, yağmurda silecek).
3. **Duraktan Durağa Özgür Akış:** Benzinlikler, moteller, küçük bakkallar, tamirciler ve manzara cepleri arasında kendi hızında ilerleme.
4. **Yolun Şekillendirdiği Yükseltmeler:** Her yeni etap arabadan farklı bir yetenek ister (dik yokuş → motor/radyatör, ağır yük → süspansiyon, gece/sis → farlar, toprak yol → lastikler).

---

## 3. Temel Oynanış Döngüsü (Core Loop)

```
Durak (Benzinlik / Motel / Kasaba)
  ├─ İlan panosundan kargo işi al
  ├─ Kutuları bagaja fiziksel olarak yerleştir ve kapağı kapat
  ├─ Yakıt ve hararet durumunu kontrol et; ileride parça al/tak
  ▼
Yolculuk Etabı (2–5 dk'lık karakterli yol + opsiyonel yan cepler)
  ├─ Sürüş, kamera geçişi, far/el freni yönetimi
  ├─ Ağır/kırılgan kargo dengesi (çukurlar ve sert frenler sarsıntı yaratır)
  ▼
Varış Durağı
  ├─ Kargoları teslim bölgesine bırak → Para kazan (kırılganlık bonusu/kesintisi)
  ├─ Dönüş veya sonraki etap işi al, yakıt doldur
  └─ Yolculuğa devam et
```

---

## 4. Dünya ve Etap Yapısı

Tek parça devasa açık dünya yerine birbirine bağlanan, özenli **etap sahneleri** kullanılır:

| Etap | Tema & Atmosfer | Ana Duraklar | Durum |
|------|-----------------|--------------|-------|
| **Etap 1: Körfez Sahil Yolu** | Ege/Big Sur esintili sahil uçurumları, zeytinlikler → yükseklik arttıkça çam ormanı ve hafif sis | **Körfez Benzinlik** (Başlangıç) ↔ **Pinecrest Motel & Diner** (Varış) | Faz 1 Gri-Kutu (~1.05 km) |
| **Etap 2: Çamlık Geçidi** | Sisli *Twin Peaks* kasabası, kereste deposu, dik virajlar, yağmur ihtimali | Pinecrest Çıkışı ↔ Kereste Deposu | Uygulandı (Faz 3) |
| **Etap 3: Liman & Fener** | Akşamüstü taş kasaba, iskele, salınan balıkçı tekneleri ve dönen sahil feneri | Eski Liman ↔ Sahil Feneri (→ Feribotla Etap 1'e döngü) | Uygulandı (Faz 4) |

### Uzun Vadeli Açık Dünya Hedefi (Post-Blender)
- **Durum:** **Uygulandı!** (Blender Pack 1–3 sonrasında aktif.)
- **Tek Parça Yarımada:** Ayrı etap kapıları yerine ~`1.5 × 1.6 km` kesintisiz bir **Ege–Twin Peaks Yarımadası** (`4 × 4` chunk arazi, 3 yönlü asfalt halka + iç toprak kestirme, 5 ana durak + 2 seyir cebi, 6 uzak Ege adası ve canlı trafik).
- **Stilize Ege Denizi (`aegean_ocean.gdshader`):** Flat-shaded low-poly hareketli dalgalar, Godot 4.7 Reverse-Z `DEPTH_TEXTURE` sığ turkuaz→derin lacivert geçişi, nefes alan beyaz kıyı köpüğü ve güneş parıltısı.
- **Sıfır Konum İşaretli Saf Kağıt Yol Haritası (`Tab`):** Haritada **yalnızca yollar**, kıyı çizgisi ve durak isimleri yer alır; GPS, yürüyen ok veya *"buradasın"* işareti yoktur.
- **Doğal Yön Bulma & Kademeli Varış:** Kavşak tabelaları, kilometre taşları, torpidodaki 3D analog pusula + trip kilometre sayacı ve yüksekliğe göre açılan Ege→Twin Peaks sis/ışık geçişi.

---

## 5. Simülasyon 2.5 & Yükseltme Matrisi

### İlk Sürüm Araç Durumları
- **Yakıt (`fuel / max_fuel`):** Gaza ve hıza göre harcanır; benzin istasyonunda doldurulur.
- **Motor Sağlığı & Soğutma (`engine_condition`, `engine_heat`):** Hızlanmak motoru aşırı ısıtmaz veya yapay olarak yavaşlatmaz; aksine hız arttıkça radyatörden geçen hava soğutma sağlar. Düşük hızda ağır yük/tırmanış sıcaklığı hafif artırır. Motor ömrü (`%100`) hızdan bağımsız olarak kat edilen mesafeyle ve sert çarpışmalarla yavaşça yıpranır. Oyuncuyu doğal olarak yavaşlatan unsurlar virajlar, eğimler, yük ağırlığı ve (ileride) trafiktir.
- **Fiziksel Yük & Süspansiyon:** Bagaja kilitlenen her kutu aracın toplam kütlesini ve arka ağırlık merkezini (`center_of_mass.z`) değiştirir.
- **Kargo Bütünlüğü (`integrity`):** Kırılgan kutular sert darbelerde/sarsıntılarda hasar alır ve ödeme düşer.

### Planlanan Yükseltme Kategorileri (Faz 2–3)
| Kategori | Örnek Parçalar | Oynanış Etkisi |
|----------|----------------|----------------|
| Lastik | Eski → Asfalt / Toprak-Yağmur | Yanal tutuş, çamur ve ıslak zeminde denge |
| Motor & Radyatör | Standart → Güçlendirilmiş | Yokuş tırmanma torku, düşük hararet |
| Süspansiyon | Yumuşak → Ağır Yük Yayları | Ağır kargo taşırken arkayı toplama ve konfor |
| Farlar | Standart → Sarı Sis / Uzun Far | Gece ve *Twin Peaks* sisinde görüş |
| Kapasite | Bagaj → Tavan Sepeti / Römork | Aynı anda daha fazla fiziksel kargo |
| Kozmetik / Ruh | Kasetler, torpido süsü, boya | Kişisel bağ ve atmosfer |

---

## 6. Görsel, Kamera ve Ses Yönü

- **Görsel Dil & Kilitli 4 Ailelik Renk Paleti (Paket 4):** Retro low-poly fasetli formlar; *Altın & Toprak* (`#D9B675` → `#C88D2B` → `#9E7F3E`), *Pas & Kiremit* (`#C65D28` → `#8F321E` → `#B45136`), *Derin Çam & Ege Turkuazı* (`#1FBDB8` → `#2D7B78` → `#1F3B2E`) ve *Kireçtaşı & Islak Asfalt* (`#DDD3BE` → `#6E7464` → `#2C3036` → `#242E42`). Güneşli Ege kıyısından Twin Peaks sonbahar yaprak tüneline geçiş kesintisiz `MultiMeshInstance3D` (2.400+ örnek), çift sarı orta + beyaz kenar yol çizgileri, dökülmüş yaprak şeritleri, sarkan elektrik telleri ve 5 kümelenmiş Ege taş köyü ile sağlanır.
- **Kamera:**
  - Yürürken: Birinci şahıs (FPS).
  - Arabadayken: Kokpit (FPS) varsayılan + `C` ile 3. şahıs dış kamera geçişi.
- **Ses Hedefleri (Faz 2+):** Motor devri (pitch-mapped), rüzgar, asfalt/çakıl yuvarlanma sesi, kapı/bagaj açma-kapama, kargo tıkırtısı, 90'lar kaset/radyo.

---

## 7. GDLC Faz Yol Haritası

1. **Faz 0 — Konsept & GDD** *(Tamamlandı)*
2. **Faz 1 — Oynanabilir Gri-Kutu Prototip** *(Şu anki aşama)*
   - **Bitti Tanımı (DoD):**
     - Raycast süspansiyonlu, ağırlık hissiyatlı, farlı ve el frenli sürülebilir kutu-araba.
     - FPS yürüme, arabaya binme/inme, kokpit ↔ 3. şahıs kamera geçişi.
     - Açılır/kapanır bagaj ve kaput; fiziksel kargo kutusu alma, döndürme, bırakma, bagaja kilitleme.
     - Körfez Benzinlik ↔ Pinecrest Motel arasında çift yönlü iş panosu, teslimat bölgesi ve yakıt pompası.
     - Godot 4.7.2 headless doğrulamada sıfır hata.
3. **Faz 2 — Dikey Dilim (Vertical Slice):** *(Uygulandı)* Prosedürel motor/vites/lastik/rüzgar sesleri & 90'lar kaset radyo, trafik araçları, tepeye tam oturan ağaçlar ve kaput altı tak-çıkar parça yükseltme tezgahı.
4. **Faz 3 — Sistem Derinleştirme:** *(Uygulandı)* Dinamik gece-gündüz & sis/yağmur + silecek (`T`), ıslak yol tutuşu, **Tavan Sepeti** yükseltmesi, yol kenarı manzara/kahve cebi & toplanabilir **Kaset 3 (*Highway '94*)**, ve **Etap 2: Çamlık Geçidi** (kereste deposu).
5. **Faz 4 — Dünya İnşası:** *(Uygulandı)* **Etap 3: Liman & Fener** (Eski Liman iskelesi, salınan balıkçı tekneleri, Taş Kuyu seyir cebi, dönen Sahil Feneri + Etap 1↔2↔3↔1 yolculuk döngüsü), toplanabilir **Kaset 4 (*Harbor Twilight*)**, **Araç Boya Köşesi** (4 retro renk), kokpitte sallanan **Çam Torpido Süsü** ve kalıcı **JSON Kayıt/Yükleme** (`user://coastline94_save.json`).
6. **Faz 5 — Cila & Playtest:** Ses tasarımı, performans, UI/UX sadeleştirme ve test turları.

---

## 8. Faz 1 Kontrol Tuşları

| Eylem | Tuş |
|-------|-----|
| Yürü / Sür | `W`, `A`, `S`, `D` |
| Koş (Yürürken) | `Shift` |
| Zıpla / El Freni | `Space` |
| Etkileşim (Al, Bırak, Bin, İn, Bagaj/Kaput, Benzin) | `E` |
| Tutulan Kutunun Açısını Ayarla | `R basılı tut + Fare` / `Fare Tekerleği` |
| Kutu Açısını Düzelt | `Q` / `Orta Tık` |
| Tutulan Kutuyu Hafifçe At | `Sağ Tık` |
| Kokpit / 3. Şahıs Kamera | `C` |
| Far Aç / Kapat (Araçta) • El Feneri (Yaya) | `F` |
| Dörtlü Flaşörler | `H` |
| Sigara Yak / Çek | `G` |
| Termostan Sıcak Kahve | `J` |
| Soğuk İçecek (Çakırkeyif) | `K` |
| Kağıt Harita (GPS'siz) | `Tab` |
| Çekiş Tipi Değiştir (`RWD` / `FWD` / `AWD`) | `V` |
| Kaset Radyo (`Kapat` / `Parça 1` / `Parça 2`) | `M` |
| Silecek Aç / Kapat | `T` |
| Arabayı Düzelt (Devrilince) | `R` |
| Fare İmleci Kilitle / Çöz | `Esc` |
