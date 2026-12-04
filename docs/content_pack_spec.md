# Character Content Pack — spesifikasi v1

Pack karakter adalah file `.zip` yang dipasang dari **Pengaturan → Karakter & suara → Impor pack**.
Pack bawaan (`assets/packs/aegis_fanmade.zip`) memakai format yang sama dan dipasang lewat validator yang sama.

## Cara tercepat: modifikasi pack bawaan

1. Generate sumber pack bawaan:
   ```sh
   dart run tool/fan_pack/generate.dart
   ```
   Hasilnya ada di `build/fan_pack_src/aegis.fanmade/`.
2. Salin folder itu ke tempat lain, misalnya `my_pack/`.
3. Ubah `manifest.json`: ganti `pack_id` (misal `my.pack`), `display_name`, dan bagian `license`.
4. Ganti gambar di `characters/<id>/sprites/` (half-body, rasio 3:4, misalnya 600×800; **sebaiknya PNG/WebP transparan**, karena aplikasi menggambar latarnya sendiri dan sprite tampil layar penuh saat reaksi) dan/atau `characters/<id>/expressions/` (persegi). Taruh `happy.png` (atau `.webp`/`.jpg`) di samping `happy.svg`; **gambar raster otomatis dipakai menggantikan SVG.** Atau hapus SVG-nya. Gunakan gambar yang memang boleh kamu pakai, misalnya buatanmu sendiri atau yang sudah diizinkan pembuatnya.
5. Ganti suara di `characters/<id>/voice/<tone>/` dengan klip `.wav`/`.ogg`/`.mp3` milikmu.
6. Build zip (hash SHA-256 setiap file dihitung otomatis):
   ```sh
   dart run tool/pack_builder.dart my_pack my_pack.zip
   ```
7. Impor `my_pack.zip` dari aplikasi. Pack bawaan bisa dinonaktifkan dari layar yang sama.

## Struktur

```text
manifest.json
characters/<character_id>/
  profile.json
  dialogues/<locale>.json          # minimal locale_default (mis. id.json)
  expressions/<expression>.<ext>   # potret persegi/chibi: neutral happy proud worried angry shocked
  sprites/<expression>.<ext>       # opsional, half-body 3:4 (gaya art "Sprite")
  art.json                         # opsional: alias gambar, lihat di bawah
  voice/<tone>/<file>.<ext>        # tone: praise critique advice shocked neutral
```

Ekstensi yang diizinkan: `svg png webp jpg jpeg wav ogg opus mp3 m4a json txt md`.
Batas: zip ≤ 200 MB, ≤ 3000 file, per file ≤ 25 MB, total terekstrak ≤ 300 MB.

## manifest.json

```json
{
  "pack_id": "my.pack",
  "pack_version": 1,
  "display_name": "Pack Pribadiku",
  "content_schema": 1,
  "locale_default": "id",
  "license": {
    "owner": "…",
    "permission": "…",
    "usage_scope": "personal-non-commercial",
    "redistribution": "not-allowed"
  },
  "characters": ["rapi", "yuuka"],
  "assets": [ { "path": "characters/rapi/profile.json", "sha256": "…" } ]
}
```

`assets` diisi otomatis oleh `tool/pack_builder.dart`. Setiap file di zip **wajib** terdaftar dengan hash yang cocok, dan setiap asset terdaftar wajib ada di zip.

## profile.json

```json
{
  "id": "rapi",
  "display_name": "Rapi",
  "franchise": "NIKKE: Goddess of Victory",
  "gender": "female",
  "affection_tiers": ["neutral", "friendly", "sibling", "romantic"],
  "address_as": "Commander",
  "theme_color": "#991B1B",
  "accent_color": "#F3F4F6",
  "tagline": "…",
  "traits": ["disiplin", "serius"],
  "voice": { "base_pitch_hz": 250, "speed": 1.0, "brightness": 0.5,
             "supertonic": { "sid": 2, "pitch": 1.16 } }
}
```

- `voice.supertonic` (opsional): suara Supertonic yang dipilih tangan, yaitu nomor speaker (`sid`, 0–4 = F1–F5, 5–9 = M1–M5) dan faktor nada (0,62–1,35). Bila ada, karakter selalu memakai suara ini di model Supertonic, berapa pun karakter lain yang terpasang. Penyetelan nada/tempo dari user tetap diterapkan di atasnya; speaker pilihan user menggantikannya. Model lain mengabaikan field ini dan memakai `base_pitch_hz`.

- `gender`: `female` | `male` | `other` (dipakai filter gender).
- `affection_tiers`: subset dari `neutral friendly sibling romantic`. Untuk karakter yang di canon masih di bawah umur, **jangan** cantumkan `romantic`. Engine membatasi pilihan user ke tier yang didukung.

## dialogues/id.json

```json
{ "lines": [
  { "id": "income.friendly", "context": "income", "tier": "friendly",
    "text": "Pemasukan bagus, {address}!", "tone": "praise", "expression": "happy",
    "clip": "characters/rapi/voice/praise/rapi_income.wav" }
] }
```

- `context`: `expense` `expense_impulsive` `income` `transfer` `voided` `budget_warning` `goal_completed` `greeting`, ditambah (M3) `budget_exceeded` `streak` `achievement` `level_up`.
- Context M3 opsional. Tanpa barisnya, engine memakai fallback: `budget_exceeded` → `budget_warning`, `streak`/`level_up` → `achievement` → `goal_completed`.
- Jika tier tertentu tidak punya baris, engine turun ke tier yang lebih rendah sampai `neutral`.
- `{address}` diganti dengan `address_as`. **Jangan** menaruh nominal atau nama merchant di dialog: karakter hanya menerima event minimal (TDD §7.1).
- `clip` opsional: klip khusus untuk baris itu. Tanpa `clip`, engine memilih klip dari `voice/<tone>/`. Tanpa klip sama sekali, reaksi tampil sebagai teks saja.

### Suara bahasa lain (opsional)

Agar karakter **berbicara** dalam bahasa lain sementara balon teks tetap memakai `text`, tambahkan `speech` per baris dan per fragmen, serta `address_speech` di `profile.json`:

```json
{ "id": "income.friendly", "context": "income", "tier": "friendly",
  "text": "Bagus, {address}!", "speech": { "ja": "いいですね、{address}！" } }
```

```json
"address_speech": { "ja": "先生" }
```

Kode bahasa 2–3 huruf kecil. Baris tanpa `speech` untuk bahasa yang dipilih diucapkan dalam bahasa teks bila model mendukungnya.

### Fragmen kalimat (opsional)

Untuk variasi tanpa generator teks, `dialogues/<locale>.json` boleh berisi `fragments`: potongan pembuka (`open`) dan penutup (`close`). Engine merakit `[pembuka] baris [penutup]` secara deterministik per event. Pembuka dipakai sekitar 55% dari waktu dan penutup sekitar 40%.

```json
{ "lines": [ ... ],
  "fragments": [
    { "id": "open.1", "slot": "open", "tier": "neutral", "tone": "praise", "text": "Bagus." },
    { "id": "close.1", "slot": "close", "tier": "romantic", "text": "Aku selalu di sisimu." }
  ] }
```

- `tone` opsional. Fragmen hanya digabung dengan baris yang tone-nya sama; tanpa `tone`, fragmen berlaku untuk semua tone, jadi pakai hanya untuk teks yang benar-benar netral.
- `tier` adalah tier minimal. Fragmen tidak pernah melebihi tier karakter, dan fragmen non-netral dari tier di bawah tier baris utama tidak dipakai. Ini mencegah sindiran tier *sibling* menempel pada kalimat *romantic*.
- `{address}` hanya muncul sekali per kalimat jadi. Maksimal 120 karakter per fragmen, dan 280 untuk kalimat jadi.

## Validasi saat impor

Path traversal (`..`, path absolut, backslash), symlink, file tak terdaftar, hash tidak cocok, ukuran berlebih, tipe file, JSON/enum tidak valid, ID ganda, dan tier yang tidak didukung semuanya ditolak. Pack diekstrak ke folder staging lalu ditukar secara atomik, sehingga **impor yang gagal tidak pernah merusak pack yang sudah terpasang**. Menghapus pack tidak menyentuh data keuangan.

## Alias gambar (`art.json`)

Satu gambar boleh dipakai untuk beberapa ekspresi, atau untuk kedua gaya art, tanpa menyimpan salinan:

```json
{"alias": {"sprites/proud": "sprites/happy.webp", "expressions/happy": "sprites/happy.webp"}}
```

Kunci berbentuk `sprites/<ekspresi>` atau `expressions/<ekspresi>`. Target harus gambar milik karakter yang sama (di `sprites/` atau `expressions/`) dan terdaftar di manifest. Alias yang menunjuk file yang tidak ada, bukan gambar, atau keluar folder ditolak.

## Gambar dan animasi milikmu di pack bawaan

Jangan edit `assets/packs/aegis_fanmade.zip` langsung: generator membuat ulang file itu. Taruh gambarmu di folder ber-struktur pack (`characters/<id>/sprites/<ekspresi>.png|webp|jpg|webm|gif|mp4`, sama untuk `expressions/`), lalu:

```
dart run tool/fan_pack/import_art.dart <folder> --ffmpeg <path ke ffmpeg>
dart run tool/fan_pack/generate.dart
```

`import_art.dart` mengubah semuanya menjadi WebP (animasi → WebP animasi, transparansi tetap; sisi terpanjang gambar ≤ 1600 px, animasi ≤ 768 px / 12 fps dan diturunkan otomatis bila > 8 MB) ke `tool/fan_pack/custom/`. Folder sumber hanya dibaca. `generate.dart` selalu memasukkan `custom/`, menyimpan gambar identik sekali (lewat `art.json`), dan **menolak menimpa** zip yang berisi gambar yang bukan buatannya (`--force` untuk tetap menimpa).

