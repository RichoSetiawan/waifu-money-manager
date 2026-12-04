# Melatih suara VITS Jepang untuk AegisLedger (Kaggle, 2× T4)

Pipeline ini melatih model VITS multi-speaker dari rekaman suara yang **dibacakan sendiri oleh pemilik suara dan sudah mendapat izinnya**, lalu mengekspornya ke format yang dimuat sherpa-onnx (runtime TTS aplikasi).

| File | Isi |
|---|---|
| `ja_text.py` | Teks Jepang → fonem (pyopenjtalk), alias huruf kecil, tabel token, `tokens.txt`/`lexicon.txt`, dan `encode()` yang meniru persis urutan token sherpa-onnx. |
| `train_vits_ja.py` | `prepare` (dataset) → `train` (VITS, DDP 2 GPU, fp16, resume) → `export` (ONNX + metadata sherpa-onnx). |
| `verify_sherpa_tokens.py` | Membuktikan `encode()` = token yang benar-benar dikirim sherpa-onnx 1.13.8 (model "cermin"). |

Arsitektur: VITS asli (Jaehyeon Kim, lisensi MIT, commit `2e561ba`) dipakai tanpa diubah. Training di-*fine-tune* dari checkpoint publik VCTK (korpus VCTK, CC BY 4.0). Hanya embedding teks dan embedding speaker yang dilatih dari awal.

Sudah diuji di PC (CPU) dengan data buatan: `prepare`, training, resume, dua proses (DDP, backend gloo), muat checkpoint VCTK (856 tensor dipakai), export, dan sintesis dengan sherpa-onnx 1.13.8 untuk semua speaker.

## 1. Siapkan di Kaggle

1. Buat **Dataset** privat baru (misalnya `aegis-tts-training`) dan unggah ketiga file `.py` di folder ini.
2. Buat **Notebook** baru. Di *Settings*: **Accelerator = GPU T4 ×2**, **Internet = On**.
3. *Add Input*: dataset `aegis-tts-training` dan dataset suaramu.
4. Kalau nama folder per peran berbeda dari daftar `SPEAKERS` di `train_vits_ja.py`, sesuaikan dulu (atau isi `ALIASES`). Urutan `SPEAKERS` = nomor speaker di model. **Jangan diubah setelah training dimulai**; peran baru ditambahkan di akhir.

## 2. Sel notebook

```python
# [1] Dependensi (pyopenjtalk-plus: wheel siap pakai, tanpa kompilasi)
!pip install -q pyopenjtalk-plus soundfile onnx onnxruntime sherpa-onnx==1.13.8 gdown
```

```python
# [2] Kode + checkpoint VCTK resmi dari README VITS (±160 MB)
!cp /kaggle/input/aegis-tts-training/*.py /kaggle/working/
!gdown --folder "https://drive.google.com/drive/folders/1ksarh-cJf3F5eKJjLVWY0X1j1qsQqiS2" -O /kaggle/working/pretrained
```

```python
# [3] Siapkan data: resample 22,05 kHz mono, potong hening, normalisasi, fonem.
#     Lihat ringkasan menit per speaker & folder yang dilewati.
!python /kaggle/working/train_vits_ja.py prepare --raw /kaggle/input/datasets/hwaran/dataset-voice/Dataset
```

```python
# [4] (Opsional) bukti tokenisasi cocok dengan sherpa-onnx
!python /kaggle/working/verify_sherpa_tokens.py
```

```python
# [5] Training di kedua GPU. Berhenti sendiri & menyimpan checkpoint sebelum batas 12 jam.
!torchrun --nproc_per_node=2 /kaggle/working/train_vits_ja.py train \
    --pretrained /kaggle/working/pretrained/pretrained_vctk.pth --max-hours 11
```

```python
# [6] Export ke format sherpa-onnx + uji sintesis per speaker
!python /kaggle/working/train_vits_ja.py export
```

Jalankan dengan **Save Version → Save & Run All** supaya berjalan di latar belakang dan hasilnya tersimpan sebagai output notebook.

## 3. Sesi berikutnya (melanjutkan training)

Kaggle membatasi satu sesi ±12 jam. Untuk melanjutkan:

1. *Add Input* → output versi notebook sebelumnya.
2. Sebelum sel [5], tambahkan:

```python
!mkdir -p /kaggle/working/aegis_vits/checkpoints
!find /kaggle/input -path '*aegis_vits/checkpoints/ckpt_*.pt' -exec cp {} /kaggle/working/aegis_vits/checkpoints/ \;
```

Sel [3] dijalankan lagi (cepat; file yang sudah ada dilewati), dan training lanjut otomatis dari checkpoint terakhir (log: `resumed ckpt_…`). Opsi `--pretrained` diabaikan bila checkpoint ada.

## 4. Kapan cukup?

- Sampel suara dibuat setiap 2000 langkah di `/kaggle/working/aegis_vits/samples/` (2 kalimat per speaker yang tidak ikut dilatih). Dengarkan, jangan hanya melihat angka loss.
- Biasanya mulai jelas setelah beberapa puluh ribu langkah; kualitas bagus ±100 ribu langkah ke atas. Kecepatan per jam terlihat dari log.
- Per peran butuh minimal ±20–30 menit audio bersih (ringkasan `prepare` menandai yang kurang). Peran tanpa data tetap punya slot speaker, tapi suaranya acak: jangan dipakai.

## 5. Hasil export

Di `/kaggle/working/aegis_vits/export/`:

| File | Keterangan |
|---|---|
| `model.onnx` | Model (±120 MB). **Pakai yang ini.** |
| `model.int8.onnx` | ±40 MB, tapi di CPU justru lebih lambat (lihat di bawah). |
| `tokens.txt`, `lexicon.txt` | Wajib untuk sherpa-onnx. |
| `speakers.json` | Nomor speaker → nama peran. |
| `sherpa_check/` | Satu WAV per speaker dari runtime sherpa-onnx. |

Kirim `model.onnx`, `tokens.txt`, `lexicon.txt`, dan `speakers.json` untuk dipasang di aplikasi. Di sisi aplikasi: kalimat Jepang diubah ke fonem saat membuat pack (pakai `ja_text.phoneme_words`), lalu setiap karakter dipetakan ke speaker-nya.

## Catatan performa (diukur, PC yang sama, sherpa-onnx 1.13.8, CPU)

| Model | Real-time factor (lebih kecil = lebih cepat) |
|---|---|
| Supertonic 3 (bawaan aplikasi), 5 langkah | ±0,11 |
| VITS ini, fp32, 4 thread | ±0,31 |
| VITS ini, int8, 2 thread | ±0,93 |

VITS ukuran standar **tidak lebih cepat** dari Supertonic: vocoder HiFi-GAN-nya cukup berat. Keuntungannya ada di suara: setiap peran punya suara yang dilatih dari pembacanya sendiri.
