# Proje Kuralları — Coastline '94 (Godot 4.7.2)

## GDScript Kuralları
- Tüm GDScript dosyaları **statik tipli** ve **tab girintili** olmalıdır.
- Yeni görsel, fizik veya etkileşim değişiklikleri kullanıcıya raporlanmadan önce **gerçek Godot oynanış testi ve ekran görüntüsü doğrulamasından** geçirilmelidir.

## Doğrudan Godot Playtest & Görsel Denetim Komutu
Her anlamlı değişiklikten sonra şu komutu çalıştırıp:
1. Tüm `[PLAYTEST_ASSERT]` satırlarının `PASS` olduğunu doğrula (`exit code 0`),
2. Çıktı klasöründeki ekran görüntülerini (`01_start_pov.png` – `07_pinecrest_motel.png`) inceleyerek görsel hataları (geometri, kesişim, bagaj, kokpit, ışık) raporlamadan önce düzelt:

```powershell
& "C:\Users\mehme\OneDrive\Masaüstü\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --path "c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94" "res://scenes/test_road.tscn" -- --audit=playtest --out="<OUT_DIR>"
```

## Headless Hızlı Doğrulama
```powershell
& "C:\Users\mehme\OneDrive\Masaüstü\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94" "res://scenes/test_road.tscn" --quit-after 120
```
