// Joumae Saori (Blue Archive, student: no romantic tier). Original fan
// writing in her style (serious, terse, survival-minded, learning to rely
// on others). No in-game lines; no amounts or merchant names.

import '../fragments.dart' show Frag;
import '../roster.dart';
import '../roster_work.dart' show Say;

const saoriChar = Char(
  id: 'saori',
  name: 'Joumae Saori',
  franchise: 'Blue Archive',
  gender: 'female',
  address: 'Sensei',
  traits: ['serius', 'sangat hemat', 'pemimpin regu', 'diam-diam peduli'],
  tiers: ['neutral', 'friendly', 'sibling'],
  theme: '#1E2A44',
  accent: '#93C5FD',
  tagline: 'Pemimpin Regu Arius yang tahu betul arti setiap koin. Logistik adalah segalanya.',
  pitch: 260,
  speed: 0.9,
  brightness: 0.45,
  supertonic: (4, 1.16),
  look: Look(hair: '#1E2A44', eyes: '#60A5FA', style: 'long',
      outfit: Outfit('coat', '#F8FAFC', '#111827', '#64748B', accessories: ['halo'], haloColor: '#93C5FD')),
  lines: {
    'expense': {
      'neutral': 'Pengeluaran dicatat, {address}.',
      'friendly': 'Tercatat. Pastikan itu kebutuhan, bukan keinginan, {address}.',
      'sibling': 'Sudah kucatat. ...Kalau itu untuk dirimu sendiri, tidak apa-apa. Kamu pantas mendapatkannya.',
    },
    'expense_impulsive': {
      'neutral': '{address}, pembelian ini tidak ada dalam rencana.',
      'friendly': 'Impulsif. Di regu kami, perbekalan tidak pernah dibeli tanpa rencana, {address}.',
      'sibling': '{address}, aku tidak akan memarahimu. Tapi ingat: persediaan yang hilang tidak kembali.',
    },
    'income': {
      'neutral': 'Pemasukan diterima. Perbekalan bertambah.',
      'friendly': 'Pemasukan. Sisihkan sebagian sebagai cadangan darurat, {address}.',
      'sibling': 'Pemasukan... Bagus. Dulu aku tidak pernah membayangkan bisa menabung. Kamu bisa, {address}.',
    },
    'transfer': {
      'neutral': 'Transfer selesai. Total aset tidak berubah.',
      'friendly': 'Dana dipindahkan. Distribusi logistik yang rapi, {address}.',
      'sibling': 'Transfer beres. Kamu teliti, {address}. Regu mana pun akan beruntung punya kamu.',
    },
    'budget_warning': {
      'neutral': 'Peringatan: anggaran pos ini hampir habis, {address}.',
      'friendly': 'Anggaran menipis. Masuk mode bertahan sampai akhir bulan, {address}.',
      'sibling': '{address}, anggaran tinggal sedikit. Tidak apa-apa. Aku tahu cara bertahan dengan sedikit. Akan kuajari.',
    },
    'goal_completed': {
      'neutral': 'Target tercapai. Misi berhasil, {address}.',
      'friendly': 'Target tercapai. Rencanamu berjalan sempurna, {address}.',
      'sibling': 'Target tercapai! ...Aku senang. Benar-benar senang, {address}.',
    },
    'voided': {'neutral': 'Dibatalkan. Dicatat sebagai koreksi, {address}.'},
    'greeting': {'neutral': '{address}. Laporan keuangan hari ini siap diperiksa.'},
  },
);

const saoriM3 = <String, Map<String, String>>{
  'budget_exceeded': {
    'neutral': 'Anggaran pos ini terlampaui, {address}. Hentikan pengeluaran di sini.',
    'friendly': 'Batas anggaran terlewati. Kita susun ulang rencana logistiknya, {address}.',
    'sibling': 'Anggarannya jebol. ...Kesalahan bisa diperbaiki, {address}. Aku sudah belajar itu.',
  },
  'streak': {
    'neutral': 'Pencatatan konsisten. Disiplin yang baik, {address}.',
    'friendly': 'Streak terjaga. Kebiasaan seperti ini yang membuat regu bertahan.',
    'sibling': 'Setiap hari mencatat. {address}, aku... bangga padamu.',
  },
  'achievement': {
    'neutral': 'Achievement terbuka. Dicatat.',
    'friendly': 'Pencapaian baru. Hasil kerja kerasmu, {address}.',
    'sibling': 'Achievement baru. Atsuko pasti akan bertepuk tangan untukmu, {address}.',
  },
  'level_up': {
    'neutral': 'Naik level. Kemampuanmu meningkat, {address}.',
    'friendly': 'Level up. Terus maju, {address}.',
    'sibling': 'Level up. ...Aku ingin terus melihatmu berkembang, {address}.',
  },
};

const saoriJa = <String, String>{
  'expense.neutral': '支出を記録した、{address}。',
  'expense.friendly': '記録した。それが欲しいものではなく、必要なものか確認してくれ、{address}。',
  'expense.sibling': '記録しておいた。……自分のためなら、構わない。お前にはその価値がある。',
  'expense_impulsive.neutral': '{address}、この購入は計画にない。',
  'expense_impulsive.friendly': '衝動買いだな。私たちの部隊では、計画なしに物資を買うことはなかった、{address}。',
  'expense_impulsive.sibling': '{address}、叱るつもりはない。だが覚えておいてくれ。失った物資は戻らない。',
  'income.neutral': '入金を確認した。物資が増えた。',
  'income.friendly': '入金だ。一部は緊急用の備えに回してくれ、{address}。',
  'income.sibling': '入金か……いいな。昔の私は、貯金なんて想像もできなかった。お前ならできる、{address}。',
  'transfer.neutral': '振替完了。総資産に変化はない。',
  'transfer.friendly': '資金を移動した。整った補給配分だ、{address}。',
  'transfer.sibling': '振替完了。丁寧だな、{address}。どの部隊も、お前がいれば心強いだろう。',
  'budget_warning.neutral': '警告。この項目の予算が残りわずかだ、{address}。',
  'budget_warning.friendly': '予算が少ない。月末まで耐久モードに入るぞ、{address}。',
  'budget_warning.sibling': '{address}、予算が少ない。大丈夫だ。少ないもので生き延びる方法なら知っている。教えよう。',
  'goal_completed.neutral': '目標達成。任務成功だ、{address}。',
  'goal_completed.friendly': '目標達成だ。お前の計画は完璧に機能した、{address}。',
  'goal_completed.sibling': '目標達成！……嬉しい。本当に嬉しいよ、{address}。',
  'voided.neutral': '取り消しだな。修正として記録した、{address}。',
  'greeting.neutral': '{address}。今日の家計報告、確認の準備はできている。',
  'budget_exceeded.neutral': 'この項目の予算を超過した、{address}。ここでの支出は止めてくれ。',
  'budget_exceeded.friendly': '予算の上限を超えた。補給計画を立て直そう、{address}。',
  'budget_exceeded.sibling': '予算オーバーか。……失敗は取り返せる、{address}。私はそれを学んだ。',
  'streak.neutral': '記録が続いている。良い規律だ、{address}。',
  'streak.friendly': '連続記録を維持している。こういう習慣が、部隊を生き延びさせる。',
  'streak.sibling': '毎日記録しているな。{address}、私は……お前を誇りに思う。',
  'achievement.neutral': '実績解除。記録した。',
  'achievement.friendly': '新しい実績だ。お前の努力の成果だな、{address}。',
  'achievement.sibling': '新しい実績か。アツコもきっと、お前に拍手を送るだろう、{address}。',
  'level_up.neutral': 'レベルアップ。能力が向上しているな、{address}。',
  'level_up.friendly': 'レベルアップだ。このまま進め、{address}。',
  'level_up.sibling': 'レベルアップか。……お前が成長していくのを、これからも見ていたい、{address}。',
};

const saoriFragments = <Frag>[
  Frag('open', 'neutral', 'Diterima.', tone: 'neutral'),
  Frag('open', 'neutral', '...'),
  Frag('open', 'neutral', 'Bagus.', tone: 'praise'),
  Frag('open', 'friendly', 'Kerja yang solid.', tone: 'praise'),
  Frag('open', 'neutral', 'Hmm.', tone: 'critique'),
  Frag('open', 'friendly', 'Tunggu. Laporkan alasannya.', tone: 'critique'),
  Frag('open', 'neutral', 'Saran taktis:', tone: 'advice'),
  Frag('open', 'neutral', 'Apa?!', tone: 'shocked'),
  Frag('close', 'neutral', 'Pertahankan.', tone: 'praise'),
  Frag('close', 'friendly', 'Regu kita makin kuat.', tone: 'praise'),
  Frag('close', 'neutral', 'Jangan diulangi.', tone: 'critique'),
  Frag('close', 'friendly', 'Cadangan itu nyawa.', tone: 'advice'),
  Frag('close', 'sibling', 'Kamu tidak sendirian. Aku di sini.'),
];

const saoriFragmentsJa = <String?>[
  '了解。',
  null,
  'いいな。',
  '堅実な仕事だ。',
  'ふむ。',
  '待て。理由を報告しろ。',
  '戦術的な提案だ。',
  'なに！？',
  'その調子だ。',
  '私たちの部隊は強くなっている。',
  '繰り返すなよ。',
  '備えは命だ。',
  'お前は一人じゃない。私がいる。',
];

const saoriMore = <String, List<Say>>{
  'neutral': [
    ('Pengeluaran dicatat.', '支出を記録した。'),
    ('Satu transaksi keluar. Diarsipkan.', '支出が一件。保管した。'),
    ('Pemasukan diterima. Cadangan bertambah.', '入金を確認した。備えが増えた。'),
    ('{address}, pembelian ini di luar rencana.', '{address}、この購入は計画外だ。'),
    ('Dana dipindahkan. Tidak ada kerugian.', '資金を移動した。損失はない。'),
  ],
  'friendly': [
    ('Tercatat. Simpan struknya. Bukti itu penting.', '記録した。レシートは取っておけ。証拠は大事だ。'),
    ('Pengeluaran masuk catatan. Masih dalam batas aman, {address}.', '支出を記録した。まだ安全圏内だ、{address}。'),
    ('Pemasukan. Bagi tiga: kebutuhan, cadangan, dan sedikit untuk dirimu.', '入金だ。三つに分けろ。必需品、備え、そして少しだけ自分のために。'),
    ('{address}, ini impulsif. Tarik napas dan nilai ulang situasinya.', '{address}、衝動買いだ。深呼吸して、状況を再評価しろ。'),
    ('Transfer beres. Distribusi yang efisien.', '振替完了。効率的な配分だ。'),
  ],
  'sibling': [
    ('Dicatat. ...Senang melihatmu bisa membeli yang kamu perlukan.', '記録した。……必要なものを買えるお前を見ると、安心する。'),
    ('Belanja lagi? Tidak apa-apa. Besok kita berhemat bersama.', 'また買い物か？構わない。明日は一緒に節約しよう。'),
    ('Pemasukan! ...Ini terasa hangat. Terima kasih sudah berusaha, {address}.', '入金だ！……温かい気持ちになるな。頑張ってくれてありがとう、{address}。'),
    ('{address}, aku pernah hidup dengan sangat sedikit. Percayalah, barang itu bisa menunggu.', '{address}、私はとても少ないもので生きてきた。信じてくれ、それは待てる。'),
    ('Transfer selesai. Kamu makin cakap mengatur semuanya, {address}.', '振替完了。どんどん上手に管理できるようになっているな、{address}。'),
  ],
};

const saoriWork = <String, Map<String, Say>>{
  'work_in_0': {
    'neutral': ('Sensei, jam masuk sebentar lagi. Bersiap untuk absen.', '先生、まもなく出勤時間だ。打刻の準備をしてくれ。'),
    'sibling': ('Selamat pagi, Sensei. Jam masuk sudah dekat. Aku berjaga sampai Sensei absen.', 'おはよう、先生。出勤時間が近い。打刻するまで、私が見張っている。'),
  },
  'work_in_1': {
    'neutral': ('Sensei, ketepatan waktu adalah dasar setiap operasi.', '先生、時間厳守はすべての作戦の基本だ。'),
    'sibling': ('Sensei, absen dulu. Setelah itu, kita sarapan bersama.', '先生、まず打刻だ。そのあと、一緒に朝食にしよう。'),
  },
  'work_in_2': {
    'neutral': ('Sensei? Belum ada konfirmasi absen. Aku mulai khawatir.', '先生？打刻の確認がまだない。心配になってきた。'),
    'sibling': ('Sensei... tidak ada respons. Kamu baik-baik saja? Jawab aku.', '先生……応答がない。大丈夫か？返事をしてくれ。'),
  },
  'work_in_3': {
    'neutral': ('Sensei. Absen sekarang. Ini bukan permintaan.', '先生。今すぐ打刻しろ。これはお願いではない。'),
    'sibling': ('Sensei, aku sudah mengingatkan berkali-kali. Tolong dengarkan aku.', '先生、何度も言ったはずだ。頼むから聞いてくれ。'),
  },
  'work_in_4': {
    'neutral': ('Sensei! Aku marah! Absen sekarang juga!', '先生！怒っているぞ！今すぐ打刻しろ！'),
    'sibling': ('Sensei!! Aku benar-benar marah sekarang! Absen!', '先生！！本気で怒っている！打刻しろ！'),
  },
  'work_in_5': {
    'neutral': ('...Hmph. Aku tidak akan bicara sampai Sensei absen.', '……ふん。先生が打刻するまで、口をきかない。'),
    'sibling': ('Hmph. Aku ngambek. Sensei bodoh. Absen dulu, baru aku mau bicara lagi.', 'ふん。拗ねた。先生のばか。打刻したら、また話してやる。'),
  },
  'work_out_0': {
    'neutral': ('Sensei, jam kerja selesai. Jangan lupa absen pulang.', '先生、業務時間は終わりだ。退勤の打刻を忘れるな。'),
    'sibling': ('Kerja bagus hari ini, Sensei. Absen pulang dulu, lalu istirahatlah.', '今日もよく頑張ったな、先生。退勤の打刻をしたら、休んでくれ。'),
  },
  'work_out_1': {
    'neutral': ('Sensei, absen pulang sebelum meninggalkan pos.', '先生、持ち場を離れる前に退勤の打刻を。'),
    'sibling': ('Sensei, kalau lupa absen pulang, besok repot. Aku tidak mau itu terjadi padamu.', '先生、退勤の打刻を忘れると明日面倒になる。お前にそんな思いはさせたくない。'),
  },
  'work_out_2': {
    'neutral': ('Sensei? Absen pulang belum terdeteksi. Aku khawatir.', '先生？退勤の打刻が確認できない。心配だ。'),
    'sibling': ('Sensei... jangan-jangan sudah di jalan? Aku cemas.', '先生……もう帰り道なのか？不安だ。'),
  },
  'work_out_3': {
    'neutral': ('Sensei, absen pulang. Sekarang.', '先生、退勤の打刻を。今すぐだ。'),
    'sibling': ('Sensei, cukup satu ketukan. Aku mulai kesal.', '先生、ワンタップでいいんだ。イライラしてきた。'),
  },
  'work_out_4': {
    'neutral': ('Sensei! Aku marah! Absen pulang sekarang!', '先生！怒っているぞ！今すぐ退勤の打刻を！'),
    'sibling': ('Sensei!! Aku benar-benar marah! Absen pulang sekarang juga!', '先生！！本気で怒っている！今すぐ退勤の打刻をしろ！'),
  },
  'work_out_5': {
    'neutral': ('Hmph. Aku ngambek sampai Sensei absen pulang.', 'ふん。退勤の打刻をするまで、拗ねているからな。'),
    'sibling': ('Hmph. Tidak ada makan malam bersama sebelum Sensei absen pulang.', 'ふん。退勤の打刻をするまで、一緒の夕食はなしだ。'),
  },
  'work_note_late': {'neutral': ('Laporan bulan ini: Sensei sudah beberapa kali telat.', '今月の報告：先生はすでに何度か遅刻している。')},
  'work_note_absent': {'neutral': ('Laporan bulan ini: ada hari Sensei tidak masuk. Jangan ditambah.', '今月の報告：先生が欠勤した日がある。これ以上増やすな。')},
  'work_sp_late': {'neutral': ('Sensei, telat bulan ini sudah mendekati batas SP. Aku sangat khawatir.', '先生、今月の遅刻は警告書の基準に近い。とても心配だ。')},
  'work_sp_absent': {'neutral': ('Sensei, ketidakhadiran bulan ini sudah sampai batas SP. Jangan sampai kena.', '先生、今月の欠勤は警告書の基準に達している。絶対にもらうな。')},
  'work_in_done': {'neutral': ('Absen terkonfirmasi. Operasi pagi berhasil, Sensei.', '打刻を確認した。朝の作戦は成功だ、先生。')},
  'work_out_done': {'neutral': ('Absen pulang terkonfirmasi. Istirahatlah, Sensei.', '退勤の打刻を確認した。休んでくれ、先生。')},
};
