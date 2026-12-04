# AegisLedger

Offline-first personal finance manager untuk Android dan desktop, dengan gamification dan character reaction.
Dokumen produk: [PRD.MD](PRD.MD) · desain teknis: [AegisLedger_TDD_v0.1.md](AegisLedger_TDD_v0.1.md) · review: [ADVISE.MD](ADVISE.MD) · keputusan: [docs/adr](docs/adr/README.md).

## Status milestone

| Milestone | Isi | Status |
|---|---|---|
| M0 — Technical spikes | Skeleton Flutter, Drift + SQLite3MultipleCiphers, secure-storage key lifecycle, build Android | ✅ (enkripsi terbukti di Windows host, APK Android ter-build) · ⏳ OCR, TTS spike |
| M1 — Core ledger | Akun, kategori, income/expense/transfer, split, saldo, pencarian, pagination, CSV | ✅ |
| M2 — Security & reports | Backup/restore terenkripsi, key recovery, dashboard, laporan, PDF | ✅ |
| M3 — Goals & gamification | Goals, budgets, alokasi virtual, XP, streak, achievement | ✅ |
| M4 — Character & static voice | Pack importer + validator, roster, affection tier, dialogue resolver, portrait, voice clip, mute/cooldown | ✅ |
| M5 — Receipt OCR | ML Kit / Tesseract, zero-retention | ✅ (parser & pipeline teruji; OCR di perangkat nyata belum diuji) |
| M6 — Optional offline TTS | sherpa-onnx | ✅ (teruji dengan model Indonesia sungguhan di Windows; belum di HP) |

## Yang sudah berfungsi

**Ledger (M1)**
- Akun/dompet multi-mata-uang (IDR default), saldo awal, arsip, ganti nama.
- Tombol mata untuk menyembunyikan saldo dan ringkasan (`Rp ••••••`), tersimpan sampai dibuka lagi.
- Pemasukan, pengeluaran, transfer antar-akun (transfer tidak dihitung income/expense).
- Split multi-kategori (total = nominal), kategori/subkategori bawaan + custom, tag (`#impulsive`, `#needs`, …).
- Saldo diturunkan dari transaksi; transaksi posted tidak dihapus tetapi di-*void* (audit).
- Daftar transaksi keyset-pagination 50 baris, pencarian, filter.
- Transactional outbox: event ditulis atomik bersama transaksi, diproses ulang saat startup, kegagalan consumer tidak membatalkan transaksi.

**Keamanan, backup & laporan (M2)**
- Database terenkripsi SQLite3MultipleCiphers; kunci 256-bit di OS secure storage; *fail closed*.
- Backup `.ael`: Argon2id (m=19 MiB, t=2) + AES-256-GCM, header diautentikasi (AAD), batas parameter anti-DoS.
- Restore: dekripsi → verifikasi checksum per tabel → staging in-memory → integrity check (FK, total split, enum, mata uang) → penggantian dalam **satu transaksi SQLite**. Gagal = database aktif tidak berubah. Backup schema v1 tetap bisa dipulihkan di aplikasi v2.
- Key recovery: kalau database tidak bisa dibuka, recovery screen bisa memulihkan dari backup. File lama hanya diganti nama (`*.unreadable-<waktu>`), tidak dihapus.
- Laporan harian/mingguan/bulanan/tahunan; ekspor CSV (aman dari formula injection) dan PDF.

**Target, anggaran & gamification (M3)**
- Anggaran mingguan/bulanan per kategori (kategori induk mencakup subkategori), dihitung dari split pengeluaran, bukan transfer. Peringatan sekali per ambang per periode (default 80/90/100%, bisa diubah).
- Target tabungan dengan **alokasi virtual**: tidak membuat transaksi dan tidak mengubah saldo. Ada tenggat dan saran "perlu Rp X/bulan", serta peringatan bila total alokasi melebihi saldo.
- Alokasi otomatis yang transparan: persentase tiap pemasukan, filter akun sumber, batas per pemasukan, prioritas, dan mode konfirmasi (usulan → konfirmasi/abaikan). Jika pemasukan di-void, alokasinya ikut dibatalkan.
- XP berbasis kebiasaan, bukan nominal: mencatat (maks. 10×/hari), check-in harian, milestone streak, kontribusi target, target tercapai, anggaran terjaga, bulan surplus, dan backup. XP pencatatan ditarik lagi bila transaksi di-void. Setiap aturan punya versi, dan riwayat XP menampilkan alasannya.
- Streak harian di zona waktu laporan. Tombol "hari ini tanpa transaksi" menjaga streak di hari hemat, dan freeze (1 per 7 hari, maks. 2) menutup hari libur.
- 15 achievement dan level dengan gelar. Gamification bisa dimatikan atau direset tanpa menyentuh ledger.
- Semua berjalan sebagai consumer outbox setelah commit: bug di gamification tidak pernah bisa menggagalkan pencatatan transaksi. Idempoten lewat unique key.

**Suara TTS offline (M6)**
- Mesin sherpa-onnx (VITS/Piper) berjalan di perangkat, di worker isolate khusus. Model diimpor dari Pengaturan → Karakter & suara (mis. `vits-piper-id_ID-news_tts-medium`, ±65 MB). Model tidak dibundel di APK dan tidak ikut backup.
- **Suara tiap karakter berbeda:** satu suara dasar model dibentuk ulang per karakter lewat nada (resampling dengan kompensasi tempo), tempo, dan warna suara, disesuaikan nada kalimat (memuji, kaget, menasihati…). Nada dasar model diukur otomatis saat dipasang. Di galeri karakter ada slider nada/tempo per karakter dan tombol Dengar.
- **Suara bahasa Jepang, subtitle bahasa Indonesia** (seperti anime). Setiap baris dialog dan fragmen di pack bawaan punya versi ucapan Jepang orisinal, dan panggilan menyesuaikan (先生, 指揮官, 艦長, 開拓者, プロキシ, 相棒, 友よ). Butuh model multibahasa **Supertonic 3** (`sherpa-onnx-supertonic-3-tts-int8-2026-05-11.tar.bz2`, ±130 MB, 31 bahasa, 5 suara wanita + 5 pria). Karakter pria otomatis mendapat suara pria: speaker dibagi rata per gender sesuai peringkat nada, lalu nadanya disetel halus. Pilih di Pengaturan → Karakter & suara → Bahasa suara.
- Dibersihkan untuk diucapkan (`*menguap*`, `~`, elipsis → jeda, termasuk 「、」 untuk Jepang). Hasil di-cache (LRU 40 MB). Bila TTS gagal atau belum ada model, karakter otomatis kembali ke suara babble.

**Scan struk (M5)**
- Tombol **Scan struk** (ikon dokumen) di form Catat transaksi. Di Android: kamera atau galeri, OCR dengan ML Kit on-device (model bundled, offline). Di desktop: pilih file gambar, OCR dengan Tesseract yang terpasang di komputer (`ind`+`eng`).
- Parser berbasis skor: kata kunci (GRAND TOTAL, TOTAL BAYAR, TAGIHAN…), posisi, dan cek aritmetika (tunai − kembalian, subtotal + pajak + service). Mengabaikan diskon, kembalian, jumlah item, dan pajak sebagai total. Mengenali format tanggal Indonesia/ISO/nama bulan, menandai tanggal ambigu (hari/bulan), dan merchant dari ±40 brand umum (dengan saran kategori) atau dari baris header.
- Lembar review menampilkan tingkat keyakinan tiap isian, kandidat total alternatif, tombol tukar hari/bulan, dan teks yang terbaca. Hasilnya hanya mengisi form; transaksi tidak pernah tersimpan otomatis.
- **Zero-retention:** gambar disalin ke folder sementara per-scan di cache aplikasi dan dihapus di `finally` (berhasil, gagal, maupun batal), termasuk file turunan. Salinan dari image picker di cache ikut dihapus, sedangkan file asli milikmu tidak pernah disentuh. Sisa dari crash dibersihkan saat startup. Gambar, teks OCR, dan path tidak pernah masuk database, backup, atau log.

**Pengingat absen kerja**
- Alarm absen masuk (default 15 menit sebelum jam 08:00) dan absen pulang (default 17:00), hari kerja Senin–Jumat; semua bisa diatur di Pengaturan → Pengingat absen kerja.
- Alarm berbunyi terus seperti alarm biasa sampai tombolnya ditekan; tombol Back tidak mematikannya. Di Android alarm tetap berbunyi saat aplikasi tertutup atau layar terkunci (karakter muncul di atas layar kunci). Saat HP dalam mode senyap/getar, alarm hanya bergetar.
- Karakter (bergantian setiap hari, atau pilih satu) makin mendesak bertahap: mengingatkan → menasihati → khawatir → agak marah → marah → marah besar dan ngambek. Tahap berikutnya dimulai setelah kalimat sebelumnya selesai, ditambah jeda yang bisa diatur (10–60 detik).
- Rekap bulanan telat dan tidak masuk (tombol "Aku telat" / "Hari ini tidak masuk" di alarm, atau diatur manual). Kalau ada catatan, karakter menyinggungnya; mendekati batas SP (default 4× telat atau 3× tidak masuk per bulan, bisa diatur) mereka jauh lebih khawatir.
- Di Windows/desktop alarm hanya berbunyi selama aplikasi terbuka.

**Karakter & suara (M4)**
- Engine reaksi deterministik berbasis aturan (tanpa LLM): event + tag → konteks → karakter & baris dialog (seed dari `event_id`), fallback tier, cooldown, frekuensi, filter gender.
- Pack bawaan **AegisLedger Fanmade Pack** v12: 16 karakter, yaitu Yuuka, Hoshino, Wakamo, Kazusa, Mika, Saori (Blue Archive); Rapi, Anis, Andersen, Marian: Queen, Dr. Maria (NIKKE); Topaz, Firefly (Honkai: Star Rail); Kiana, Bronya, Elysia (Honkai Impact 3rd), dan ribuan baris dialog fanmade orisinal (Indonesia + ucapan Jepang), termasuk reaksi untuk anggaran terlampaui, streak, achievement, dan naik level.
- Dua gaya art yang bisa dipilih: **sprite half-body** ala visual novel (default) dan **potret chibi**, masing-masing 6 ekspresi. Keduanya fan art yang digambar lewat kode (`tool/fan_pack/sprite.dart`). Ada galeri karakter untuk melihat semua ekspresi dan contoh dialog.
- Variasi per tingkat afeksi: reaksi yang paling sering (pengeluaran, pemasukan, belanja impulsif, transfer) punya beberapa kalimat berbeda di tiap tier.
- Kalimat kombinasi: tiap karakter punya ±15 fragmen pembuka/penutup yang dirakit dengan baris utama (cocok tone dan tier, deterministik per event). Variasinya berlipat tanpa generator teks.
- 100 klip voice babble tersintesis.
- Tier romantis hanya untuk karakter dewasa: Kiana (versi Part 2), Andersen, dan Marian, ditambah Rapi, Anis, dan Topaz. Dr. Maria juga punya tier romantis; di tier keluarga dia menggoda user sebagai "Menantu". Bronya, Elysia, dan Firefly (dewasa) juga punya tier romantis. Tier romantis punya kalimat tambahan yang lebih flirty dan intim sesuai karakter (menggoda, cemburu, manja, pelukan, ciuman di pipi/dahi, kencan; tidak eksplisit), termasuk versi "pasangan" untuk setiap tahap alarm absen: membangunkan, menelepon sebelum kerja, menunggu di rumah. Yuuka, Hoshino, Wakamo, Kazusa, Mika, dan Saori (siswi SMA di canon) dibatasi sampai tier *Seperti saudara*.
- Reaksi penting (anggaran terlampaui, target tercapai, achievement, naik level, streak) tidak tertahan cooldown. Dalam satu drain outbox, reaksi berprioritas tertinggi tampil lebih dulu dan reaksi penting lainnya diantrekan.
- Gambar/animasi milikmu untuk pack bawaan: `dart run tool/fan_pack/import_art.dart <folder> --ffmpeg <ffmpeg>` lalu `generate.dart` (WebM/GIF/MP4 → WebP animasi). Jangan edit zip di `assets/packs` langsung; generator menolak menimpa zip yang berisi gambar yang bukan buatannya. Detail: [docs/content_pack_spec.md](docs/content_pack_spec.md).
- Import pack `.zip` milikmu sendiri (gambar PNG/WebP/JPG untuk `sprites/` dan `expressions/`, suara WAV/OGG/MP3): lihat [docs/content_pack_spec.md](docs/content_pack_spec.md). Gambar raster otomatis dipakai menggantikan SVG bawaan.
- Reaksi tampil **layar penuh ala visual novel** (default): karakter memenuhi layar di atas latar bertema, kotak dialog di bawah dengan nama karakter dan efek ketik. Reaksi tetap tampil sampai disentuh: sentuhan pertama menyelesaikan teks, sentuhan berikutnya lanjut ke reaksi antrean atau menutup; tombol Back dan "Lewati" menutup semuanya. Pilihan lain: kartu kecil yang hilang sendiri. Semua bisa dimatikan tanpa menyentuh data keuangan.

## Struktur

```
lib/
  bootstrap/   composition root (Riverpod providers), startup, recovery screen
  app/         MaterialApp, shell responsif, theme, formatting
  core/        money, time/period, events (outbox), database (Drift), security, errors
  features/
    accounts/ categories/ ledger/ reports/ dashboard/ settings/
    budgets/ goals/ gamification/ planning/   (M3)
    characters/ backup_restore/
      domain/        aturan murni — tanpa Flutter/Drift
      application/   use case & port
      data/          implementasi Drift
      presentation/  widget
test/
  unit/ integration/ widget/
```

## Menjalankan

Prasyarat: Flutter stable ≥ 3.50 (repo ini diuji dengan 3.50.1 / Dart 3.14).

```sh
flutter pub get
dart run build_runner build      # generate kode Drift (lib/core/database/app_database.g.dart)
flutter test                     # unit + integration + widget
flutter run -d windows           # butuh Visual Studio 2022 + workload "Desktop development with C++"
flutter run -d <android-device>  # Android API 24+
```

Menjalankan di **Android Studio**:
1. Pasang plugin **Flutter** (Settings → Plugins; plugin Dart ikut terpasang).
2. Settings → Languages & Frameworks → Flutter → *Flutter SDK path* = `D:\dev\flutter`.
3. File → Open → folder root proyek ini (bukan subfolder `android/`).
4. Pilih perangkat (emulator `Pixel_10`/`Small_Phone`, atau HP dengan USB debugging), lalu Run ▶ `main.dart`. Build pertama ±5 menit.
5. Mode debug lebih lambat dan lebih boros RAM. Untuk menilai kecepatan TTS, jalankan dalam mode release/profile (`flutter run --release`).
6. *Layar privasi* (aktif secara default) membuat screenshot/rekaman layar hitam. Matikan di Pengaturan bila perlu.

**Model suara bawaan:** Supertonic 3 ada di `assets/tts/supertonic-3/` (±139 MB, sudah diekstrak, dengan kalibrasi 10 speaker di `bundle.json`). Saat aplikasi pertama dibuka, model disalin ke penyimpanan aplikasi di latar (±13 detik di emulator). Default-nya TTS dengan suara Jepang dan subtitle Indonesia. Model lain bisa diimpor dari Pengaturan → Karakter & suara (di Android, salin `.tar.bz2` ke folder Download lalu ketuk **nama/kartu file**, bukan ikon preview di pojoknya), dan *Kembali ke model bawaan* tersedia kapan saja. Konsekuensinya, APK membesar ±140 MB (release arm64 ±200 MB) dan model memakan ±140 MB lagi setelah disalin. Supertonic butuh RAM ±600–700 MB saat dipasang dan dimuat (terukur di emulator, mode debug); disarankan HP dengan RAM ≥4 GB. Piper jauh lebih ringan.

Catatan Windows:
- Plugin desktop butuh **Developer Mode** (symlink): `start ms-settings:developers`.
- Build Windows butuh Visual Studio (bukan VS Code) dengan workload C++.
- Linux: `flutter_secure_storage` butuh `libsecret-1-dev`.

Setelah mengubah `lib/core/database/tables.dart`: jalankan `dart run tool/dump_schema.dart` **sebelum** perubahan (fixture migrasi versi lama), naikkan `schemaVersion`, tambahkan langkah `onUpgrade`, lalu jalankan ulang `build_runner`.

Aset karakter bawaan dibuat ulang dengan `dart run tool/fan_pack/generate.dart`; dialognya ada di `tool/fan_pack/roster.dart`.

Scan struk di desktop membutuhkan [Tesseract OCR](https://tesseract-ocr.github.io/tessdoc/Installation.html) beserta data bahasa `ind`. Aplikasi mencari `tesseract` di PATH dan di folder instalasi standar (Windows: `C:\Program Files\Tesseract-OCR`).

Review keamanan & angka performa: [docs/security_performance_review.md](docs/security_performance_review.md).

Catatan platform suara: Android, Windows (`just_audio_windows`), dan macOS didukung. Di Linux suara fallback ke teks saja sampai `just_audio_media_kit` ditambahkan.
