# Proje Kuralları — Coastline '94 (Godot 4.8-stable)

## GDScript Kuralları
- Tüm GDScript dosyaları **statik tipli** ve **tab girintili** olmalıdır.
- Yeni görsel, fizik veya etkileşim değişiklikleri kullanıcıya raporlanmadan önce **gerçek Godot oynanış testi ve ekran görüntüsü doğrulamasından** geçirilmelidir.

## Doğrudan Godot Playtest & Görsel Denetim Komutu
Her anlamlı değişiklikten sonra şu komutu çalıştırıp:
1. Tüm `[PLAYTEST_ASSERT]` satırlarının `PASS` olduğunu doğrula (`exit code 0`),
2. Çıktı klasöründeki ekran görüntülerini (`01_start_pov.png` – `07_pinecrest_motel.png`) inceleyerek görsel hataları (geometri, kesişim, bagaj, kokpit, ışık) raporlamadan önce düzelt:

```powershell
& "C:\Users\mehme\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --path "c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94" "res://scenes/test_road.tscn" -- --audit=playtest --out="<OUT_DIR>"
```

## Headless Hızlı Doğrulama
```powershell
& "C:\Users\mehme\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless --path "c:\Users\mehme\OneDrive\Documents\GodotYeniDeneme\coastline-94" "res://scenes/test_road.tscn" --quit-after 120
```

## Seans Kapanışı & GitHub Senkronizasyonu
Kullanıcı *"seans bitti"*, *"bugünlük bitti"* veya *"repoya gönder"* dediğinde şu sırayı uygula:
1. `docs/HANDOFF_SUMMARY.md` dosyasını yapılan değişiklikler ve doğrulanmış metriklerle güncelle.
2. `git status` kontrol edip ilgili değişiklikleri temiz bir mesajla commit'le.
3. Önce `git pull --rebase origin main` çalıştır (çakışma olursa dur ve kullanıcıya bildir, körü körüne ezme).
4. `git push origin main` ile `https://github.com/Sidlarb/coastline-94.git` deposuna gönder ve sonucu bildir.
