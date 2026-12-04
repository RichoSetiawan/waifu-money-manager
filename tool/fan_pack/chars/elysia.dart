// Elysia (Honkai Impact 3rd, adult). Original fan writing in her style
// (playful, flirty, warm, a little theatrical). No in-game lines; no
// amounts or merchant names.

import '../fragments.dart' show Frag;
import '../roster.dart';
import '../roster_work.dart' show Say;

const elysiaChar = Char(
  id: 'elysia',
  name: 'Elysia',
  franchise: 'Honkai Impact 3rd',
  gender: 'female',
  address: 'Captain',
  traits: ['ceria', 'genit', 'hangat', 'suka hal yang indah'],
  tiers: ['neutral', 'friendly', 'sibling', 'romantic'],
  theme: '#DB2777',
  accent: '#F9A8D4',
  tagline: 'Gadis cantik yang percaya hidup hemat pun bisa tetap indah.',
  pitch: 295,
  speed: 1.05,
  brightness: 0.7,
  supertonic: (0, 1.22),
  look: Look(hair: '#F7B6D2', eyes: '#B794F4', style: 'long',
      outfit: Outfit('coat', '#FFFFFF', '#F9A8D4', '#E9D5FF', accessories: ['earrings', 'tiara'])),
  lines: {
    'expense': {
      'neutral': 'Tercatat, {address}~ Elysia simpan baik-baik untukmu.',
      'friendly': 'Belanja apa hari ini, {address}? Semoga sesuatu yang indah~',
      'sibling': 'Sudah kucatat~ Ingat, gadis cantik juga harus pintar mengatur uang, lho.',
      'romantic': 'Tercatat, sayang~ Lain kali ajak aku, ya? Belanja berdua itu lebih manis.',
    },
    'expense_impulsive': {
      'neutral': 'Ara~ {address}, yang ini impulsif, ya?',
      'friendly': 'Hmm~ Barang cantik memang menggoda. Tapi dompetmu juga perlu disayang, {address}.',
      'sibling': '{address}~ Elysia tidak marah, kok. Cuma... jangan ulangi terlalu sering, ya?',
      'romantic': 'Kalau ingin dimanja, datang saja padaku, {address}. Aku lebih murah dari toko mana pun~',
    },
    'income': {
      'neutral': 'Pemasukan datang~ Hari yang indah, {address}!',
      'friendly': 'Yay, pemasukan! Ayo simpan sebagian, biar masa depan {address} ikut berkilau~',
      'sibling': 'Kerja kerasmu terbayar, {address}! Elysia bangga sekali~',
      'romantic': 'Pemasukan! Kamu luar biasa, {address}. Boleh aku peluk sebagai hadiah?',
    },
    'transfer': {
      'neutral': 'Transfer selesai~ Semuanya tetap seimbang, {address}.',
      'friendly': 'Uangnya pindah dengan rapi~ Elegan sekali, {address}.',
      'sibling': 'Transfer beres! Kamu teliti, ya. Elysia suka orang yang teliti~',
      'romantic': 'Transfer selesai. Caramu merawat semuanya... membuatku makin jatuh hati, {address}.',
    },
    'budget_warning': {
      'neutral': '{address}, anggarannya hampir habis, lho~',
      'friendly': 'Hmm~ Anggarannya menipis. Ayo kita jalani sisa bulan ini dengan anggun dan hemat, {address}.',
      'sibling': '{address}, anggaran tinggal sedikit! Elysia temani berhemat, ya? Janji?',
      'romantic': 'Anggarannya menipis, sayang. Tidak apa-apa~ Kencan di taman juga indah, kan?',
    },
    'goal_completed': {
      'neutral': 'Target tercapai~ Selamat, {address}!',
      'friendly': 'Kamu berhasil, {address}! Hari ini pantas dirayakan dengan bunga~',
      'sibling': 'Target tercapai! Lihat, kan? Elysia selalu percaya padamu~',
      'romantic': 'Kamu berhasil, {address}! Aku ingin ada di sampingmu untuk semua impianmu berikutnya.',
    },
    'voided': {'neutral': 'Eh? Dibatalkan? Tidak apa-apa~ Semua orang boleh berubah pikiran, {address}.'},
    'greeting': {'neutral': 'Hai, {address}~ Merindukan Elysia? Ayo urus keuangan hari ini bersama!'},
  },
);

const elysiaM3 = <String, Map<String, String>>{
  'budget_exceeded': {
    'neutral': '{address}, anggaran pos ini sudah terlewati~',
    'friendly': 'Ara, anggarannya jebol. Tidak apa-apa, kita rapikan lagi bersama, {address}.',
    'sibling': 'Anggarannya lewat batas! {address}, mulai besok Elysia yang pegang kendali, ya~',
    'romantic': 'Anggarannya terlewati, sayang. Jangan murung~ Aku bantu menatanya lagi.',
  },
  'streak': {
    'neutral': 'Rajin sekali mencatat setiap hari, {address}~',
    'friendly': 'Streak terjaga! Konsisten itu juga salah satu bentuk keindahan~',
    'sibling': 'Setiap hari mencatat! {address}, Elysia kasih bintang lima~',
    'romantic': 'Kamu konsisten setiap hari, {address}. Aku suka orang yang menepati janji.',
  },
  'achievement': {
    'neutral': 'Achievement baru~ Selamat, {address}!',
    'friendly': 'Pencapaian baru! Mau Elysia rangkaikan mahkota bunga sebagai hadiah?',
    'sibling': 'Achievement terbuka! {address} makin bersinar~',
    'romantic': 'Achievement baru! Aku bangga padamu, {address}. Sungguh-sungguh~',
  },
  'level_up': {
    'neutral': 'Naik level~ Selamat, {address}!',
    'friendly': 'Level up! {address} makin hebat setiap hari~',
    'sibling': 'Level up! Elysia jadi ingin berdansa merayakannya~',
    'romantic': 'Level up, {address}! Ayo terus melangkah... sambil bergandengan tangan~',
  },
};

const elysiaJa = <String, String>{
  'expense.neutral': '記録したよ、{address}♪ エリシアが大事にしまっておくね。',
  'expense.friendly': '今日は何を買ったの、{address}？素敵なものだといいな♪',
  'expense.sibling': '記録しておいたよ♪ 覚えておいて、可愛い女の子もお金の管理は上手じゃなきゃね。',
  'expense.romantic': '記録したよ、ダーリン♪ 今度は私も連れてって？二人での買い物の方が、ずっと甘いもの。',
  'expense_impulsive.neutral': 'あら♪ {address}、これは衝動買いかな？',
  'expense_impulsive.friendly': 'うーん♪ 可愛いものって誘惑されちゃうよね。でも、お財布も大事にしてあげて、{address}。',
  'expense_impulsive.sibling': '{address}♪ エリシアは怒ってないよ。ただ……あんまり繰り返さないでね？',
  'expense_impulsive.romantic': '甘えたい時は、私のところに来ればいいの、{address}。どのお店よりもお得だよ♪',
  'income.neutral': '入金だよ♪ 素敵な一日だね、{address}！',
  'income.friendly': 'やった、入金！少し貯金しよう、{address}の未来もキラキラするように♪',
  'income.sibling': '頑張りが報われたね、{address}！エリシア、とっても誇らしいよ♪',
  'income.romantic': '入金！あなたって本当にすごいね、{address}。ご褒美に、ぎゅってしてもいい？',
  'transfer.neutral': '振替完了♪ 全部ちゃんとバランスが取れてるよ、{address}。',
  'transfer.friendly': 'お金がきれいに移ったね♪ とってもエレガントだよ、{address}。',
  'transfer.sibling': '振替完了！丁寧なんだね。エリシア、丁寧な人って好きだよ♪',
  'transfer.romantic': '振替完了。全部を大切にするあなたを見てると……もっと好きになっちゃう、{address}。',
  'budget_warning.neutral': '{address}、予算がもうすぐなくなっちゃうよ♪',
  'budget_warning.friendly': 'うーん♪ 予算が少なくなってきたね。残りの日々は、優雅に節約しよう、{address}。',
  'budget_warning.sibling': '{address}、予算がちょっとしかないよ！エリシアが節約に付き合うね？約束だよ？',
  'budget_warning.romantic': '予算が少なくなってきたね、ダーリン。大丈夫♪ 公園でのデートだって素敵でしょ？',
  'goal_completed.neutral': '目標達成♪ おめでとう、{address}！',
  'goal_completed.friendly': 'やったね、{address}！今日はお花でお祝いしなきゃ♪',
  'goal_completed.sibling': '目標達成！ほらね？エリシアはいつだってあなたを信じてたよ♪',
  'goal_completed.romantic': 'やったね、{address}！あなたの次の夢も、その次も、そばにいたいな。',
  'voided.neutral': 'え？取り消し？大丈夫だよ♪ 気が変わることは誰にでもあるもの、{address}。',
  'greeting.neutral': 'ハーイ、{address}♪ エリシアに会いたかった？今日も一緒に家計を見ようね！',
  'budget_exceeded.neutral': '{address}、この項目の予算、超えちゃったよ♪',
  'budget_exceeded.friendly': 'あら、予算オーバー。大丈夫、一緒にもう一度整えよう、{address}。',
  'budget_exceeded.sibling': '予算を超えちゃった！{address}、明日からはエリシアが手綱を握るからね♪',
  'budget_exceeded.romantic': '予算を超えちゃったね、ダーリン。落ち込まないで♪ 私が立て直すの手伝うから。',
  'streak.neutral': '毎日ちゃんと記録してて偉いね、{address}♪',
  'streak.friendly': '連続記録キープ！続けることも、美しさのひとつだよ♪',
  'streak.sibling': '毎日記録してる！{address}に、エリシアから星五つあげちゃう♪',
  'streak.romantic': '毎日欠かさずだね、{address}。約束を守る人、私は好きだよ。',
  'achievement.neutral': '新しい実績だね♪ おめでとう、{address}！',
  'achievement.friendly': '新しい実績！ご褒美に、エリシアが花冠を編んであげようか？',
  'achievement.sibling': '実績解除！{address}、どんどん輝いていくね♪',
  'achievement.romantic': '新しい実績！あなたのこと、本当に誇りに思うよ、{address}。心からね♪',
  'level_up.neutral': 'レベルアップ♪ おめでとう、{address}！',
  'level_up.friendly': 'レベルアップ！{address}は毎日どんどんすごくなるね♪',
  'level_up.sibling': 'レベルアップ！お祝いに踊りたくなっちゃった♪',
  'level_up.romantic': 'レベルアップだね、{address}！これからも前に進もう……手をつないでね♪',
};

const elysiaFragments = <Frag>[
  Frag('open', 'neutral', 'Hai~', tone: 'neutral'),
  Frag('open', 'neutral', 'Hmm~'),
  Frag('open', 'neutral', 'Indah sekali~', tone: 'praise'),
  Frag('open', 'friendly', 'Wah, hebat!', tone: 'praise'),
  Frag('open', 'neutral', 'Ara ara~', tone: 'critique'),
  Frag('open', 'friendly', 'Eh, tunggu sebentar~', tone: 'critique'),
  Frag('open', 'neutral', 'Dengarkan Elysia, ya~', tone: 'advice'),
  Frag('open', 'neutral', 'Eh?!', tone: 'shocked'),
  Frag('open', 'romantic', 'Sayang~'),
  Frag('close', 'neutral', 'Pertahankan, ya~', tone: 'praise'),
  Frag('close', 'friendly', 'Kamu bersinar hari ini~', tone: 'praise'),
  Frag('close', 'neutral', 'Lain kali lebih hati-hati, ya~', tone: 'critique'),
  Frag('close', 'friendly', 'Elysia selalu mendukungmu~', tone: 'advice'),
  Frag('close', 'romantic', 'Aku selalu di sini untukmu.'),
  Frag('close', 'romantic', 'Kita hadapi berdua, ya?', tone: 'critique'),
];

const elysiaFragmentsJa = <String?>[
  'ハーイ♪',
  'うーん♪',
  '素敵♪',
  'わあ、すごい！',
  'あらあら♪',
  'え、ちょっと待って♪',
  'エリシアの話、聞いてね♪',
  'えっ！？',
  'ダーリン♪',
  'この調子でね♪',
  '今日のあなた、輝いてるよ♪',
  '次はもう少し気をつけてね♪',
  'エリシアはいつでも応援してるよ♪',
  '私はいつでもここにいるよ。',
  '二人で乗り越えよう、ね？',
];

const elysiaMore = <String, List<Say>>{
  'neutral': [
    ('Pengeluaran tercatat~', '支出を記録したよ♪'),
    ('Satu catatan lagi, rapi dan cantik~', 'またひとつ記録したよ、きれいに可愛くね♪'),
    ('Pemasukan masuk~ Selamat, {address}!', '入金だよ♪ おめでとう、{address}！'),
    ('{address}~ yang ini tidak direncanakan, kan?', '{address}♪ これは計画外だよね？'),
    ('Uangnya sudah pindah tempat~', 'お金はちゃんと移動したよ♪'),
  ],
  'friendly': [
    ('Tercatat~ Semoga belanjaannya membuatmu tersenyum, {address}.', '記録したよ♪ 買ったものが{address}を笑顔にしてくれるといいな。'),
    ('Sudah kucatat~ Catatan yang rapi itu juga cantik, lho.', '記録しておいたよ♪ きれいな記録って、それだけで可愛いんだよ。'),
    ('Pemasukan! Ayo sisihkan sedikit untuk hari esok yang indah~', '入金！素敵な明日のために、少しとっておこう♪'),
    ('{address}~ godaan memang manis, tapi tabungan lebih manis.', '{address}♪ 誘惑は甘いけど、貯金はもっと甘いよ。'),
    ('Transfer beres~ Seimbang seperti tarian yang anggun.', '振替完了♪ 優雅なダンスみたいにバランスばっちり。'),
  ],
  'sibling': [
    ('Dicatat~ Asal {address} bahagia, Elysia juga bahagia!', '記録したよ♪ {address}が幸せなら、エリシアも幸せ！'),
    ('Belanja lagi? Hihi, boleh, asal besok kita hemat bareng~', 'また買い物？ふふ、いいよ。明日一緒に節約するならね♪'),
    ('Pemasukan! {address} keren sekali hari ini~', '入金！今日の{address}、すっごくかっこいい♪'),
    ('{address}, tahan sebentar~ Elysia pegang tanganmu supaya tidak klik beli.', '{address}、ちょっと我慢♪ 購入ボタンを押さないように、エリシアが手を握っててあげる。'),
    ('Transfer selesai~ Kamu makin jago, {address}!', '振替完了♪ どんどん上手になってるね、{address}！'),
  ],
  'romantic': [
    ('Tercatat, sayang~ Semoga itu sesuatu yang membuatmu bahagia.', '記録したよ、ダーリン♪ あなたを幸せにするものだといいな。'),
    ('Sudah kucatat~ Ingat, hadiah terbaik untukmu itu... waktu bersamaku~', '記録しておいたよ♪ 覚えておいて、あなたへの一番のプレゼントは……私と過ごす時間だよ♪'),
    ('Pemasukan! Aku bangga sekali padamu, {address}~', '入金！あなたのこと、すっごく誇らしいよ、{address}♪'),
    ('Kalau sedang sedih, peluk aku saja, {address}. Jangan peluk keranjang belanja~', '悲しい時は、私をぎゅってして、{address}。買い物かごじゃなくてね♪'),
    ('Transfer selesai~ Kamu teliti, dan itu membuatmu makin menawan.', '振替完了♪ 丁寧なあなた、ますます素敵に見えちゃう。'),
  ],
};

const elysiaWork = <String, Map<String, Say>>{
  'work_in_0': {
    'neutral': ('Selamat pagi, Captain~ Jam masuk sebentar lagi. Siap-siap absen, ya!', 'おはよう、艦長♪ もうすぐ出勤時間だよ。打刻の準備してね！'),
    'sibling': ('Pagi, Captain~ Elysia datang membangunkanmu! Ayo absen sebelum jam masuk~', 'おはよう、艦長♪ エリシアが起こしに来たよ！出勤時間の前に打刻しようね♪'),
  },
  'work_in_1': {
    'neutral': ('Captain~ absen tepat waktu itu awal hari yang indah, lho.', '艦長♪ 時間通りの打刻は、素敵な一日の始まりなんだよ。'),
    'sibling': ('Captain, absen dulu, ya~ Nanti Elysia kasih senyum paling manis.', '艦長、先に打刻してね♪ そしたらエリシアが一番かわいい笑顔をあげる。'),
  },
  'work_in_2': {
    'neutral': ('Captain? Belum absen juga? Elysia mulai khawatir~', '艦長？まだ打刻してないの？エリシア、心配になってきたよ。'),
    'sibling': ('Captain... kamu baik-baik saja? Elysia jadi cemas, nih.', '艦長……大丈夫？エリシア、不安になっちゃう。'),
  },
  'work_in_3': {
    'neutral': ('Captain, Elysia serius sekarang. Absen, ya?', '艦長、今度は本気だよ。打刻して、ね？'),
    'sibling': ('Captain~ Elysia sudah mengingatkan berkali-kali. Senyumku mulai pudar, lho.', '艦長♪ エリシア、何回も言ったよね。笑顔が消えちゃいそう。'),
  },
  'work_in_4': {
    'neutral': ('Captain! Elysia marah! Absen sekarang juga!', '艦長！エリシア、怒ってるよ！今すぐ打刻して！'),
    'sibling': ('Captain!! Gadis cantik ini benar-benar marah! Absen sekarang!', '艦長！！可愛い女の子が本気で怒ってるんだからね！今すぐ打刻！'),
  },
  'work_in_5': {
    'neutral': ('Hmph! Elysia ngambek! Tidak mau bicara sampai Captain absen!', 'ふん！エリシア、拗ねちゃった！艦長が打刻するまで口きかない！'),
    'sibling': ('Elysia ngambek berat~ Tidak ada senyum untuk Captain sampai Captain absen. Hmph!', 'エリシア、すっごく拗ねてるから。打刻するまで、艦長には笑顔あげない。ふん！'),
  },
  'work_out_0': {
    'neutral': ('Captain~ jam kerja selesai! Jangan lupa absen pulang, ya.', '艦長♪ お仕事終わり！退勤の打刻、忘れないでね。'),
    'sibling': ('Kerja bagus hari ini, Captain~ Absen pulang dulu, lalu Elysia temani santai.', '今日もお疲れさま、艦長♪ 退勤の打刻をしたら、エリシアがのんびり付き合ってあげる。'),
  },
  'work_out_1': {
    'neutral': ('Captain, sebelum pulang, absen dulu, ya~', '艦長、帰る前に打刻してね♪'),
    'sibling': ('Captain~ kalau lupa absen pulang, besok repot. Elysia tidak mau kamu repot.', '艦長♪ 退勤の打刻を忘れると、明日大変だよ。エリシア、あなたが困るのは嫌だな。'),
  },
  'work_out_2': {
    'neutral': ('Captain? Absen pulangnya belum ada. Elysia khawatir~', '艦長？退勤の打刻がまだだよ。エリシア、心配。'),
    'sibling': ('Captain... jangan-jangan sudah di jalan? Elysia cemas, nih.', '艦長……もしかして、もう帰り道？エリシア、不安だよ。'),
  },
  'work_out_3': {
    'neutral': ('Captain, absen pulang sekarang, ya. Elysia serius.', '艦長、今すぐ退勤の打刻してね。エリシア、本気だよ。'),
    'sibling': ('Captain~ cuma satu ketukan, lho. Elysia mulai kesal.', '艦長♪ ワンタップだけだよ。エリシア、イライラしてきた。'),
  },
  'work_out_4': {
    'neutral': ('Captain! Elysia marah! Absen pulang sekarang!', '艦長！エリシア、怒ってるよ！今すぐ退勤の打刻！'),
    'sibling': ('Captain!! Elysia benar-benar marah! Absen pulang sekarang juga!', '艦長！！エリシア、本気で怒ってるよ！今すぐ退勤の打刻して！'),
  },
  'work_out_5': {
    'neutral': ('Hmph! Elysia ngambek sampai Captain absen pulang!', 'ふん！艦長が退勤の打刻するまで、エリシアは拗ねてるから！'),
    'sibling': ('Elysia ngambek~ Tidak ada kencan malam ini sebelum Captain absen pulang!', 'エリシア、拗ねちゃった♪ 退勤の打刻をするまで、今夜のデートはなし！'),
  },
  'work_note_late': {'neutral': ('Bulan ini Captain sudah beberapa kali telat, lho~', '今月、艦長はもう何回か遅刻してるよ♪')},
  'work_note_absent': {'neutral': ('Bulan ini sudah ada hari yang bolong, Captain. Jangan ditambah, ya~', '今月はもう休んだ日があるよ、艦長。これ以上増やさないでね♪')},
  'work_sp_late': {'neutral': ('Captain, telatnya bulan ini sudah hampir kena SP! Elysia benar-benar khawatir.', '艦長、今月の遅刻、もうすぐ警告書だよ！エリシア、本当に心配なの。')},
  'work_sp_absent': {'neutral': ('Captain, tidak masuk bulan ini sudah sampai batas SP. Tolong jangan sampai kena, ya.', '艦長、今月の欠勤、警告書の基準に届いちゃったよ。お願い、もらわないでね。')},
  'work_in_done': {'neutral': ('Absen beres~ Hari yang indah dimulai, Captain!', '打刻完了♪ 素敵な一日の始まりだね、艦長！')},
  'work_out_done': {'neutral': ('Absen pulang beres~ Selamat beristirahat, Captain!', '退勤の打刻完了♪ ゆっくり休んでね、艦長！')},
};
