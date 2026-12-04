# AegisLedger — Technical Design Document (TDD)

**Versi:** 0.1 — Architecture Baseline  
**Tanggal:** 29 November 2026  
**Status:** Proposed / siap dijadikan dasar spike teknis  
**Produk:** Offline-first personal finance manager dengan gamification dan character reaction  
**Keputusan produk:** Balanced resource profile · Existing franchise characters · Hybrid voice (pre-generated clips + optional offline TTS)

---

## 0. Ringkasan keputusan

AegisLedger dibangun sebagai **Flutter modular monolith** dengan satu codebase untuk Android dan desktop. Aplikasi tidak memerlukan backend, akun, ataupun koneksi internet untuk fungsi utama.

| Area | Keputusan baseline |
|---|---|
| UI / application | Flutter + Dart |
| Architecture | Feature-first modular monolith; presentation / application / domain / infrastructure |
| State management | Riverpod |
| Database | SQLite melalui Drift |
| Database encryption | SQLite3MultipleCiphers melalui `sqlite3` build hook; kunci di OS secure storage |
| Local preferences / secret | Preferences biasa untuk non-secret; secure storage untuk database key dan secret |
| Character engine | Deterministic, event-driven, template-based; tanpa LLM wajib |
| Character content | Importable content packs; tidak membundel aset franchise tanpa izin |
| Voice | Pre-generated audio sebagai default; sherpa-onnx sebagai optional offline TTS runtime |
| Audio playback | `just_audio` |
| OCR Android | ML Kit Text Recognition, on-device |
| OCR desktop | Tesseract worker/sidecar dengan model bahasa yang dibutuhkan |
| Receipt storage | Temporary cache only; tidak ada receipt attachment permanen |
| Backup | Encrypted portable backup + restore verification |

**Prinsip keputusan:** financial correctness dan ketahanan data lebih penting daripada animasi, suara, atau efek karakter. Modul visual/voice tidak boleh menjadi dependency dari pencatatan transaksi.

## 1. Tujuan dan batas ruang lingkup

### 1.1 Tujuan teknis

1. Mencatat pemasukan, pengeluaran, dan transfer dengan perhitungan saldo yang dapat diaudit.
2. Menjaga data tetap lokal dan dapat digunakan tanpa internet.
3. Memproses struk secara on-device dan tidak menyimpan gambar struk sebagai attachment transaksi.
4. Menjalankan goals, budget, XP, achievement, dan respons karakter sebagai modul yang terpisah dari financial domain.
5. Menjalankan suara tanpa cloud; TTS bersifat opsional dan dimuat hanya ketika dibutuhkan.
6. Memungkinkan backup/restore lintas perangkat tanpa layanan backend.

### 1.2 Target platform

- **Android:** target utama mobile. Minimum OS ditetapkan pada Android API 24 sebagai baseline awal, lalu dikaji ulang saat dependency dikunci.
- **Windows:** target desktop utama untuk pengujian dan distribusi awal.
- **macOS dan Linux:** target desktop berikutnya dengan parity fitur inti. Adapter kamera/OCR dapat berbeda per platform.

Flutter mendokumentasikan dukungan Android dan desktop (Windows, macOS, Linux); versi OS dan arsitektur yang didukung harus mengikuti matriks Flutter yang dikunci pada saat build. [Flutter supported platforms](https://docs.flutter.dev/reference/supported-platforms)

### 1.3 Di luar scope v1

- Cloud sync, login, multi-user, shared household ledger.
- Open banking, integrasi bank, auto-import mutasi rekening.
- Financial advice otomatis atau rekomendasi investasi.
- LLM lokal untuk percakapan bebas karakter.
- Live2D/3D real-time character animation.
- Receipt image archive atau pencarian ulang berdasarkan gambar struk.
- Sinkronisasi real-time Android–desktop.

Backup file terenkripsi adalah mekanisme pemindahan data antarperangkat v1; ini bukan sinkronisasi dua arah.

## 2. Prinsip arsitektur dan keputusan desain

### 2.1 Modular monolith, bukan microservices

Semua modul berjalan dalam satu proses aplikasi dan menggunakan satu database lokal. Pemisahan modul dilakukan melalui batas kode dan kontrak internal, bukan melalui service terpisah.

Alasan:
- Tidak ada backend atau operasi jaringan wajib.
- Mengurangi konsumsi RAM, CPU, dan kompleksitas deployment.
- Database transaction dapat digunakan langsung untuk menjaga konsistensi.
- Mudah diuji sebagai satu aplikasi, tetapi masih memungkinkan modul dipindahkan menjadi Dart package jika benar-benar diperlukan.

### 2.2 Layering

| Layer | Tanggung jawab | Contoh |
|---|---|---|
| Presentation | Widget, navigation, form state, visual feedback | Ledger screen, goals dashboard |
| Application | Use case, orchestration, command/query handling | CreateExpense, TransferFunds, ScanReceipt |
| Domain | Aturan bisnis murni dan entity | Money, Transaction, BudgetPolicy, XPPolicy |
| Infrastructure | Persistensi, file, audio, OCR, backup | Drift DAO, Tesseract adapter, audio player |
| Platform adapter | Integrasi khusus OS | Android ML Kit, Android camera, desktop file picker |

**Aturan dependensi:** UI boleh memanggil application layer. Domain tidak boleh mengimpor Flutter, Drift, plugin, file system, maupun kode UI. Infrastructure mengimplementasikan interface/port yang didefinisikan application atau domain.

### 2.3 Diagram komponen

```mermaid
flowchart TD
  UI[Flutter UI] --> APP[Application / Use Cases]
  APP --> DOMAIN[Domain Rules]
  APP --> REPO[Repository Interfaces]
  REPO --> DB[Drift + SQLite]
  APP --> OUTBOX[Domain Event Outbox]
  OUTBOX --> GAM[Gamification Engine]
  OUTBOX --> CHAR[Character Reaction Engine]
  CHAR --> PACK[Character Pack Registry]
  CHAR --> VOICE[Voice Resolver]
  VOICE --> CLIPS[Pre-generated Audio]
  VOICE --> TTS[Optional sherpa-onnx TTS]
  APP --> OCR[Receipt OCR Interface]
  OCR --> ANDROID[Android ML Kit Adapter]
  OCR --> DESKTOP[Desktop Tesseract Adapter]
  APP --> BACKUP[Backup / Restore Service]
```

### 2.4 Data ownership

- **Ledger domain** adalah satu-satunya sumber kebenaran untuk saldo, transaksi, kategori, dan laporan cash flow.
- **Goals domain** menyimpan target dan alokasi virtual. Kontribusi goal tidak boleh diam-diam mengubah saldo wallet.
- **Gamification domain** menyimpan XP dan achievement. XP tidak menjadi data finansial dan tidak boleh memengaruhi saldo.
- **Character domain** hanya mengonsumsi event yang sudah tervalidasi. Character engine tidak menghitung ulang saldo.
- **Voice subsystem** menerima teks/clip ID dan tidak boleh mengakses database transaksi secara langsung.

## 3. Struktur source code

Struktur yang disarankan untuk repository awal:

```text
 aegis_ledger/
 ├─ android/ | windows/ | macos/ | linux/
 ├─ assets/
 │  ├─ app/                 # ikon dan aset UI milik aplikasi
 │  └─ defaults/            # hanya aset original/berlisensi
 ├─ lib/
 │  ├─ main.dart
 │  ├─ bootstrap/           # init, dependency graph, error hooks
 │  ├─ app/                 # MaterialApp, router, theme
 │  ├─ core/
 │  │  ├─ database/         # Drift database, migrations, DAOs
 │  │  ├─ security/          # encryption key provider, backup crypto
 │  │  ├─ events/            # outbox dispatcher, event contracts
 │  │  ├─ files/             # app paths, temp files, cleanup
 │  │  ├─ money/             # Money type, currency metadata
 │  │  └─ errors/            # typed failures
 │  ├─ features/
 │  │  ├─ accounts/
 │  │  ├─ ledger/
 │  │  ├─ categories/
 │  │  ├─ budgets/
 │  │  ├─ goals/
 │  │  ├─ reports/
 │  │  ├─ gamification/
 │  │  ├─ characters/
 │  │  ├─ receipt_scanner/
 │  │  ├─ backup_restore/
 │  │  └─ settings/
 │  └─ platform/
 │     ├─ ocr/
 │     ├─ camera/
 │     ├─ audio/
 │     └─ secure_storage/
 ├─ test/
 │  ├─ unit/
 │  ├─ integration/
 │  └─ fixtures/
 └─ docs/
    ├─ adr/
    ├─ data_dictionary.md
    └─ content_pack_spec.md
```

Setiap feature dapat memiliki `presentation/`, `application/`, `domain/`, dan `data/`. Jangan membuat setiap feature menjadi package Dart terpisah sejak hari pertama; lakukan itu hanya jika ada manfaat build/test/reuse yang terukur.

## 4. Technology selection

| Concern | Pilihan | Catatan implementasi |
|---|---|---|
| UI | Flutter | UI responsive; desktop layout dan mobile layout boleh berbeda, domain tetap sama |
| State | Riverpod | Dependency injection dan reactive state; jangan simpan business rule di provider |
| Database | Drift + SQLite | Type-safe query, migration, transaction, reactive query |
| Encryption | SQLite3MultipleCiphers | Gunakan encrypted `NativeDatabase`; verifikasi cipher tersedia saat startup |
| Secret storage | `flutter_secure_storage` | Simpan DB key; jangan simpan key di source, preferences, atau database yang dienkripsi oleh key itu sendiri |
| Audio | `just_audio` | Playback file/asset lintas Android dan desktop |
| Offline TTS | `sherpa_onnx` | Optional native runtime; model dipasang terpisah/lazy-load |
| Android OCR | Google ML Kit Text Recognition | On-device; pilih bundled jika benar-benar harus siap offline sejak instalasi |
| Desktop OCR | Tesseract 5 | Jalankan di isolate/worker/sidecar; paketkan traineddata yang dibutuhkan |
| Image selection | `image_picker` / `file_selector` | Desktop file picking didukung; desktop camera bukan baseline yang dijamin |
| Camera Android | `camera` | Akses kamera hanya saat user memicu scan |
| Chart | `fl_chart` atau alternatif ringan | Render hanya data agregat; hindari chart animasi berat pada setiap rebuild |

Drift menyediakan transaksi, schema migration, query reaktif, dan dukungan native desktop/mobile. [Drift package](https://pub.dev/packages/drift)

**Catatan enkripsi penting:** jangan mengikuti tutorial lama yang hanya menambahkan `sqlcipher_flutter_libs`. Dokumentasi Drift terbaru merekomendasikan encrypted `NativeDatabase` dengan SQLite3MultipleCiphers; paket `sqlite3` dapat dikonfigurasi melalui build hook `sqlite3mc`, dan aplikasi perlu memverifikasi bahwa cipher yang benar tersedia sebelum membuka database. [Drift encryption guide](https://github.com/simolus3/drift/blob/develop/docs/content/platforms/encryption.md)

`flutter_secure_storage` mendokumentasikan dukungan Android, Windows, macOS, dan Linux. Namun, implementasi OS dan dependensi desktop tetap wajib diuji di tiap target. [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage)

Untuk audio, `just_audio` mendukung pemutaran file dan asset pada Android, macOS, Windows, serta Linux. [just_audio platform support](https://pub.dev/packages/just_audio)

## 5. Database design

### 5.1 Aturan penyimpanan uang

1. Simpan nominal sebagai **integer minor unit**, bukan `double`/floating point.
2. `currency_code` disimpan pada setiap transaksi dan account. Default aplikasi adalah `IDR`.
3. Semua amount transaksi disimpan positif; tipe transaksi menentukan arah perhitungan saldo.
4. V1 membatasi transfer ke account dengan mata uang sama. FX/currency conversion ditunda ke versi berikutnya.
5. Saldo dihitung dari opening balance dan transaksi yang sudah posted; jangan menjadikan angka saldo cache sebagai satu-satunya sumber kebenaran.
6. Draft atau transaksi void tidak ikut laporan. Koreksi historis dilakukan dengan reversal/adjustment yang dapat diaudit, bukan menghapus transaksi posted diam-diam.

### 5.2 Entity utama

| Tabel | Tujuan | Field penting |
|---|---|---|
| `app_settings` | Preferensi lokal | `key`, `value_json`, `updated_at` |
| `accounts` | Wallet/bank/e-wallet/cash | `id`, `name`, `type`, `currency_code`, `opening_balance_minor`, `is_archived` |
| `categories` | Kategori dan subkategori | `id`, `name`, `parent_id`, `kind`, `icon_key`, `color_key`, `is_system` |
| `transactions` | Header transaksi | `id`, `type`, `status`, `amount_minor`, `currency_code`, `account_id`, `counter_account_id`, `occurred_at_utc`, `timezone_id`, `merchant`, `note`, `created_at` |
| `transaction_splits` | Alokasi transaksi ke kategori | `id`, `transaction_id`, `category_id`, `amount_minor`, `note` |
| `budgets` | Batas pengeluaran | `id`, `category_id`, `period_start`, `limit_minor`, `currency_code` |
| `goals` | Target finansial | `id`, `name`, `target_minor`, `currency_code`, `target_date`, `status` |
| `goal_contributions` | Alokasi virtual ke goal | `id`, `goal_id`, `amount_minor`, `source_transaction_id`, `created_at` |
| `domain_events` | Transactional outbox | `id`, `event_type`, `payload_json`, `created_at`, `processed_at`, `attempts` |
| `xp_entries` | Buku besar XP | `id`, `event_id`, `rule_id`, `xp_delta`, `created_at` |
| `achievements` | Definisi achievement | `id`, `code`, `rule_json`, `reward_json` |
| `user_achievements` | Achievement pengguna | `id`, `achievement_id`, `unlocked_at`, `progress_json` |
| `character_packs` | Pack yang terpasang | `id`, `version`, `manifest_hash`, `license_info`, `installed_at`, `enabled` |
| `character_profiles` | Identitas karakter dari pack | `id`, `pack_id`, `display_name`, `franchise`, `gender`, `personality_json` |
| `character_dialogues` | Template dialog | `id`, `character_id`, `event_type`, `tone`, `affection_tier`, `locale`, `text_template`, `clip_id` |
| `character_preferences` | Roster dan preferensi user | `character_id`, `enabled`, `affection_tier`, `cooldown_seconds`, `priority` |
| `character_reactions` | Riwayat respons dan deduplikasi | `id`, `event_id`, `character_id`, `dialogue_id`, `created_at`, `played_at` |

Receipt images, OCR temp paths, dan OCR raw binary **tidak** disimpan ke database. Hasil OCR yang belum dikonfirmasi tinggal dalam memory state/draft form; jika draft perlu dipersist, simpan hanya field hasil ekstraksi, bukan gambar atau path file.

### 5.3 Aturan transaksi

- **Income:** `account_id` adalah wallet penerima; `counter_account_id = null`.
- **Expense:** `account_id` adalah wallet yang didebit; `counter_account_id = null`.
- **Transfer:** `account_id` adalah sumber dan `counter_account_id` adalah tujuan; keduanya harus berbeda dan bermata uang sama di v1.
- `amount_minor > 0` untuk seluruh transaksi.
- Untuk income/expense, total `transaction_splits.amount_minor` harus sama dengan `transactions.amount_minor`.
- Untuk transfer, split kategori tidak diperbolehkan; transfer internal tidak dihitung sebagai income atau expense.
- Create/update transaksi, splits, dan event outbox harus berada dalam satu database transaction.

Saldo account:

```sql
-- Pseudocode: filter hanya transaksi POSTED
balance = opening_balance
  + SUM(income to this account)
  - SUM(expense from this account)
  - SUM(transfer out from this account)
  + SUM(transfer in to this account)
```

Gunakan indeks pada `transactions(status, occurred_at_utc)`, `transactions(account_id, occurred_at_utc)`, `transaction_splits(category_id, transaction_id)`, dan `domain_events(processed_at, created_at)`.

### 5.4 ERD ringkas

```mermaid
erDiagram
  ACCOUNTS ||--o{ TRANSACTIONS : owns
  TRANSACTIONS ||--o{ TRANSACTION_SPLITS : contains
  CATEGORIES ||--o{ TRANSACTION_SPLITS : classifies
  CATEGORIES ||--o{ CATEGORIES : parent_of
  GOALS ||--o{ GOAL_CONTRIBUTIONS : receives
  TRANSACTIONS ||--o{ GOAL_CONTRIBUTIONS : may_trigger
  TRANSACTIONS ||--o{ DOMAIN_EVENTS : emits
  DOMAIN_EVENTS ||--o{ XP_ENTRIES : rewards
  DOMAIN_EVENTS ||--o{ CHARACTER_REACTIONS : triggers
  CHARACTER_PACKS ||--o{ CHARACTER_PROFILES : contains
  CHARACTER_PROFILES ||--o{ CHARACTER_DIALOGUES : speaks
  CHARACTER_PROFILES ||--o{ CHARACTER_PREFERENCES : configured_by
```

## 6. Core application workflows

### 6.1 Create expense / income

1. UI mengirim command berisi amount, account, type, timestamp, category split, merchant, note, tags.
2. Application layer memvalidasi amount positif, account aktif, currency, kategori sesuai tipe, dan total split.
3. Repository menjalankan database transaction:
   - insert/update `transactions`;
   - insert `transaction_splits`;
   - hitung dampak goal/budget bila relevan;
   - insert `domain_events` (misalnya `ExpensePosted`, `IncomePosted`, `BudgetThresholdCrossed`).
4. Commit database transaction.
5. Outbox dispatcher memproses event yang belum diproses. Kegagalan karakter/audio tidak membatalkan transaksi yang sudah tersimpan.
6. UI memperbarui saldo dan statement dari query database reaktif.

### 6.2 Transfer

- Validasi sumber dan tujuan berbeda, aktif, dan currency sama.
- Simpan satu transaksi transfer dengan satu amount dan dua account reference.
- Balance query menambahkan nilai ke account tujuan dan mengurangi dari account sumber.
- Jangan memunculkan event income/expense atau memberi XP berdasarkan nominal transfer.

### 6.3 Event outbox dan idempotency

Setiap event memiliki UUID dan `event_type`. Consumer harus idempotent: event yang sama tidak boleh menambahkan XP atau reaksi dua kali. Gunakan `event_id` sebagai unique key di tabel hasil consumer.

Jika aplikasi tertutup setelah commit tetapi sebelum reaction tampil, event tetap berada di outbox dan diproses saat aplikasi berikutnya dibuka. Jangan menahan transaksi finansial hanya karena voice engine gagal dimuat.

### 6.4 Reporting

- Semua laporan dihitung dari transaksi `POSTED` dan split kategorinya.
- Periodisasi memakai timezone yang dipilih pengguna, default `Asia/Jakarta`; simpan waktu absolut dan timezone agar laporan historis konsisten.
- Transfer internal dikeluarkan dari total income/expense dan net cash flow.
- Net cash flow = income - expense; transfer internal tidak mengubah total keseluruhan.
- Saving rate hanya ditampilkan jika denominator dan definisinya jelas; definisi v1: `(income - expense) / income`, dengan kondisi khusus jika income nol.
- Paged transaction list; jangan load seluruh riwayat ke memori.

## 7. Character Reaction Engine

### 7.1 Input event yang diperbolehkan

Contoh event:

- `ExpensePosted`
- `IncomePosted`
- `TransferPosted`
- `BudgetThresholdCrossed` (80%, 90%, 100% atau batas user)
- `GoalContributionAdded`
- `GoalCompleted`
- `SavingsStreakReached`
- `DailyLedgerStreakReached`

Character engine hanya menerima payload minimal yang dibutuhkan. Jangan meneruskan daftar lengkap transaksi, nomor rekening, atau detail merchant kecuali dialog memang memerlukannya.

### 7.2 Pemilihan dialog

Urutan resolusi:

1. Ambil event dan prioritas reaksi.
2. Ambil karakter aktif dalam roster user.
3. Terapkan cooldown karakter dan cooldown event.
4. Cocokkan dialogue berdasarkan `event_type`, `tone`, `affection_tier`, dan locale.
5. Pilih respons secara deterministic dengan seed dari `event_id`, agar event yang sama dapat direproduksi saat debugging.
6. Resolve expression/portrait dan voice clip.
7. Jika tidak ada dialog atau aset yang cocok, gunakan silent fallback dan jangan menggagalkan workflow.

`affection_tier` adalah preferensi manual pengguna; aplikasi tidak mengasumsikan status hubungan baru atau menulis ulang canon karakter. Personality profile berisi trait yang eksplisit, bukan prompt bebas.

### 7.3 Rule design dan gamification safety

- XP diberikan untuk perilaku: mencatat secara konsisten, menyelesaikan review anggaran, memenuhi target tabungan, atau menyelesaikan goal.
- XP **tidak** diberikan berdasarkan nominal belanja/pemasukan, dan tidak boleh memberi reward karena menghabiskan lebih banyak uang.
- Impulse-buy tag dapat menjadi data refleksi, bukan hukuman otomatis.
- Streak harus memiliki aturan jelas untuk timezone, hari tanpa transaksi, dan hari libur.
- Setiap rule memiliki `rule_version` agar perhitungan XP bisa diaudit setelah update aplikasi.
- Sediakan opsi `mute`, reduced frequency, cooldown, text-only, dan disable character reactions.

## 8. Character Content Pack Specification

Karena roster berasal dari franchise existing, **paket karakter bukan bagian dari binary inti secara default**.

### 8.1 Isi paket

```text
character-pack.zip
 ├─ manifest.json
 ├─ characters/
 │  └─ <character_id>/
 │     ├─ profile.json
 │     ├─ portraits/
 │     ├─ expressions/
 │     ├─ dialogues/<locale>.json
 │     └─ voice/
 │        ├─ praise/
 │        ├─ critique/
 │        ├─ advice/
 │        └─ neutral/
 └─ LICENSES/
    └─ asset_licenses.json
```

### 8.2 Manifest minimum fields

- `pack_id`, `pack_version`, `display_name`, `franchise`, `locale_default`.
- `characters[]`: id, display name, gender, personality trait keys, supported affection tiers.
- `assets[]`: relative path, SHA-256, media type, file size, locale, duration (untuk audio).
- `license`: owner/source, permission statement, usage scope, redistribution status, attribution requirement.
- `compatibility`: minimum app content schema version.

### 8.3 Install/uninstall

- Import hanya dari file lokal v1; tidak ada auto-download dari server.
- Validasi zip path untuk mencegah path traversal, ukuran file, MIME type, hash, schema, dan duplicate ID.
- Simpan pack di application support directory, bukan di folder database.
- Jangan mengubah original file user.
- Uninstall pack menghapus aset pack dan metadata karakter; jangan menghapus transaksi, goals, atau achievement.
- Character pack yang malformed harus ditolak tanpa merusak pack lain.

### 8.4 Hak cipta dan suara

Aplikasi tidak boleh menyertakan artwork, sprite, dialog, in-game voice line, atau hasil cloning suara VA dari franchise tanpa dasar izin/lisensi yang memadai. Untuk distribusi publik, setiap pack harus memiliki bukti hak penggunaan dan hak redistribusi yang sesuai. Konten yang user impor tetap harus mematuhi hak pemiliknya; mekanisme import bukan pembebasan dari kewajiban lisensi.

## 9. Hybrid Voice Architecture

### 9.1 Mode prioritas

1. **Pre-generated clip:** diprioritaskan untuk emosi, catchphrase, praise, shocked, dan event pendek. Konsisten, cepat, dan tidak membutuhkan inference.
2. **Offline TTS:** dipakai untuk kalimat yang mengandung data dinamis, misalnya angka dan persentase. Model tidak ikut paket instalasi default; dipasang/import sebagai voice model opsional.
3. **Text-only fallback:** jika clip dan model tidak tersedia, tampilkan subtitle. Jangan mengirim teks ke cloud.

### 9.2 Resolver flow

```mermaid
flowchart TD
  A[Dialogue selected] --> B{Exact voice clip exists?}
  B -- Yes --> C[Play clip]
  B -- No --> D{Compatible offline TTS model installed?}
  D -- Yes --> E[Generate audio locally]
  D -- No --> F[Show subtitle only]
  E --> G{Generation successful?}
  G -- Yes --> H[Play generated audio]
  G -- No --> F
```

### 9.3 Runtime dan model

`sherpa-onnx` menyediakan Flutter package dan contoh TTS lokal untuk Android, Windows, Linux, dan macOS. Runtime tersebut tidak menjamin setiap model cocok untuk setiap bahasa; pemilihan model, voice, ukuran, kualitas, serta lisensinya harus divalidasi satu per satu. [sherpa-onnx Flutter package](https://pub.dev/packages/sherpa_onnx) · [pre-built offline Flutter TTS examples](https://k2-fsa.github.io/sherpa/onnx/flutter/pre-built-app.html)

Kokoro dapat menjadi kandidat eksperimen untuk suara Japanese; daftar voice model yang diperiksa mencantumkan beberapa voice Japanese, tetapi kualitas bahasa di luar bahasa dengan data memadai dapat bervariasi. Jangan mengasumsikan model tersebut mendukung Indonesian sebelum ada model/benchmark yang benar-benar cocok. [Kokoro voice list](https://huggingface.co/Codobo/Kokoro-82M/blob/main/VOICES.md)

### 9.4 Voice model lifecycle

- Model diunduh atau diimpor melalui layar Voice Packs, bukan pada startup aplikasi.
- User dapat memilih model per karakter, menghapus model, dan melihat kebutuhan disk.
- Load model ketika pertama dibutuhkan; unload saat idle atau memory pressure.
- Jalankan inference di isolate/native worker, bukan UI thread.
- Batasi thread awal ke 1–2 dan benchmark CPU, RAM, latency, serta suhu perangkat.
- Simpan cache audio dinamis dengan LRU dan batas ukuran; default cache 50 MB (dapat diubah).
- Jangan menaruh hasil TTS permanen di database.
- Pre-generated clips idealnya Opus; sediakan codec fallback yang didukung target OS. Validasi decoding di Android dan desktop.
- Sediakan global mute, volume karakter, voice-only-on-Wi-Fi tidak relevan karena tidak ada cloud; model opsional bisa diinstal dari file lokal.

### 9.5 Voice identity dan consent

Voice pack harus mencantumkan sumber dan hak penggunaan suara. Voice cloning dari VA/orang nyata tidak boleh dilakukan atau didistribusikan tanpa otorisasi yang sesuai. Untuk awal, gunakan voice actor berizin, rekaman original, atau voice model dengan lisensi yang kompatibel.

## 10. Receipt OCR dan Zero-Retention

### 10.1 Platform strategy

- **Android:** ML Kit Text Recognition on-device. Bundled model dipilih jika scan harus berfungsi langsung tanpa koneksi pada instalasi pertama; konsekuensinya ukuran aplikasi lebih besar. Dokumentasi Google menyebut bundled model menambah sekitar 4 MB per script per arsitektur, sedangkan unbundled perlu mengunduh model melalui Google Play Services. [ML Kit Android text recognition](https://developers.google.com/ml-kit/vision/text-recognition/v2/android)
- **Desktop:** Tesseract worker/sidecar dengan `ind` dan `eng` traineddata sesuai kebutuhan struk. Tesseract menyediakan traineddata Indonesian. [Tesseract data files](https://tesseract-ocr.github.io/tessdoc/Data-Files.html)
- **Desktop camera:** file import menjadi jalur wajib. Kamera desktop adalah enhancement karena dukungan plugin dan hardware berbeda; implementasi Windows camera plugin yang tersedia masih memiliki keterbatasan dan berstatus development. [camera_windows limitations](https://pub.dev/packages/camera_windows)

### 10.2 Processing pipeline

1. User memicu scan dan memilih kamera atau file.
2. Buat temporary copy dalam cache privat aplikasi; jika memungkinkan proses dari byte buffer tanpa menyimpan file.
3. Normalisasi orientasi, crop, resize, dan kompresi sementara.
4. Jalankan OCR secara lokal.
5. Parser menghasilkan kandidat merchant, tanggal, total, pajak, dan item bila format memungkinkan.
6. Tampilkan confidence dan form konfirmasi. Jangan auto-post transaksi tanpa persetujuan user.
7. Hapus temporary image, derived image, dan OCR temp artifacts pada `finally`.
8. Jalankan startup cleanup untuk folder temporary yang tertinggal akibat crash.

### 10.3 Batas klaim zero-retention

- Aplikasi tidak menyimpan gambar ke database, gallery, atau attachment permanen.
- Aplikasi menghapus salinan temporary yang dibuatnya setelah OCR selesai atau dibatalkan.
- Aplikasi **tidak menghapus file asli user** yang dipilih dari galeri/file picker.
- Secure physical erasure tidak dapat dijamin pada storage flash; definisi yang realistis adalah no app-level retention dan best-effort temporary cleanup.
- Jangan masukkan image path, raw OCR text, merchant, nominal, atau rekening ke crash log/analytics.
- Jangan melakukan backup folder cache atau folder temp receipts.

### 10.4 Parser design

Parser tidak boleh menganggap satu posisi teks selalu menunjukkan total. Gunakan heuristik dan scoring:

- Cari token seperti `TOTAL`, `GRAND TOTAL`, `TAGIHAN`, `JUMLAH`, `AMOUNT`.
- Deteksi kandidat nominal dengan format lokal (titik pemisah ribuan, koma desimal) dan currency context.
- Deteksi tanggal dengan beberapa format; tandai ambiguous date untuk konfirmasi.
- Merchant extraction berdasarkan blok teks header dan kamus merchant lokal opsional.
- Item-level categorization adalah fitur best-effort; v1 cukup merchant + total + tanggal.
- Tampilkan OCR confidence dan biarkan user mengoreksi semua field.

## 11. Goals, budgets, XP, dan achievements

### 11.1 Goals

Goal memiliki target amount, deadline opsional, dan kontribusi. Kontribusi goal adalah **virtual allocation** pada v1; ia tidak memindahkan uang antar-wallet dan tidak memengaruhi cash flow. Jika kelak ingin goal terhubung ke rekening terpisah, gunakan account khusus dan transfer yang eksplisit.

Auto-allocation v1 hanya menjalankan rule transparan, misalnya persentase dari income setelah transaksi berhasil dicatat. Rule harus memiliki batas maksimal, account sumber, prioritas, dan opsi preview/confirmation.

### 11.2 Budgets

- Budget dapat berlaku untuk kategori atau kategori induk.
- Peringatan hanya dipicu saat melewati threshold, bukan setiap transaksi setelah threshold.
- Threshold default 80%, 90%, dan 100%; dapat diubah.
- Budget memakai split expense, bukan nilai transfer.

### 11.3 XP dan achievement

- `xp_entries` bersifat append-only.
- XP diberikan per event yang unik; unique constraint mencegah double reward.
- Achievement didefinisikan dengan rule versioned.
- Tidak ada XP berdasarkan jumlah uang yang dibelanjakan.
- Tidak boleh memberi reward untuk melampaui budget atau membuat lebih banyak transaksi bernilai besar.
- User dapat melihat alasan XP diberikan dan membatalkan/menonaktifkan gamification tanpa menghapus ledger.

## 12. Security, privacy, and resilience

### 12.1 Database key management

- Buat database encryption key acak per instalasi.
- Simpan key hanya melalui platform secure storage.
- Inject key ke database connection sebelum query pertama.
- Verifikasi SQLite3MultipleCiphers aktif pada startup; fail closed jika konfigurasi enkripsi gagal.
- Jangan pernah hard-code key atau menulis key ke logs.
- Rancang alur recovery yang jelas: kehilangan secure-storage key dapat membuat database lokal tidak dapat dibuka, sehingga encrypted backup/passphrase recovery wajib diuji.

### 12.2 Backup format

Usulan format `AELBACKUP`:

```text
backup.ael
 ├─ header: format_version, kdf_id, salt, nonce, created_at
 └─ encrypted_payload: AES-256-GCM ciphertext + auth tag
      ├─ database snapshot
      ├─ app settings export
      ├─ optional character preferences
      └─ manifest + checksums
```

- Enkripsi backup dengan passphrase user melalui password-based KDF yang kuat dan parameter tersimpan di header.
- Jangan gunakan database key perangkat sebagai satu-satunya backup key; backup harus dapat dipulihkan di perangkat lain.
- Import harus memvalidasi header, authentication tag, schema version, dan checksum sebelum mengganti database aktif.
- Restore ke temporary database terlebih dahulu, jalankan integrity check, baru lakukan swap atomik.
- Karakter pack dapat dikecualikan dari backup atau disertakan hanya jika user mengaktifkan opsi tersebut dan hak redistribusinya memperbolehkan.

### 12.3 Local attack surface

- Tidak ada analytics atau telemetry default.
- Semua log di-redact; jangan log financial payload.
- Gunakan app-private directory dan OS file picker.
- Tidak ada HTTP client atau network permission yang dibutuhkan oleh core ledger.
- Model TTS/OCR opsional dapat dipasang dari file lokal; online download, jika kelak ditambahkan, harus opt-in dan tidak membawa data finansial.
- Lock screen / app PIN adalah lapisan akses UI, bukan pengganti enkripsi database.

### 12.4 Failure handling

| Kegagalan | Perilaku yang diwajibkan |
|---|---|
| Audio engine crash | Transaksi tetap sukses; subtitle tampil |
| TTS model tidak ada | Gunakan clip atau text-only |
| OCR gagal | Tampilkan error dan buka input manual |
| App crash saat scan | Temporary file dibersihkan saat startup |
| App crash sebelum transaction commit | SQLite rollback; tidak ada transaksi parsial |
| App crash setelah commit sebelum character reaction | Outbox diproses ulang saat startup |
| Backup file corrupt | Tolak restore; database aktif tidak berubah |
| Character pack invalid | Tolak pack; aplikasi dan pack lain tetap berjalan |
| Database key unavailable | Jangan membuat database kosong dengan nama yang sama; tampilkan recovery path |

## 13. Performance budgets (target awal, wajib diukur)

Ini adalah target engineering, bukan klaim benchmark.

| Metric | Target v1 |
|---|---:|
| Cold start desktop pada laptop referensi | < 3 detik |
| Cold start Android pada perangkat kelas menengah | < 3.5 detik |
| Save transaction P95 setelah form valid | < 150 ms |
| UI thread frame | 60 FPS pada layar utama; tidak ada OCR/TTS di UI isolate |
| Ledger list | Pagination; 50 rows per page/load window |
| Idle background work | Tidak ada polling rutin |
| OCR/TTS | Hanya saat dipicu/ada event; model lazy-loaded |
| Audio cache | Default maksimal 50 MB, configurable |
| Character assets | Lazy-load; unload expression/portrait yang tidak aktif |

Benchmark harus dilakukan di Windows laptop target dan satu Android kelas menengah nyata. Jangan mengandalkan emulator sebagai satu-satunya ukuran performa.

## 14. Testing strategy

### 14.1 Unit tests

- Money arithmetic dan currency exponent.
- Income, expense, transfer, category split validation.
- Balance calculation dan statement aggregation.
- Budget threshold crossing; tidak berulang tiap transaksi.
- Goal contribution dan auto-allocation cap.
- XP policy; idempotency; streak/timezone edge cases.
- Character dialogue resolution, affection tier, cooldown, fallback.
- OCR parser pada fixture struk Indonesia yang dianonimkan.

### 14.2 Integration tests

- Drift migration dari tiap schema version yang dirilis.
- Transaction atomicity dan rollback.
- Crash-recovery melalui outbox.
- Encryption key setup, wrong key, missing cipher, rekey, encrypted backup/restore.
- Receipt temp file cleanup ketika sukses, gagal, dibatalkan, dan startup setelah crash.
- Voice playback pada Android, Windows, Linux, dan macOS.
- Voice pack import: zip-slip, oversized files, corrupt manifest, hash mismatch, duplicate IDs.

### 14.3 Acceptance tests

1. Menambahkan income menaikkan saldo wallet sesuai amount.
2. Menambahkan expense menurunkan saldo dan mengalir ke kategori yang benar.
3. Transfer mengurangi wallet sumber dan menambah wallet tujuan tanpa mengubah income/expense report.
4. Total split selalu sama dengan amount header.
5. Kegagalan character/voice tidak dapat membatalkan transaksi.
6. Receipt image tidak ada lagi di app temp setelah scan selesai atau aplikasi dibuka ulang pasca-crash.
7. Aplikasi dapat membuat backup terenkripsi, memulihkan di instalasi bersih, dan menghasilkan saldo/statement yang identik.
8. Aplikasi inti dapat dibuka dan mencatat transaksi dalam airplane mode.

## 15. Implementation roadmap

### Milestone 0 — Technical spikes (1–2 minggu kerja personal, estimasi awal)

- Flutter desktop + Android skeleton.
- Drift DB dengan SQLite3MultipleCiphers pada Android dan Windows.
- Secure storage key lifecycle.
- `just_audio` file playback lintas target.
- Import image dan OCR spike Android + Tesseract desktop.
- sherpa-onnx TTS spike dengan satu model dan pengukuran latency/RAM.

**Exit criteria:** semua dependency berisiko tinggi sudah dibuktikan berjalan pada perangkat target; belum perlu UI final.

### Milestone 1 — Core ledger

- Accounts, categories, income, expense, transfer.
- Atomic transaction flow, balances, search, pagination.
- Basic statement dan CSV export.

**Exit criteria:** tidak ada saldo drift dalam test suite; transfer bukan income/expense.

### Milestone 2 — Security and reports

- Database encryption and key recovery.
- Backup/restore encrypted.
- Dashboard, reports, PDF export.

**Exit criteria:** restore lintas perangkat berhasil dan hasil laporan sama.

### Milestone 3 — Goals and gamification

- Goals, budgets, virtual allocation.
- Domain event outbox.
- XP, streak, achievements.

**Exit criteria:** idempotent rewards dan event recovery terbukti.

### Milestone 4 — Character content and static voice

- Pack importer and manifest validator.
- Roster settings, affection tier, dialogue resolver.
- Portrait/expression, voice clip playback, mute/cooldown.

**Exit criteria:** pack invalid/asset missing tidak membuat aplikasi crash.

### Milestone 5 — Receipt OCR

- Android ML Kit adapter.
- Desktop Tesseract adapter.
- Parser, confirmation form, temporary file cleanup.

**Exit criteria:** manual correction selalu tersedia; tidak ada permanent receipt image.

### Milestone 6 — Optional offline TTS

- sherpa-onnx model manager.
- Model compatibility matrix dan locale selection.
- Lazy loading, audio cache, performance test.

**Exit criteria:** TTS gagal dengan aman dan tidak memblokir fungsi ledger.

## 16. Open decisions yang masih harus diuji

1. **Database encryption packaging:** pastikan SQLite3MultipleCiphers build hook bekerja di Android, Windows, macOS, dan Linux dengan versi Drift/`sqlite3` yang dikunci.
2. **TTS model per bahasa:** Japanese voice model dapat menjadi kandidat untuk dialog Jepang; ketersediaan dan kualitas Indonesian perlu dibuktikan terpisah. Tidak boleh mengasumsikan satu model memenuhi semua bahasa.
3. **OCR accuracy:** buat corpus struk Indonesia anonim (minimarket, restoran, transport, online order) dan ukur exact-match total/date/merchant; target akurasi ditetapkan setelah baseline.
4. **Desktop camera:** belum menjadi requirement v1; file picker adalah jalur yang dijamin.
5. **Character pack policy:** putuskan apakah aplikasi hanya untuk penggunaan pribadi atau akan dipublikasikan; distribusi pack karakter existing membutuhkan pemeriksaan lisensi yang lebih ketat.
6. **Backup UX:** apakah user diwajibkan membuat recovery passphrase saat onboarding atau hanya saat backup pertama.

## 17. Definition of Done v1

AegisLedger v1 dianggap siap dipakai harian ketika:

- Income/expense/transfer dan multi-category split konsisten.
- Saldo dan laporan dapat direkonsiliasi dari transaksi.
- Aplikasi dapat berjalan penuh offline.
- Data database terenkripsi dan backup dapat dipulihkan.
- Goals, budgets, XP, dan achievements tidak merusak data ledger.
- Character reactions dapat dimatikan sepenuhnya.
- Character content pack dapat diimpor/dihapus dengan aman.
- Pre-generated voice dapat diputar offline; TTS opsional tidak mengganggu aplikasi.
- Receipt OCR menghasilkan draft yang wajib dikonfirmasi dan tidak menyimpan gambar permanen.
- Test matrix Android dan Windows lulus; macOS/Linux core ledger lulus bila didistribusikan ke platform tersebut.

---

## Appendix A — ADR summary

| ADR | Keputusan | Status |
|---|---|---|
| ADR-001 | Flutter untuk Android + desktop | Accepted |
| ADR-002 | Modular monolith, bukan microservices | Accepted |
| ADR-003 | Drift + SQLite sebagai local source of truth | Accepted |
| ADR-004 | SQLite3MultipleCiphers, bukan tutorial SQLCipher lama | Proposed; wajib spike |
| ADR-005 | Event outbox untuk character/gamification | Accepted |
| ADR-006 | Existing franchise content melalui importable packs | Accepted; license gate |
| ADR-007 | Pre-generated clip + optional sherpa-onnx TTS | Accepted; model evaluation required |
| ADR-008 | Android ML Kit + desktop Tesseract OCR adapters | Proposed; accuracy spike |
| ADR-009 | Encrypted file backup, no cloud sync in v1 | Accepted |

## Appendix B — Primary technical references

- [Flutter supported platforms](https://docs.flutter.dev/reference/supported-platforms)
- [Drift package and platform support](https://pub.dev/packages/drift)
- [Drift encryption guide / SQLite3MultipleCiphers](https://github.com/simolus3/drift/blob/develop/docs/content/platforms/encryption.md)
- [Riverpod](https://riverpod.dev/)
- [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage)
- [just_audio platform support](https://pub.dev/packages/just_audio)
- [sherpa-onnx Flutter package](https://pub.dev/packages/sherpa_onnx)
- [sherpa-onnx offline Flutter TTS examples](https://k2-fsa.github.io/sherpa/onnx/flutter/pre-built-app.html)
- [Kokoro voice list](https://huggingface.co/Codobo/Kokoro-82M/blob/main/VOICES.md)
- [ML Kit Text Recognition on Android](https://developers.google.com/ml-kit/vision/text-recognition/v2/android)
- [Tesseract trained data files](https://tesseract-ocr.github.io/tessdoc/Data-Files.html)
- [image_picker platform support](https://pub.dev/packages/image_picker)
- [camera_windows limitations](https://pub.dev/packages/camera_windows)
