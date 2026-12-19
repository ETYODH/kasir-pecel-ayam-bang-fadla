# Bang Fadla POS

Aplikasi kasir offline untuk **Pecel Lele & Ayam Penyet Bang Fadla**.

- Platform: Android (smartphone & tablet)
- Stack: Flutter (Material 3) + Provider + SQLite (sqflite) + SharedPreferences
- Printer: Bluetooth Thermal ESC/POS 58mm
- Mode: **Offline only** (tanpa backend/API/database online)

## Fitur
- Dashboard ringkasan harian (pendapatan, transaksi, item terjual, total Tunai/QRIS)
- Kasir: katalog produk, cari/filter kategori, keranjang, catatan, hitung total otomatis
- Pembayaran Tunai (nominal cepat + kembalian otomatis) & QRIS (konfirmasi manual kasir)
- Simpan transaksi + detail item ke SQLite (aman dari double-submit)
- Manajemen Produk (CRUD, foto, aktif/nonaktif) & Kategori
- Riwayat transaksi + detail + filter tanggal/metode + cari nomor
- Cetak struk Bluetooth thermal 58mm (tes cetak, cetak, cetak ulang, auto-print)
- Pengaturan usaha, printer, dan **ukuran font (bisa diatur)**

## Struktur Folder
`	ext
lib/
  app.dart                # Shell/navigasi utama
  main.dart               # Entry point + provider setup
  core/                   # constants, database, theme, utils
  data/                   # models, repositories (SQLite)
  features/               # dashboard, cashier, products, categories, transactions, printer, settings
  shared/widgets/         # widget bersama
assets/images/            # logo & foto menu
`

## Menjalankan (Development)
`ash
flutter pub get
flutter run
`

## Cek Kode
`ash
flutter analyze
`

## Build Android APK
`ash
flutter build apk --release
`
Output: uild/app/outputs/flutter-apk/app-release.apk

> Catatan: untuk rilis produksi, konfigurasikan signing keystore Android.

## Build Web (preview)
`ash
flutter build web --release
`
Output: uild/web

## Deploy ke Vercel (Web Preview)
Project ini adalah aplikasi Android/offline. Build web bisa di-deploy ke Vercel untuk **preview UI** (fitur Bluetooth/SQLite native tidak setara dengan Android).

Repo ini sudah menyertakan ercel.json (build Flutter web saat deploy).

Langkah umum:
1. Push repo ke GitHub.
2. Import repo di Vercel.
3. Deploy (Vercel akan menjalankan build command dari ercel.json).

Alternatif lokal:
`ash
flutter build web --release
# lalu deploy folder build/web sebagai static site
`

## Catatan Printer
- Gunakan printer thermal Bluetooth yang mendukung **ESC/POS** (58mm).
- Pair printer dulu lewat pengaturan Bluetooth Android.
- Jika printer tidak terhubung/gagal cetak, transaksi tetap tersimpan dan bisa dicetak ulang dari Riwayat.

## Identitas Usaha
- Nama: Pecel Lele & Ayam Penyet Bang Fadla
- Alamat: Jl. M Yusuf 1 No 14A, Sukmajaya, Depok
- Kontak: 0812-1241-0394