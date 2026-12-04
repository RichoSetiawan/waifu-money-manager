# Architecture Decision Records

ADR-001 – ADR-009 didefinisikan di [AegisLedger_TDD_v0.1.md](../../AegisLedger_TDD_v0.1.md) (Appendix A).
File ini mencatat status terbaru dan keputusan tambahan yang diambil saat implementasi.

| ADR | Keputusan | Status |
|---|---|---|
| ADR-001 | Flutter untuk Android + desktop | Accepted — Flutter 3.50.1 / Dart 3.14 |
| ADR-002 | Modular monolith | Accepted — diterapkan (`lib/features/*`) |
| ADR-003 | Drift + SQLite sebagai source of truth | Accepted — drift 2.35, schema v3 |
| ADR-004 | SQLite3MultipleCiphers via build hook `sqlite3` | **Accepted (spike lulus di Windows host)** — lihat di bawah |
| ADR-005 | Event outbox untuk character/gamification | Accepted — `domain_events` + `OutboxDispatcher` |
| ADR-006 | Konten franchise lewat importable packs | Accepted — diimplementasi (M4), lihat ADR-016 |
| ADR-007 | Pre-generated clip + optional sherpa-onnx | Accepted — clip (M4) ✅; TTS (M6) ✅, lihat ADR-022 |
| ADR-008 | ML Kit + Tesseract | Accepted — diimplementasi (M5), lihat ADR-020 |
| ADR-009 | Encrypted file backup, tanpa cloud sync | Accepted — diimplementasi (M2), lihat ADR-014 |
| ADR-010 | IDR memakai exponent 0 | Accepted |
| ADR-011 | `package:material_ui` menggantikan `package:flutter/material.dart` | Accepted |
| ADR-012 | Zona waktu fixed-offset untuk v1 | Accepted |
| ADR-013 | Void, bukan delete, untuk transaksi posted | Accepted |
| ADR-014 | Backup logis per tabel + restore transaksional | Accepted |
| ADR-015 | Schema v2 (tabel karakter) + fixture SQL per versi | Accepted |
| ADR-016 | Pack fanmade bawaan: konten orisinal, tanpa aset resmi | Accepted (diperbarui v2: sprite, Kiana Part 2) |
| ADR-017 | Budget/goal/gamification sebagai consumer outbox, bukan di transaksi posting | Accepted |
| ADR-018 | Prioritas reaksi + batching per drain | Accepted |
| ADR-019 | Aturan XP & streak (versi 1) | Accepted |
| ADR-020 | Pipeline scan struk & zero-retention | Accepted |
| ADR-021 | Variasi dialog lewat fragmen, bukan LLM | Accepted |
| ADR-022 | TTS offline: sherpa-onnx 1.13.x, satu model, suara karakter via DSP | Accepted |
| ADR-023 | Build release tanpa izin jaringan + layar privasi default | Accepted |
| ADR-024 | Reaksi layar penuh ala visual novel | Accepted |
| ADR-025 | Art milik pengguna di pack bawaan (WebP/animasi, alias, pengaman generator) | Accepted |
| ADR-026 | Pengingat absen kerja: alarm native + eskalasi karakter | Accepted |

## ADR-004 — hasil spike enkripsi

- `pubspec.yaml` → `hooks.user_defines.sqlite3.source: sqlite3mc`.
- `applyEncryption()` (`lib/core/database/connection.dart`) memverifikasi `PRAGMA cipher` sebelum `PRAGMA key`; **fail closed** jika cipher tidak ada.
- `test/integration/encryption_test.dart` membuktikan: header file bukan `SQLite format 3`, plaintext tidak terbaca di disk, key salah/tanpa key ditolak.
- Kunci 256-bit acak per instalasi di `flutter_secure_storage`. Jika DB ada tetapi kunci hilang → `DatabaseKeyUnavailableFailure`, aplikasi menampilkan recovery screen dan **tidak** membuat DB baru.
- Masih perlu diverifikasi di perangkat: Android fisik, macOS, Linux (libsecret).

## ADR-010 — IDR exponent 0

ISO 4217 mencantumkan exponent 2 untuk IDR, tetapi sen tidak beredar dan struk/aplikasi bank menampilkan rupiah bulat. `amount_minor` untuk IDR = nilai rupiah yang dilihat user. Mata uang lain mengikuti exponent ISO (USD/EUR/SGD 2, JPY 0). Mengubah keputusan ini setelah rilis membutuhkan migrasi data.

## ADR-011 — material_ui

Flutter 3.47+ men-deprecate `package:flutter/material.dart`; library Material dipindah ke paket `material_ui`. Semua kode UI meng-import `package:material_ui/material_ui.dart`.

## ADR-012 — zona waktu fixed-offset

Laporan memakai batas hari/bulan di zona user (default `Asia/Jakarta`). v1 hanya mendukung zona tanpa DST (WIB/WITA/WIT dan beberapa zona regional) melalui `TimeZones` di `lib/core/time/`. Bila zona ber-DST dibutuhkan, ganti implementasinya dengan paket `timezone` di balik API yang sama.

## ADR-013 — void, bukan delete

Transaksi posted tidak pernah dihapus. `voidTransaction` menandai `status = voided` + `voided_at`, menulis event `TransactionVoided`, dan transaksi keluar dari saldo serta laporan. Saldo awal akun hanya bisa diubah sebelum akun memiliki transaksi.

## ADR-014 — backup logis, restore transaksional

File database tidak disalin mentah karena terenkripsi dengan kunci perangkat yang tidak boleh keluar dari perangkat. Backup berisi baris per tabel (JSON, gzip) + SHA-256 per tabel, dienkripsi Argon2id + AES-256-GCM dengan passphrase. TDD §12.2 meminta "restore ke temporary database lalu swap atomik". Implementasinya: staging penuh di database in-memory dengan semua integrity check, lalu `DELETE` + `INSERT` di **satu transaksi SQLite** pada database aktif dengan integrity check sebelum `COMMIT`. Jaminannya setara (semua atau tidak sama sekali) tanpa menutup koneksi atau menukar file yang terenkripsi. Tabel yang muncul setelah versi backup (`AppDatabase.tablesAddedIn`) dipulihkan kosong.

## ADR-015 — migrasi teruji

`tool/dump_schema.dart` menyimpan SQL schema setiap versi ke `test/fixtures/schema_v<N>.sql`. Test migrasi membuat database persis seperti rilis lama, mengisi data, lalu membukanya dengan kode terbaru.

## ADR-016 — pack fanmade

Karakter canon dipakai sebagai referensi (nama, franchise, sifat, cara memanggil user). Semua dialog ditulis orisinal; potret adalah ilustrasi chibi prosedural (SVG) dan suara adalah babble tersintesis (`tool/fan_pack/generate.dart`). Tidak ada artwork, sprite, voice line resmi, atau clone suara VA. Pengguna bisa menimpa gambar/suara dengan miliknya sendiri lewat pack import (gambar raster otomatis diprioritaskan di atas SVG). Karakter yang di canon di bawah umur tidak memiliki tier `romantic`.

Pembaruan v2: pack menambahkan sprite half-body (`sprites/<ekspresi>.svg`) di samping potret chibi. Keduanya fan art yang digambar lewat kode dari ciri desain yang dikenal (warna/gaya rambut, warna mata, palet outfit, halo); tidak ada artwork yang disalin atau dijiplak. Kiana memakai versi Part 2 (dewasa di canon) dan mendapat tier `romantic`. Suara tetap babble sintetis; aplikasi tidak membuat tiruan suara pengisi suara (voice actor) sungguhan.

Pembaruan v5: Aventurine, Wise, Kevin, dan Nicole diganti Kosaka Wakamo (Blue Archive), Andersen, Marian: Queen, dan Dr. Maria (NIKKE). Dr. Maria (dewasa) memakai tier `romantic` atas permintaan pengguna; di tier `sibling` dia menggoda user sebagai "Menantu", di tier `romantic` panggilan itu ditinggalkan. Dialognya tidak menyinggung pengorbanan dirinya di cerita. Tier romantis tetap hanya untuk karakter yang dewasa di canon. Wakamo, Yuuka, dan Hoshino adalah siswi SMA di Kivotos sehingga dibatasi sampai `sibling`, apa pun setting pengguna. Andersen kini satu-satunya karakter pria. Pemetaan speaker Supertonic memakai titik tengah bin per peringkat, sehingga karakter yang sendirian di kelompok gendernya mendapat suara tengah, bukan yang paling berat.

## ADR-017 — modul M3 lewat outbox

TDD §6.1 menyebut dampak budget dihitung di dalam transaksi posting. Implementasinya memindahkan pengecekan ke consumer outbox (`BudgetMonitor`, `GoalAutoAllocator`, `GamificationService`) yang berjalan setelah commit. Alasannya, bug di modul sekunder tidak boleh pernah memblokir pencatatan pengeluaran (TDD §6.1 poin 5). Atomisitas tetap terjaga per consumer: penanda idempotensi (`budget_alerts`, `xp_entries(source_key, rule_id)`, `goal_contributions(goal_id, source_transaction_id)`, `daily_checkins`) dan event lanjutan ditulis dalam satu transaksi. Event lanjutan dikirim pada drain yang sama.

Konsekuensinya, peringatan budget muncul beberapa milidetik setelah transaksi tersimpan, bukan bersamaan. Pengeluaran bertanggal mundur ke periode yang sudah tutup tidak memicu peringatan.

## ADR-018 — prioritas reaksi

Satu aksi bisa menghasilkan beberapa reaksi (pengeluaran → peringatan anggaran → achievement). `OutboxDispatcher` memanggil `onDrainStart`/`onDrainEnd`; `ReactionBus` menahan reaksi selama drain, lalu mengirim yang prioritasnya tertinggi. Reaksi penting lainnya (prioritas ≥ 3) diantrekan overlay, sedangkan reaksi minor dibuang. Context penting melewati cooldown dan frekuensi. Context baru punya fallback (`budget_exceeded` → `budget_warning`, `level_up`/`streak` → `achievement` → `goal_completed`) agar pack lama tetap bereaksi.

## ADR-019 — XP & streak v1

- XP: catat transaksi +5 (maks. 10/hari; ditarik −5 jika di-void), check-in harian +10, milestone streak 3/7/14/30/60/100/180/365 hari, kontribusi target +5 (maks. 3/hari), target tercapai +100, anggaran terjaga +30 per periode tutup (maks. 5 per periode), bulan surplus +30, backup +15/hari, dan achievement sesuai katalog.
- Tidak ada XP yang bergantung pada nominal. Melampaui anggaran tidak mendapat hadiah maupun penalti.
- Streak: hari kalender di zona laporan, dihitung dari kapan user *mencatat*. Hari ini yang belum dicatat tidak memutus streak. "Tanpa transaksi" hanya bisa untuk hari ini, tidak bisa diisi mundur. Freeze 1 per 7 hari aktif berturut-turut (maks. 2).
- Level: XP untuk naik dari level L = 100 + 50·(L−1). Event `LevelUp` hanya untuk level yang belum pernah diumumkan.

## ADR-020 — scan struk

- `OcrEngine` adalah antarmuka; `MlKitOcrEngine` (Android/iOS, `com.google.mlkit:text-recognition` bundled) dan `TesseractOcrEngine` (desktop, CLI sidecar dipanggil tanpa shell, output TSV, `--psm 4`). Di desktop, gambar diproses dulu di isolate: orientasi EXIF dibakukan, sisi terpanjang maks. 2400 px, grayscale.
- `ReceiptTempStore` membuat folder per-scan di `<cache>/receipts_tmp/<uuid>` yang dihapus di `finally`; `cleanupStale()` dipanggil saat startup. `deleteIfAppOwned` hanya menghapus file di dalam cache aplikasi (dicek dengan path kanonik), sehingga file asli user tidak pernah terhapus.
- `ReceiptParser` murni Dart dan teruji dengan struk sintetis. Total dipilih dengan skor, dan setiap field punya confidence. Item per baris belum diekstrak (TDD §10.4: v1 cukup merchant, total, tanggal).
- Perlu diverifikasi sebelum rilis: akurasi OCR pada foto struk nyata (thermal, buram, miring), kebijakan data SDK ML Kit (apakah mengirim metrik penggunaan ke Google), dan izin `INTERNET` hasil merge manifest pada build release.

## ADR-021 — variasi dialog

Respons yang benar-benar dihasilkan (LLM lokal/cloud) ditolak untuk v1: berat, sulit diuji, bisa keluar karakter atau salah bicara soal keuangan, dan LLM cloud melanggar offline-first. Variasi dicapai dengan fragmen pembuka/penutup per karakter yang dirakit secara deterministik (`ReactionEngine.compose`), dibatasi tone dan tier.

## ADR-022 — TTS offline

- **sherpa-onnx dipin ke 1.13.8.** Versi 2.x menghapus espeak-ng, padahal model Piper (termasuk `id_ID`) membutuhkannya untuk fonemisasi. Upgrade ke 2.x baru bisa setelah ada fonemizer Indonesia eksternal.
- **Model diimpor oleh user** (`.tar.bz2`/`.zip`) ke `<app support>/tts/`. Tidak dibundel (±65 MB) dan tidak ikut backup (spesifik perangkat).
- **Hanya ada satu model Indonesia berformat sherpa-onnx**: suara perempuan, single-speaker. Suara karakter dibuat dengan resampling nada (`p`) ditambah permintaan `speed/p` ke VITS, sehingga tempo tetap; ditambah tilt spektral (brightness) dan prosodi per tone. Karakter pria dikompresi ke nada 0,62–0,85. Ini disengaja karena satu suara perempuan tidak bisa menjadi bariton yang natural. Model multi-speaker otomatis memetakan karakter ke `sid` yang berbeda.
- **Tidak ada kloning suara pengisi suara (voice actor) sungguhan.**
- Worker isolate dengan antrean serial; model dilepas setelah 2 menit idle; cache LRU 40 MB; kegagalan apa pun → babble.

## ADR-023 — offline & privasi layar

Manifest utama menghapus `INTERNET`/`ACCESS_NETWORK_STATE`, sehingga build release tidak bisa mengakses jaringan, apa pun yang dideklarasikan library (termasuk ML Kit). `FLAG_SECURE` aktif secara default dan bisa dimatikan di Pengaturan.

### ADR-022 (lanjutan) — suara multibahasa

- **Supertonic 3** (sherpa-onnx 1.13.8 sudah mendukung) dipakai untuk bahasa Jepang dan juga bisa Indonesia. Teks berbasis karakter Unicode (kanji OK) tanpa espeak. Lisensi model OpenRAIL-M, kode MIT.
- Pack menyimpan **teks ucapan per bahasa** (`speech: {"ja": ...}`) terpisah dari teks subtitle; `address_speech` untuk panggilan. `ReactionEngine.composeParts` memilih pembuka/isi/penutup sekali, lalu subtitle dan ucapan dirakit dari potongan yang sama. Fragmen tanpa versi bahasa itu tidak diucapkan. Baris tanpa versi bahasa itu jatuh ke bahasa subtitle (bila model mendukung), lalu ke babble.
- **Speaker**: saat model dipasang, nada tiap speaker diukur (10 × kalimat pendek). Karakter segender dari roster aktif dibagi rata ke speaker segender sesuai peringkat nada; nada disetel ±12 % di sekitar rata-rata roster. Override per karakter tetap tersedia.
- **Cache per potongan** (pembuka/isi/penutup) ditambah cache kombinasi; jumlah potongan terbatas sehingga cache cepat hangat. Supertonic ±4× lebih berat dari Piper (RTF ±0,25 di PC, mungkin ±1 di HP), jadi cache ini penting.
- Pemanggilan `Isolate.run` dari method async harus lewat helper statis: closure di dalam fungsi lokal bisa ikut membawa konteks async (`Future`) yang tidak bisa dikirim ke isolate. Bug ini hanya muncul dengan engine asli.

## ADR-024 — reaksi layar penuh ala visual novel

- Default tampilan reaksi adalah **scene layar penuh**: karakter mengisi layar, kotak dialog gelap di bawah (nama, franchise, teks yang diketik), indikator ▼ saat teks selesai. Tidak ada auto-hide; sentuhan pertama menyelesaikan teks, berikutnya lanjut/menutup. "Kartu" tetap tersedia sebagai opsi.
- Sprite bawaan kini **cut-out transparan**. Latar (gradien warna tema, cahaya lembut, garis diagonal, kilau aksen) digambar aplikasi lewat `SpriteBackdrop`, sehingga sprite yang sama dipakai di scene, kartu, dan galeri. Tinggi sprite dibatasi ±1,9× lebar layar agar ponsel tetap menampilkan badan atas, bukan wajah raksasa.
- Scene dibuka sebagai route transparan **setelah layar utama menjadi route teratas**. Form dan sheet menutup dirinya sendiri lewat `Navigator.pop` tepat setelah menyimpan; kalau scene dibuka lebih dulu, pop itu akan menutup scene. Ini juga mencegah scene menutupi layar pengaturan. Suara baru diputar saat scene benar-benar tampil.
- Reaksi yang datang saat scene terbuka tidak memotong kalimat yang sedang dibaca: yang lebih penting masuk antrean terdepan, reaksi penting lain antre (maks. 3), reaksi minor dibuang.
- Pack bawaan naik ke v6 supaya perangkat yang sudah memasang v5 menerima sprite cut-out (pack hanya diganti bila versinya naik).

## ADR-025 — art milik pengguna di pack bawaan

- Insiden: pack yang diedit langsung di `assets/packs/aegis_fanmade.zip` tertimpa saat generator dijalankan ulang. Perbaikan: art pengguna tinggal di `tool/fan_pack/custom/` (diisi `import_art.dart`), generator selalu menyertakannya, dan generator berhenti bila zip tujuan berisi gambar/video yang tidak dibuatnya.
- WebM tidak didukung parser (dan transparansi WebM tidak andal di Android), jadi animasi dikonversi ke **WebP animasi**, yang didekode langsung oleh `Image` Flutter tanpa plugin. PNG juga dikonversi ke WebP (q88, ≤ 1600 px) karena ukuran APK: 120 file mentah ±123 MB → pack ±31 MB.
- `art.json` (alias) menghindari salinan identik di zip; parser memvalidasi targetnya seperti path lain.
- Art pengguna bisa berrasio apa pun: scene menampilkannya utuh (`contain`, rata bawah, kotak hingga 1,6× lebar layar), thumbnail memakai `cover` rata atas agar wajah tidak terpotong.
- Pack naik ke v7 supaya perangkat dengan v6 menerima art ini.

## ADR-026 — pengingat absen kerja

- **Android, tanpa plugin:** `WorkAlarm.kt` menjadwalkan dengan `AlarmManager.setAlarmClock` (tepat waktu, lolos Doze; fallback `setAndAllowWhileIdle` bila izin alarm tepat ditolak). Waktu berikutnya dihitung di Kotlin dari konfigurasi yang disimpan, jadi alarm bertahan setelah reboot, ganti jam/zona waktu, atau update aplikasi (`AlarmRescheduleReceiver`) tanpa menjalankan Dart.
- **Saat berbunyi:** notifikasi `FLAG_INSISTENT` + full-screen intent (kategori alarm). Layar terkunci → aktivitas tampil di atas layar kunci; HP dipakai → heads-up yang terus berbunyi. Mode dering dicek saat berbunyi: normal → channel bersuara (`USAGE_ALARM`), senyap/getar → channel getar saja.
- **Di aplikasi:** adegan alarm mengambil alih (`ring`): notifikasi dibatalkan, nada alarm sistem diputar berulang lewat `MediaPlayer` (`USAGE_ALARM`) + getar berulang, dan diturunkan volumenya saat karakter bicara. Aplikasi ke latar belakang → kembali ke notifikasi insistent. Back tidak menutup; hanya tombol konfirmasi.
- **Eskalasi:** 6 tahap per karakter × (masuk, pulang) × tier dekat/biasa (Dr. Maria punya versi romantis). Tahap berikutnya = setelah teks selesai diketik dan suara selesai + jeda yang diatur. Dibuka terlambat (dari notifikasi) → langsung ke tahap yang "seharusnya".
- **Catatan bulanan:** jumlah telat/tidak masuk per bulan di `app_settings` (24 bulan terakhir). Catatan ringan disisipkan di tahap 1 & 3, risiko SP di tahap 0, 2, 4; absen pulang hanya menyinggung ketidakhadiran. Catatan dipasang sebagai fragmen penutup, sehingga subtitle Indonesia dan suara Jepang tetap sejalan.
- **Konten** ditulis berpasangan (subtitle, ucapan Jepang) di `tool/fan_pack/roster_work.dart` dan `roster_more.dart`; generator menolak pack bila ada tahap, tier, atau terjemahan yang hilang. Pack v8.
- **Suara saat alarm (revisi):** nada alarm dijeda sepenuhnya selama karakter bicara (getar tetap), dan suara karakter diputar di stream alarm (`USAGE_ALARM`/`CONTENT_TYPE_SPEECH`; `just_audio` dengan `androidApplyAudioAttributes: false` agar konfigurasi sesi media tidak menimpanya). HP senyap/getar → karakter tidak bersuara, hanya teks dan getar.
- **Bug mode suara (diperbaiki):** versi lama menyimpan `voice_mode=babble` (nilai bawaan) setiap kali pengaturan karakter apa pun disimpan, sehingga TTS tidak pernah aktif. Sekarang bawaannya TTS Jepang (otomatis babble bila belum ada model), dan `voice_mode`/`speech_language` tersimpan hanya dipakai bila `voice_chosen` = true (pilihan eksplisit di bagian Suara).
- **Perbaikan lanjutan:** kartu reaksi menunggu suaranya selesai (minimal waktu baca, maksimal ±30 detik), karena TTS kalimat baru bisa butuh beberapa detik dan suaranya dulu terbuang begitu kartu hilang. Pratinjau "Coba" memakai jalur suara yang sama (TTS, fallback babble). `ModalRoute`/`Navigator`/`MediaQuery` dibaca di `didChangeDependencies`, bukan dari timer atau callback (penyebab assertion `_dependents.isEmpty`), dan route adegan dilepas setelah frame. Rename folder model TTS dicoba ulang singkat (Windows kadang menolak rename sesaat setelah file ditulis).
- **Desktop:** `InAppAlarmPlatform` mengecek jadwal setiap 15 detik selama aplikasi terbuka dan memutar bip yang disintesis; alarm yang terlewat > 30 menit tidak dibunyikan.

### Build release v0.8.0 — catatan

- R8 membuang konstruktor tanpa argumen milik registrar komponen ML Kit (ditemukan lewat refleksi oleh `MlKitInitProvider`), sehingga scan struk gagal **hanya di release**. `proguard-rules.pro` kini menyimpan `com.google.mlkit.**`, paket internal `mlkit_*`, dan semua `ComponentRegistrar`. Sudah diuji di emulator: scan struk di APK release membaca total, merchant, dan tanggal.
- Karakter dengan pengaturan suara identik berbagi satu speaker Supertonic (Dr. Maria = Marian: Queen); pembagian speaker per gender kini per pengaturan suara unik.
- Release masih ditandatangani dengan kunci debug mesin ini (bisa dipasang di atas build debug tanpa kehilangan data). Untuk distribusi jangka panjang sebaiknya memakai keystore release sendiri; mengganti kunci nanti memaksa uninstall.
- **Batas bawah suara perempuan (v0.8.1):** tidak ada karakter perempuan yang lebih berat dari speaker perempuan median model (Supertonic: 193 Hz, suara Topaz). Slot yang jatuh ke speaker di bawahnya dipindah ke speaker atas, serendah batas itu, dengan jarak ≥ ~4 % atau speaker berbeda dari suara karakter lain. Slot lain tidak berubah. Hasil dengan kalibrasi bawaan: Marian/Dr. Maria F3 193 Hz, Rapi F1 193 Hz, Wakamo F1 202 Hz; Hoshino 187, Topaz 194, Anis 208, Yuuka 232, Kiana 240 Hz (tetap).

## ADR-027 — suara Supertonic per karakter yang dipatok (v0.8.2)

- **Masalah:** pembagian speaker otomatis bergantung pada seluruh roster, jadi menambah karakter menggeser suara karakter lama. User juga ingin suara perempuan yang berat mirip satu referensi ("moka") dan Andersen mirip referensi lain ("watson").
- **Keputusan:** `profile.json` boleh membawa `voice.supertonic {sid, pitch}`. Di model Supertonic, nilai ini dipakai apa adanya; override speaker dari user tetap menang, dan override nada/tempo dikalikan di atasnya. Pack bawaan mematok semua 16 karakter.
- **Memilih suara:** referensi moka/watson **bukan** salah satu dari 10 gaya bawaan Supertonic 3 (kemiripan embedding speaker ±0,3–0,4). Kombinasi speaker × nada dinilai dengan rata-rata kemiripan dua model embedding speaker (CAM++, ERes2Net) terhadap referensi, lalu dipilih yang tetap bisa dibedakan dari suara karakter lain (kemiripan antarsuara ≤ 0,8) dan tidak lebih berat dari Topaz.
- **Hasil:** Marian/Dr. Maria F1 ×1,06 (205 Hz), Wakamo F1 ×1,12, Rapi F3 ×1,16; Andersen M5 ×1,00 (paling mirip watson). Lama, tidak berubah: Hoshino F1 ×0,97, Topaz F1 ×1,007, Anis F4 ×1,043, Yuuka F2 ×1,079, Kiana F2 ×1,115. Baru: Bronya F2 ×0,96, Elysia F1 ×1,22, Firefly F4 ×1,20, Kazusa F4 ×1,12, Mika F2 ×1,24, Saori F5 ×1,16. (F1 = sid 0, dst.)
- **Suara persis** hanya bisa didapat dari file gaya Supertonic (`style_ttl` + `style_dp`) milik suara itu; file `voice.bin` bisa ditambah speaker baru bila file gaya tersebut tersedia dan sah dipakai.

## ADR-028 — sembunyikan saldo & dialog akun (v0.8.2)

- Tombol mata di kartu Total saldo (dan di app bar tab lain) menyamarkan saldo akun, total, ringkasan arus kas, dan rincian kategori menjadi `Rp ••••••`. Disimpan di `app_settings` (`privacy.hide_balances`), jadi tetap tersembunyi setelah aplikasi dibuka ulang. Nominal transaksi satu per satu tetap tampil.
- Dialog *Akun baru* kini `AlertDialog(scrollable: true)`: saat keyboard terbuka, isi dialog bisa digulir dan tombol Batal/Simpan tidak lagi menutupi field saldo awal. Diuji dengan keyboard tertambat 320 px di layar 360×640 (tanpa perbaikan: luapan 296 px).

## ADR-029 — tier romantis yang lebih intim (v0.8.2, pack v12)

- User meminta tier *Romantis / Devoted* yang lebih berani. Keputusan: lebih flirty dan sesuai karakter, **tidak eksplisit**. Isinya: menggoda, cemburu, ingin dimanja, pelukan, ciuman di pipi/dahi, kencan, "cepat pulang, aku kangen". Tidak ada adegan atau deskripsi seksual. Tier ini tetap hanya untuk karakter dewasa.
- Gaya per karakter: Elysia, Topaz, dan Anis genit terbuka; Rapi malu-malu tapi jujur; Bronya datar lalu tiba-tiba manis; Marian posesif dan setia; Dr. Maria hangat, dewasa, sesekali menggoda; Andersen tenang dan protektif; Kiana ceria dan clingy; Firefly lembut dan menghargai momen berdua.
- Data di `tool/fan_pack/roster_romance.dart` (NIKKE) dan `roster_romance_hoyo.dart` (HoYoverse): per karakter 14 kalimat reaksi tambahan (salam, pengeluaran, impulsif, pemasukan, transfer, anggaran, target) dan versi pasangan untuk 12 tahap alarm plus 2 penutup. Id: `<context>.romantic.rN`. Kalimat alarm ini ditambahkan ke pilihan yang sudah ada, tidak menggantikannya.

