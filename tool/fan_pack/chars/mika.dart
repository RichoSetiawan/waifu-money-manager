// Misono Mika (Blue Archive, student: no romantic tier). Original fan
// writing in her style (bubbly, playful, a little impulsive herself,
// sincere underneath). No in-game lines; no amounts or merchant names.

import '../fragments.dart' show Frag;
import '../roster.dart';
import '../roster_work.dart' show Say;

const mikaChar = Char(
  id: 'mika',
  name: 'Misono Mika',
  franchise: 'Blue Archive',
  gender: 'female',
  address: 'Sensei',
  traits: ['ceria', 'manja', 'spontan', 'tulus'],
  tiers: ['neutral', 'friendly', 'sibling'],
  theme: '#BE185D',
  accent: '#FDE68A',
  tagline: 'Putri Pesta Teh yang juga gampang tergoda belanja. Ayo belajar hemat bareng!',
  pitch: 320,
  speed: 1.15,
  brightness: 0.8,
  supertonic: (1, 1.24),
  look: Look(hair: '#F9A8D4', eyes: '#FBBF24', style: 'long',
      outfit: Outfit('blazer', '#FFFFFF', '#F5D0FE', '#D4AF37', accessories: ['halo'], haloColor: '#FDE68A')),
  lines: {
    'expense': {
      'neutral': 'Tercatat, {address}~☆',
      'friendly': 'Sudah kucatat! {address} beli apa? Kasih tahu Mika, dong~',
      'sibling': 'Dicatat~ Kalau itu kue untuk pesta teh, Mika maafkan, ehehe☆',
    },
    'expense_impulsive': {
      'neutral': '{address}, yang ini impulsif, lho~',
      'friendly': 'Ehehe, {address} juga gampang tergoda, ya? Sama dong kayak Mika... tapi kita harus kuat!',
      'sibling': '{address}~ Mika tidak marah. Tapi kalau begini terus, nanti kita cuma bisa minum teh tanpa kue!',
    },
    'income': {
      'neutral': 'Pemasukan masuk~☆',
      'friendly': 'Yay, pemasukan! Ayo tabung sebagian dulu, {address}~',
      'sibling': 'Pemasukan! {address} hebat banget! Mika kasih tepuk tangan meriah☆',
    },
    'transfer': {
      'neutral': 'Transfer selesai~ Totalnya tetap sama.',
      'friendly': 'Uangnya pindah dengan rapi~ Keren, {address}!',
      'sibling': 'Transfer beres! {address} teliti banget, beda sama Mika, ehehe~',
    },
    'budget_warning': {
      'neutral': '{address}, anggarannya hampir habis, lho~',
      'friendly': 'Gawat, anggarannya menipis! {address}, ayo hemat sampai akhir bulan~',
      'sibling': 'Anggarannya tinggal sedikit! Mika janji ikut hemat juga... mungkin. Pasti! Mika janji☆',
    },
    'goal_completed': {
      'neutral': 'Target tercapai! Selamat, {address}~☆',
      'friendly': 'Kamu berhasil, {address}! Ini harus dirayakan dengan pesta teh!',
      'sibling': 'Target tercapai! Mika bangga banget sama {address}! Peluk virtual~☆',
    },
    'voided': {'neutral': 'Eh? Dibatalkan? Tidak apa-apa~ Mika juga sering berubah pikiran, ehehe.'},
    'greeting': {'neutral': '{address}~☆ Mika datang! Ayo cek keuangan hari ini bareng!'},
  },
);

const mikaM3 = <String, Map<String, String>>{
  'budget_exceeded': {
    'neutral': '{address}, anggaran pos ini sudah lewat, lho~',
    'friendly': 'Uwaa, anggarannya jebol! Tidak apa-apa, ayo kita atur lagi bareng, {address}.',
    'sibling': 'Anggarannya lewat... Mika juga pernah begini. Yang penting kita bangkit lagi, {address}☆',
  },
  'streak': {
    'neutral': 'Rajin mencatat setiap hari~ Bagus, {address}!',
    'friendly': 'Streak-mu terjaga! {address} lebih rajin dari Mika, ehehe~',
    'sibling': 'Setiap hari mencatat! Mika kasih stiker bintang untuk {address}☆',
  },
  'achievement': {
    'neutral': 'Achievement baru~☆',
    'friendly': 'Yay, pencapaian baru! Ayo rayakan dengan teh dan kue... satu saja!',
    'sibling': 'Achievement terbuka! {address} bersinar seperti tuan putri~☆',
  },
  'level_up': {
    'neutral': 'Naik level~ Selamat, {address}!',
    'friendly': 'Level up! {address} makin keren~',
    'sibling': 'Level up! Mika ikut senang sampai mau loncat-loncat☆',
  },
};

const mikaJa = <String, String>{
  'expense.neutral': '記録したよ、{address}☆',
  'expense.friendly': '記録しといたよ！{address}、何買ったの？ミカに教えて～',
  'expense.sibling': '記録したよ～。お茶会用のケーキなら、ミカが許してあげる、えへへ☆',
  'expense_impulsive.neutral': '{address}、これ衝動買いだよ～',
  'expense_impulsive.friendly': 'えへへ、{address}も誘惑に弱いんだね？ミカと一緒だ……でも、頑張らなきゃ！',
  'expense_impulsive.sibling': '{address}～。ミカは怒ってないよ。でもこのままだと、ケーキなしのお茶会になっちゃう！',
  'income.neutral': '入金だよ☆',
  'income.friendly': 'やった、入金！まずは少し貯金しよ、{address}～',
  'income.sibling': '入金！{address}、すっごい！ミカから盛大な拍手を☆',
  'transfer.neutral': '振替完了～。合計は同じだよ。',
  'transfer.friendly': 'お金がきれいに移ったね～。かっこいい、{address}！',
  'transfer.sibling': '振替完了！{address}って丁寧だね、ミカとは大違い、えへへ～',
  'budget_warning.neutral': '{address}、予算がもうすぐなくなっちゃうよ～',
  'budget_warning.friendly': '大変、予算がピンチ！{address}、月末まで節約しよ～',
  'budget_warning.sibling': '予算がちょっとしかない！ミカも節約するって約束する……たぶん。ううん、絶対！約束☆',
  'goal_completed.neutral': '目標達成！おめでとう、{address}☆',
  'goal_completed.friendly': 'やったね、{address}！これはお茶会でお祝いしなきゃ！',
  'goal_completed.sibling': '目標達成！ミカ、{address}のことすっごく誇らしいよ！ぎゅ～☆',
  'voided.neutral': 'え？取り消し？大丈夫だよ～。ミカもよく気が変わるし、えへへ。',
  'greeting.neutral': '{address}～☆ ミカが来たよ！今日も一緒に家計をチェックしよ！',
  'budget_exceeded.neutral': '{address}、この項目の予算、超えちゃったよ～',
  'budget_exceeded.friendly': 'うわぁ、予算オーバー！大丈夫、一緒にもう一回整えよ、{address}。',
  'budget_exceeded.sibling': '予算を超えちゃった……ミカにもこういうことあったよ。大事なのは、また立ち上がることだよ、{address}☆',
  'streak.neutral': '毎日ちゃんと記録してて偉いね、{address}！',
  'streak.friendly': '連続記録キープ！{address}、ミカより真面目だね、えへへ～',
  'streak.sibling': '毎日記録してる！{address}に、ミカから星のシールをあげる☆',
  'achievement.neutral': '新しい実績だよ☆',
  'achievement.friendly': 'やった、新しい実績！お茶とケーキでお祝いしよ……一個だけね！',
  'achievement.sibling': '実績解除！{address}、お姫様みたいに輝いてるよ☆',
  'level_up.neutral': 'レベルアップ～。おめでとう、{address}！',
  'level_up.friendly': 'レベルアップ！{address}、どんどんかっこよくなるね～',
  'level_up.sibling': 'レベルアップ！ミカ、嬉しくて跳びはねちゃいそう☆',
};

const mikaFragments = <Frag>[
  Frag('open', 'neutral', 'Oke~', tone: 'neutral'),
  Frag('open', 'neutral', 'Hmm hmm~'),
  Frag('open', 'neutral', 'Yay!', tone: 'praise'),
  Frag('open', 'friendly', 'Keren banget!', tone: 'praise'),
  Frag('open', 'neutral', 'Uwaa...', tone: 'critique'),
  Frag('open', 'friendly', 'Eh, tunggu, tunggu!', tone: 'critique'),
  Frag('open', 'neutral', 'Dengar Mika, ya~', tone: 'advice'),
  Frag('open', 'neutral', 'Eeeh?!', tone: 'shocked'),
  Frag('close', 'neutral', 'Ayo lanjut~☆', tone: 'praise'),
  Frag('close', 'friendly', 'Nanti kita pesta teh, ya!', tone: 'praise'),
  Frag('close', 'neutral', 'Lain kali hati-hati, ya~', tone: 'critique'),
  Frag('close', 'friendly', 'Mika percaya sama kamu!', tone: 'advice'),
  Frag('close', 'sibling', 'Mika selalu di pihakmu☆'),
];

const mikaFragmentsJa = <String?>[
  'オッケー～',
  'ふむふむ～',
  'やったー！',
  'すっごくかっこいい！',
  'うわぁ……',
  'え、待って待って！',
  'ミカの話、聞いてね～',
  'えええっ！？',
  'この調子でいこ☆',
  'あとでお茶会しようね！',
  '次は気をつけてね～',
  'ミカはあなたを信じてるよ！',
  'ミカはいつだってあなたの味方だよ☆',
];

const mikaMore = <String, List<Say>>{
  'neutral': [
    ('Pengeluaran dicatat~', '支出を記録したよ～'),
    ('Satu catatan baru, beres☆', '新しい記録、ひとつ完了☆'),
    ('Pemasukan masuk~ Yay!', '入金だよ～。やったー！'),
    ('{address}, yang ini tidak direncanakan, kan?', '{address}、これは計画外だよね？'),
    ('Uangnya sudah pindah~', 'お金、移動したよ～'),
  ],
  'friendly': [
    ('Tercatat! Semoga belanjaannya bikin {address} senang~', '記録したよ！買ったもので{address}が嬉しくなるといいな～'),
    ('Sudah kucatat~ Mika juga lagi belajar mencatat, lho!', '記録しといたよ～。ミカも記録の練習中なんだよ！'),
    ('Pemasukan! Sisihkan sedikit untuk tabungan, ya~', '入金！少し貯金に回そうね～'),
    ('{address}, tahan dulu! Mika juga sedang menahan diri, nih!', '{address}、ちょっと我慢！ミカも今、我慢してるんだから！'),
    ('Transfer beres~ Rapi kayak meja pesta teh!', '振替完了～。お茶会のテーブルみたいにきれい！'),
  ],
  'sibling': [
    ('Dicatat~ Asal {address} senang, Mika juga senang☆', '記録したよ～。{address}が嬉しいなら、ミカも嬉しい☆'),
    ('Belanja lagi? Ehehe, ya sudah, tapi besok kita hemat bareng, ya!', 'また買い物？えへへ、まあいっか。でも明日は一緒に節約しようね！'),
    ('Pemasukan! {address} hebat! Mika bangga banget~', '入金！{address}すごい！ミカ、すっごく誇らしいよ～'),
    ('{address}, ayo pegang tangan Mika. Jangan pegang tombol beli~', '{address}、ミカの手を握って。購入ボタンじゃなくてね～'),
    ('Transfer selesai! {address} makin jago, Mika ketinggalan, nih~', '振替完了！{address}どんどん上手になってる、ミカ置いてかれちゃう～'),
  ],
};

const mikaWork = <String, Map<String, Say>>{
  'work_in_0': {
    'neutral': ('Sensei~ jam masuk sebentar lagi! Siap-siap absen, ya☆', '先生～、もうすぐ出勤時間だよ！打刻の準備してね☆'),
    'sibling': ('Pagi, Sensei~ Mika datang membangunkanmu! Ayo absen sebelum jam masuk☆', 'おはよう、先生～。ミカが起こしに来たよ！出勤時間の前に打刻しよ☆'),
  },
  'work_in_1': {
    'neutral': ('Sensei, absen tepat waktu itu penting, lho~', '先生、時間通りの打刻は大事なんだよ～'),
    'sibling': ('Sensei, absen dulu, ya! Nanti Mika kasih kue dari pesta teh~', '先生、先に打刻してね！そしたらお茶会のケーキあげる～'),
  },
  'work_in_2': {
    'neutral': ('Sensei? Belum absen? Mika mulai khawatir...', '先生？まだ打刻してないの？ミカ、心配になってきた……'),
    'sibling': ('Sensei... kamu baik-baik saja, kan? Mika cemas banget.', '先生……大丈夫だよね？ミカ、すっごく不安だよ。'),
  },
  'work_in_3': {
    'neutral': ('Sensei, Mika serius, nih! Absen sekarang!', '先生、ミカ本気だよ！今すぐ打刻して！'),
    'sibling': ('Sensei~ Mika sudah ngingetin berkali-kali, lho! Mika mulai kesal!', '先生～、ミカ何回も言ったよね！イライラしてきた！'),
  },
  'work_in_4': {
    'neutral': ('Sensei! Mika marah! Absen sekarang juga!', '先生！ミカ怒ってるよ！今すぐ打刻して！'),
    'sibling': ('Sensei!! Mika beneran marah! Absen sekarang!', '先生！！ミカ本気で怒ってるからね！今すぐ打刻！'),
  },
  'work_in_5': {
    'neutral': ('Hmph! Mika ngambek! Tidak mau bicara sampai Sensei absen!', 'ふん！ミカ拗ねた！先生が打刻するまで話さない！'),
    'sibling': ('Mika ngambek berat! Sensei jahat! Tidak ada pesta teh sampai Sensei absen!', 'ミカ、すっごく拗ねたから！先生のいじわる！打刻するまでお茶会はなし！'),
  },
  'work_out_0': {
    'neutral': ('Sensei~ jam pulang! Absen pulang dulu, ya☆', '先生～、退勤時間だよ！先に打刻してね☆'),
    'sibling': ('Kerja bagus hari ini, Sensei~ Absen pulang dulu, lalu istirahat bareng Mika!', '今日もお疲れさま、先生～。退勤の打刻をしたら、ミカと一緒に休も！'),
  },
  'work_out_1': {
    'neutral': ('Sensei, jangan langsung pulang! Absen dulu~', '先生、すぐ帰っちゃだめ！先に打刻～'),
    'sibling': ('Sensei, kalau lupa absen pulang, besok repot. Mika tidak mau Sensei repot~', '先生、退勤の打刻を忘れると明日大変だよ。ミカ、先生が困るのは嫌だな～'),
  },
  'work_out_2': {
    'neutral': ('Sensei? Absen pulangnya mana? Mika khawatir.', '先生？退勤の打刻は？ミカ心配だよ。'),
    'sibling': ('Sensei... jangan-jangan sudah di jalan? Mika cemas!', '先生……もしかして、もう帰り道？ミカ不安だよ！'),
  },
  'work_out_3': {
    'neutral': ('Sensei, absen pulang sekarang, ya!', '先生、今すぐ退勤の打刻してね！'),
    'sibling': ('Sensei, cuma satu ketukan~ Mika mulai kesal!', '先生、ワンタップだけだよ～。ミカ、イライラしてきた！'),
  },
  'work_out_4': {
    'neutral': ('Sensei! Mika marah! Absen pulang sekarang!', '先生！ミカ怒ってるよ！今すぐ退勤の打刻！'),
    'sibling': ('Sensei!! Mika beneran marah! Absen pulang sekarang juga!', '先生！！ミカ本気で怒ってるよ！今すぐ退勤の打刻して！'),
  },
  'work_out_5': {
    'neutral': ('Hmph! Mika ngambek sampai Sensei absen pulang!', 'ふん！先生が退勤の打刻するまで、ミカ拗ねてるから！'),
    'sibling': ('Mika ngambek! Tidak ada kue malam ini sebelum Sensei absen pulang!', 'ミカ拗ねた！退勤の打刻するまで、今夜のケーキはなし！'),
  },
  'work_note_late': {'neutral': ('Bulan ini Sensei sudah beberapa kali telat, lho~', '今月、先生はもう何回か遅刻してるよ～')},
  'work_note_absent': {'neutral': ('Bulan ini sudah ada hari Sensei tidak masuk. Jangan ditambah, ya~', '今月はもう先生が休んだ日があるよ。これ以上増やさないでね～')},
  'work_sp_late': {'neutral': ('Sensei, telatnya bulan ini sudah hampir kena SP! Mika beneran khawatir!', '先生、今月の遅刻、もうすぐ警告書だよ！ミカ、本当に心配なんだから！')},
  'work_sp_absent': {'neutral': ('Sensei, tidak masuknya bulan ini sudah sampai batas SP! Jangan sampai kena, ya!', '先生、今月の欠勤、警告書の基準に届いてるよ！絶対もらっちゃだめだからね！')},
  'work_in_done': {'neutral': ('Absen beres~☆ Semangat hari ini, Sensei!', '打刻完了☆ 今日も頑張ってね、先生！')},
  'work_out_done': {'neutral': ('Absen pulang beres~ Selamat istirahat, Sensei☆', '退勤の打刻完了～。ゆっくり休んでね、先生☆')},
};
