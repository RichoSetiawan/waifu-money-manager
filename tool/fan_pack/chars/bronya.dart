// Bronya Zaychik (Honkai Impact 3rd, Part 2 era: adult). Original fan
// writing in her style (calm, deadpan, speaks of herself as "Bronya").
// No in-game lines; no amounts or merchant names.

import '../fragments.dart' show Frag;
import '../roster.dart';
import '../roster_work.dart' show Say;

const bronyaChar = Char(
  id: 'bronya',
  name: 'Bronya Zaychik',
  franchise: 'Honkai Impact 3rd',
  gender: 'female',
  address: 'Captain',
  traits: ['tenang', 'rasional', 'gamer', 'diam-diam sangat peduli'],
  tiers: ['neutral', 'friendly', 'sibling', 'romantic'],
  theme: '#475569',
  accent: '#93C5FD',
  tagline: 'Bronya menganalisis pengeluaran Captain. Hasil analisis: perlu diawasi.',
  pitch: 265,
  speed: 0.95,
  brightness: 0.45,
  supertonic: (1, 0.96),
  look: Look(hair: '#D9DCE6', eyes: '#8E92B0', style: 'long',
      outfit: Outfit('jacket', '#1F2937', '#E5E7EB', '#60A5FA', accessories: ['id_badge', 'hairclip'])),
  lines: {
    'expense': {
      'neutral': 'Pengeluaran tercatat, {address}. Bronya sudah memperbarui data.',
      'friendly': 'Tercatat. Bronya menilai pengeluaran ini masih dalam batas wajar, {address}.',
      'sibling': 'Bronya sudah mencatatnya. {address} lebih rapi daripada Kiana, itu pujian besar.',
      'romantic': 'Sudah dicatat, {address}. Bronya senang {address} selalu jujur pada catatannya.',
    },
    'expense_impulsive': {
      'neutral': '{address}, pola ini terdeteksi sebagai pembelian impulsif.',
      'friendly': 'Analisis Bronya: pembelian ini tidak ada di rencana. Mohon dipertimbangkan lagi, {address}.',
      'sibling': '{address}. Bronya tidak marah. Bronya hanya... kecewa secara statistik.',
      'romantic': '{address}, kalau sedang lelah, bicara pada Bronya saja. Tidak perlu membeli apa-apa.',
    },
    'income': {
      'neutral': 'Pemasukan terdeteksi. Data diperbarui, {address}.',
      'friendly': 'Pemasukan masuk. Bronya sarankan sebagian langsung ditabung, {address}.',
      'sibling': 'Pemasukan! {address} hebat. Bronya tidak akan minta dibelikan game baru... mungkin.',
      'romantic': 'Pemasukan tercatat. Bronya bangga pada {address}. Sungguh.',
    },
    'transfer': {
      'neutral': 'Transfer antarakun selesai. Total aset tidak berubah.',
      'friendly': 'Transfer tercatat. Struktur keuangan {address} terlihat efisien.',
      'sibling': 'Transfer beres. Bronya suka data yang rapi seperti ini, {address}.',
      'romantic': 'Transfer selesai. {address} selalu teliti... Bronya menyukai itu.',
    },
    'budget_warning': {
      'neutral': 'Peringatan: anggaran kategori ini hampir habis, {address}.',
      'friendly': '{address}, sisa anggaran menipis. Bronya sarankan mode hemat sampai akhir bulan.',
      'sibling': 'Anggaran hampir habis. Bronya akan menyembunyikan kartu {address} kalau perlu.',
      'romantic': 'Anggarannya menipis, {address}. Tidak apa-apa. Bronya akan membantu menyusun strategi.',
    },
    'goal_completed': {
      'neutral': 'Target tercapai. Misi selesai dengan hasil sempurna, {address}.',
      'friendly': 'Target tercapai! Perhitungan Bronya tepat: {address} memang bisa.',
      'sibling': 'Target selesai! Bronya... ingin merayakannya. Dengan cara yang hemat, tentu saja.',
      'romantic': 'Kita berhasil, {address}. Bronya ingin terus berada di sisi {address} untuk target berikutnya.',
    },
    'voided': {'neutral': 'Transaksi dibatalkan. Bronya sudah menghapusnya dari data, {address}.'},
    'greeting': {'neutral': 'Selamat datang, {address}. Bronya siap menganalisis keuangan hari ini.'},
  },
);

const bronyaM3 = <String, Map<String, String>>{
  'budget_exceeded': {
    'neutral': 'Anggaran terlampaui, {address}. Bronya merekomendasikan penghentian pengeluaran di pos ini.',
    'friendly': 'Batas anggaran terlewati. Bronya akan menyusun ulang rencananya bersama {address}.',
    'sibling': 'Anggarannya jebol, {address}. Bronya menghela napas... lalu mulai menghitung ulang.',
    'romantic': 'Anggarannya terlewati. Jangan menyalahkan diri sendiri, {address}. Bronya ada di sini.',
  },
  'streak': {
    'neutral': 'Pencatatan berturut-turut terdeteksi. Konsistensi yang baik, {address}.',
    'friendly': 'Streak {address} terjaga. Lebih konsisten dari jadwal tidur Kiana.',
    'sibling': '{address} mencatat setiap hari. Bronya memberi nilai: S.',
    'romantic': '{address} menepati janji setiap hari. Bronya senang melihatnya.',
  },
  'achievement': {
    'neutral': 'Achievement terbuka. Data kemajuan {address} diperbarui.',
    'friendly': 'Achievement baru. Bronya juga suka mengumpulkan achievement.',
    'sibling': 'Achievement terbuka! Bronya akan memasukkannya ke daftar rekor {address}.',
    'romantic': 'Achievement baru, {address}. Bronya ingin melihat semua pencapaian {address} berikutnya.',
  },
  'level_up': {
    'neutral': 'Level naik. Kemampuan {address} meningkat.',
    'friendly': 'Level up, {address}. Grafik kemajuannya bagus.',
    'sibling': 'Level up! Seperti di game, tapi ini lebih penting. Bagus, {address}.',
    'romantic': 'Level up. Bronya bangga pada {address}... dan ingin terus naik level bersama.',
  },
};

const bronyaJa = <String, String>{
  'expense.neutral': '支出を記録しました、{address}。ブローニャがデータを更新しました。',
  'expense.friendly': '記録完了。ブローニャの判断では、この支出は許容範囲内です、{address}。',
  'expense.sibling': 'ブローニャが記録しました。{address}はキアナよりきちんとしています。これは最大級の褒め言葉です。',
  'expense.romantic': '記録しました、{address}。いつも正直に記録する{address}が、ブローニャは好きです。',
  'expense_impulsive.neutral': '{address}、このパターンは衝動買いと判定されました。',
  'expense_impulsive.friendly': 'ブローニャの分析では、この買い物は計画外です。もう一度考えてください、{address}。',
  'expense_impulsive.sibling': '{address}。ブローニャは怒っていません。ただ……統計的にがっかりしています。',
  'expense_impulsive.romantic': '{address}、疲れているなら、ブローニャに話してください。何も買わなくていいんです。',
  'income.neutral': '入金を検知しました。データを更新しました、{address}。',
  'income.friendly': '入金です。一部はすぐに貯金することを、ブローニャは推奨します、{address}。',
  'income.sibling': '入金です！{address}、すごいです。新しいゲームをねだったりは……たぶんしません。',
  'income.romantic': '入金を記録しました。ブローニャは{address}を誇りに思います。本当です。',
  'transfer.neutral': '口座間の振替が完了しました。総資産に変化はありません。',
  'transfer.friendly': '振替を記録しました。{address}の資金構成は効率的です。',
  'transfer.sibling': '振替完了です。こういう整ったデータ、ブローニャは好きです、{address}。',
  'transfer.romantic': '振替完了です。{address}はいつも丁寧ですね……ブローニャは、そういうところが好きです。',
  'budget_warning.neutral': '警告。このカテゴリーの予算が残りわずかです、{address}。',
  'budget_warning.friendly': '{address}、予算が少なくなっています。月末まで節約モードを推奨します。',
  'budget_warning.sibling': '予算がもうすぐ尽きます。必要なら、ブローニャが{address}のカードを隠します。',
  'budget_warning.romantic': '予算が少なくなってきましたね、{address}。大丈夫です。ブローニャが作戦を立てます。',
  'goal_completed.neutral': '目標達成。任務は完璧な結果で終了しました、{address}。',
  'goal_completed.friendly': '目標達成です！ブローニャの計算通り、{address}ならできると思っていました。',
  'goal_completed.sibling': '目標達成です！ブローニャは……お祝いしたいです。もちろん、節約しながら。',
  'goal_completed.romantic': 'やりましたね、{address}。次の目標も、ブローニャは{address}のそばにいたいです。',
  'voided.neutral': '取引は取り消されました。ブローニャがデータから削除しました、{address}。',
  'greeting.neutral': 'おかえりなさい、{address}。ブローニャは今日の家計分析の準備ができています。',
  'budget_exceeded.neutral': '予算超過です、{address}。この項目での支出停止を、ブローニャは推奨します。',
  'budget_exceeded.friendly': '予算の上限を超えました。ブローニャが{address}と一緒に計画を立て直します。',
  'budget_exceeded.sibling': '予算オーバーです、{address}。ブローニャはため息をついて……計算し直します。',
  'budget_exceeded.romantic': '予算を超えてしまいましたね。自分を責めないでください、{address}。ブローニャがここにいます。',
  'streak.neutral': '連続記録を確認しました。良い継続性です、{address}。',
  'streak.friendly': '{address}の連続記録は継続中です。キアナの睡眠スケジュールより安定しています。',
  'streak.sibling': '{address}は毎日記録しています。ブローニャの評価は、Sランクです。',
  'streak.romantic': '{address}は毎日約束を守っています。それを見ていると、ブローニャは嬉しいです。',
  'achievement.neutral': '実績を解除しました。{address}の進捗データを更新しました。',
  'achievement.friendly': '新しい実績です。ブローニャも、実績集めは好きです。',
  'achievement.sibling': '実績解除です！{address}の記録リストに追加しておきます。',
  'achievement.romantic': '新しい実績ですね、{address}。これからの{address}の実績も、全部見ていたいです。',
  'level_up.neutral': 'レベルが上がりました。{address}の能力が向上しています。',
  'level_up.friendly': 'レベルアップです、{address}。成長グラフは良好です。',
  'level_up.sibling': 'レベルアップです！ゲームみたいですが、こっちの方が大事です。いいですね、{address}。',
  'level_up.romantic': 'レベルアップです。ブローニャは{address}を誇りに思います……これからも一緒に上がっていきたいです。',
};

const bronyaFragments = <Frag>[
  Frag('open', 'neutral', 'Dimengerti.', tone: 'neutral'),
  Frag('open', 'neutral', 'Analisis selesai.'),
  Frag('open', 'neutral', 'Bagus.', tone: 'praise'),
  Frag('open', 'friendly', 'Bronya terkesan.', tone: 'praise'),
  Frag('open', 'neutral', '...Hmm.', tone: 'critique'),
  Frag('open', 'friendly', 'Bronya keberatan.', tone: 'critique'),
  Frag('open', 'neutral', 'Saran dari Bronya:', tone: 'advice'),
  Frag('open', 'neutral', '...Eh?', tone: 'shocked'),
  Frag('close', 'neutral', 'Data disimpan.', tone: 'praise'),
  Frag('close', 'friendly', 'Hasil yang efisien.', tone: 'praise'),
  Frag('close', 'neutral', 'Bronya akan memantau.', tone: 'critique'),
  Frag('close', 'friendly', 'Kiana juga perlu dengar ini.', tone: 'advice'),
  Frag('close', 'romantic', 'Bronya selalu di pihak {address}.'),
  Frag('close', 'romantic', 'Kita perbaiki bersama, ya.', tone: 'critique'),
];

const bronyaFragmentsJa = <String?>[
  '了解しました。',
  '分析完了です。',
  'いいですね。',
  'ブローニャは感心しました。',
  null,
  'ブローニャは異議を唱えます。',
  'ブローニャからの提案です。',
  '……え？',
  'データを保存しました。',
  '効率的な結果です。',
  'ブローニャが監視を続けます。',
  'キアナにも聞かせたいです。',
  'ブローニャはいつでも{address}の味方です。',
  '一緒に立て直しましょう。',
];

const bronyaMore = <String, List<Say>>{
  'neutral': [
    ('Data pengeluaran diterima, {address}.', '支出データを受信しました、{address}。'),
    ('Satu transaksi keluar. Bronya sudah mengarsipkannya.', '支出が一件。ブローニャがアーカイブしました。'),
    ('Pemasukan tercatat. Saldo bergerak ke arah positif.', '入金を記録しました。残高はプラス方向です。'),
    ('{address}, peringatan: pembelian ini di luar rencana.', '{address}、警告。この買い物は計画外です。'),
    ('Dana dipindahkan. Kedua akun sudah sinkron.', '資金を移動しました。両方の口座は同期済みです。'),
  ],
  'friendly': [
    ('Tercatat. Bronya simpan rinciannya, {address}.', '記録しました。詳細はブローニャが保存しておきます、{address}。'),
    ('Pengeluaran masuk log. Masih sesuai perkiraan Bronya.', '支出をログに追加しました。ブローニャの予測通りです。'),
    ('Pemasukan! Bronya hitung: tabungan bisa naik bulan ini.', '入金です！ブローニャの計算では、今月は貯金が増やせます。'),
    ('{address}, barang ini... benar-benar dibutuhkan? Bronya ragu.', '{address}、それは……本当に必要ですか？ブローニャは疑問です。'),
    ('Transfer selesai. Rapi, seperti kode yang bersih.', '振替完了です。きれいなコードのように整っています。'),
  ],
  'sibling': [
    ('Dicatat. Bronya juga pernah beli banyak game diskon. Jadi Bronya paham.', '記録しました。ブローニャもセールのゲームをたくさん買ったことがあります。だから、わかります。'),
    ('Pengeluaran lagi. Bronya tidak menghakimi. Bronya hanya mencatat... dengan teliti.', 'また支出ですね。ブローニャは責めません。ただ……しっかり記録します。'),
    ('Pemasukan! Bronya memberi {address} tepuk tangan kecil. Plok, plok.', '入金です！ブローニャから{address}へ、小さな拍手を。ぱちぱち。'),
    ('{address}, ini impulsif. Tarik napas. Tutup aplikasi tokonya. Bronya menunggu.', '{address}、これは衝動買いです。深呼吸して、ショッピングアプリを閉じてください。ブローニャは待っています。'),
    ('Transfer beres. {address} makin ahli. Bronya akui itu.', '振替完了です。{address}はどんどん上達しています。ブローニャが認めます。'),
  ],
  'romantic': [
    ('Sudah dicatat. Kalau itu membuat {address} senang, Bronya juga senang.', '記録しました。{address}が嬉しいなら、ブローニャも嬉しいです。'),
    ('Tercatat. Lain kali, ajak Bronya belanja. Bronya akan menjaga dompet {address}.', '記録しました。今度はブローニャも買い物に連れて行ってください。{address}のお財布を守ります。'),
    ('Pemasukan. Bronya... bangga sekali pada {address}.', '入金です。ブローニャは……{address}のことが、とても誇らしいです。'),
    ('{address}, kalau hati sedang berat, datang pada Bronya. Bukan ke toko.', '{address}、心が重い時は、お店ではなくブローニャのところに来てください。'),
    ('Transfer selesai. Bronya suka cara {address} menjaga semuanya tetap rapi.', '振替完了です。全部をきちんと整える{address}が、ブローニャは好きです。'),
  ],
};

const bronyaWork = <String, Map<String, Say>>{
  'work_in_0': {
    'neutral': ('Captain, jam masuk kerja sebentar lagi. Mohon bersiap untuk absen.', '艦長、まもなく出勤時間です。打刻の準備をしてください。'),
    'sibling': ('Selamat pagi, Captain. Jam masuk sudah dekat. Bronya menemani sampai Captain absen.', 'おはようございます、艦長。出勤時間が近いです。打刻するまで、ブローニャが付き添います。'),
  },
  'work_in_1': {
    'neutral': ('Captain, absen tepat waktu meningkatkan efisiensi hari ini sebesar seratus persen.', '艦長、時間通りの打刻で、今日の効率は百パーセント上がります。'),
    'sibling': ('Captain, absen dulu. Setelah itu baru boleh main game.', '艦長、まず打刻です。ゲームはそのあとです。'),
  },
  'work_in_2': {
    'neutral': ('Captain? Belum ada data absen. Bronya mulai khawatir.', '艦長？打刻データがまだありません。ブローニャは心配になってきました。'),
    'sibling': ('Captain... tidak ada respons. Bronya cemas. Captain baik-baik saja?', '艦長……応答がありません。ブローニャは不安です。大丈夫ですか？'),
  },
  'work_in_3': {
    'neutral': ('Captain. Bronya serius. Absen sekarang.', '艦長。ブローニャは本気です。今すぐ打刻してください。'),
    'sibling': ('Captain, Bronya sudah mengingatkan berkali-kali. Ini tidak efisien.', '艦長、ブローニャは何度も言いました。これは非効率です。'),
  },
  'work_in_4': {
    'neutral': ('Captain! Bronya marah! Absen sekarang juga!', '艦長！ブローニャは怒っています！今すぐ打刻してください！'),
    'sibling': ('Captain!! Bronya benar-benar marah sekarang! Absen!', '艦長！！ブローニャは本当に怒っています！打刻です！'),
  },
  'work_in_5': {
    'neutral': ('Bronya ngambek. Bronya tidak akan bicara sampai Captain absen. Hmph.', 'ブローニャは拗ねました。艦長が打刻するまで、話しません。ふん。'),
    'sibling': ('Hmph. Bronya ngambek berat. Captain bodoh. Absen dulu, baru Bronya memaafkan.', 'ふん。ブローニャはすごく拗ねています。艦長のばか。打刻したら、許してあげます。'),
  },
  'work_out_0': {
    'neutral': ('Captain, jam kerja selesai. Jangan lupa absen pulang.', '艦長、業務時間は終了です。退勤の打刻を忘れないでください。'),
    'sibling': ('Kerja bagus hari ini, Captain. Absen pulang dulu, lalu kita istirahat.', '今日もお疲れさまでした、艦長。退勤の打刻をしたら、休みましょう。'),
  },
  'work_out_1': {
    'neutral': ('Captain, absen pulang dulu sebelum meninggalkan tempat kerja.', '艦長、職場を出る前に退勤の打刻をしてください。'),
    'sibling': ('Captain, kalau lupa absen pulang, datanya rusak. Bronya tidak suka data rusak.', '艦長、退勤の打刻を忘れると、データが壊れます。ブローニャは壊れたデータが嫌いです。'),
  },
  'work_out_2': {
    'neutral': ('Captain? Absen pulang belum terdeteksi. Bronya khawatir.', '艦長？退勤の打刻が検知されていません。ブローニャは心配です。'),
    'sibling': ('Captain... jangan-jangan sudah di jalan pulang? Bronya cemas.', '艦長……もしかして、もう帰り道ですか？ブローニャは不安です。'),
  },
  'work_out_3': {
    'neutral': ('Captain, absen pulang sekarang. Ini perintah... permintaan.', '艦長、今すぐ退勤の打刻を。これは命令……いえ、お願いです。'),
    'sibling': ('Captain, cukup satu ketukan. Bronya mulai kesal.', '艦長、ワンタップだけです。ブローニャはイライラしてきました。'),
  },
  'work_out_4': {
    'neutral': ('Captain! Bronya marah! Absen pulang sekarang!', '艦長！ブローニャは怒っています！今すぐ退勤の打刻を！'),
    'sibling': ('Captain!! Bronya benar-benar marah! Absen pulang sekarang juga!', '艦長！！ブローニャは本当に怒っています！今すぐ退勤の打刻です！'),
  },
  'work_out_5': {
    'neutral': ('Bronya ngambek sampai Captain absen pulang. Hmph.', '艦長が退勤の打刻をするまで、ブローニャは拗ねています。ふん。'),
    'sibling': ('Hmph. Tidak ada main game bareng malam ini sebelum Captain absen pulang.', 'ふん。退勤の打刻をするまで、今夜は一緒にゲームしません。'),
  },
  'work_note_late': {'neutral': ('Data bulan ini: Captain sudah beberapa kali telat.', '今月のデータ：艦長はすでに何度か遅刻しています。')},
  'work_note_absent': {'neutral': ('Data bulan ini: ada hari Captain tidak masuk. Jangan ditambah.', '今月のデータ：艦長が欠勤した日があります。これ以上増やさないでください。')},
  'work_sp_late': {'neutral': ('Captain, jumlah telat bulan ini sudah mendekati batas SP. Bronya sangat khawatir.', '艦長、今月の遅刻回数は警告書の基準に近づいています。ブローニャはとても心配です。')},
  'work_sp_absent': {'neutral': ('Captain, ketidakhadiran bulan ini sudah sampai batas SP. Tolong jangan sampai kena.', '艦長、今月の欠勤は警告書の基準に達しています。どうか、もらわないでください。')},
  'work_in_done': {'neutral': ('Absen terkonfirmasi. Misi pagi selesai, Captain.', '打刻を確認しました。朝の任務完了です、艦長。')},
  'work_out_done': {'neutral': ('Absen pulang terkonfirmasi. Selamat beristirahat, Captain.', '退勤の打刻を確認しました。ゆっくり休んでください、艦長。')},
};
