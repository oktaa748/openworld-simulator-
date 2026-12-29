# OpenWorld Driving Simulator

Game prototype 3D untuk Android menggunakan Godot 4 dan GDScript. Proyek ini sekarang memiliki alur terintegrasi dari login lokal, menu utama, garasi, sampai test drive.

## Fitur yang sudah disiapkan

- Login lokal memakai nama pemain (demo/offline, belum memakai server atau akun online).
- Main menu.
- Garasi dengan tiga pilihan kendaraan demo: Vortex S, Arrow GT, dan Terra X.
- Tampilan preview kendaraan 3D dan tombol ganti mobil.
- Test drive dengan dunia jalan raya, marka, pepohonan, dan bangunan.
- Kontrol layar sentuh: setir kiri/kanan, gas, rem.
- Kamera third-person chase dan kamera cockpit/POV.
- Speedometer km/jam.
- Arah depan kendaraan disusun mengikuti sumbu maju Godot VehicleBody3D (lokal -Z), agar gas mendorong kendaraan ke arah moncong.

## Membuka di Godot Android Editor

1. Unduh ZIP repository terbaru dari GitHub.
2. Ekstrak ZIP ke folder baru.
3. Buka Godot 4 Android Editor, lalu impor folder proyek yang berisi `project.godot`.
4. Jalankan proyek / scene utama.

## Catatan penting

- Login saat ini hanya profil lokal untuk demo. Tidak ada password atau autentikasi online.
- Kendaraan dan lingkungan masih dibuat dari mesh prosedural/primitive Godot, bukan model kendaraan profesional dari Blender.
- Tiga mobil adalah variasi visual dan parameter performa demo; belum merupakan kendaraan berlisensi atau simulasi spesifikasi nyata.
- Kode belum dijalankan melalui Godot di perangkat pengguna, jadi pemeriksaan runtime dan penyesuaian performa Android tetap perlu dilakukan setelah impor.
- Renderer menggunakan Compatibility agar lebih sesuai untuk perangkat mobile.
