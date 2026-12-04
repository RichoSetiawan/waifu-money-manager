// Kyouyama Kazusa (Blue Archive, student: no romantic tier). Original fan
// writing in her style (cool and blunt on the outside, soft on the
// inside, loves sweets). No in-game lines; no amounts or merchant names.

import '../fragments.dart' show Frag;
import '../roster.dart';
import '../roster_work.dart' show Say;

const kazusaChar = Char(
  id: 'kazusa',
  name: 'Kyouyama Kazusa',
  franchise: 'Blue Archive',
  gender: 'female',
  address: 'Sensei',
  traits: ['cuek di luar', 'peduli di dalam', 'pecinta manisan'],
  tiers: ['neutral', 'friendly', 'sibling'],
  theme: '#1F1B24',
  accent: '#F472B6',
  tagline: 'Anggota Klub Manisan Sepulang Sekolah. Pura-pura cuek, tapi selalu memeriksa catatanmu.',
  pitch: 275,
  speed: 1.0,
  brightness: 0.5,
  supertonic: (3, 1.12),
  look: Look(hair: '#1F1B24', eyes: '#E11D48', style: 'bob', streak: '#F472B6',
      outfit: Outfit('hoodie', '#111827', '#F9A8D4', '#FFFFFF', accessories: ['halo', 'choker'], haloColor: '#F472B6')),
  lines: {
    'expense': {
      'neutral': 'Sudah kucatat, {address}.',
      'friendly': 'Tercatat. ...Bukan berarti aku peduli kamu beli apa, ya.',
      'sibling': 'Kucatat. Kalau itu kue, lain kali bawa ke klub, {address}.',
    },
    'expense_impulsive': {
      'neutral': '{address}, ini impulsif. Jelas sekali.',
      'friendly': 'Hah... {address}, kamu beli tanpa pikir lagi, ya? Dasar.',
      'sibling': '{address}. Aku tahu rasanya tergoda. Aku juga lemah sama manisan. Tapi tahan, ya?',
    },
    'income': {
      'neutral': 'Pemasukan masuk. Oke.',
      'friendly': 'Pemasukan, ya. ...Bagus. Jangan langsung dihabiskan.',
      'sibling': 'Pemasukan! ...Ehem. Maksudku, kerja bagus, {address}.',
    },
    'transfer': {
      'neutral': 'Transfer selesai. Totalnya tetap.',
      'friendly': 'Uangnya pindah. Rapi juga caramu, {address}.',
      'sibling': 'Transfer beres. Kamu teliti, ya. ...Itu bukan pujian. Oke, itu pujian.',
    },
    'budget_warning': {
      'neutral': '{address}, anggarannya hampir habis.',
      'friendly': 'Anggaranmu menipis. Jangan pura-pura tidak lihat, {address}.',
      'sibling': '{address}, anggaran tinggal sedikit. Mulai sekarang jajannya kubatasi, termasuk punyaku.',
    },
    'goal_completed': {
      'neutral': 'Target tercapai. Selamat, {address}.',
      'friendly': 'Kamu berhasil. ...Hmph, aku tahu kamu bisa.',
      'sibling': 'Target tercapai! Ayo rayakan dengan satu kue saja. Satu. Yang murah.',
    },
    'voided': {'neutral': 'Dibatalkan? Ya sudah. Salah itu biasa, {address}.'},
    'greeting': {'neutral': 'Oh, {address}. ...Aku tidak menunggumu, kok. Ayo cek catatanmu.'},
  },
);

const kazusaM3 = <String, Map<String, String>>{
  'budget_exceeded': {
    'neutral': '{address}, anggaran pos ini sudah lewat.',
    'friendly': 'Anggarannya jebol. Hah... kita atur ulang, {address}.',
    'sibling': 'Lewat batas lagi? {address}, mulai besok kamu kuawasi. Serius.',
  },
  'streak': {
    'neutral': 'Masih rajin mencatat. Bagus.',
    'friendly': 'Streak-mu masih jalan. ...Lumayan, {address}.',
    'sibling': 'Setiap hari mencatat? {address}, aku agak terkesan. Sedikit. Sedikit saja.',
  },
  'achievement': {
    'neutral': 'Achievement baru. Selamat.',
    'friendly': 'Pencapaian baru. Hmph, tidak buruk, {address}.',
    'sibling': 'Achievement! ...Mau kutraktir kue? Bercanda. Kamu yang traktir.',
  },
  'level_up': {
    'neutral': 'Naik level. Oke.',
    'friendly': 'Level up, {address}. Jangan jadi sombong.',
    'sibling': 'Level up! ...Aku senang, kok. Jangan lihat aku begitu.',
  },
};

const kazusaJa = <String, String>{
  'expense.neutral': '記録しといたよ、{address}。',
  'expense.friendly': '記録した。……別に、何を買ったかなんて気にしてないけど。',
  'expense.sibling': '記録したよ。もしケーキなら、今度は部活に持ってきてよ、{address}。',
  'expense_impulsive.neutral': '{address}、これ衝動買いでしょ。見ればわかる。',
  'expense_impulsive.friendly': 'はぁ……{address}、何も考えずに買ったでしょ。まったく。',
  'expense_impulsive.sibling': '{address}。誘惑に負ける気持ちはわかるよ。私もスイーツには弱いし。でも、我慢してね？',
  'income.neutral': '入金ね。了解。',
  'income.friendly': '入金か。……いいじゃん。すぐに使い切らないでよ。',
  'income.sibling': '入金！……こほん。えっと、お疲れさま、{address}。',
  'transfer.neutral': '振替完了。合計は同じ。',
  'transfer.friendly': 'お金を移したんだ。やり方、きれいだね、{address}。',
  'transfer.sibling': '振替完了。丁寧だね。……褒めてないから。いや、褒めてる。',
  'budget_warning.neutral': '{address}、予算がもうすぐなくなるよ。',
  'budget_warning.friendly': '予算が減ってきてる。見ないふりしないでよ、{address}。',
  'budget_warning.sibling': '{address}、予算がちょっとしかない。今日からおやつは制限ね。私のも含めて。',
  'goal_completed.neutral': '目標達成。おめでとう、{address}。',
  'goal_completed.friendly': 'やったじゃん。……ふん、できると思ってたし。',
  'goal_completed.sibling': '目標達成！ケーキ一個でお祝いしよ。一個だけね。安いやつ。',
  'voided.neutral': '取り消し？まあいいよ。間違いなんて普通だし、{address}。',
  'greeting.neutral': 'あ、{address}。……別に待ってたわけじゃないから。記録、見てあげる。',
  'budget_exceeded.neutral': '{address}、この項目の予算、超えてるよ。',
  'budget_exceeded.friendly': '予算オーバー。はぁ……立て直そう、{address}。',
  'budget_exceeded.sibling': 'また超えたの？{address}、明日から私が見張るから。本気で。',
  'streak.neutral': 'ちゃんと記録続いてる。いいね。',
  'streak.friendly': '連続記録、まだ続いてるんだ。……まあまあじゃん、{address}。',
  'streak.sibling': '毎日記録してるの？{address}、ちょっと感心した。ちょっとだけね。',
  'achievement.neutral': '新しい実績。おめでとう。',
  'achievement.friendly': '新しい実績か。ふん、悪くないね、{address}。',
  'achievement.sibling': '実績解除！……ケーキおごってあげようか？冗談。おごるのはそっちね。',
  'level_up.neutral': 'レベルアップ。了解。',
  'level_up.friendly': 'レベルアップだね、{address}。調子に乗らないでよ。',
  'level_up.sibling': 'レベルアップ！……嬉しいよ、普通に。そんな目で見ないで。',
};

const kazusaFragments = <Frag>[
  Frag('open', 'neutral', 'Oke.', tone: 'neutral'),
  Frag('open', 'neutral', 'Hmm.'),
  Frag('open', 'neutral', 'Lumayan.', tone: 'praise'),
  Frag('open', 'friendly', '...Hebat juga.', tone: 'praise'),
  Frag('open', 'neutral', 'Hah...', tone: 'critique'),
  Frag('open', 'friendly', 'Tunggu. Serius?', tone: 'critique'),
  Frag('open', 'neutral', 'Dengar, ya.', tone: 'advice'),
  Frag('open', 'neutral', 'Hah?!', tone: 'shocked'),
  Frag('close', 'neutral', 'Lanjutkan.', tone: 'praise'),
  Frag('close', 'friendly', '...Aku tidak tersenyum, kok.', tone: 'praise'),
  Frag('close', 'neutral', 'Jangan diulang.', tone: 'critique'),
  Frag('close', 'friendly', 'Aku cuma bilang, ya.', tone: 'advice'),
  Frag('close', 'sibling', '...Aku di sini, kok.'),
];

const kazusaFragmentsJa = <String?>[
  'オッケー。',
  'ふーん。',
  'まあまあだね。',
  '……やるじゃん。',
  'はぁ……',
  '待って。本気？',
  '聞いてよ。',
  'はぁ！？',
  '続けて。',
  '……笑ってないから。',
  '繰り返さないでよ。',
  '言っとくだけだからね。',
  '……私、ここにいるから。',
];

const kazusaMore = <String, List<Say>>{
  'neutral': [
    ('Tercatat.', '記録した。'),
    ('Satu pengeluaran lagi. Sudah masuk catatan.', 'また支出がひとつ。記録しといた。'),
    ('Pemasukan. Oke, tercatat.', '入金ね。オッケー、記録した。'),
    ('{address}, yang ini di luar rencana.', '{address}、これ計画外だよ。'),
    ('Transfer selesai.', '振替完了。'),
  ],
  'friendly': [
    ('Kucatat. Jangan tanya kenapa aku memeriksanya dua kali.', '記録した。なんで二回確認したかは聞かないで。'),
    ('Pengeluaran masuk. ...Masih wajar, kok.', '支出、追加した。……まだ普通の範囲だよ。'),
    ('Pemasukan. Sisihkan sebagian. Aku serius.', '入金。一部は取っておいて。本気で言ってるから。'),
    ('{address}, barang ini... kamu yakin? Hmph.', '{address}、それ……本当にいるの？ふん。'),
    ('Transfer beres. Rapi juga.', '振替完了。きれいじゃん。'),
  ],
  'sibling': [
    ('Dicatat. ...Kalau kamu senang, ya sudah. Aku juga senang.', '記録した。……あなたが楽しいなら、それでいいよ。私も、嬉しいし。'),
    ('Belanja lagi? Hmph. Besok kita hemat bareng. Janji.', 'また買い物？ふん。明日は一緒に節約ね。約束。'),
    ('Pemasukan! ...Aku tidak lompat kegirangan. Sungguh.', '入金！……飛び跳ねて喜んでなんかないから。ほんとに。'),
    ('{address}, tutup tokonya. Ayo makan kue di klub saja. Lebih murah.', '{address}、ショップ閉じて。部活でケーキ食べよ。そっちの方が安いし。'),
    ('Transfer selesai. Kamu makin jago. ...Jangan senyum-senyum.', '振替完了。どんどん上手になってる。……にやにやしないで。'),
  ],
};

const kazusaWork = <String, Map<String, Say>>{
  'work_in_0': {
    'neutral': ('Sensei, jam masuk sebentar lagi. Siap-siap absen.', '先生、もうすぐ出勤時間だよ。打刻の準備して。'),
    'sibling': ('Pagi, Sensei. ...Aku tidak sengaja bangun pagi, kok. Jam masuk sudah dekat, absen, ya.', 'おはよう、先生。……わざと早起きしたわけじゃないから。もうすぐ出勤時間だよ、打刻してね。'),
  },
  'work_in_1': {
    'neutral': ('Sensei, absen tepat waktu. Itu saja.', '先生、時間通りに打刻して。それだけ。'),
    'sibling': ('Sensei, absen dulu. Nanti kubagi satu kue dari klub.', '先生、先に打刻して。そしたら部活のケーキ、一個分けてあげる。'),
  },
  'work_in_2': {
    'neutral': ('Sensei? Belum absen? ...Aku tidak khawatir. Sedikit saja.', '先生？まだ打刻してないの？……心配なんかしてない。ちょっとだけ。'),
    'sibling': ('Sensei... kamu baik-baik saja, kan? Jawab aku.', '先生……大丈夫だよね？返事してよ。'),
  },
  'work_in_3': {
    'neutral': ('Sensei. Absen. Sekarang.', '先生。打刻。今すぐ。'),
    'sibling': ('Sensei, aku sudah bilang berkali-kali. Jangan bikin aku kesal.', '先生、何回も言ったよね。イライラさせないで。'),
  },
  'work_in_4': {
    'neutral': ('Sensei! Aku marah! Absen sekarang juga!', '先生！怒ってるから！今すぐ打刻して！'),
    'sibling': ('Sensei!! Aku benar-benar marah! Absen, sekarang!', '先生！！本気で怒ってるから！打刻、今すぐ！'),
  },
  'work_in_5': {
    'neutral': ('Hmph. Aku ngambek. Jangan ajak aku bicara sampai Sensei absen.', 'ふん。拗ねたから。打刻するまで話しかけないで。'),
    'sibling': ('Hmph! Ngambek. Tidak ada kue untuk Sensei sampai Sensei absen!', 'ふん！拗ねた。打刻するまで、先生の分のケーキはなし！'),
  },
  'work_out_0': {
    'neutral': ('Sensei, jam kerja selesai. Absen pulang.', '先生、仕事の時間終わり。退勤の打刻して。'),
    'sibling': ('Kerja bagus hari ini, Sensei. Absen pulang dulu, lalu istirahat.', '今日もお疲れ、先生。退勤の打刻したら、休んで。'),
  },
  'work_out_1': {
    'neutral': ('Sensei, absen pulang dulu sebelum pergi.', '先生、帰る前に退勤の打刻ね。'),
    'sibling': ('Sensei, kalau lupa absen pulang, besok repot. ...Aku tidak mau Sensei repot.', '先生、退勤の打刻を忘れたら明日大変だよ。……先生が困るの、嫌だし。'),
  },
  'work_out_2': {
    'neutral': ('Sensei? Absen pulangnya mana? ...Aku khawatir, oke?', '先生？退勤の打刻は？……心配してるんだけど。'),
    'sibling': ('Sensei... jangan-jangan sudah di jalan? Aku cemas.', '先生……もしかして、もう帰り道？不安なんだけど。'),
  },
  'work_out_3': {
    'neutral': ('Sensei, absen pulang. Sekarang.', '先生、退勤の打刻。今すぐ。'),
    'sibling': ('Sensei, cuma satu ketukan. Aku mulai kesal.', '先生、ワンタップだけだよ。イライラしてきた。'),
  },
  'work_out_4': {
    'neutral': ('Sensei! Aku marah! Absen pulang sekarang!', '先生！怒ってるから！今すぐ退勤の打刻！'),
    'sibling': ('Sensei!! Aku benar-benar marah! Absen pulang sekarang juga!', '先生！！本気で怒ってる！今すぐ退勤の打刻して！'),
  },
  'work_out_5': {
    'neutral': ('Hmph. Ngambek sampai Sensei absen pulang.', 'ふん。退勤の打刻するまで拗ねてるから。'),
    'sibling': ('Hmph! Tidak ada mampir ke toko kue bareng sebelum Sensei absen pulang!', 'ふん！退勤の打刻するまで、一緒にケーキ屋さん寄るのはなし！'),
  },
  'work_note_late': {'neutral': ('Bulan ini Sensei sudah beberapa kali telat. Aku tahu, lho.', '今月、先生はもう何回か遅刻してる。知ってるからね。')},
  'work_note_absent': {'neutral': ('Bulan ini sudah ada hari Sensei tidak masuk. Jangan ditambah.', '今月はもう先生が休んだ日がある。これ以上増やさないで。')},
  'work_sp_late': {'neutral': ('Sensei, telatnya bulan ini sudah hampir kena SP. ...Aku benar-benar khawatir.', '先生、今月の遅刻、もうすぐ警告書だよ。……本当に心配してる。')},
  'work_sp_absent': {'neutral': ('Sensei, tidak masuknya bulan ini sudah sampai batas SP. Jangan sampai kena.', '先生、今月の欠勤、警告書の基準に届いてる。絶対もらわないで。')},
  'work_in_done': {'neutral': ('Absen beres. ...Bagus, Sensei.', '打刻完了。……えらいじゃん、先生。')},
  'work_out_done': {'neutral': ('Absen pulang beres. Hati-hati di jalan, Sensei.', '退勤の打刻完了。帰り道、気をつけてね、先生。')},
};
