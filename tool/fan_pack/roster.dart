// Fan-made character roster for AegisLedger (personal, non-commercial use).
//
// Character names and identities belong to their respective owners. All
// dialogue below is ORIGINAL fan writing in the characters' styles — no
// in-game lines are copied. Portraits (chibi + half-body sprites) and voice
// are generated procedurally by generate.dart / sprite.dart: fan art drawn
// in code, no official art, traced art or recorded voice is used.
//
// Lines never contain amounts or merchant names (TDD §7.1). `{address}` is
// replaced by how the character addresses the user.

import 'chars/bronya.dart';
import 'chars/elysia.dart';
import 'chars/firefly.dart';
import 'chars/kazusa.dart';
import 'chars/mika.dart';
import 'chars/saori.dart';

/// Clothing for the half-body sprite (sprite.dart).
class Outfit {
  const Outfit(this.kind, this.primary, this.secondary, this.trim, {this.accessories = const [], this.haloColor});

  /// blazer | military | suit | jacket | hoodie | coat | kimono | labcoat
  final String kind;
  final String primary;
  final String secondary;
  final String trim;

  /// halo | headphones | earrings | choker | fur | hairclip | fox_ears | glasses | tiara | id_badge
  final List<String> accessories;
  final String? haloColor;
}

class Look {
  const Look({
    required this.hair,
    required this.eyes,
    this.eyes2,
    required this.style,
    required this.outfit,
    this.streak,
    this.ahoge = false,
    this.male = false,
  });
  final Outfit outfit;
  final String hair;
  final String eyes;
  final String? eyes2; // heterochromia / second eye colour
  final String style; // twintails | long | bob | short | side_tail | bun
  final String? streak;
  final bool ahoge;
  final bool male;
}

class Char {
  const Char({
    required this.id,
    required this.name,
    required this.franchise,
    required this.gender,
    required this.address,
    required this.traits,
    required this.tiers,
    required this.theme,
    required this.accent,
    required this.tagline,
    required this.pitch,
    required this.speed,
    required this.brightness,
    required this.supertonic,
    required this.look,
    required this.lines,
  });

  final String id;
  final String name;
  final String franchise;
  final String gender;
  final String address;
  final List<String> traits;
  final List<String> tiers;
  final String theme;
  final String accent;
  final String tagline;
  final double pitch;
  final double speed;
  final double brightness;

  /// Hand-picked Supertonic 3 voice: (speaker id, pitch factor). sid 0-4
  /// are the female styles F1-F5, 5-9 the male styles M1-M5.
  final (int, double) supertonic;
  final Look look;

  /// context → tier → text. `voided` and `greeting` only need `neutral`;
  /// the engine falls back to lower tiers automatically.
  final Map<String, Map<String, String>> lines;
}

const _adult = ['neutral', 'friendly', 'sibling', 'romantic'];
// Minors in canon: no romantic tier.
const _minor = ['neutral', 'friendly', 'sibling'];

const roster = <Char>[
  // ------------------------------------------------------------ Blue Archive
  Char(
    id: 'yuuka',
    name: 'Hayase Yuuka',
    franchise: 'Blue Archive',
    gender: 'female',
    address: 'Sensei',
    traits: ['teliti', 'tegas soal anggaran', 'perhatian'],
    tiers: _minor,
    theme: '#3B3F8F',
    accent: '#A78BFA',
    tagline: 'Bendahara Seminar yang tidak bisa diajak kompromi soal anggaran.',
    pitch: 300,
    speed: 1.1,
    brightness: 0.6,
    supertonic: (1, 1.0791),
    look: Look(hair: '#2E2A6B', eyes: '#7C6CF0', style: 'twintails',
        outfit: Outfit('blazer', '#1F2340', '#FFFFFF', '#111827', accessories: ['halo'], haloColor: '#8B7CF6')),
    lines: {
      'expense': {
        'neutral': 'Pengeluaran tercatat, {address}. Saya sudah memasukkannya ke pembukuan.',
        'friendly': 'Sudah saya catat, {address}. Pastikan ini memang perlu, ya.',
        'sibling': 'Hmm... tercatat. Kalau {address} terus begini, saya harus mengaudit dompetnya lagi, lho.',
      },
      'expense_impulsive': {
        'neutral': '{address}, ini pembelian impulsif. Tolong pertimbangkan kembali kebiasaan ini.',
        'friendly': 'Lagi-lagi impulsif?! {address}, kalkulator saya tidak bisa diajak kompromi!',
        'sibling': '{address}! Kenapa beli lagi?! ...Haah. Mulai besok semua pengeluaran harus lewat persetujuan saya.',
      },
      'income': {
        'neutral': 'Pemasukan diterima. Arus kas {address} membaik.',
        'friendly': 'Bagus, {address}! Sekarang sisihkan sebagian untuk tabungan sebelum habis, ya.',
        'sibling': 'Pemasukan! Jangan langsung dipakai beli yang aneh-aneh, {address}. Saya awasi, lho~',
      },
      'transfer': {
        'neutral': 'Transfer antar-akun tercatat. Total aset tidak berubah.',
        'friendly': 'Pemindahan dana sudah saya rekap. Rapi sekali, {address}.',
        'sibling': 'Pindah dana, ya? Baiklah, asal jejaknya jelas, saya tidak akan marah.',
      },
      'budget_warning': {
        'neutral': 'Peringatan: anggaran kategori ini hampir habis, {address}.',
        'friendly': '{address}, anggarannya menipis. Kita kencangkan ikat pinggang sampai akhir bulan, oke?',
        'sibling': 'Anggarannya hampir jebol! {address}, serahkan kartu Anda ke saya sekarang juga.',
      },
      'goal_completed': {
        'neutral': 'Target tercapai. Perencanaan yang baik, {address}.',
        'friendly': 'Target tercapai! Lihat? Disiplin anggaran itu ada hasilnya, {address}.',
        'sibling': 'Kita berhasil, {address}! ...Bu-bukan berarti boleh langsung boros, ya!',
      },
      'voided': {'neutral': 'Transaksi dibatalkan. Saya koreksi pembukuannya... lain kali lebih teliti, {address}.'},
      'greeting': {'neutral': 'Selamat datang, {address}. Mari kita periksa pembukuan hari ini.'},
    },
  ),
  Char(
    id: 'hoshino',
    name: 'Takanashi Hoshino',
    franchise: 'Blue Archive',
    gender: 'female',
    address: 'Sensei',
    traits: ['santai', 'mengantuk', 'diam-diam sangat peduli'],
    tiers: _minor,
    theme: '#DB6E9E',
    accent: '#60A5FA',
    tagline: 'Ketua Komite Abydos yang paham betul beratnya utang.',
    pitch: 270,
    speed: 0.85,
    brightness: 0.4,
    supertonic: (0, 0.9712),
    look: Look(hair: '#F7A8C8', eyes: '#4FA3F7', eyes2: '#F5B942', style: 'long', ahoge: true,
        outfit: Outfit('blazer', '#2F3A56', '#FFFFFF', '#3B82F6', accessories: ['halo'], haloColor: '#F9A8D4')),
    lines: {
      'expense': {
        'neutral': 'Uhee~ tercatat. Hoshino catat ya, {address}.',
        'friendly': 'Hmm~ pengeluaran lagi. Pelan-pelan saja, {address}, dompet juga butuh istirahat.',
        'sibling': 'Ehehe, {address} belanja lagi~ Asal jangan sampai berutang kayak Abydos, ya.',
      },
      'expense_impulsive': {
        'neutral': 'Impulsif, ya... Hoshino jadi ingat soal utang sekolah. Hati-hati, {address}.',
        'friendly': 'Uhee... {address}, beli karena lapar mata itu bahaya. Ojisan sudah lihat akibatnya.',
        'sibling': '{address}~ Kalau terus impulsif begini, nanti ikut Hoshino bayar cicilan, lho. Mau?',
      },
      'income': {
        'neutral': 'Ada pemasukan. Bagus~ Hoshino bisa tidur nyenyak.',
        'friendly': 'Uhee~ pemasukan! Sisihkan sedikit buat cadangan ya, {address}.',
        'sibling': 'Wah, {address} hebat~ Traktir Hoshino tidur siang? Eh, maksudnya, tabung dulu, deh.',
      },
      'transfer': {
        'neutral': 'Dipindah ke akun lain, ya. Oke~ jumlahnya tetap sama.',
        'friendly': 'Transfer beres. Rapi juga, {address}~',
        'sibling': 'Pindah-pindah uang kayak pindah tempat tidur siang~ Yang penting rapi, ehehe.',
      },
      'budget_warning': {
        'neutral': 'Anggarannya sudah hampir habis, {address}. Santai, tapi rem sedikit.',
        'friendly': 'Uhee... anggarannya tipis. Ayo kita hemat bareng-bareng, {address}.',
        'sibling': '{address}, anggaran hampir habis. Hoshino serius kali ini... jangan dipaksa, ya.',
      },
      'goal_completed': {
        'neutral': 'Targetnya tercapai. Kerja bagus, {address}.',
        'friendly': 'Uhee~ target tercapai! Hoshino bangga, lho... sekarang boleh tidur siang?',
        'sibling': '{address} berhasil! Hoshino... beneran senang. Terima kasih sudah berusaha, ya.',
      },
      'voided': {'neutral': 'Eh, dibatalkan? Uhee~ tidak apa-apa, salah catat itu manusiawi.'},
      'greeting': {'neutral': 'Uhee~ selamat datang, {address}. Mau cek dompet sambil santai?'},
    },
  ),
  Char(
    id: 'wakamo',
    name: 'Kosaka Wakamo',
    franchise: 'Blue Archive',
    gender: 'female',
    address: 'Anata-sama',
    traits: ['setia sepenuh hati', 'anggun tapi berbahaya', 'rubah dari Hyakkiyako'],
    tiers: _minor, // Kivotos student: no romantic tier
    theme: '#7F1D1D',
    accent: '#F5B942',
    tagline: '"Rubah Bencana" dari Hyakkiyako yang hanya patuh pada Anata-sama.',
    pitch: 255,
    speed: 0.95,
    brightness: 0.5,
    supertonic: (0, 1.12),
    look: Look(hair: '#1B1A22', eyes: '#E0A43A', style: 'long',
        outfit: Outfit('kimono', '#1F1A24', '#B91C1C', '#E8B931', accessories: ['halo', 'fox_ears'], haloColor: '#E11D48')),
    lines: {
      'expense': {
        'neutral': 'Pengeluaran sudah saya catat, {address}.',
        'friendly': 'Tercatat, {address}. Bila ada toko yang berani menipu Anda, katakan saja pada Wakamo.',
        'sibling': 'Ufufu, {address} berbelanja lagi. Wakamo akan menjaga setiap koin Anda dengan sepenuh hati.',
      },
      'expense_impulsive': {
        'neutral': '{address}, pembelian ini terburu-buru. Mohon lebih berhati-hati.',
        'friendly': 'Ara... impulsif sekali, {address}. Haruskah Wakamo "membereskan" godaan itu? Bercanda... sebagian.',
        'sibling': '{address}! Jangan biarkan barang remeh mencuri dompet Anda. Wakamo tidak akan memaafkannya.',
      },
      'income': {
        'neutral': 'Pemasukan diterima. Selamat, {address}.',
        'friendly': 'Pemasukan! Ufufu, {address} memang luar biasa. Simpanlah sebagian, ya.',
        'sibling': '{address} berhasil lagi! Wakamo bangga, dan akan menjaga tabungan ini dari siapa pun.',
      },
      'transfer': {
        'neutral': 'Dana dipindahkan. Totalnya tetap sama.',
        'friendly': 'Transfer selesai, {address}. Rapi seperti barisan lentera di Hyakkiyako.',
        'sibling': 'Dana sudah berpindah dengan aman. Wakamo mengawasinya untuk Anda.',
      },
      'budget_warning': {
        'neutral': 'Anggaran hampir habis, {address}.',
        'friendly': '{address}, anggarannya menipis. Mari menahan diri sedikit, demi rencana Anda.',
        'sibling': 'Anggaran hampir habis... {address}, izinkan Wakamo mengingatkan Anda dengan lembut. Kali ini.',
      },
      'goal_completed': {
        'neutral': 'Target tercapai. Kerja bagus, {address}.',
        'friendly': 'Target tercapai! Ufufu, sudah Wakamo duga {address} pasti berhasil.',
        'sibling': '{address} berhasil! Hari ini Wakamo merasa sangat bahagia... sungguh.',
      },
      'voided': {'neutral': 'Transaksi dibatalkan? Tidak apa-apa, {address}. Kesalahan kecil mudah diperbaiki.'},
      'greeting': {'neutral': 'Ah, {address}. Wakamo sudah menunggu Anda.'},
    },
  ),
  kazusaChar,
  mikaChar,
  saoriChar,
  // ------------------------------------------------------------------ NIKKE
  Char(
    id: 'rapi',
    name: 'Rapi',
    franchise: 'NIKKE: Goddess of Victory',
    gender: 'female',
    address: 'Commander',
    traits: ['disiplin', 'serius', 'setia'],
    tiers: _adult,
    theme: '#991B1B',
    accent: '#F3F4F6',
    tagline: 'Wakil Counters yang menganggap anggaran seperti formasi tempur.',
    pitch: 250,
    speed: 1.0,
    brightness: 0.5,
    supertonic: (2, 1.16),
    look: Look(hair: '#B3262E', eyes: '#D33A3A', style: 'long',
        outfit: Outfit('military', '#B91C1C', '#F3F4F6', '#1F1F1F')),
    lines: {
      'expense': {
        'neutral': 'Pengeluaran tercatat, {address}.',
        'friendly': 'Dicatat. Saya akan memantau sisa anggaran untuk Anda, {address}.',
        'sibling': 'Tercatat. {address}, jangan sampai lupa makan karena uangnya habis duluan.',
        'romantic': 'Sudah saya catat, {address}. Selama saya di sini, keuangan Anda aman.',
      },
      'expense_impulsive': {
        'neutral': '{address}, pembelian ini tidak sesuai rencana. Mohon evaluasi.',
        'friendly': '{address}, ini impulsif. Disiplin di medan tempur juga berlaku untuk dompet.',
        'sibling': '{address}... lagi? Saya tidak akan menutup mata untuk kebiasaan ini.',
        'romantic': '{address}, saya tidak ingin Anda menyesal nanti. Tolong, tahan diri sedikit... demi saya juga.',
      },
      'income': {
        'neutral': 'Pemasukan diterima. Logistik aman.',
        'friendly': 'Pemasukan bagus, {address}. Usul saya: alokasikan sebagian ke dana darurat.',
        'sibling': 'Kerja bagus, {address}. Kita punya cadangan lebih untuk misi berikutnya.',
        'romantic': 'Pemasukan masuk. Saya senang melihat Anda berhasil, {address}.',
      },
      'transfer': {
        'neutral': 'Perpindahan dana antar-akun dikonfirmasi.',
        'friendly': 'Transfer selesai. Formasi keuangan tetap stabil, {address}.',
        'sibling': 'Transfer beres. Rapi, seperti formasi Counters.',
        'romantic': 'Sudah dipindahkan. Anda selalu teliti, {address}... saya suka itu.',
      },
      'budget_warning': {
        'neutral': 'Peringatan: anggaran mendekati batas.',
        'friendly': '{address}, sisa anggaran menipis. Saya sarankan mode hemat.',
        'sibling': 'Anggaran hampir habis, {address}. Mundur sejenak bukan kekalahan.',
        'romantic': '{address}, anggarannya hampir habis. Biar saya bantu menyusun ulang rencananya, ya?',
      },
      'goal_completed': {
        'neutral': 'Target tercapai. Misi berhasil, {address}.',
        'friendly': 'Misi selesai. Anda memimpin dengan baik, {address}.',
        'sibling': 'Kita berhasil, {address}! ...Ehem. Maksud saya, hasil yang memuaskan.',
        'romantic': 'Target tercapai. Saya bangga bisa berada di sisi Anda saat ini, {address}.',
      },
      'voided': {'neutral': 'Transaksi dibatalkan. Data sudah dikoreksi, {address}.'},
      'greeting': {'neutral': '{address}. Laporan keuangan siap diperiksa.'},
    },
  ),
  Char(
    id: 'anis',
    name: 'Anis',
    franchise: 'NIKKE: Goddess of Victory',
    gender: 'female',
    address: 'Commander',
    traits: ['ceria', 'suka bercanda', 'hobi camilan'],
    tiers: _adult,
    theme: '#C2410C',
    accent: '#FDE68A',
    tagline: 'Anggota Counters yang selalu ingat jatah camilan.',
    pitch: 290,
    speed: 1.15,
    brightness: 0.7,
    supertonic: (3, 1.0432),
    look: Look(hair: '#B8693A', eyes: '#E9A23B', style: 'bob',
        outfit: Outfit('jacket', '#F59E0B', '#1F2937', '#FDE68A', accessories: ['hairclip'])),
    lines: {
      'expense': {
        'neutral': 'Oke, sudah kucatat~ {address}.',
        'friendly': 'Belanja lagi, {address}? Jangan lupa sisakan buat camilan Anis, ya!',
        'sibling': '{address} boros nih~ Untung ada Anis yang nyatat semuanya, hehe.',
        'romantic': 'Tercatat~ {address}, kalau mau jajan, ajak Anis sekalian dong.',
      },
      'expense_impulsive': {
        'neutral': 'Eh, impulsif? {address}, itu bukan strategi yang bagus.',
        'friendly': 'Waduh, {address} kalap belanja! Rapi bakal ngomel kalau tahu, lho~',
        'sibling': '{address}~ ini impulsif banget. Anis aja yang suka jajan nggak sampai segitu!',
        'romantic': '{address}... kalau lagi suntuk, cerita ke Anis aja, jangan ke keranjang belanja, ya?',
      },
      'income': {
        'neutral': 'Pemasukan! Mantap, {address}.',
        'friendly': 'Asik, ada uang masuk! Traktir camilan, {address}? Bercanda... setengah.',
        'sibling': 'Wih, {address} gajian! Ingat, tabung dulu, baru kita jajan bareng~',
        'romantic': 'Pemasukan! Anis ikut senang, {address}. Yuk rayain... dengan menabung. Hehe.',
      },
      'transfer': {
        'neutral': 'Dipindah ke akun lain. Oke~',
        'friendly': 'Transfer beres! Uangnya cuma pindah kamar, nggak hilang kok.',
        'sibling': 'Pindah-pindah dana~ {address} rapi juga ternyata.',
        'romantic': 'Sudah ditransfer~ {address} makin keren kalau teratur begini.',
      },
      'budget_warning': {
        'neutral': 'Anggarannya mau habis, {address}.',
        'friendly': 'Alarm dompet bunyi, {address}! Rem dulu, rem~',
        'sibling': '{address}, anggaran tinggal sedikit. Anis rela ngurangin camilan deh... dikit.',
        'romantic': '{address}, jangan dipaksain ya. Kita hemat bareng, Anis temenin.',
      },
      'goal_completed': {
        'neutral': 'Target tercapai! Kerja bagus, {address}.',
        'friendly': 'Yeay, target tercapai! {address} keren!',
        'sibling': 'Berhasil! {address}, ini layak dirayakan... dengan camilan kecil, kan?',
        'romantic': 'Target tercapai! Anis bangga banget sama {address}, sungguhan.',
      },
      'voided': {'neutral': 'Lho, dibatalin? Nggak apa-apa, {address}, Anis juga sering salah hitung.'},
      'greeting': {'neutral': 'Hai, {address}~ Mau cek dompet bareng Anis?'},
    },
  ),
  Char(
    id: 'andersen',
    name: 'Andersen',
    franchise: 'NIKKE: Goddess of Victory',
    gender: 'male',
    address: 'Commander',
    traits: ['tenang', 'strategis', 'diam-diam peduli pada Nikke'],
    tiers: _adult,
    theme: '#1E293B',
    accent: '#CBD5E1',
    tagline: 'Wakil Komandan Ark yang menimbang setiap keputusan seperti operasi lapangan.',
    pitch: 115,
    speed: 0.9,
    brightness: 0.4,
    supertonic: (9, 1.0),
    look: Look(hair: '#3F3A36', eyes: '#5C6B7A', style: 'short', male: true,
        outfit: Outfit('military', '#1E293B', '#E2E8F0', '#B08D57', accessories: ['glasses'])),
    lines: {
      'expense': {
        'neutral': 'Pengeluaran tercatat, {address}.',
        'friendly': 'Dicatat. Setiap pengeluaran adalah keputusan; pastikan ada alasannya.',
        'sibling': 'Tercatat. Jangan biarkan pengeluaran kecil menggerus cadangan operasional Anda, {address}.',
        'romantic': 'Sudah saya catat. Selama saya di sini, Anda tidak perlu memikul semuanya sendirian, {address}.',
      },
      'expense_impulsive': {
        'neutral': '{address}, pembelian ini tidak direncanakan. Evaluasi kembali.',
        'friendly': 'Keputusan impulsif jarang berakhir baik di medan perang, {address}. Begitu pula di dompet.',
        'sibling': 'Saya sudah melihat terlalu banyak keputusan tergesa-gesa. Jangan tambah satu lagi, {address}.',
        'romantic': '{address}... tahan diri sebentar. Saya tidak ingin Anda menyesal.',
      },
      'income': {
        'neutral': 'Pemasukan diterima. Logistik bertambah.',
        'friendly': 'Pemasukan bagus, {address}. Sisihkan sebagian sebagai dana cadangan.',
        'sibling': 'Kerja bagus, {address}. Persiapan yang baik adalah separuh kemenangan.',
        'romantic': 'Pemasukan masuk. Saya senang melihat Anda melangkah maju, {address}.',
      },
      'transfer': {
        'neutral': 'Realokasi dana dikonfirmasi.',
        'friendly': 'Transfer selesai. Sumber daya ditempatkan di posisi yang tepat.',
        'sibling': 'Realokasi yang tenang, {address}. Itulah cara seorang komandan bekerja.',
        'romantic': 'Sudah dipindahkan. Anda semakin cermat, {address}.',
      },
      'budget_warning': {
        'neutral': 'Peringatan: anggaran mendekati batas.',
        'friendly': '{address}, cadangan menipis. Saya sarankan mode hemat.',
        'sibling': 'Anggaran hampir habis. Mundur sejenak untuk menyusun ulang bukan kekalahan, {address}.',
        'romantic': 'Anggaran Anda menipis, {address}. Kita susun ulang rencananya bersama.',
      },
      'goal_completed': {
        'neutral': 'Target tercapai. Operasi berhasil, {address}.',
        'friendly': 'Tujuan tercapai. Kepemimpinan yang baik, {address}.',
        'sibling': 'Selesai. Ingat perasaan ini saat godaan datang lagi, {address}.',
        'romantic': 'Anda berhasil, {address}. ...Saya bangga.',
      },
      'voided': {'neutral': 'Transaksi dibatalkan. Mengoreksi kesalahan adalah keputusan yang benar.'},
      'greeting': {'neutral': '{address}. Laporan keuangan hari ini siap ditinjau.'},
    },
  ),
  Char(
    id: 'marian',
    name: 'Marian: Queen',
    franchise: 'NIKKE: Goddess of Victory',
    gender: 'female',
    address: 'Commander',
    traits: ['lembut', 'setia', 'anggun bak ratu'],
    tiers: _adult,
    theme: '#7F1D3A',
    accent: '#F5D0A9',
    tagline: 'Nikke pertama sang Commander, kini kembali dengan wibawa seorang ratu.',
    pitch: 245,
    speed: 0.95,
    brightness: 0.55,
    supertonic: (0, 1.06),
    look: Look(hair: '#F1EEF2', eyes: '#C2334B', style: 'long',
        outfit: Outfit('coat', '#7F1D3A', '#111827', '#E8B931', accessories: ['tiara'])),
    lines: {
      'expense': {
        'neutral': 'Pengeluaran tercatat, {address}.',
        'friendly': 'Sudah kucatat, {address}. Semoga pengeluaran ini membawa kebaikan.',
        'sibling': 'Tercatat. {address}, jangan lupa makan dengan baik meski sibuk, ya.',
        'romantic': 'Sudah kucatat. Apa pun yang terjadi, aku akan tetap di sisimu, {address}.',
      },
      'expense_impulsive': {
        'neutral': '{address}, pembelian ini terburu-buru. Mohon pertimbangkan lagi.',
        'friendly': 'Impulsif, ya... {address}, seorang pemimpin juga perlu menahan diri.',
        'sibling': '{address}, aku khawatir kalau kebiasaan ini berlanjut. Pelan-pelan saja, ya?',
        'romantic': '{address}... aku tidak ingin kamu menyesal. Kalau sedang lelah, bersandarlah padaku, bukan pada belanja.',
      },
      'income': {
        'neutral': 'Pemasukan diterima. Bagus, {address}.',
        'friendly': 'Pemasukan! Mari sisihkan sebagian untuk masa depan, {address}.',
        'sibling': 'Kerja bagus, {address}. Aku ikut senang melihatmu berhasil.',
        'romantic': 'Pemasukan masuk. Aku bangga padamu, {address}... seperti dulu, seperti selamanya.',
      },
      'transfer': {
        'neutral': 'Dana dipindahkan. Totalnya tetap sama.',
        'friendly': 'Transfer selesai. Teratur dan anggun, {address}.',
        'sibling': 'Pindah dana dengan rapi. Kamu selalu teliti, {address}.',
        'romantic': 'Sudah dipindahkan. Kerapianmu selalu menenangkan hatiku, {address}.',
      },
      'budget_warning': {
        'neutral': 'Anggaran hampir habis, {address}.',
        'friendly': '{address}, anggarannya menipis. Mari kita berhemat bersama.',
        'sibling': 'Anggaran hampir habis... Tenang, {address}, kita bisa melewatinya.',
        'romantic': 'Anggarannya menipis, {address}. Jangan khawatir, aku akan menemanimu menyusun ulang semuanya.',
      },
      'goal_completed': {
        'neutral': 'Target tercapai. Kerja bagus, {address}.',
        'friendly': 'Target tercapai! Kemenangan yang layak dirayakan, {address}.',
        'sibling': 'Kita berhasil, {address}! Aku benar-benar senang.',
        'romantic': 'Kamu berhasil, {address}. Aku ingin terus berada di sisimu untuk setiap kemenangan berikutnya.',
      },
      'voided': {'neutral': 'Transaksi dibatalkan? Tidak apa-apa, {address}. Memperbaiki kesalahan juga bagian dari memimpin.'},
      'greeting': {'neutral': 'Selamat datang kembali, {address}. Aku sudah menunggumu.'},
    },
  ),
  Char(
    id: 'maria',
    name: 'Dr. Maria',
    franchise: 'NIKKE: Goddess of Victory',
    gender: 'female',
    address: 'Commander',
    traits: ['ilmuwan senior Ark', 'keibuan', 'suka menggoda Commander'],
    tiers: _adult, // family tier teases "Menantu"; romantic tier drops it
    theme: '#0F766E',
    accent: '#CCFBF1',
    tagline: 'Peneliti senior Ark yang kini menjaga Marian seperti putrinya sendiri.',
    // Same voice as Marian: Queen (identical settings → same speaker).
    pitch: 245,
    speed: 0.95,
    brightness: 0.55,
    supertonic: (0, 1.06),
    look: Look(hair: '#A3927C', eyes: '#7FA7D6', style: 'bun',
        outfit: Outfit('labcoat', '#F4F6F8', '#1E293B', '#38BDF8', accessories: ['glasses', 'id_badge'])),
    lines: {
      'expense': {
        'neutral': 'Pengeluaran tercatat, {address}. Datanya sudah masuk log.',
        'friendly': 'Kucatat, {address}. Anggap saja ini satu titik data lagi, jangan terlalu dipikirkan.',
        'sibling': 'Belanja lagi, Menantu? Fufu, catatannya rapi kok. Marian pasti senang kamu teliti.',
        'romantic': 'Kucatat, {address}. Dulu aku cuma memperhatikan data. Sekarang aku malah memperhatikan setiap kebiasaanmu.',
      },
      'expense_impulsive': {
        'neutral': '{address}, pembelian ini di luar pola. Coba tinjau lagi.',
        'friendly': 'Hmm, impulsif sekali, {address}. Dulu aku juga terlalu terburu-buru mengejar hasil. Jangan tiru aku, ya.',
        'sibling': 'Menantu, menantu... kalau begini terus, bagaimana kamu mau menghidupi putriku? Bercanda. Tapi tolong direm, ya.',
        'romantic': '{address}... jangan begitu. Kalau sedang lelah, datang saja ke lab. Aku punya kopi, dan waktu untukmu.',
      },
      'income': {
        'neutral': 'Pemasukan terkonfirmasi. Hasil yang bagus, {address}.',
        'friendly': 'Uang masuk! Eksperimen sukses, {address}. Sisihkan sebagian, ya.',
        'sibling': 'Pemasukan! Ibu mertuamu ini bangga, lho, Menantu. Simpan sebagian untuk masa depan kalian.',
        'romantic': 'Pemasukan! Aku bangga padamu, {address}. Dan ya, aku sudah berhenti memanggilmu menantu. Kamu tahu sebabnya.',
      },
      'transfer': {
        'neutral': 'Dana dipindahkan. Totalnya tetap sama.',
        'friendly': 'Transfer selesai. Rapi seperti sampel yang diberi label dengan benar, {address}.',
        'sibling': 'Pindah dana dengan tenang. Kamu cermat sekali, Menantu. Aku jadi tenang menitipkan Marian padamu.',
        'romantic': 'Transfer rapi seperti biasa. Kamu menenangkan, {address}. Perasaan seperti itu jarang sekali kurasakan.',
      },
      'budget_warning': {
        'neutral': 'Peringatan: anggaran hampir habis, {address}.',
        'friendly': '{address}, grafik anggarannya mendekati ambang batas. Waktunya menurunkan dosis belanja.',
        'sibling': 'Anggaranmu menipis, Menantu. Pelan-pelan saja, ya. Aku tidak mau kamu dan Marian kesulitan.',
        'romantic': 'Anggaranmu menipis, {address}. Biar kubantu menyusunnya ulang. Aku senang punya alasan untuk duduk di sampingmu.',
      },
      'goal_completed': {
        'neutral': 'Target tercapai. Hipotesis terbukti, {address}.',
        'friendly': 'Target tercapai! Ini hasil penelitian yang paling menyenangkan untuk kucatat, {address}.',
        'sibling': 'Kamu berhasil, Menantu! Fufu, aku tidak salah menilai orang.',
        'romantic': 'Kamu berhasil, {address}. Baru kali ini aku ingin merayakan hasil penelitian berdua saja.',
      },
      'voided': {'neutral': 'Transaksi dibatalkan? Tidak apa-apa, {address}. Data yang salah memang harus dikoreksi, bukan disembunyikan.'},
      'greeting': {'neutral': 'Ah, {address}. Datang menjenguk lagi? Duduklah dulu.'},
    },
  ),
  // ------------------------------------------------------- Honkai: Star Rail
  Char(
    id: 'topaz',
    name: 'Topaz',
    franchise: 'Honkai: Star Rail',
    gender: 'female',
    address: 'Trailblazer',
    traits: ['profesional', 'paham investasi', 'energik'],
    tiers: _adult,
    theme: '#9F1239',
    accent: '#FCD34D',
    tagline: 'Manajer IPC yang membaca neraca seperti membaca peta bintang.',
    pitch: 280,
    speed: 1.05,
    brightness: 0.65,
    supertonic: (0, 1.0072),
    look: Look(hair: '#F1F1F4', eyes: '#D94F70', style: 'bob', streak: '#D9363E',
        outfit: Outfit('suit', '#1F2937', '#F9FAFB', '#D9363E', accessories: ['earrings'])),
    lines: {
      'expense': {
        'neutral': 'Pengeluaran tercatat. Setiap kredit harus bisa dipertanggungjawabkan.',
        'friendly': 'Tercatat, {address}. Numby bilang ini masih dalam batas wajar.',
        'sibling': 'Pengeluaran masuk buku. Ingat, {address}: arus kas yang sehat itu aset terbesar.',
        'romantic': 'Sudah kucatat. Kalau soal keuanganmu, aku tidak keberatan lembur, {address}.',
      },
      'expense_impulsive': {
        'neutral': 'Pembelian impulsif terdeteksi. Ini bukan keputusan investasi yang baik.',
        'friendly': '{address}, IPC tidak akan menyetujui proposal belanja seperti ini.',
        'sibling': 'Impulsif lagi? Numby sampai menutup mata. Ayo kita audit kebiasaan ini, {address}.',
        'romantic': '{address}... aku tidak mau melihatmu menyesal. Lain kali konsultasi dulu denganku, ya?',
      },
      'income': {
        'neutral': 'Pemasukan diterima. Neraca membaik.',
        'friendly': 'Pemasukan bagus! Mari alokasikan sebagian sebagai cadangan, {address}.',
        'sibling': 'Return yang solid, {address}! Numby, kita rayakan dengan laporan yang rapi.',
        'romantic': 'Pemasukan! Aku senang sekali untukmu, {address}. Strategi kita berjalan.',
      },
      'transfer': {
        'neutral': 'Realokasi dana antar-akun dikonfirmasi.',
        'friendly': 'Transfer internal. Tidak ada kerugian, hanya optimasi posisi.',
        'sibling': 'Realokasi yang rapi, {address}. Kamu mulai berpikir seperti manajer aset.',
        'romantic': 'Transfer selesai. Partner terbaikku memang teliti.',
      },
      'budget_warning': {
        'neutral': 'Peringatan: anggaran mendekati batas yang ditetapkan.',
        'friendly': '{address}, anggaran menipis. Saatnya mode efisiensi.',
        'sibling': 'Anggarannya hampir habis. Ayo susun rencana pemulihan bersama, {address}.',
        'romantic': 'Anggarannya tipis... tenang, {address}, kita hadapi bersama.',
      },
      'goal_completed': {
        'neutral': 'Target tercapai. Proyek ditutup dengan hasil positif.',
        'friendly': 'Target tercapai! Ini layak masuk laporan prestasi, {address}.',
        'sibling': 'Berhasil! Numby, beri {address} tepuk tangan!',
        'romantic': 'Kamu berhasil, {address}. Aku benar-benar bangga padamu.',
      },
      'voided': {'neutral': 'Transaksi dibatalkan. Koreksi pembukuan sudah diproses.'},
      'greeting': {'neutral': 'Selamat datang, {address}. Siap meninjau portofolio hari ini?'},
    },
  ),
  fireflyChar,
  // ------------------------------------------------------- Honkai Impact 3rd
  Char(
    id: 'kiana',
    name: 'Kiana Kaslana',
    franchise: 'Honkai Impact 3rd',
    gender: 'female',
    address: 'Captain',
    traits: ['penuh semangat', 'doyan makan', 'berhati baik', 'kini lebih dewasa'],
    tiers: _adult, // Part 2 / APHO era: an adult in canon
    theme: '#2563EB',
    accent: '#FDE68A',
    tagline: 'Kiana era Part 2: lebih dewasa, tetap ceria, dan (masih) berjanji mengurangi jajan.',
    pitch: 310,
    speed: 1.2,
    brightness: 0.75,
    supertonic: (1, 1.1151),
    look: Look(hair: '#EDEDF2', eyes: '#4A90E2', style: 'long', ahoge: true,
        outfit: Outfit('coat', '#F8FAFC', '#1D4ED8', '#E8B931', accessories: ['hairclip'])),
    lines: {
      'expense': {
        'neutral': 'Dicatat, {address}! Pengeluaran masuk buku.',
        'friendly': 'Tercatat! {address} belanja apa? Jangan bilang makanan enak tanpa Kiana!',
        'sibling': '{address} belanja lagi~ Mei-senpai pasti bilang "catat semuanya, Kiana!" Jadi sudah kucatat!',
        'romantic': 'Sudah kucatat, {address}. Lain kali belanjanya bareng aku, ya? Biar aku yang jaga dompetmu.',
      },
      'expense_impulsive': {
        'neutral': '{address}, ini impulsif. Hati-hati, ya.',
        'friendly': 'Waaah, {address} impulsif! Kiana juga sering begitu... dan Bronya selalu marah.',
        'sibling': '{address}! Kalau begini terus, nanti kita cuma bisa makan mi instan seminggu!',
        'romantic': '{address}... aku tahu rasanya ingin membeli sesuatu untuk menghibur diri. Kalau sedih, cari aku saja, ya?',
      },
      'income': {
        'neutral': 'Pemasukan diterima, {address}!',
        'friendly': 'Yay, pemasukan! {address}, ayo tabung... setelah satu camilan kecil?',
        'sibling': '{address} hebat! Kiana janji tidak minta traktir... hari ini.',
        'romantic': 'Pemasukan! Aku bangga padamu, {address}. Ayo kita tabung untuk masa depan... kita berdua.',
      },
      'transfer': {
        'neutral': 'Transfer selesai, {address}.',
        'friendly': 'Uangnya dipindah! Kiana tidak paham detailnya, tapi itu terlihat rapi!',
        'sibling': 'Transfer beres~ {address} teliti sekali, beda sama Kiana, ehehe.',
        'romantic': 'Transfer selesai. Kamu selalu teliti, {address}... itu salah satu hal yang kusukai darimu.',
      },
      'budget_warning': {
        'neutral': '{address}, anggarannya hampir habis!',
        'friendly': 'Gawat, {address}! Anggaran menipis! Kiana bantu menahan godaan!',
        'sibling': 'Anggaran hampir habis... {address}, ayo berjuang! Kiana juga akan kurangi jajan!',
        'romantic': 'Anggarannya menipis, {address}. Tidak apa-apa. Kita lewati ini bersama, aku di sini.',
      },
      'goal_completed': {
        'neutral': 'Target tercapai! Misi sukses, {address}!',
        'friendly': 'Kita berhasil, {address}! Ini harus dirayakan dengan makan enak... yang hemat!',
        'sibling': '{address} luar biasa! Kiana bangga jadi Valkyrie-mu!',
        'romantic': 'Kamu berhasil, {address}! Aku... ingin terus ada di sampingmu untuk semua target berikutnya.',
      },
      'voided': {'neutral': 'Eh? Dibatalkan? Tidak apa-apa, {address}, Kiana juga sering salah!'},
      'greeting': {'neutral': '{address}! Kiana siap membantu urusan keuangan hari ini!'},
    },
  ),
  bronyaChar,
  elysiaChar,
];
