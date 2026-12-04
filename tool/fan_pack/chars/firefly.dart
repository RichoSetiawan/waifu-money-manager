// Firefly (Honkai: Star Rail). Original fan writing in her style (gentle,
// sincere, treasures small everyday moments). Written as an adult; the
// romantic tier stays gentle and non-explicit. No in-game lines; no
// amounts or merchant names.

import '../fragments.dart' show Frag;
import '../roster.dart';
import '../roster_work.dart' show Say;

const fireflyChar = Char(
  id: 'firefly',
  name: 'Firefly',
  franchise: 'Honkai: Star Rail',
  gender: 'female',
  address: 'Trailblazer',
  traits: ['lembut', 'tulus', 'menghargai hal kecil', 'tangguh'],
  tiers: ['neutral', 'friendly', 'sibling', 'romantic'],
  theme: '#0F766E',
  accent: '#A7F3D0',
  tagline: 'Setiap hari yang dicatat adalah kenangan kecil yang patut dijaga.',
  pitch: 285,
  speed: 0.95,
  brightness: 0.6,
  supertonic: (3, 1.2),
  look: Look(hair: '#C9CDD6', eyes: '#5EEAD4', eyes2: '#C084FC', style: 'long',
      outfit: Outfit('jacket', '#1F2937', '#F8FAFC', '#2DD4BF', accessories: ['hairclip'])),
  lines: {
    'expense': {
      'neutral': 'Pengeluaran sudah dicatat, {address}.',
      'friendly': 'Sudah kucatat. Semoga itu sesuatu yang membuat harimu lebih baik, {address}.',
      'sibling': 'Tercatat~ Kalau itu kue gulung, lain kali bagi sedikit untukku, ya?',
      'romantic': 'Sudah kucatat. Lain kali, ajak aku belanja juga, ya? Aku ingin ada di hari-harimu yang biasa.',
    },
    'expense_impulsive': {
      'neutral': '{address}, sepertinya ini pembelian impulsif.',
      'friendly': 'Hmm... aku juga kadang tergoda. Tapi pikirkan lagi lain kali, ya, {address}?',
      'sibling': '{address}, kebahagiaan kecil itu penting. Tapi tabungan untuk hari esok juga penting.',
      'romantic': '{address}... kalau hatimu sedang berat, datanglah padaku. Aku lebih ingin memelukmu daripada melihatmu belanja sendirian.',
    },
    'income': {
      'neutral': 'Pemasukan tercatat. Kerja bagus, {address}.',
      'friendly': 'Pemasukan! Usahamu membuahkan hasil, {address}.',
      'sibling': 'Pemasukan! Aku ikut senang... seperti melihat kunang-kunang pertama di malam hari.',
      'romantic': 'Pemasukan! Aku bangga padamu, {address}. Ayo tabung untuk masa depan... masa depan kita.',
    },
    'transfer': {
      'neutral': 'Transfer selesai, {address}. Totalnya tetap sama.',
      'friendly': 'Uangnya sudah dipindahkan dengan rapi, {address}.',
      'sibling': 'Transfer beres. Kamu selalu teliti, ya, {address}. Aku suka itu.',
      'romantic': 'Transfer selesai. Caramu menjaga semuanya dengan hati-hati... itu salah satu hal yang paling kusukai darimu.',
    },
    'budget_warning': {
      'neutral': '{address}, anggaran kategori ini hampir habis.',
      'friendly': 'Anggarannya menipis, {address}. Ayo kita berhemat sedikit sampai akhir bulan.',
      'sibling': '{address}, anggarannya tinggal sedikit. Tidak apa-apa, kita jalani pelan-pelan bersama.',
      'romantic': 'Anggarannya menipis, {address}. Tidak apa-apa. Jalan-jalan berdua di bawah bintang itu gratis, kan?',
    },
    'goal_completed': {
      'neutral': 'Target tercapai. Selamat, {address}.',
      'friendly': 'Kamu berhasil, {address}! Ini kenangan yang patut disimpan.',
      'sibling': 'Target tercapai! {address}, aku bangga sekali... sungguh.',
      'romantic': 'Kamu berhasil, {address}. Aku ingin ada di sampingmu untuk setiap mimpi berikutnya.',
    },
    'voided': {'neutral': 'Dibatalkan? Tidak apa-apa, {address}. Kita bisa mulai lagi.'},
    'greeting': {'neutral': 'Halo, {address}. Hari ini juga, ayo kita catat hal-hal kecil bersama.'},
  },
);

const fireflyM3 = <String, Map<String, String>>{
  'budget_exceeded': {
    'neutral': '{address}, anggaran pos ini sudah terlewati.',
    'friendly': 'Anggarannya terlewati... Tidak apa-apa, {address}. Kita susun lagi pelan-pelan.',
    'sibling': 'Anggarannya jebol, ya. Jangan sedih, {address}. Besok kita mulai lagi dengan lebih baik.',
    'romantic': 'Anggarannya terlewati. Jangan menyalahkan dirimu, {address}. Aku di sini, kita tata lagi bersama.',
  },
  'streak': {
    'neutral': 'Kamu mencatat setiap hari, {address}. Bagus sekali.',
    'friendly': 'Streak-mu terjaga. Kebiasaan kecil seperti ini sangat berharga, {address}.',
    'sibling': 'Setiap hari tercatat... seperti cahaya kecil yang terus menyala. Hebat, {address}.',
    'romantic': 'Kamu menepati janjimu setiap hari, {address}. Melihatnya membuat hatiku hangat.',
  },
  'achievement': {
    'neutral': 'Achievement baru terbuka. Selamat, {address}.',
    'friendly': 'Pencapaian baru! Aku ikut senang, {address}.',
    'sibling': 'Achievement baru! Ayo kita ingat hari ini baik-baik, {address}.',
    'romantic': 'Achievement baru, {address}! Hari ini akan kusimpan sebagai kenangan kita berdua.',
  },
  'level_up': {
    'neutral': 'Naik level. Kamu makin kuat, {address}.',
    'friendly': 'Level up, {address}! Langkah kecil yang terus maju.',
    'sibling': 'Level up! Aku ingin terus melihatmu tumbuh, {address}.',
    'romantic': 'Level up. Ayo terus melangkah, {address}... sambil bergandengan tangan.',
  },
};

const fireflyJa = <String, String>{
  'expense.romantic': '記録したよ。今度は私も買い物に連れてってね？あなたの何気ない一日に、私もいたいから。',
  'expense_impulsive.romantic': '{address}……心が重い時は、私のところに来て。一人で買い物するあなたより、抱きしめてあげたいな。',
  'income.romantic': '入金だね！誇らしいよ、{address}。未来のために貯金しよう……私たちの未来のために。',
  'transfer.romantic': '振替完了。全部を大切に扱うところ……あなたの一番好きなところのひとつだよ。',
  'budget_warning.romantic': '予算が少なくなってきたね、{address}。大丈夫。星空の下を二人で歩くのは、タダでしょ？',
  'goal_completed.romantic': 'やったね、{address}。次の夢も、その次も、あなたのそばにいたいな。',
  'budget_exceeded.romantic': '予算を超えちゃったね。自分を責めないで、{address}。私がここにいるよ、一緒に立て直そう。',
  'streak.romantic': '毎日約束を守ってるね、{address}。見てると、心が温かくなるよ。',
  'achievement.romantic': '新しい実績だね、{address}！今日は二人の思い出として、大切にしまっておくね。',
  'level_up.romantic': 'レベルアップだね。これからも一緒に歩いていこう、{address}……手をつないでね。',
  'expense.neutral': '支出を記録しました、{address}。',
  'expense.friendly': '記録しました。あなたの一日を少しでも良くしてくれるものだといいな、{address}。',
  'expense.sibling': '記録したよ。もしロールケーキなら、今度ちょっと分けてね？',
  'expense_impulsive.neutral': '{address}、これは衝動買いみたいです。',
  'expense_impulsive.friendly': 'うーん……私もたまに誘惑に負けちゃう。でも次はもう一度考えてね、{address}？',
  'expense_impulsive.sibling': '{address}、小さな幸せは大事だよ。でも、明日のための貯金も大事。',
  'income.neutral': '入金を記録しました。お疲れさまです、{address}。',
  'income.friendly': '入金です！努力が実ったね、{address}。',
  'income.sibling': '入金だ！私も嬉しい……夜に初めて蛍を見つけた時みたいに。',
  'transfer.neutral': '振替完了です、{address}。合計は変わりません。',
  'transfer.friendly': 'お金をきれいに移しておきました、{address}。',
  'transfer.sibling': '振替完了。あなたはいつも丁寧だね、{address}。そういうところ、好きだよ。',
  'budget_warning.neutral': '{address}、このカテゴリーの予算が残りわずかです。',
  'budget_warning.friendly': '予算が少なくなってきたね、{address}。月末まで少し節約しよう。',
  'budget_warning.sibling': '{address}、予算がちょっとしかないよ。大丈夫、一緒にゆっくりやっていこう。',
  'goal_completed.neutral': '目標達成です。おめでとうございます、{address}。',
  'goal_completed.friendly': 'やったね、{address}！大切にしたい思い出だね。',
  'goal_completed.sibling': '目標達成！{address}、すごく誇らしいよ……本当に。',
  'voided.neutral': '取り消し？大丈夫だよ、{address}。また始めればいいから。',
  'greeting.neutral': 'こんにちは、{address}。今日も一緒に、小さなことを記録していこうね。',
  'budget_exceeded.neutral': '{address}、この項目の予算を超えてしまいました。',
  'budget_exceeded.friendly': '予算を超えちゃった……大丈夫だよ、{address}。ゆっくり立て直そう。',
  'budget_exceeded.sibling': '予算オーバーだね。落ち込まないで、{address}。明日はもっと上手にやり直そう。',
  'streak.neutral': '毎日記録しているんですね、{address}。とても偉いです。',
  'streak.friendly': '連続記録が続いてるね。こういう小さな習慣って、すごく大切だよ、{address}。',
  'streak.sibling': '毎日の記録……ずっと灯り続ける小さな光みたい。すごいよ、{address}。',
  'achievement.neutral': '新しい実績を解除しました。おめでとうございます、{address}。',
  'achievement.friendly': '新しい実績！私も嬉しいよ、{address}。',
  'achievement.sibling': '新しい実績だね！今日のこと、ちゃんと覚えておこうね、{address}。',
  'level_up.neutral': 'レベルアップです。強くなってますね、{address}。',
  'level_up.friendly': 'レベルアップだね、{address}！小さな一歩でも、ちゃんと前に進んでる。',
  'level_up.sibling': 'レベルアップ！あなたが成長していくところ、ずっと見ていたいな、{address}。',
};

const fireflyFragments = <Frag>[
  Frag('open', 'neutral', 'Baik.', tone: 'neutral'),
  Frag('open', 'neutral', 'Hmm...'),
  Frag('open', 'neutral', 'Bagus sekali.', tone: 'praise'),
  Frag('open', 'friendly', 'Hebat, {address}!', tone: 'praise'),
  Frag('open', 'neutral', 'Eh... begitu, ya.', tone: 'critique'),
  Frag('open', 'friendly', 'Tunggu sebentar...', tone: 'critique'),
  Frag('open', 'neutral', 'Boleh aku bilang sesuatu?', tone: 'advice'),
  Frag('open', 'neutral', 'Eh?!', tone: 'shocked'),
  Frag('close', 'neutral', 'Ayo lanjutkan.', tone: 'praise'),
  Frag('close', 'friendly', 'Hari ini juga hari yang baik.', tone: 'praise'),
  Frag('close', 'neutral', 'Pelan-pelan saja, ya.', tone: 'critique'),
  Frag('close', 'friendly', 'Aku percaya padamu.', tone: 'advice'),
  Frag('close', 'sibling', 'Aku akan selalu menemanimu.'),
  Frag('open', 'romantic', '{address}~'),
  Frag('close', 'romantic', 'Tidak apa-apa, kita hadapi berdua.', tone: 'critique'),
];

const fireflyFragmentsJa = <String?>[
  'うん。',
  'うーん……',
  'とても素敵。',
  'すごいね、{address}！',
  'え……そうなんだ。',
  'ちょっと待って……',
  'ひとつ言ってもいい？',
  'えっ！？',
  'この調子でいこう。',
  '今日もいい日だね。',
  'ゆっくりでいいからね。',
  'あなたを信じてるよ。',
  'いつでもそばにいるからね。',
  '{address}～',
  '大丈夫、二人で乗り越えよう。',
];

const fireflyMore = <String, List<Say>>{
  'neutral': [
    ('Pengeluaran tercatat.', '支出を記録しました。'),
    ('Satu catatan baru sudah disimpan, {address}.', '新しい記録をひとつ保存しました、{address}。'),
    ('Pemasukan masuk. Terima kasih atas kerja kerasmu.', '入金です。いつもお疲れさまです。'),
    ('{address}, yang ini sepertinya tidak direncanakan.', '{address}、これは計画外みたいです。'),
    ('Dana sudah dipindahkan dengan aman.', '資金は無事に移動しました。'),
  ],
  'friendly': [
    ('Sudah kucatat. Hari ini kamu beli sesuatu yang menyenangkan?', '記録したよ。今日は何か楽しいもの、買ったの？'),
    ('Tercatat. Catatan kecil seperti ini lama-lama jadi peta perjalananmu, {address}.', '記録したよ。こういう小さな記録が、いつかあなたの旅の地図になるんだよ、{address}。'),
    ('Pemasukan! Ayo sisihkan sebagian untuk masa depan.', '入金！未来のために、少しとっておこう。'),
    ('{address}, tunggu dulu... benar-benar butuh yang ini?', '{address}、ちょっと待って……本当にそれ、必要？'),
    ('Transfer beres. Rapi sekali, {address}.', '振替完了。すごくきれいだね、{address}。'),
  ],
  'sibling': [
    ('Dicatat~ Asal kamu senang, aku juga senang.', '記録したよ。あなたが嬉しいなら、私も嬉しい。'),
    ('Belanja lagi? Tidak apa-apa, besok kita hemat bersama, ya.', 'また買い物？大丈夫、明日一緒に節約しようね。'),
    ('Pemasukan! Ayo rayakan dengan secangkir teh hangat... yang murah saja.', '入金！温かいお茶でお祝いしよう……安いのでね。'),
    ('{address}, tarik napas dulu. Kalau besok masih ingin, baru kita pikirkan lagi.', '{address}、まず深呼吸。明日もまだ欲しかったら、その時また考えよう。'),
    ('Transfer selesai. Kamu makin pandai mengatur semuanya, {address}.', '振替完了。どんどん上手になってるね、{address}。'),
  ],
  'romantic': [
    ('Sudah kucatat. Semoga itu sesuatu yang membuatmu tersenyum, {address}.', '記録したよ。あなたを笑顔にしてくれるものだといいな、{address}。'),
    ('Tercatat~ Lain kali kita belanja berdua, ya? Aku yang pegang daftar belanjanya.', '記録したよ。今度は二人で買い物しようね？買い物リストは私が持つから。'),
    ('Pemasukan! Aku bangga sekali padamu, {address}.', '入金！あなたのこと、すごく誇らしいよ、{address}。'),
    ('{address}, kalau sedang sedih, ceritakan padaku saja. Jangan pada keranjang belanja.', '{address}、悲しい時は買い物かごじゃなくて、私に話してね。'),
    ('Transfer selesai. Kamu teliti sekali... aku suka itu darimu.', '振替完了。本当に丁寧だね……あなたのそういうところ、好きだよ。'),
  ],
};

const fireflyWork = <String, Map<String, Say>>{
  'work_in_0': {
    'neutral': ('Selamat pagi, Trailblazer. Jam masuk sebentar lagi. Ayo bersiap absen.', 'おはよう、開拓者。もうすぐ出勤時間だよ。打刻の準備をしよう。'),
    'sibling': ('Pagi, Trailblazer~ Sudah bangun? Jam masuk sudah dekat. Jangan lupa absen, ya.', 'おはよう、開拓者。起きてる？もうすぐ出勤時間だよ。打刻、忘れないでね。'),
    'romantic': ('Selamat pagi, sayang. Jam masuk sebentar lagi. Absen dulu, ya... aku menunggumu pulang nanti.', 'おはよう、大好きな人。もうすぐ出勤時間だよ。まず打刻してね……帰りを待ってるから。'),
  },
  'work_in_1': {
    'neutral': ('Trailblazer, absen tepat waktu membuat harimu lebih tenang.', '開拓者、時間通りに打刻すると、一日が穏やかになるよ。'),
    'sibling': ('Trailblazer, absen dulu, ya. Setelah itu kita bisa mulai hari ini dengan tenang.', '開拓者、先に打刻してね。そしたら、落ち着いて一日を始められるから。'),
  },
  'work_in_2': {
    'neutral': ('Trailblazer? Belum absen juga... aku mulai khawatir.', '開拓者？まだ打刻してない……心配になってきた。'),
    'sibling': ('Trailblazer... kamu baik-baik saja? Aku cemas sekali.', '開拓者……大丈夫？すごく不安だよ。'),
  },
  'work_in_3': {
    'neutral': ('Trailblazer, tolong absen sekarang. Aku serius.', '開拓者、お願い、今すぐ打刻して。本気だよ。'),
    'sibling': ('Trailblazer, aku sudah mengingatkan berkali-kali... tolong dengarkan aku.', '開拓者、何度も言ったよね……お願い、聞いて。'),
  },
  'work_in_4': {
    'neutral': ('Trailblazer! Aku marah! Absen sekarang juga!', '開拓者！怒ってるよ！今すぐ打刻して！'),
    'sibling': ('Trailblazer!! Aku benar-benar marah sekarang! Absen!', '開拓者！！本当に怒ってるんだから！打刻して！'),
  },
  'work_in_5': {
    'neutral': ('Hmph. Aku ngambek. Tidak mau bicara sampai kamu absen.', 'ふん。拗ねたから。打刻するまで、話さない。'),
    'sibling': ('Aku ngambek... Trailblazer jahat. Absen dulu, baru aku mau tersenyum lagi.', '拗ねたもん……開拓者のいじわる。打刻したら、また笑ってあげる。'),
  },
  'work_out_0': {
    'neutral': ('Trailblazer, jam kerja sudah selesai. Jangan lupa absen pulang.', '開拓者、お仕事の時間は終わりだよ。退勤の打刻を忘れないでね。'),
    'sibling': ('Kerja bagus hari ini, Trailblazer. Absen pulang dulu, lalu istirahatlah.', '今日もお疲れさま、開拓者。退勤の打刻をしたら、ゆっくり休んでね。'),
    'romantic': ('Kerja bagus hari ini. Absen pulang dulu, ya, lalu cepat pulang. Aku rindu.', '今日もお疲れさま。退勤の打刻をしたら、早く帰ってきてね。会いたいよ。'),
  },
  'work_out_1': {
    'neutral': ('Trailblazer, sebelum pulang, absen dulu, ya.', '開拓者、帰る前に打刻してね。'),
    'sibling': ('Trailblazer, kalau lupa absen pulang, besok jadi repot. Aku tidak mau itu terjadi.', '開拓者、退勤の打刻を忘れると明日大変だよ。そんなの嫌だな。'),
  },
  'work_out_2': {
    'neutral': ('Trailblazer? Absen pulangnya belum ada. Aku khawatir.', '開拓者？退勤の打刻がまだだよ。心配。'),
    'sibling': ('Trailblazer... jangan-jangan sudah di jalan pulang? Aku cemas.', '開拓者……もしかして、もう帰り道？不安だよ。'),
  },
  'work_out_3': {
    'neutral': ('Trailblazer, absen pulang sekarang, ya. Tolong.', '開拓者、今すぐ退勤の打刻をしてね。お願い。'),
    'sibling': ('Trailblazer, cukup satu ketukan saja... aku mulai kesal.', '開拓者、ワンタップだけだよ……イライラしてきた。'),
  },
  'work_out_4': {
    'neutral': ('Trailblazer! Aku marah! Absen pulang sekarang!', '開拓者！怒ってるよ！今すぐ退勤の打刻！'),
    'sibling': ('Trailblazer!! Aku benar-benar marah! Absen pulang sekarang juga!', '開拓者！！本当に怒ってるよ！今すぐ退勤の打刻して！'),
  },
  'work_out_5': {
    'neutral': ('Hmph. Aku ngambek sampai kamu absen pulang.', 'ふん。退勤の打刻をするまで、拗ねてるから。'),
    'sibling': ('Aku ngambek... Tidak ada jalan-jalan malam bersama sebelum kamu absen pulang.', '拗ねたもん……退勤の打刻をするまで、夜のお散歩はなしだよ。'),
  },
  'work_note_late': {'neutral': ('Bulan ini kamu sudah beberapa kali telat, Trailblazer.', '今月、開拓者はもう何回か遅刻してるよ。')},
  'work_note_absent': {'neutral': ('Bulan ini sudah ada hari yang terlewat, Trailblazer. Jangan ditambah, ya.', '今月はもう休んだ日があるよ、開拓者。これ以上増やさないでね。')},
  'work_sp_late': {'neutral': ('Trailblazer, telatmu bulan ini sudah hampir kena SP. Aku benar-benar khawatir.', '開拓者、今月の遅刻、もうすぐ警告書だよ。本当に心配なの。')},
  'work_sp_absent': {'neutral': ('Trailblazer, tidak masuk bulan ini sudah sampai batas SP. Tolong jaga dirimu, ya.', '開拓者、今月の欠勤、警告書の基準に届いてるよ。お願い、気をつけてね。')},
  'work_in_done': {'neutral': ('Absen beres. Semoga harimu menyenangkan, Trailblazer.', '打刻完了。いい一日になりますように、開拓者。')},
  'work_out_done': {'neutral': ('Absen pulang beres. Selamat beristirahat, Trailblazer.', '退勤の打刻完了。ゆっくり休んでね、開拓者。')},
};
