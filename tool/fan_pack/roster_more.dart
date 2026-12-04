// Extra variants for the most frequent reactions, per affection tier, so
// the same situation does not always get the same sentence. Original fan
// writing: (subtitle, Japanese speech). The reaction engine picks one line
// among all variants of a context × tier (deterministic per event), then
// adds the usual opener/closer fragments.
//
// Order of each tier's list: see [moreContexts].

import 'roster_work.dart' show Say;
import 'chars/bronya.dart';
import 'chars/elysia.dart';
import 'chars/firefly.dart';
import 'chars/kazusa.dart';
import 'chars/mika.dart';
import 'chars/saori.dart';

const moreContexts = ['expense', 'expense', 'income', 'expense_impulsive', 'transfer'];

const moreLines = <String, Map<String, List<Say>>>{
  // ------------------------------------------------------------ Blue Archive
  'yuuka': {
    'neutral': [
      ('Pengeluaran sudah masuk buku besar, {address}. Rapi.', '支出を帳簿に記入しました、{address}。きちんとしています。'),
      ('Satu transaksi keluar tercatat. Mari kita jaga angkanya tetap terkendali.', '支出を一件記録しました。数字をしっかり管理していきましょう。'),
      ('Pemasukan tercatat. Neracanya terlihat lebih sehat sekarang.', '入金を記録しました。収支が健全になってきましたね。'),
      ('Pembelian ini tidak ada di rencana, {address}. Tolong pikirkan lagi.', 'この買い物は計画にありませんよ、{address}。もう一度考えてください。'),
      ('Transfer tercatat. Saldo di kedua akun sudah saya cocokkan.', '振替を記録しました。両方の口座の残高を照合済みです。'),
    ],
    'friendly': [
      ('Sudah saya catat, {address}. Struknya disimpan, ya, untuk jaga-jaga.', '記録しましたよ、{address}。念のため、レシートは取っておいてくださいね。'),
      ('Tercatat! Kalau semua pengeluaran serapi ini, rapat anggaran bakal cepat selesai.', '記録しました！全部の支出がこんなにきちんとしていれば、予算会議もすぐ終わります。'),
      ('Pemasukan masuk! {address}, mari langsung alokasikan sebagian ke tabungan.', '入金です！{address}、すぐに一部を貯金に回しましょう。'),
      ('{address}, ini pembelian impulsif. Kalkulator saya protes keras.', '{address}、これは衝動買いです。私の電卓が猛抗議していますよ。'),
      ('Transfer beres. Pembukuannya tetap seimbang, bagus sekali.', '振替完了です。帳簿もちゃんと合っています。素晴らしいです。'),
    ],
    'sibling': [
      ('Sudah saya catat, {address}. Nanti malam kita cek bersama totalnya, ya.', '記録しましたよ、{address}。今夜、一緒に合計を確認しましょうね。'),
      ('Belanja lagi? Hmm... baiklah, yang ini masih masuk akal. Tercatat.', 'また買い物ですか？うーん……まあ、これはまだ妥当ですね。記録しました。'),
      ('Pemasukan! {address} hebat. Sebagian langsung saya sisihkan ke tabungan, ya?', '入金です！{address}、さすがです。一部はすぐ貯金に回しますね？'),
      ('{address}! Kita sudah sepakat soal belanja impulsif, kan? Saya kecewa... sedikit.', '{address}！衝動買いはしないって約束しましたよね？少し……がっかりです。'),
      ('Transfer selesai. Semua akun {address} rapi, saya jadi tenang.', '振替完了です。{address}の口座が全部きれいで、安心しました。'),
    ],
  },
  'hoshino': {
    'neutral': [
      ('Uhee~ pengeluaran dicatat. Pelan-pelan saja belanjanya, ya.', 'うへ～、支出を記録したよ。買い物はゆっくりでいいからね。'),
      ('Hmm, satu pengeluaran lagi. Ojisan sudah catat, kok.', 'うーん、また支出だね。おじさん、ちゃんと記録したよ。'),
      ('Oh, uang masuk. Bagus, bagus~', 'お、入金だね。いいね、いいね～'),
      ('Ehh, ini belanja dadakan, ya? Ojisan sedikit khawatir.', 'えー、これ衝動買いでしょ？おじさん、ちょっと心配だよ。'),
      ('Uangnya pindah tempat saja. Totalnya tetap, santai~', 'お金の場所が変わっただけだね。合計は同じ、のんびりいこう～'),
    ],
    'friendly': [
      ('Sudah dicatat~ {address}, jangan lupa makan yang benar, ya.', '記録したよ～。{address}、ちゃんとご飯食べてね。'),
      ('Pengeluaran tercatat. Abydos juga dulu harus hemat banget, lho~', '支出を記録したよ。アビドスも昔はすっごく節約してたんだよ～'),
      ('Uhee~ pemasukan! Sisihkan sedikit, nanti ojisan puji.', 'うへ～、入金だ！少し取っておいたら、おじさんが褒めてあげる。'),
      ('{address}~ belanja begini bisa bikin dompet menangis, lho. Pelan-pelan.', '{address}～、こういう買い物はお財布が泣いちゃうよ。ゆっくりね。'),
      ('Transfer selesai~ Ojisan suka kalau semuanya rapi begini.', '振替完了～。こうやって全部きれいだと、おじさん嬉しいな。'),
    ],
    'sibling': [
      ('Ojisan catat, ya~ {address} kerja keras terus, sesekali belanja juga boleh.', 'おじさんが記録しておくね～。{address}はいつも頑張ってるから、たまの買い物もいいよ。'),
      ('Uhee~ belanja lagi? Ya sudah, asal {address} senang, ojisan juga senang.', 'うへ～、また買い物？まあいっか、{address}が嬉しいならおじさんも嬉しいよ。'),
      ('Pemasukan! Ojisan bangga, lho. Mau tidur siang bareng buat merayakan?', '入金だ！おじさん、誇らしいよ。お祝いに一緒に昼寝する？'),
      ('{address}... ini belanja impulsif, kan? Ojisan nggak marah, cuma khawatir.', '{address}……これ衝動買いだよね？おじさん怒ってないよ、ただ心配なだけ。'),
      ('Uangnya sudah dipindah. {address} rapi sekali, ojisan jadi ngantuk tenang~', 'お金、移しておいたよ。{address}はきちんとしてるね、おじさん安心して眠くなってきた～'),
    ],
  },
  'wakamo': {
    'neutral': [
      ('Pengeluaran Anda telah saya catat, {address}.', '{address}の支出、記録いたしましたわ。'),
      ('Satu pengeluaran tercatat. Semuanya demi kenyamanan Anda.', '支出を一件記録しましたわ。すべてはあなた様の快適さのために。'),
      ('Pemasukan telah tiba. Selamat, {address}.', '入金がありましたわ。おめでとうございます、{address}。'),
      ('{address}, pembelian ini terlalu tergesa-gesa. Mohon pertimbangkan.', '{address}、このお買い物は少々性急ですわ。ご再考を。'),
      ('Dana telah dipindahkan dengan rapi.', '資金はきれいに移されましたわ。'),
    ],
    'friendly': [
      ('Tercatat, {address}. Fufu, saya senang melihat Anda berbelanja dengan bijak.', '記録いたしましたわ、{address}。ふふっ、賢くお買い物なさる姿が嬉しいですわ。'),
      ('Saya sudah mencatatnya. Bila ada pedagang yang curang, beri tahu saya.', '記録いたしました。ずるい商人がいたら、わたくしにお知らせくださいませ。'),
      ('Pemasukan! Fufu, simpanlah sebagian, {address}. Saya akan menjaganya.', '入金ですわ！ふふっ、一部は蓄えてくださいませ、{address}。わたくしがお守りします。'),
      ('Ara ara... belanja dadakan, {address}? Godaan itu perlu disingkirkan.', 'あらあら……衝動買いですの、{address}？その誘惑は片付ける必要がありますわね。'),
      ('Transfer selesai, serapi barisan lentera Hyakkiyako.', '振替完了ですわ。百鬼夜行の灯籠の列のように整っております。'),
    ],
    'sibling': [
      ('Saya catat dengan sepenuh hati, {address}. Setiap rupiah Anda berharga bagi saya.', '心を込めて記録いたしましたわ、{address}。あなた様のお金は一銭残らず大切ですもの。'),
      ('Fufu, belanja lagi? Selama Anda bahagia, saya pun bahagia.', 'ふふっ、またお買い物ですの？あなた様が幸せなら、わたくしも幸せですわ。'),
      ('{address}, pemasukan lagi! Saya sungguh bangga. Biar saya yang menjaga tabungan ini.', '{address}、また入金ですわ！本当に誇らしいです。この蓄えはわたくしが守りますわ。'),
      ('{address}... siapa yang membujuk Anda membeli ini? Katakan, biar saya urus. Fufu.', '{address}……どなたがこれを買わせたのです？教えてくださいませ、わたくしが片付けますわ。ふふっ。'),
      ('Dana Anda sudah aman di tempatnya. Saya terus berjaga, {address}.', 'あなた様の資金は、きちんと収まりましたわ。わたくしがずっと見張っております、{address}。'),
    ],
  },
  // ------------------------------------------------------------------ NIKKE
  'rapi': {
    'neutral': [
      ('Pengeluaran tercatat. Laporan diperbarui, {address}.', '支出を記録しました。報告を更新しました、{address}。'),
      ('Satu transaksi keluar sudah masuk log.', '支出を一件、ログに記録しました。'),
      ('Pemasukan diterima. Logistik bertambah.', '入金を確認しました。補給が増えました。'),
      ('{address}, pembelian ini di luar rencana operasi.', '{address}、この購入は作戦計画外です。'),
      ('Transfer dana selesai. Posisi aset sudah disesuaikan.', '資金の振替完了です。資産の配置を調整しました。'),
    ],
    'friendly': [
      ('Tercatat, {address}. Pengeluaran yang terencana adalah tanda komandan yang baik.', '記録しました、{address}。計画的な支出は良い指揮官の証です。'),
      ('Sudah saya masukkan. Anggaran masih dalam batas aman.', '記録しました。予算はまだ安全圏内です。'),
      ('Pemasukan bagus, {address}. Usul saya: alokasikan sebagian ke dana darurat.', '良い入金です、{address}。提案します。一部を緊急資金に回しましょう。'),
      ('{address}, ini impulsif. Disiplin di medan tempur juga berlaku untuk dompet.', '{address}、衝動的です。戦場の規律は財布にも当てはまります。'),
      ('Transfer beres. Formasi keuangan tetap rapi.', '振替完了です。財政の陣形は整っています。'),
    ],
    'sibling': [
      ('Tercatat. {address}, jangan lupa makan; pengeluaran untuk itu selalu saya setujui.', '記録しました。{address}、食事は忘れないでください。そのための支出なら、いつでも承認します。'),
      ('Sudah saya catat. Saya percaya keputusan Anda, {address}.', '記録しました。あなたの判断を信じています、{address}。'),
      ('Pemasukan masuk. Kerja keras Anda terlihat, {address}.', '入金です。あなたの努力が見えます、{address}。'),
      ('{address}... saya tidak marah. Hanya saja, lain kali tanya saya dulu.', '{address}……怒ってはいません。ただ、次は先に相談してください。'),
      ('Transfer selesai. Anda makin teliti, {address}.', '振替完了です。ますます丁寧になりましたね、{address}。'),
    ],
    'romantic': [
      ('Sudah saya catat. Asal untuk Anda sendiri, saya tidak keberatan, {address}.', '記録しました。あなた自身のためなら、構いません、{address}。'),
      ('Tercatat. ...Kalau Anda butuh teman berbelanja, saya bisa menemani.', '記録しました。……買い物の付き添いが必要なら、私が行きます。'),
      ('Pemasukan. Saya bangga pada Anda, {address}. Sungguh.', '入金です。あなたを誇りに思います、{address}。本当です。'),
      ('{address}, jangan begini... Saya khawatir kalau Anda kesulitan nanti.', '{address}、こんなことは……あとで困るのではと心配です。'),
      ('Transfer selesai. Saya akan selalu menjaga catatan Anda, {address}.', '振替完了です。あなたの記録は、私がずっと守ります、{address}。'),
    ],
  },
  'anis': {
    'neutral': [
      ('Pengeluaran dicatat! Jangan lupa sisain buat camilan, ya.', '支出を記録したよ！おやつ代は残しておいてね。'),
      ('Oke, satu pengeluaran masuk catatan~', 'オッケー、支出をひとつ記録したよ～'),
      ('Yay, uang masuk!', 'やった、入金だ！'),
      ('Ehh, impulsif nih, {address}! Pikir lagi, dong.', 'えー、衝動買いじゃん、{address}！もう一回考えてよ。'),
      ('Uangnya pindah. Totalnya sama, kok.', 'お金を移したよ。合計は同じだよ。'),
    ],
    'friendly': [
      ('Dicatat~ Belanja apa, {address}? Ada camilannya nggak?', '記録したよ～。何買ったの、{address}？おやつある？'),
      ('Oke, tercatat! Anis pantau terus dompet {address}, lho.', 'オッケー、記録した！{address}のお財布、アニスがずっと見張ってるからね。'),
      ('Uang masuk! Waktunya traktir Anis, kan? Kan?', '入金だ！アニスにおごる時間でしょ？ね？'),
      ('{address}, ini impulsif banget! Rapi bakal ngomel, lho.', '{address}、これ超衝動買いじゃん！ラピに怒られるよ。'),
      ('Transfer beres! Rapi kayak gudang amunisi Rapi.', '振替完了！ラピの弾薬庫みたいにきっちりだね。'),
    ],
    'sibling': [
      ('Tercatat~ Anis nggak protes, asal {address} senang.', '記録したよ～。{address}が楽しいなら、アニスは文句言わない。'),
      ('Belanja lagi? Hehe, ya udah, Anis catat. Tapi besok hemat, ya!', 'また買い物？へへ、まあいいや、記録した。でも明日は節約ね！'),
      ('Pemasukan! {address} keren! Anis bangga, deh.', '入金！{address}かっこいい！アニス、誇らしいな。'),
      ('{address}... Anis tahu godaannya berat. Tapi kita tahan bareng, ya?', '{address}……誘惑がきついのはアニスも分かるよ。でも一緒に我慢しよ？'),
      ('Transfer selesai~ {address} makin jago ngatur duit.', '振替完了～。{address}、お金の管理がどんどん上手になってるね。'),
    ],
    'romantic': [
      ('Tercatat. Kalau {address} belanja buat diri sendiri, Anis ikut senang.', '記録したよ。{address}が自分のために買い物するなら、アニスも嬉しい。'),
      ('Dicatat~ Lain kali ajak Anis belanja bareng, ya?', '記録したよ～。今度はアニスも一緒に買い物に連れてってね？'),
      ('Pemasukan! Anis bangga banget sama {address}. Beneran.', '入金！アニス、{address}のことすっごく誇りに思うよ。本当に。'),
      ('{address}... jangan gitu, dong. Anis khawatir {address} kesusahan nanti.', '{address}……そんなことしないでよ。あとで困らないか、アニス心配なの。'),
      ('Transfer beres. {address} teliti banget, Anis suka.', '振替完了。{address}って本当にきっちりしてるね。アニス、そういうとこ好き。'),
    ],
  },
  'andersen': {
    'neutral': [
      ('Pengeluaran dicatat.', '支出を記録した。'),
      ('Transaksi keluar masuk laporan, {address}.', '支出を報告書に記載した、{address}。'),
      ('Pemasukan dikonfirmasi.', '入金を確認した。'),
      ('{address}, pembelian ini tidak terencana.', '{address}、この購入は計画外だ。'),
      ('Dana dipindahkan. Tidak ada selisih.', '資金を移した。差額はない。'),
    ],
    'friendly': [
      ('Tercatat. Pastikan setiap pengeluaran punya tujuan, {address}.', '記録した。すべての支出に目的を持たせたまえ、{address}。'),
      ('Sudah dicatat. Anggaranmu masih terkendali.', '記録した。予算はまだ管理下にある。'),
      ('Pemasukan yang baik. Simpan sebagian sebagai cadangan, {address}.', '良い入金だ。一部を予備に回したまえ、{address}。'),
      ('Keputusan tergesa-gesa jarang berakhir baik, {address}.', '性急な判断が良い結果になることはまれだ、{address}。'),
      ('Transfer selesai. Sumber daya ditempatkan dengan benar.', '振替完了。資源は正しく配置された。'),
    ],
    'sibling': [
      ('Tercatat. Aku percaya pertimbanganmu, {address}.', '記録した。君の判断を信じている、{address}。'),
      ('Sudah dicatat. Jangan lupa istirahat di sela kesibukanmu.', '記録した。忙しくても休むことを忘れるな。'),
      ('Pemasukan. Kerja kerasmu membuahkan hasil, {address}.', '入金だ。君の努力が実を結んでいる、{address}。'),
      ('{address}, tahan dulu. Penyesalan lebih mahal dari barang apa pun.', '{address}、少し待て。後悔はどんな品物よりも高くつく。'),
      ('Transfer selesai. Kau makin cermat, {address}.', '振替完了。君はますます慎重になったな、{address}。'),
    ],
    'romantic': [
      ('Kucatat. Kalau itu untuk kebahagiaanmu, aku tidak keberatan, {address}.', '記録した。君の幸せのためなら、構わない、{address}。'),
      ('Tercatat. ...Lain kali, aku bisa menemanimu berbelanja.', '記録した。……次は、買い物に付き合ってもいい。'),
      ('Pemasukan. Aku bangga padamu, {address}.', '入金だ。君を誇りに思う、{address}。'),
      ('{address}... jangan memaksakan diri. Aku ada di sini kalau kau butuh bicara.', '{address}……無理をするな。話したいなら、私はここにいる。'),
      ('Transfer selesai. Caramu mengatur semuanya menenangkanku, {address}.', '振替完了。君の管理の仕方は、私を安心させる、{address}。'),
    ],
  },
  'marian': {
    'neutral': [
      ('Pengeluaran sudah kucatat, {address}.', '支出を記録したわ、{address}。'),
      ('Satu pengeluaran tercatat. Semoga bermanfaat.', '支出をひとつ記録したわ。役に立つといいわね。'),
      ('Pemasukan tercatat. Bagus, {address}.', '入金を記録したわ。いいわね、{address}。'),
      ('{address}, ini sedikit terburu-buru. Coba pikirkan lagi, ya.', '{address}、少し急ぎすぎね。もう一度考えてみて。'),
      ('Dana sudah dipindahkan dengan rapi.', '資金はきれいに移したわ。'),
    ],
    'friendly': [
      ('Tercatat, {address}. Jangan lupa jaga kesehatan juga, ya.', '記録したわ、{address}。体も大事にしてね。'),
      ('Sudah kucatat. Kamu mengatur uang dengan baik, {address}.', '記録したわ。お金の管理、上手ね、{address}。'),
      ('Pemasukan! Ayo sisihkan sebagian untuk hari esok, {address}.', '入金ね！明日のために少し取っておきましょう、{address}。'),
      ('{address}, belanja dadakan, ya? Aku tidak marah, tapi hati-hati.', '{address}、衝動買いね？怒っていないけど、気をつけてね。'),
      ('Transfer selesai. Semuanya tertata, seperti yang kusuka.', '振替完了。全部きちんとしていて、好きよ。'),
    ],
    'sibling': [
      ('Kucatat, {address}. Kalau capek, istirahat dulu, ya.', '記録したわ、{address}。疲れたら、まず休んでね。'),
      ('Belanja lagi? Tidak apa-apa, selama kamu senang.', 'また買い物？いいのよ、あなたが楽しいなら。'),
      ('Pemasukan! Aku ikut senang untukmu, {address}.', '入金ね！あなたのことだから、私も嬉しいわ、{address}。'),
      ('{address}, ayo kita tahan bersama. Aku di sini.', '{address}、一緒に我慢しましょう。私がここにいるわ。'),
      ('Transfer beres. Kamu selalu teliti, {address}.', '振替完了。あなたはいつも丁寧ね、{address}。'),
    ],
    'romantic': [
      ('Sudah kucatat. Apa pun yang kamu beli, aku tetap di sisimu, {address}.', '記録したわ。何を買っても、私はあなたのそばにいるわ、{address}。'),
      ('Tercatat. Lain kali, ajak aku berbelanja bersama, ya?', '記録したわ。今度は一緒に買い物に連れて行ってね？'),
      ('Pemasukan. Aku bangga padamu, {address}... selalu.', '入金ね。あなたを誇りに思うわ、{address}……いつも。'),
      ('{address}... kalau sedang sedih, bicaralah padaku, bukan pada keranjang belanja.', '{address}……悲しい時は、買い物かごじゃなくて私に話して。'),
      ('Transfer selesai. Ketelitianmu selalu membuatku tenang, {address}.', '振替完了。あなたの丁寧さに、いつも安心するの、{address}。'),
    ],
  },
  'maria': {
    'neutral': [
      ('Pengeluaran tercatat, {address}. Satu titik data lagi.', '支出を記録したわ、{address}。データがまたひとつ増えたわね。'),
      ('Sudah masuk log. Polanya masih wajar.', 'ログに記録したわ。パターンはまだ正常範囲ね。'),
      ('Pemasukan terkonfirmasi. Hasil yang baik.', '入金を確認したわ。良い結果ね。'),
      ('{address}, pembelian ini menyimpang dari pola. Tinjau lagi.', '{address}、この買い物はパターンから外れているわ。見直して。'),
      ('Dana dipindahkan. Totalnya tidak berubah.', '資金を移したわ。合計は変わらないわ。'),
    ],
    'friendly': [
      ('Kucatat, {address}. Jangan lupa makan; dokter yang bilang.', '記録したわ、{address}。ご飯は忘れないで。医者の言うことよ。'),
      ('Tercatat. Grafik pengeluaranmu masih stabil, bagus.', '記録したわ。支出のグラフは安定しているわね、いいわ。'),
      ('Pemasukan! Eksperimen hari ini sukses, {address}.', '入金ね！今日の実験は成功よ、{address}。'),
      ('Fufu, dorongan sesaat, ya? Data tidak bohong, {address}.', 'ふふ、一時の衝動ね？データは嘘をつかないわよ、{address}。'),
      ('Transfer selesai. Rapi seperti rak sampel yang berlabel.', '振替完了。ラベルを貼ったサンプル棚みたいに整っているわ。'),
    ],
    'sibling': [
      ('Sudah kucatat, Menantu. Belanja yang wajar, aku setuju.', '記録したわ、婿殿。妥当な買い物ね、賛成よ。'),
      ('Belanja lagi, Menantu? Fufu, asal jangan lupa menabung untuk masa depan kalian.', 'また買い物、婿殿？ふふ、二人の将来のための貯金は忘れないでね。'),
      ('Pemasukan! Ibu mertuamu senang, Menantu.', '入金ね！お義母さんは嬉しいわ、婿殿。'),
      ('Menantu, menantu... tahan dulu. Marian pasti setuju denganku.', '婿殿、婿殿……少し我慢して。マリアンもきっと私に賛成するわ。'),
      ('Transfer selesai. Kamu cermat, Menantu. Aku tenang.', '振替完了。几帳面ね、婿殿。安心したわ。'),
    ],
    'romantic': [
      ('Kucatat. Asal kamu bahagia, aku pun begitu, {address}.', '記録したわ。あなたが幸せなら、私もそうよ、{address}。'),
      ('Tercatat. Lain kali, ajak aku; aku tahu kedai kopi yang tenang.', '記録したわ。今度は誘って。静かな喫茶店を知っているの。'),
      ('Pemasukan. Aku bangga padamu, {address}. Sangat.', '入金ね。あなたを誇りに思うわ、{address}。とても。'),
      ('{address}... kalau lelah, datanglah padaku, bukan ke toko.', '{address}……疲れたら、お店じゃなくて私のところに来て。'),
      ('Transfer selesai. Ketelitianmu itu menenangkan, {address}.', '振替完了。あなたの丁寧さは、心を落ち着かせてくれるわ、{address}。'),
    ],
  },
  // ------------------------------------------------------- Honkai: Star Rail
  'topaz': {
    'neutral': [
      ('Pengeluaran tercatat. Data masuk laporan.', '支出を記録したわ。レポートに反映済みよ。'),
      ('Satu transaksi keluar sudah kuaudit, {address}.', '支出を一件、監査済みよ、{address}。'),
      ('Pemasukan dikonfirmasi. Arus kas positif.', '入金を確認したわ。キャッシュフローはプラスね。'),
      ('{address}, pembelian ini berisiko. Evaluasi ulang.', '{address}、この購入はリスクがあるわ。再評価して。'),
      ('Transfer selesai. Neraca tetap seimbang.', '振替完了。バランスシートは均衡しているわ。'),
    ],
    'friendly': [
      ('Tercatat, {address}. Numby bilang pengeluaran ini masih wajar.', '記録したわ、{address}。カブもこの支出は妥当だって。'),
      ('Sudah kuaudit. Tidak ada temuan, bagus.', '監査完了。指摘事項なし、いいわね。'),
      ('Pemasukan! Ayo investasikan sebagian untuk masa depan, {address}.', '入金ね！一部は将来に投資しましょう、{address}。'),
      ('Hmm, {address}, ini keputusan emosional, bukan strategis.', 'うーん、{address}、これは戦略じゃなくて感情的な判断ね。'),
      ('Transfer beres. Portofoliomu tertata rapi.', '振替完了。ポートフォリオはきれいに整っているわ。'),
    ],
    'sibling': [
      ('Kucatat, {address}. Belanja untuk diri sendiri juga investasi, kok.', '記録したわ、{address}。自分のための買い物も投資よ。'),
      ('Belanja lagi? Baiklah, selama masih dalam anggaran. Numby mengawasi!', 'また買い物？まあいいわ、予算内ならね。カブが見張ってるわよ！'),
      ('Pemasukan! Kinerjamu bagus sekali, {address}.', '入金ね！あなたの業績、素晴らしいわ、{address}。'),
      ('{address}, tahan dulu. Aku tidak mau kamu menyesal.', '{address}、ちょっと待って。後悔してほしくないの。'),
      ('Transfer selesai. Kamu makin mirip manajer aset sungguhan.', '振替完了。ますます本物の資産マネージャーみたいね。'),
    ],
    'romantic': [
      ('Tercatat. Kalau itu membuatmu bahagia, itu pengeluaran yang baik, {address}.', '記録したわ。あなたが幸せになるなら、それは良い支出よ、{address}。'),
      ('Kucatat. Lain kali, ajak aku; aku tahu tempat diskon terbaik.', '記録したわ。今度は誘って。一番いい割引の店を知ってるの。'),
      ('Pemasukan. Aku bangga padamu, partner terbaikku.', '入金ね。誇らしいわ、私の最高のパートナー。'),
      ('{address}... jangan begitu. Aku khawatir padamu, bukan pada angkanya.', '{address}……そんなことしないで。心配なのは数字じゃなくて、あなたよ。'),
      ('Transfer selesai. Bekerja denganmu selalu menyenangkan, {address}.', '振替完了。あなたと一緒に働くのは、いつも楽しいわ、{address}。'),
    ],
  },
  // ------------------------------------------------------- Honkai Impact 3rd
  'kiana': {
    'neutral': [
      ('Pengeluaran dicatat, {address}!', '支出を記録したよ、{address}！'),
      ('Oke, satu pengeluaran masuk catatan!', 'オッケー、支出をひとつ記録したよ！'),
      ('Uang masuk! Hore!', '入金だ！やったー！'),
      ('Eh, {address}, ini impulsif, lho! Pikir lagi!', 'えっ、{address}、これ衝動買いだよ！もう一回考えて！'),
      ('Uangnya pindah! Totalnya tetap sama.', 'お金を移したよ！合計は同じだよ。'),
    ],
    'friendly': [
      ('Dicatat! {address} belanja apa? Makanan? Makanan, kan?', '記録したよ！{address}、何買ったの？食べ物？食べ物だよね？'),
      ('Tercatat! Bronya bilang mencatat itu kunci hemat.', '記録した！ブローニャが、記録が節約の鍵だって言ってたよ。'),
      ('Pemasukan! Ayo rayakan... dengan menabung dulu!', '入金だ！お祝いしよう……まずは貯金で！'),
      ('{address}! Ini impulsif! Aku juga suka jajan, tapi kita harus kuat!', '{address}！衝動買いだよ！私も買い食い好きだけど、我慢しなきゃ！'),
      ('Transfer beres! Rapi seperti formasi Valkyrie!', '振替完了！ヴァルキリーの陣形みたいにきっちり！'),
    ],
    'sibling': [
      ('Dicatat~ Asal {address} senang, aku juga senang!', '記録したよ～。{address}が楽しいなら、私も嬉しい！'),
      ('Belanja lagi? Hehe, ya sudah, tapi besok kita hemat bareng, ya!', 'また買い物？へへ、まあいっか。でも明日は一緒に節約しようね！'),
      ('Pemasukan! {address} hebat! Aku bangga!', '入金！{address}すごい！誇らしいよ！'),
      ('{address}... aku tahu rasanya pengin beli. Tapi ayo tahan bareng, ya?', '{address}……欲しくなる気持ちは分かるよ。でも一緒に我慢しよ？'),
      ('Transfer selesai! {address} makin jago ngatur uang!', '振替完了！{address}、お金の管理がどんどん上手になってる！'),
    ],
    'romantic': [
      ('Kucatat. Kalau itu buat {address} sendiri, aku ikut senang.', '記録したよ。{address}自身のためなら、私も嬉しいな。'),
      ('Tercatat~ Lain kali belanja bareng aku, ya? Aku traktir es krim!', '記録したよ～。今度は一緒に買い物しよ？アイスおごってあげる！'),
      ('Pemasukan! Aku bangga banget sama kamu, {address}.', '入金！あなたのこと、すっごく誇りに思うよ、{address}。'),
      ('{address}... kalau lagi sedih, cerita ke aku saja, jangan ke toko.', '{address}……悲しい時は、お店じゃなくて私に話して。'),
      ('Transfer selesai. Kamu teliti banget, aku suka.', '振替完了。すごく丁寧だね、そういうとこ好き。'),
    ],
  },
  'bronya': bronyaMore,
  'elysia': elysiaMore,
  'firefly': fireflyMore,
  'kazusa': kazusaMore,
  'mika': mikaMore,
  'saori': saoriMore,
};
