# Review keamanan & performa (setelah M6)

Tanggal: 30 Nov 2026 · cakupan: seluruh `lib/`, manifest Android, dependency native.

## Keamanan

### Sudah benar (diverifikasi ulang)

| Area | Kontrol | Bukti |
|---|---|---|
| Database | SQLite3MultipleCiphers, kunci 256-bit acak (`Random.secure`) di OS secure storage, *fail closed* bila cipher tidak ada | `test/integration/encryption_test.dart` |
| Backup | Argon2id (m=19 MiB, t=2) + AES-256-GCM; header diautentikasi (AAD); batas parameter KDF anti-DoS; restore dalam satu transaksi + integrity check sebelum COMMIT | `backup_restore_test.dart` |
| Restore | allow-list tabel & kolom (nama kolom tidak pernah dari input mentah), validasi tipe nilai, FK/enum/total split | idem |
| Pack karakter | zip-slip, symlink, file tak terdaftar, hash SHA-256, batas jumlah/ukuran; dekompresi entri zip dibatasi ukuran deklarasi (archive 4.7) yang kami batasi 25 MB; staging + swap atomik | `characters_test.dart` |
| SVG dari pack | dirender `flutter_svg` (tanpa skrip, tanpa URL eksternal) | — |
| CSV | prefix OWASP untuk `= + - @ \t \r` | `outbox_and_security_test.dart` |
| OCR | proses lokal; folder sementara per-scan dihapus di `finally`; `deleteIfAppOwned` hanya di dalam cache (path kanonik); Tesseract dipanggil tanpa shell (argumen list) | `receipt_scanner_test.dart` |
| Log | hanya tipe error/ID, tidak pernah nominal, merchant, teks OCR, path, atau teks dialog | `grep debugPrint lib` |
| Android | `allowBackup=false`, tidak ada komponen ekspor selain launcher | manifest |

### Diperbaiki dalam review ini

1. **Build release bisa saja mendapat izin internet dari library.** (Terverifikasi di manifest release hasil merge: tidak ada izin jaringan.) Sekarang `INTERNET` dan `ACCESS_NETWORK_STATE` dihapus secara eksplisit (`tools:node="remove"`) di manifest utama. Build release dijamin offline, termasuk SDK ML Kit; build debug tetap punya izin internet untuk tooling Flutter.
2. **Bom dekompresi pada impor model TTS** (`.tar.bz2`/`.tar.gz`). Dekompresi kini dibatasi `maxOutputSize` (700 MB), dan total ukuran deklarasi zip dicek sebelum dibaca. Symlink dan path traversal ditolak. Test: `tts_test.dart`.
3. **Bom dimensi gambar pada OCR.** File kecil bisa mendeklarasikan resolusi raksasa. Header kini dibaca tanpa decode, lalu gambar ditolak bila >50 MP atau header rusak, sebelum gambar disalin atau diproses. Test: `receipt_scanner_test.dart`.
4. **Isi aplikasi terlihat di Recents/screenshot.** Ditambah *Layar privasi* (Android `FLAG_SECURE`), **aktif secara default**, dan bisa dimatikan di Pengaturan.
5. **Bentrok `onnxruntime.dll` di Windows.** Windows 11 punya versi lama di System32. Engine kini memuat DLL milik aplikasi lewat path lengkap; versi yang salah membuat proses crash (akses memori ilegal).

### Risiko yang diterima / dicatat

- **Passphrase backup** berupa `String` di memori Dart dan tidak bisa di-*zeroize*. Ini wajar untuk aplikasi Dart; kunci turunannya hanya hidup di isolate kerja.
- **Model ONNX dan pack dari luar** diproses parser native (onnxruntime, ML Kit). Hanya impor file yang memang kamu percaya.
- **Dependency** belum dipindai CVE otomatis (tidak ada `osv-scanner` di mesin ini). Disarankan menjalankan `osv-scanner --lockfile=pubspec.lock` sebelum rilis.
- **Lisensi model suara `id_ID-news_tts`** tidak tercantum jelas (model card bawaannya salah salin). Aman untuk pemakaian pribadi; periksa ulang sebelum distribusi.

## Performa

### Hasil terukur (PC desktop, 20.000 transaksi selama 2 tahun, data dingin)

| Operasi | Waktu |
|---|---|
| Catat transaksi + semua consumer (budget, goal, gamification) | ~20 ms |
| Saldo semua akun | ~16 ms |
| Arus kas bulan ini / kategori bulan ini | ~2 ms |
| Total kategori setahun | ~13 ms |
| Halaman transaksi pertama / pencarian | 6–7 ms |
| Pemakaian 5 anggaran | ~6 ms |
| Statistik gamification / tutup periode | ~16 ms |
| Backup terenkripsi (Argon2id default) | ~0,6 s (disengaja: biaya brute-force) |
| TTS: sintesis kalimat ±4 detik | 0,2–0,4 s (RTF 0,05–0,11) |
| TTS: render suara karakter (resampling) | <0,1 s |
| TTS: putar ulang dari cache | <5 ms |
| Pasang model TTS 65 MB | ~12 s (sekali, dekompresi bzip2 di isolate) |

Di HP kelas menengah, perkirakan 3–5× lebih lambat; jalur interaktif tetap di bawah ~100 ms. Benchmark ada di `test/integration/performance_test.dart`.

### Prinsip yang dipakai

- Database di isolate latar (`NativeDatabase.createInBackground`); UI tidak pernah menunggu SQL.
- Pekerjaan berat di isolate: Argon2/AES, dekompresi, preprocessing gambar OCR, layout PDF (baru dipindah), sintesis TTS (worker isolate khusus), dan resampling suara.
- Model TTS (±100 MB RAM) dimuat saat pertama dipakai dan dilepas setelah 2 menit idle. Audio di-cache LRU maksimal 40 MB.
- Index baru (schema v4): `xp_entries(rule_id, created_at)` dan `goal_contributions(source_transaction_id)`.
- Resampling memakai tabel kernel polyphase (tanpa trigonometri di loop dalam): 1,37 s → 0,26 s.
- Distribusi per-ABI (`flutter build apk --release --split-per-abi`): APK universal 175 MB → arm64 **64 MB** (armv7 50 MB), karena setiap ABI membawa onnxruntime, ML Kit, dan Flutter sendiri. Release memakai R8 + `proguard-rules.pro` (model ML Kit non-Latin tidak disertakan).
- Reaksi karakter dikumpulkan per drain; hanya yang terpenting yang dirender, sehingga tidak ada efek tumpuk.
