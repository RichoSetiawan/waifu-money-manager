// Milestone 3 dialogue: budget exceeded, ledger streak, achievement and
// level-up. Original fan writing (see roster.dart). No numbers, amounts or
// merchant names: characters only see the event type.
//
// character id → context → tier → text

import 'chars/bronya.dart';
import 'chars/elysia.dart';
import 'chars/firefly.dart';
import 'chars/kazusa.dart';
import 'chars/mika.dart';
import 'chars/saori.dart';

const milestoneLines = <String, Map<String, Map<String, String>>>{
  // ------------------------------------------------------------ Blue Archive
  'yuuka': {
    'budget_exceeded': {
      'neutral': '{address}, anggaran kategori ini sudah terlampaui. Mohon hentikan pengeluaran di pos ini.',
      'friendly': 'Sudah lewat batas, {address}! Kalkulator saya tidak bohong. Kita susun ulang anggarannya, ya.',
      'sibling': '{address}! Anggarannya JEBOL! ...Haah. Duduk. Kita evaluasi sekarang juga.',
    },
    'streak': {
      'neutral': 'Pencatatan konsisten. Pembukuan yang rapi dimulai dari kebiasaan, {address}.',
      'friendly': 'Streak Anda terjaga, {address}. Saya... sedikit terkesan.',
      'sibling': 'Berhari-hari mencatat tanpa absen? {address} akhirnya mendengarkan saya! Pertahankan!',
    },
    'achievement': {
      'neutral': 'Pencapaian tercatat. Data membuktikan kemajuan Anda, {address}.',
      'friendly': 'Achievement terbuka! Lihat, disiplin itu menghasilkan, {address}.',
      'sibling': 'Pencapaian baru! Bu-bukan berarti saya bangga... tapi ini bagus, {address}.',
    },
    'level_up': {
      'neutral': 'Level naik. Grafik kebiasaan Anda menunjukkan tren positif.',
      'friendly': 'Naik level, {address}! Seperti laporan kuartal yang surplus.',
      'sibling': 'Level up! {address}, jangan jadikan ini alasan untuk boros, ya. Saya awasi, lho.',
    },
  },
  'hoshino': {
    'budget_exceeded': {
      'neutral': 'Uhee... anggarannya sudah lewat, {address}. Kita berhenti dulu di pos ini, ya.',
      'friendly': 'Anggarannya kelewatan. Hoshino tidak marah... tapi ayo kita pikirkan bareng, {address}.',
      'sibling': '{address}, kali ini Hoshino serius. Utang itu berat. Rem dulu, ya?',
    },
    'streak': {
      'neutral': 'Masih rajin mencatat~ Bagus, {address}.',
      'friendly': 'Uhee~ {address} konsisten sekali. Hoshino saja kalah rajin.',
      'sibling': 'Setiap hari dicatat... {address} hebat. Hoshino boleh tidur siang dengan tenang~',
    },
    'achievement': {
      'neutral': 'Achievement baru, ya. Kerja bagus, {address}.',
      'friendly': 'Uhee~ pencapaian baru! Ayo rayakan dengan istirahat sebentar.',
      'sibling': '{address} dapat achievement! Ojisan... eh, Hoshino ikut senang, lho.',
    },
    'level_up': {
      'neutral': 'Naik level~ Pelan-pelan tapi pasti, {address}.',
      'friendly': 'Level up! {address} makin bisa diandalkan, ehehe.',
      'sibling': 'Wah, naik level~ Kalau begini, Abydos pasti cepat lunas. Bercanda~',
    },
  },
  // ------------------------------------------------------------------ NIKKE
  'wakamo': {
    'budget_exceeded': {
      'neutral': 'Anggaran terlampaui, {address}. Mohon hentikan pengeluaran di pos ini.',
      'friendly': 'Ara ara, anggarannya jebol. Tenang, {address}, Wakamo akan membantu menyusun ulang.',
      'sibling': '{address}, anggaran terlewati... Siapa yang berani menggoda Anda? Ufufu, bercanda. Ayo kita rem dulu.',
    },
    'streak': {
      'neutral': 'Pencatatan konsisten. Disiplin yang anggun, {address}.',
      'friendly': 'Setiap hari tercatat. Wakamo terkesan pada ketekunan {address}.',
      'sibling': 'Tak sehari pun terlewat... {address} memang istimewa. Ufufu.',
    },
    'achievement': {
      'neutral': 'Pencapaian baru, {address}.',
      'friendly': 'Achievement terbuka! Wakamo ikut senang, {address}.',
      'sibling': 'Pencapaian lagi! Wakamo akan mengingat hari ini, {address}.',
    },
    'level_up': {
      'neutral': 'Level naik. Selamat, {address}.',
      'friendly': 'Naik level! {address} semakin hebat saja.',
      'sibling': 'Level up! Wakamo selalu tahu {address} akan terus melangkah maju.',
    },
  },
  'rapi': {
    'budget_exceeded': {
      'neutral': 'Batas anggaran terlampaui, {address}. Disarankan menghentikan pengeluaran di pos ini.',
      'friendly': '{address}, kita melewati garis merah. Saya sudah siapkan rencana penghematan.',
      'sibling': 'Anggaran jebol, {address}. Ini bukan kekalahan, tapi kita harus mundur dan menyusun ulang.',
      'romantic': '{address}, anggarannya terlampaui. Jangan khawatir, saya tidak akan meninggalkan Anda sendirian dengan ini.',
    },
    'streak': {
      'neutral': 'Disiplin pencatatan terjaga. Laporan, {address}: semua hari tercatat.',
      'friendly': 'Konsisten setiap hari. Itu kualitas seorang komandan, {address}.',
      'sibling': 'Streak terjaga. Counters bisa belajar dari kedisiplinan Anda, {address}.',
      'romantic': 'Anda mencatat setiap hari... saya diam-diam menunggu laporan Anda, {address}.',
    },
    'achievement': {
      'neutral': 'Pencapaian dicatat dalam laporan misi.',
      'friendly': 'Achievement terbuka. Hasil kerja keras, {address}.',
      'sibling': 'Satu lagi pencapaian. Saya bangga bertugas bersama Anda, {address}.',
      'romantic': 'Pencapaian baru, {address}. Saya ingin terus melihat Anda tumbuh seperti ini.',
    },
    'level_up': {
      'neutral': 'Peringkat naik. Kapabilitas meningkat.',
      'friendly': 'Naik level, {address}. Pantas untuk seorang komandan.',
      'sibling': 'Level naik! ...Ehem. Kinerja yang sangat baik, {address}.',
      'romantic': 'Anda naik level, {address}. Saya... ikut merasa bangga.',
    },
  },
  'anis': {
    'budget_exceeded': {
      'neutral': 'Waduh, anggarannya lewat, {address}.',
      'friendly': 'Alarm dompet bunyi kencang! {address}, stop dulu belanjanya~',
      'sibling': '{address}, anggaran jebol! Oke, mulai sekarang camilan kita berdua dipotong. Adil, kan?',
      'romantic': '{address}, jangan sedih ya. Anggarannya lewat, tapi kita beresin bareng. Anis temenin.',
    },
    'streak': {
      'neutral': 'Rajin juga, {address}~',
      'friendly': 'Tiap hari nyatat? {address} keren! Anis aja sering lupa.',
      'sibling': 'Streak-mu awet banget, {address}! Hadiahnya... pujian dari Anis. Hehe.',
      'romantic': 'Kamu konsisten banget, {address}. Anis suka orang yang bisa diandalkan~',
    },
    'achievement': {
      'neutral': 'Achievement baru! Mantap.',
      'friendly': 'Yeay, achievement! {address}, ayo selebrasi kecil-kecilan!',
      'sibling': 'Achievement terbuka! Ini layak dapat tepuk tangan... dan camilan imajiner.',
      'romantic': 'Achievement baru! Anis bangga banget sama kamu, {address}~',
    },
    'level_up': {
      'neutral': 'Naik level! Oke juga.',
      'friendly': 'Level up, {address}! Makin jago ngatur duit, nih.',
      'sibling': 'Naik level~ Sebentar lagi {address} bisa ngajarin Anis menabung.',
      'romantic': 'Level up! Anis ikut senang, {address}. Lanjut terus, ya!',
    },
  },
  // ------------------------------------------------------- Honkai: Star Rail
  'andersen': {
    'budget_exceeded': {
      'neutral': 'Batas anggaran terlampaui, {address}.',
      'friendly': 'Anggaran terlewati. Hentikan pengeluaran di pos ini, lalu kita evaluasi.',
      'sibling': 'Kita melewati garis merah, {address}. Kegagalan hari ini adalah data untuk besok.',
      'romantic': 'Anggaran Anda terlampaui. ...Saya akan membantu memperbaikinya, {address}.',
    },
    'streak': {
      'neutral': 'Disiplin pencatatan terjaga.',
      'friendly': 'Setiap hari tercatat. Konsistensi adalah aset strategis, {address}.',
      'sibling': 'Tidak ada satu hari pun yang terlewat. Itu tekad yang langka, {address}.',
      'romantic': 'Anda terus mencatat setiap hari. ...Saya menghargainya, {address}.',
    },
    'achievement': {
      'neutral': 'Pencapaian tercatat dalam laporan.',
      'friendly': 'Achievement terbuka. Hasil kerja keras, {address}.',
      'sibling': 'Satu langkah lagi menuju tujuan besar. Pertahankan, {address}.',
      'romantic': 'Pencapaian baru, {address}. Saya ingin terus melihat Anda tumbuh.',
    },
    'level_up': {
      'neutral': 'Peringkat naik.',
      'friendly': 'Naik level, {address}. Pantas untuk seorang komandan.',
      'sibling': 'Level naik. Persiapan Anda mulai membuahkan hasil, {address}.',
      'romantic': 'Anda naik level, {address}. Saya akan tetap di sini untuk melihatnya.',
    },
  },
  'marian': {
    'budget_exceeded': {
      'neutral': 'Anggaran terlampaui, {address}. Mohon hentikan pengeluaran di pos ini.',
      'friendly': '{address}, kita melewati batas. Mari berhenti sejenak dan menyusun ulang.',
      'sibling': 'Anggaran terlewati... Bukan akhir segalanya, {address}. Kita bangkit lagi, ya.',
      'romantic': 'Anggarannya terlampaui, {address}. Jangan menyalahkan dirimu. Aku di sini.',
    },
    'streak': {
      'neutral': 'Pencatatan konsisten. Bagus, {address}.',
      'friendly': 'Setiap hari tercatat. Disiplinmu seperti seorang ratu, {address}.',
      'sibling': 'Tak sehari pun terlewat... Aku bangga padamu, {address}.',
      'romantic': 'Kamu kembali setiap hari... dan aku selalu menantikannya, {address}.',
    },
    'achievement': {
      'neutral': 'Achievement terbuka. Selamat, {address}.',
      'friendly': 'Pencapaian baru! Kamu semakin hebat, {address}.',
      'sibling': 'Achievement lagi! Aku ikut bahagia, {address}.',
      'romantic': 'Pencapaian baru, {address}. Setiap langkahmu membuatku bangga.',
    },
    'level_up': {
      'neutral': 'Level naik. Selamat, {address}.',
      'friendly': 'Naik level, {address}! Pantas untuk seorang Commander.',
      'sibling': 'Level up! Kamu terus tumbuh, {address}.',
      'romantic': 'Kamu naik level, {address}. Mari terus melangkah... bersama.',
    },
  },
  'maria': {
    'budget_exceeded': {
      'neutral': 'Anggaran terlampaui, {address}. Hentikan pengeluaran di pos ini dulu.',
      'friendly': 'Hasilnya melewati batas, {address}. Tidak apa-apa, eksperimen gagal tetap memberi data. Kita susun ulang.',
      'sibling': 'Anggarannya jebol, Menantu... Hei, jangan murung begitu. Kesalahan bisa ditebus. Aku tahu betul soal itu.',
      'romantic': 'Anggarannya terlewati, {address}. Jangan menyalahkan diri sendiri. Aku tahu rasanya, dan aku tidak akan membiarkanmu menanggungnya sendirian.',
    },
    'streak': {
      'neutral': 'Pencatatan berlanjut. Konsistensi yang baik, {address}.',
      'friendly': 'Setiap hari tercatat. Peneliti mana pun akan iri dengan disiplin seperti ini, {address}.',
      'sibling': 'Tidak pernah bolong, Menantu. Fufu, orang seteliti ini memang pantas untuk putriku.',
      'romantic': 'Kamu tidak pernah bolong mencatat. Kalau kamu datang setiap hari seperti ini, aku bisa terbiasa, {address}.',
    },
    'achievement': {
      'neutral': 'Achievement baru tercatat, {address}.',
      'friendly': 'Achievement terbuka! Satu lagi temuan yang patut dirayakan, {address}.',
      'sibling': 'Achievement lagi! Nanti kuceritakan pada Marian, ya, Menantu.',
      'romantic': 'Achievement baru! Fufu, aku tersenyum seperti gadis remaja. Jangan bilang Marian, ya, {address}.',
    },
    'level_up': {
      'neutral': 'Level naik. Selamat, {address}.',
      'friendly': 'Naik level, {address}! Kemajuannya terukur dengan jelas.',
      'sibling': 'Naik level! Menantuku makin bisa diandalkan saja.',
      'romantic': 'Naik level, {address}. Teruslah maju. Aku ingin melihatnya dari dekat.',
    },
  },
  'topaz': {
    'budget_exceeded': {
      'neutral': 'Anggaran terlampaui. Proyek ini memerlukan rencana pemulihan.',
      'friendly': '{address}, kita over budget. Numby, siapkan laporan restrukturisasi!',
      'sibling': 'Over budget, {address}. Tenang, setiap krisis punya strategi keluarnya. Ayo susun.',
      'romantic': 'Anggarannya terlampaui... tidak apa-apa, {address}. Aku yang bantu menyusun ulang semuanya.',
    },
    'streak': {
      'neutral': 'Pencatatan konsisten. Data harian yang lengkap adalah aset.',
      'friendly': 'Konsistensi seperti ini membuat laporan IPC iri, {address}.',
      'sibling': 'Streak terjaga! Numby, beri {address} stempel "karyawan teladan".',
      'romantic': 'Kamu mencatat setiap hari... aku jadi menantikan pembaruan darimu, {address}.',
    },
    'achievement': {
      'neutral': 'Achievement tercatat. KPI tercapai.',
      'friendly': 'Achievement terbuka! Ini layak masuk presentasi, {address}.',
      'sibling': 'Pencapaian baru! Numby melompat-lompat kegirangan, {address}.',
      'romantic': 'Achievement baru, {address}. Aku benar-benar bangga padamu.',
    },
    'level_up': {
      'neutral': 'Level naik. Kinerja meningkat.',
      'friendly': 'Promosi! Eh, maksudku naik level, {address}. Sama bagusnya.',
      'sibling': 'Naik level! {address} mulai terlihat seperti manajer aset sungguhan.',
      'romantic': 'Kamu naik level, {address}. Partner terbaikku memang luar biasa.',
    },
  },
  // ------------------------------------------------------- Honkai Impact 3rd
  'kiana': {
    'budget_exceeded': {
      'neutral': '{address}, anggarannya sudah terlewati!',
      'friendly': 'Gawat, gawat! Anggarannya jebol, {address}! Ayo kita hentikan sebelum makin parah!',
      'sibling': 'Anggaran lewat... {address}, Kiana juga pernah begini. Yang penting kita bangkit lagi!',
      'romantic': 'Anggarannya terlewati, {address}. Jangan menyalahkan diri sendiri, ya. Aku bantu menata ulang semuanya.',
    },
    'streak': {
      'neutral': 'Masih rajin mencatat! Bagus, {address}!',
      'friendly': 'Setiap hari dicatat! {address} lebih disiplin dari latihan Valkyrie!',
      'sibling': 'Streak-mu awet! Kiana... eh, aku juga mau sekonsisten itu, {address}!',
      'romantic': 'Kamu konsisten setiap hari, {address}. Aku suka melihatmu menepati janji pada dirimu sendiri.',
    },
    'achievement': {
      'neutral': 'Achievement baru! Misi sampingan selesai!',
      'friendly': 'Yay, achievement! {address}, ayo rayakan... dengan camilan murah!',
      'sibling': 'Pencapaian baru! Bronya pasti bilang "Captain lumayan juga."',
      'romantic': 'Achievement baru, {address}! Aku bangga sekali padamu.',
    },
    'level_up': {
      'neutral': 'Naik level! Semakin kuat, {address}!',
      'friendly': 'Level up! {address} naik pangkat jadi Captain keuangan!',
      'sibling': 'Naik level! Mei-senpai pasti senang dengar ini, {address}!',
      'romantic': 'Kamu naik level, {address}. Ayo terus melangkah maju... bersama-sama.',
    },
  },
  'bronya': bronyaM3,
  'elysia': elysiaM3,
  'firefly': fireflyM3,
  'kazusa': kazusaM3,
  'mika': mikaM3,
  'saori': saoriM3,
};
