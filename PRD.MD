# Product Requirements Document (PRD)

**Nama Proyek:** *AegisLedger / WaifuLedger (Working Title)* — Offline Gamified Money Manager dengan Karakter Reaktif



**Versi:** 1.0 (Draft)



**Target Platform:** Desktop (Windows/macOS/Linux) & Android (Cross-Platform Offline-First)



**Prinsip Utama:** Ringan (*low footprint*), *offline-first*, privasi terjaga, gamifikasi kuat, dan pengalaman karakter yang konsisten dengan *canon*.

## 1. Ringkasan Produk & Tujuan (*Executive Summary & Objectives*)

Aplikasi manajemen keuangan pribadi berbasis **offline** untuk desktop dan Android yang menggabungkan pencatatan transaksi cepat, sistem *goals* dan *achievement* bergaya RPG/gamifikasi, pelaporan finansial terstruktur, serta umpan balik reaktif dari karakter (*waifu/husbando* maupun keduanya) lintas *franchise* (*Blue Archive*, *NIKKE: Goddess of Victory*, *Honkai: Star Rail*, *Zenless Zone Zero*, dan *Honkai Impact 3rd*).

### Tujuan Utama

1. **Efisiensi & Performa Tinggi:** Berjalan mulus di perangkat spesifikasi menengah tanpa membebani RAM, CPU, baterai, atau penyimpanan.
2. **Pencatatan Minim Gesekan:** Mendukung input manual cepat dan pemindaian struk (*receipt*) langsung/unggah gambar **tanpa menyimpan file gambar mentah** secara permanen.
3. **Retensi Lewat Gamifikasi:** Mengubah kebiasaan menabung, mengontrol pengeluaran, dan mencapai target finansial menjadi progres yang terasa nyata dan memuaskan.
4. **Keterikatan Emosional yang Terukur:** Memberikan respons teks/balon dialog tematik dan (opsional) audio suara yang sesuai kepribadian *canon* karakter serta level afeksi yang bisa diatur pengguna.

## 2. Ruang Lingkup & Asumsi Teknis (*Scope & Technical Guardrails*)

### 2.1 Offline-First & Privasi Data

- Seluruh data transaksi, kategori, *goals*, *achievement*, konfigurasi karakter, dan *statement* disimpan secara **lokal** di perangkat pengguna (misalnya SQLite / embedded local DB + enkripsi lokal opsional).
- **Kebijakan Gambar Struk (*Zero-Retention Image Policy*):** Saat pengguna memotret langsung atau mengunggah foto struk, gambar diproses di memori/cache sementara untuk ekstraksi data (OCR/parser), langsung menghasilkan *draft* transaksi, dan **file gambar asli langsung dibuang/dihapus** setelah proses selesai.

### 2.2 Efisiensi Resource (Ringan di Desktop & Android)

- Hindari *runtime* atau aset mentah yang terlalu berat secara default:
  - Gunakan format aset gambar terkompresi modern (seperti WebP) dan *lazy loading*.
  - Pisahkan paket suara (*voice pack*) menjadi modul opsional/terpisah agar ukuran instalasi awal tetap kecil.
  - Batasi proses berat di latar belakang; proses OCR/ekstraksi struk hanya berjalan saat dipicu pengguna.
- **Catatan Kepatuhan & Lisensi Aset/Suara:** Pastikan penggunaan aset gambar, *voice line* orisinil, atau replikasi suara AI (termasuk suara VA Jepang) disesuaikan dengan ketentuan penggunaan pribadi/lokal serta batasan teknis perangkat *offline* (misalnya menggunakan *pre-generated audio clips* atau model TTS/voice lokal yang ringan jika memang dijalankan *offline*).

## 3. Persona & Pengalaman Pengguna (*User Experience*)

### 3.1 Preferensi Karakter & Afeksi

Pengguna dapat mengatur di menu *Character Settings*:

- **Filter Gender Karakter:** Karakter perempuan saja, karakter laki-laki saja, atau keduanya (*all/mixed*).
- **Roster / Pool Karakter:** Memilih karakter tertentu yang aktif muncul dari *Blue Archive*, *NIKKE: Goddess of Victory*, *Honkai: Star Rail*, *Zenless Zone Zero*, dan *Honkai Impact 3rd*.
- **Level Afeksi (*Affection Tier*):** Dapat diatur secara manual atau bertahap hingga batas maksimal, misalnya:
  - *Neutral / Acquaintance* (profesional, datar, atau jaga jarak sesuai *canon*)
  - *Friendly / Companion* (akrab, suportif, mulai perhatian)
  - *Sibling-like* (menganggap seperti adik/kakak: ceplas-ceplos, protektif, suka ngomel tapi peduli)
  - *Romantic / Devoted* (maksimal seperti jatuh cinta: hangat, manja, perhatian ekstra, atau *tsundere/kuudere* sesuai sifat aslinya tanpa merusak *canon*)
- **Konsistensi Kepribadian (*Canon Fidelity*):** Respons harus mencerminkan sifat asli karakter (misalnya karakter yang logis/tegas akan memberi analisis tajam, karakter yang ceria akan memberi semangat, karakter yang hemat/kritis akan menegur pengeluaran impulsif) dan beradaptasi dengan level afeksi yang dipilih.

## 4. Fitur Fungsional Utama (*Functional Requirements*)

### 4.1 Pencatatan Keuangan (*Transaction & Receipt Capture*)

- **Input Manual:**
  - Tambah pemasukan (*income*), pengeluaran (*expense*), dan transfer antar-dompet/akun.
  - Mendukung **banyak kategori** (bawaan dan *custom* kategori/sub-kategori dinamis, ikon, serta warna).
  - Field inti: nominal, kategori, tanggal/waktu, akun/dompet, catatan singkat, dan *tag* (misalnya *impulsive*, *needs*, *wants*, *emergency*).
- **Scan / Upload Foto Struk:**
  - Ambil foto langsung dari kamera atau pilih gambar dari galeri/file.
  - Ekstrak otomatis informasi utama (nama *merchant*/toko, total nominal, tanggal, dan item/kategori bila memungkinkan) ke form transaksi untuk dikonfirmasi/diedit sebelum disimpan.
  - **Tanpa menyimpan gambar asli** ke galeri/penyimpanan permanen aplikasi setelah ekstraksi selesai.

### 4.2 Sistem Respons Karakter Reaktif (*Reactive Character Engine*)

- Setiap kali ada transaksi baru, perubahan kondisi keuangan (misalnya mendekati batas anggaran, saldo menipis, berhasil menabung, atau tercapai *goal*), karakter terpilih dapat muncul dengan:
  - **Visual Karakter:** Ilustrasi/potret karakter sesuai preferensi gender dan *roster*.
  - **Balon Teks / Subtitle Tematik:** Desain *speech bubble* atau *subtitle box* yang disesuaikan dengan tema/nuansa karakter masing-masing.
  - **Nuansa Respons Dinamis:** Memuji (*praise*), mengkritisi (*critique*), kaget (*shocked*), menasihati (*advice*), menyemangati, atau menyindir halus sesuai konteks transaksi dan kepribadian karakter.
  - **Suara (*Voice Output*):** Memutar suara yang sesuai dengan karakter (baik klip suara orisinil/serupa *in-game* maupun hasil replikasi suara VA Jepang yang dikonfigurasi) dengan tombol *mute/unmute* dan kontrol volume yang mudah diakses.

### 4.3 Gamifikasi, Goals & Achievements

- **Goals Dinamis:**
  - Pengguna dapat membuat target keuangan (misalnya dana darurat, *gadget*, liburan, pelunasan, atau batas belanja bulanan).
  - Target bersifat dinamis: mendukung *auto-allocation* aturan sederhana, kontribusi manual, penyesuaian target (*adjust target/deadline*), dan visualisasi *progress bar* serta estimasi waktu tercapai.
- **Achievements & Leveling:**
  - Sistem *XP / level* dan *badge/achievement* berbasis konsistensi (misalnya *streak* mencatat harian, disiplin kategori *wants*, mencapai *goal*, atau menekan *impulse buying*).
  - Memberikan *reward* in-app ringan seperti membuka *badge*, frasa/dialog baru, atau *unlock* tampilan/tema tertentu.

### 4.4 Laporan & Statement Keuangan (*Financial Reports & Statements*)

- Menghasilkan ringkasan dan laporan keuangan periodik (harian, mingguan, bulanan, tahunan, atau rentang tanggal bebas).
- Mencakup:
  - Total pemasukan, total pengeluaran, *net cash flow*, dan rasio tabungan.
  - Rincian pengeluaran per kategori dan *sub-category*.
  - Progres pencapaian *goals* dan riwayat transaksi terfilter.
- Mendukung **ekspor laporan** (misalnya CSV, PDF, atau ringkasan teks/laporan cetak) agar mudah diarsipkan atau dibagikan secara lokal.

## 5. Persyaratan Non-Fungsional (*Non-Functional Requirements*)

- **Performa:** Startup cepat, navigasi antar-tab instan, dan penggunaan memori yang hemat baik di laptop/desktop maupun ponsel Android.
- **Keandalan Data:** Transaksi database bersifat *atomic* agar data tidak korup jika aplikasi tertutup tiba-tiba saat input atau ekspor.
- **Aksesibilitas & Kontrol:** Pengguna harus bisa mematikan suara karakter, mengurangi frekuensi kemunculan karakter (*cooldown* / mode ringkas), atau mengatur tingkat intensitas kritik/afeksi kapan saja.

## 6. Usulan Tahapan Pengembangan (*Suggested Roadmap*)

1. **Fase 1 — Core Ledger & Storage:** Database lokal, CRUD transaksi, kategori dinamis, dan *statement/report* dasar.
2. **Fase 2 — Receipt Scanner (Zero-Retention):** Kamera/upload struk, ekstraksi teks ke form transaksi, dan penghapusan gambar sementara otomatis.
3. **Fase 3 — Gamification Engine:** *Goals* dinamis, *XP/level*, *streak*, dan *achievements*.
4. **Fase 4 — Character & Voice System:** Integrasi *pool* karakter, *affection slider*, balon teks bertema, dan fitur suara karakter.

## 7. Hal yang Perlu Diputuskan Berikutnya (*Open Questions*)

1. **Stack teknologi pilihan:** Apakah ingin memakai *framework cross-platform* satu basis kode (seperti Flutter, Tauri + React/Vue, atau Kotlin Multiplatform) agar desktop dan Android sama-sama ringan?
2. **Mekanisme suara offline:** Apakah suara karakter akan menggunakan *file audio* yang sudah disiapkan per karakter/situasi di lokal agar benar-benar *offline* dan hemat CPU, atau ada *pre-processing* khusus?

Apakah kamu ingin PRD ini diperdalam ke bagian tertentu—misalnya **arsitektur teknis & skema database**, **aturan logika respons karakter per kondisi keuangan**, atau **spesifikasi UI/UX & gamifikasi**?