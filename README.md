# OpenWorld Driving Simulator

Prototype awal game simulator mobil 3D untuk Android, dibuat dengan Godot 4 dan GDScript.

## Status prototype 0.1

- Scene 3D utama.
- Mobil pemain berbasis VehicleBody3D dan empat VehicleWheel3D.
- Jalan aspal lurus, marka jalan, bahu jalan, pepohonan, dan bangunan placeholder.
- Kamera third-person mengikuti mobil.
- Kontrol layar sentuh: kiri, kanan, gas, dan rem.
- Tampilan kecepatan dalam km/jam.
- Renderer kompatibilitas untuk target perangkat mobile.

## Membuka proyek

1. Pasang Godot 4 yang kompatibel di perangkat pengembangan.
2. Buka folder repository ini sebagai proyek Godot.
3. Jalankan scene utama `res://scenes/main.tscn`.

## Kontrol

- Tombol kiri/kanan: kemudi.
- GAS: akselerasi.
- REM: pengereman.

## Catatan

Ini adalah fondasi playable awal, belum merupakan simulator realistis final. Model mobil, suara mesin, interior cockpit, transmisi, tuning suspensi/ban, lalu lintas NPC, dan dunia terbuka yang lebih luas akan ditambahkan bertahap. Geometri saat ini dibuat dari primitive 3D agar proyek bisa diuji sebelum aset final tersedia.
