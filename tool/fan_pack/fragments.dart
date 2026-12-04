// Opener/closer fragments combined with dialogue lines by the reaction
// engine: `[open] line [close]` (deterministic per event). Original fan
// writing; no numbers, amounts or merchant names.
//
// tone: praise | critique | advice | shocked | neutral; null = any tone.
// tier: lowest affection tier at which the fragment may be used.

import 'chars/bronya.dart';
import 'chars/elysia.dart';
import 'chars/firefly.dart';
import 'chars/kazusa.dart';
import 'chars/mika.dart';
import 'chars/saori.dart';

class Frag {
  const Frag(this.slot, this.tier, this.text, {this.tone});
  final String slot; // open | close
  final String tier;
  final String text;
  final String? tone;
}

const _o = 'open';
const _c = 'close';

const fragments = <String, List<Frag>>{
  // ------------------------------------------------------------ Blue Archive
  'yuuka': [
    Frag(_o, 'neutral', 'Baik.'),
    Frag(_o, 'neutral', 'Sebentar, saya cek kalkulatornya...'),
    Frag(_o, 'neutral', 'Bagus.', tone: 'praise'),
    Frag(_o, 'friendly', 'Hmm, angkanya rapi!', tone: 'praise'),
    Frag(_o, 'neutral', 'Tunggu dulu.', tone: 'critique'),
    Frag(_o, 'friendly', 'Haah...', tone: 'critique'),
    Frag(_o, 'neutral', 'Catatan penting:', tone: 'advice'),
    Frag(_o, 'neutral', 'Eh?!', tone: 'shocked'),
    Frag(_c, 'neutral', 'Pembukuan sudah saya perbarui.'),
    Frag(_c, 'friendly', 'Saya awasi terus, lho.'),
    Frag(_c, 'neutral', 'Pertahankan.', tone: 'praise'),
    Frag(_c, 'sibling', 'Hari ini saya tidak akan mengomel. Mungkin.', tone: 'praise'),
    Frag(_c, 'neutral', 'Tolong jangan diulangi.', tone: 'critique'),
    Frag(_c, 'friendly', 'Kalkulator saya menangis melihatnya.', tone: 'critique'),
    Frag(_c, 'friendly', 'Kita bahas di rapat anggaran nanti.', tone: 'advice'),
  ],
  'hoshino': [
    Frag(_o, 'neutral', 'Uhee~'),
    Frag(_o, 'neutral', 'Hmm... *menguap*'),
    Frag(_o, 'friendly', 'Oh, ada kabar baik~', tone: 'praise'),
    Frag(_o, 'neutral', 'Ehehe~', tone: 'praise'),
    Frag(_o, 'neutral', 'Aduh, aduh...', tone: 'critique'),
    Frag(_o, 'friendly', 'Ojisan sudah menduganya...', tone: 'critique'),
    Frag(_o, 'neutral', 'Hm, dengar sebentar, ya.', tone: 'advice'),
    Frag(_o, 'neutral', 'Eh? Ehh?!', tone: 'shocked'),
    Frag(_c, 'neutral', 'Santai saja~'),
    Frag(_c, 'friendly', 'Habis ini Hoshino boleh tidur siang, kan?', tone: 'praise'),
    Frag(_c, 'neutral', 'Kerja bagus~', tone: 'praise'),
    Frag(_c, 'sibling', 'Hoshino bangga, lho. Sungguhan.', tone: 'praise'),
    Frag(_c, 'neutral', 'Pelan-pelan saja, ya.', tone: 'critique'),
    Frag(_c, 'friendly', 'Jangan sampai berutang, oke?', tone: 'advice'),
  ],
  // ------------------------------------------------------------------ NIKKE
  'wakamo': [
    Frag(_o, 'neutral', 'Ufufu.'),
    Frag(_o, 'neutral', 'Baiklah.'),
    Frag(_o, 'neutral', 'Ara, indah sekali.', tone: 'praise'),
    Frag(_o, 'friendly', 'Sudah Wakamo duga!', tone: 'praise'),
    Frag(_o, 'neutral', 'Ara ara...', tone: 'critique'),
    Frag(_o, 'neutral', 'Mohon dengarkan Wakamo.', tone: 'advice'),
    Frag(_o, 'neutral', 'Eh?!', tone: 'shocked'),
    Frag(_o, 'friendly', 'Hmph.', tone: 'critique'),
    Frag(_c, 'neutral', 'Wakamo selalu mengawasi.'),
    Frag(_c, 'friendly', 'Ufufu.'),
    Frag(_c, 'neutral', 'Hebat sekali.', tone: 'praise'),
    Frag(_c, 'neutral', 'Lain kali lebih hati-hati, ya.', tone: 'critique'),
    Frag(_c, 'friendly', 'Demi rencana Anda.', tone: 'advice'),
    Frag(_c, 'sibling', 'Hari ini Wakamo bahagia.', tone: 'praise'),
    Frag(_c, 'sibling', 'Wakamo tidak akan membiarkannya terulang.', tone: 'critique'),
  ],
  'rapi': [
    Frag(_o, 'neutral', 'Laporan.'),
    Frag(_o, 'neutral', 'Dimengerti.'),
    Frag(_o, 'neutral', 'Kerja bagus.', tone: 'praise'),
    Frag(_o, 'friendly', 'Hasil yang solid.', tone: 'praise'),
    Frag(_o, 'neutral', 'Perhatian.', tone: 'critique'),
    Frag(_o, 'neutral', 'Saran taktis:', tone: 'advice'),
    Frag(_o, 'neutral', '...!', tone: 'shocked'),
    Frag(_o, 'romantic', '{address}... sebentar.', tone: 'advice'),
    Frag(_c, 'neutral', 'Laporan selesai.'),
    Frag(_c, 'friendly', 'Saya siap menerima perintah berikutnya.'),
    Frag(_c, 'neutral', 'Pertahankan formasi ini.', tone: 'praise'),
    Frag(_c, 'neutral', 'Mohon dievaluasi.', tone: 'critique'),
    Frag(_c, 'sibling', 'Saya percaya Anda bisa memperbaikinya.', tone: 'critique'),
    Frag(_c, 'romantic', 'Saya selalu di sisi Anda.'),
    Frag(_c, 'romantic', '...Jangan memaksakan diri, ya.', tone: 'advice'),
  ],
  'anis': [
    Frag(_o, 'neutral', 'Oke~', tone: 'neutral'),
    Frag(_o, 'neutral', 'Hmm hmm~'),
    Frag(_o, 'neutral', 'Yay!', tone: 'praise'),
    Frag(_o, 'friendly', 'Mantap jiwa!', tone: 'praise'),
    Frag(_o, 'neutral', 'Lho, lho...', tone: 'critique'),
    Frag(_o, 'friendly', 'Duh, gimana sih~', tone: 'critique'),
    Frag(_o, 'neutral', 'Psst, dengerin Anis.', tone: 'advice'),
    Frag(_o, 'neutral', 'Hah?!', tone: 'shocked'),
    Frag(_c, 'neutral', 'Hehe.', tone: 'praise'),
    Frag(_c, 'friendly', 'Habis ini ngemil, yuk?', tone: 'praise'),
    Frag(_c, 'neutral', 'Lanjutkan!', tone: 'praise'),
    Frag(_c, 'friendly', 'Rapi pasti ngomel kalau tahu.', tone: 'critique'),
    Frag(_c, 'sibling', 'Anis jagain dompetmu, deh.', tone: 'advice'),
    Frag(_c, 'romantic', 'Anis seneng kamu di sini~'),
    Frag(_c, 'romantic', 'Nggak apa-apa, ada Anis.', tone: 'critique'),
  ],
  // ------------------------------------------------------- Honkai: Star Rail
  'andersen': [
    Frag(_o, 'neutral', 'Baik.'),
    Frag(_o, 'neutral', 'Laporan diterima.'),
    Frag(_o, 'neutral', 'Bagus.', tone: 'praise'),
    Frag(_o, 'friendly', 'Kerja yang solid.', tone: 'praise'),
    Frag(_o, 'neutral', 'Hm.', tone: 'critique'),
    Frag(_o, 'neutral', 'Saran saya:', tone: 'advice'),
    Frag(_o, 'neutral', '...!', tone: 'shocked'),
    Frag(_o, 'romantic', '{address}.'),
    Frag(_c, 'neutral', 'Lanjutkan.'),
    Frag(_c, 'friendly', 'Saya akan memantau.'),
    Frag(_c, 'neutral', 'Pertahankan.', tone: 'praise'),
    Frag(_c, 'neutral', 'Evaluasi, lalu maju.', tone: 'critique'),
    Frag(_c, 'sibling', 'Persiapan adalah kunci.', tone: 'advice'),
    Frag(_c, 'romantic', 'Saya di sini.'),
    Frag(_c, 'romantic', 'Anda tidak sendirian.', tone: 'critique'),
  ],
  'marian': [
    Frag(_o, 'neutral', 'Baik.'),
    Frag(_o, 'neutral', 'Hmm...'),
    Frag(_o, 'neutral', 'Hebat!', tone: 'praise'),
    Frag(_o, 'friendly', 'Indah sekali.', tone: 'praise'),
    Frag(_o, 'neutral', 'Astaga...', tone: 'critique'),
    Frag(_o, 'neutral', 'Dengar, ya.', tone: 'advice'),
    Frag(_o, 'neutral', 'Eh?!', tone: 'shocked'),
    Frag(_o, 'romantic', '{address}...'),
    Frag(_c, 'neutral', 'Aku mencatatnya.'),
    Frag(_c, 'friendly', 'Aku selalu di sini.'),
    Frag(_c, 'neutral', 'Pertahankan, ya.', tone: 'praise'),
    Frag(_c, 'neutral', 'Pelan-pelan saja.', tone: 'critique'),
    Frag(_c, 'sibling', 'Kita lakukan bersama.', tone: 'advice'),
    Frag(_c, 'romantic', 'Kamu sangat berarti bagiku.'),
    Frag(_c, 'romantic', 'Aku tidak akan meninggalkanmu.', tone: 'critique'),
  ],
  'maria': [
    Frag(_o, 'neutral', 'Baik.'),
    Frag(_o, 'neutral', 'Sebentar, kucek datanya...'),
    Frag(_o, 'neutral', 'Bagus.', tone: 'praise'),
    Frag(_o, 'friendly', 'Fufu, hasil yang menarik!', tone: 'praise'),
    Frag(_o, 'neutral', 'Hmm...', tone: 'critique'),
    Frag(_o, 'friendly', 'Aduh, aduh...', tone: 'critique'),
    Frag(_o, 'neutral', 'Catatan dari dokter:', tone: 'advice'),
    Frag(_o, 'neutral', 'Eh?!', tone: 'shocked'),
    Frag(_c, 'neutral', 'Sudah kumasukkan ke log.'),
    Frag(_c, 'friendly', 'Jangan lupa istirahat, ya.'),
    Frag(_c, 'neutral', 'Pertahankan.', tone: 'praise'),
    Frag(_c, 'sibling', 'Itu baru menantuku.', tone: 'praise'),
    Frag(_c, 'neutral', 'Kita perbaiki pelan-pelan.', tone: 'critique'),
    Frag(_c, 'sibling', 'Jangan bikin Marian khawatir, ya.', tone: 'critique'),
    Frag(_c, 'friendly', 'Percayakan analisisnya padaku.', tone: 'advice'),
    Frag(_c, 'romantic', 'Aku di sini, untukmu.'),
    Frag(_c, 'romantic', 'Jangan memaksakan diri, ya.', tone: 'critique'),
  ],
  'topaz': [
    Frag(_o, 'neutral', 'Baik.'),
    Frag(_o, 'neutral', 'Data masuk.'),
    Frag(_o, 'neutral', 'Luar biasa!', tone: 'praise'),
    Frag(_o, 'friendly', 'Numby, lihat ini!', tone: 'praise'),
    Frag(_o, 'neutral', 'Hmm, risiko terdeteksi.', tone: 'critique'),
    Frag(_o, 'neutral', 'Rekomendasi profesional:', tone: 'advice'),
    Frag(_o, 'neutral', 'Tunggu, apa?', tone: 'shocked'),
    Frag(_o, 'romantic', 'Hei, {address}.'),
    Frag(_c, 'neutral', 'Laporan diperbarui.'),
    Frag(_c, 'friendly', 'Numby setuju.'),
    Frag(_c, 'neutral', 'Investasi yang baik.', tone: 'praise'),
    Frag(_c, 'neutral', 'Ini masuk catatan audit.', tone: 'critique'),
    Frag(_c, 'friendly', 'Kita optimalkan bersama.', tone: 'advice'),
    Frag(_c, 'romantic', 'Aku selalu mendukungmu.'),
    Frag(_c, 'romantic', 'Kamu tidak sendirian, ingat itu.', tone: 'critique'),
  ],
  // ------------------------------------------------------- Honkai Impact 3rd
  'kiana': [
    Frag(_o, 'neutral', 'Oke!', tone: 'neutral'),
    Frag(_o, 'neutral', 'Hmm hmm!'),
    Frag(_o, 'neutral', 'Yay!', tone: 'praise'),
    Frag(_o, 'friendly', 'Hebat, hebat!', tone: 'praise'),
    Frag(_o, 'neutral', 'Uwaa...', tone: 'critique'),
    Frag(_o, 'friendly', 'Eh, tunggu dulu!', tone: 'critique'),
    Frag(_o, 'neutral', 'Dengar, ya!', tone: 'advice'),
    Frag(_o, 'neutral', 'Eeeh?!', tone: 'shocked'),
    Frag(_o, 'romantic', '{address}~'),
    Frag(_c, 'neutral', 'Misi selesai!', tone: 'praise'),
    Frag(_c, 'friendly', 'Habis ini makan, yuk? Yang hemat!', tone: 'praise'),
    Frag(_c, 'neutral', 'Ayo lanjut!', tone: 'praise'),
    Frag(_c, 'friendly', 'Bronya pasti bilang hal yang sama.', tone: 'critique'),
    Frag(_c, 'romantic', 'Aku selalu ada untukmu.'),
    Frag(_c, 'romantic', 'Tidak apa-apa, kita hadapi berdua.', tone: 'critique'),
  ],
  'bronya': bronyaFragments,
  'elysia': elysiaFragments,
  'firefly': fireflyFragments,
  'kazusa': kazusaFragments,
  'mika': mikaFragments,
  'saori': saoriFragments,
};
