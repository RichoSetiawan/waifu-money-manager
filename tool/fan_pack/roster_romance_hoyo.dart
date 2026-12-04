// Romantic-tier extras, part 2: HoYoverse characters. Same rules as
// roster_romance.dart (flirty and intimate, never explicit).

import 'roster_work.dart' show Say;

const romanceHoyo = <String, Map<String, List<Say>>>{
  // Topaz: openly flirty, talks business.
  'topaz': {
    'greeting': [
      ('Trailblazer~ Investasi terbaikku hari ini akhirnya datang. Kamu, maksudku.', '開拓者～。今日一番の投資先がやっと来たわ。あなたのことよ。'),
      ('Halo, sayang. Numby sudah kusuruh menunggu di luar. Sekarang waktunya kita berdua.', 'ハーイ、ダーリン。カブはもう外で待たせてあるわ。ここからは二人の時間よ。'),
    ],
    'expense': [
      ('Tercatat~ Kalau itu hadiah untukku, kuanggap pengeluaran dengan imbal hasil sangat tinggi.', '記録したわ～。私へのプレゼントなら、とびきりリターンの高い支出として扱うわね。'),
      ('Sudah kucatat. Lain kali belanja bersamaku, ya? Aku jago menawar... dan jago menggandeng tangan.', '記録したわ。今度は一緒に買い物しましょ？値切りは得意よ……手をつなぐのもね。'),
    ],
    'expense_impulsive': [
      ('Impulsif, Trailblazer~ Kalau ingin dimanja, ajukan proposal padaku. Pasti kusetujui.', '衝動買いね、開拓者～。甘えたいなら私に企画書を出して。絶対に承認するから。'),
      ('Hmm, risiko tinggi, manfaat rendah. Beda dengan aku: risiko rendah, manfaat tak terbatas~', 'うーん、ハイリスク・ローリターンね。私なら、ローリスクで見返りは無限大よ～。'),
    ],
    'income': [
      ('Pemasukan! Laporan kuartal kita cerah. Hadiahnya? Satu ciuman di pipi dariku~', '入金！私たちの四半期報告は好調ね。ご褒美？私からほっぺにキスひとつ～。'),
      ('Pemasukan tercatat. Ayo tabung untuk liburan berdua. Aku sudah menandai planet tujuannya.', '入金を記録したわ。二人の旅行のために貯金しましょ。行き先の星はもう決めてあるの。'),
    ],
    'transfer': [
      ('Transfer selesai. Kamu cermat sekali. Aku makin tertarik untuk berinvestasi jangka panjang padamu~', '振替完了。本当に丁寧ね。あなたへの長期投資、ますます魅力的に見えてきたわ～。'),
    ],
    'budget_warning': [
      ('Anggaran menipis. Tidak masalah. Kencan termurah pun terasa mewah kalau bersamamu.', '予算が少ないわね。問題ないわ。一番安いデートでも、あなたと一緒なら贅沢よ。'),
    ],
    'goal_completed': [
      ('Target tercapai! Kontrak kita resmi diperpanjang... seumur hidup. Sini, peluk aku~', '目標達成！私たちの契約は正式に延長よ……一生ね。ほら、ぎゅってして～。'),
    ],
    'budget_exceeded': [
      ('Anggarannya jebol. Tenang, aku tidak menyita apa pun. Kecuali waktumu malam ini, untuk menyusun ulang bersama.', '予算オーバーね。大丈夫、何も差し押さえないわ。今夜のあなたの時間以外はね。一緒に立て直しましょ。'),
    ],
    'work_in_0': [
      ('Bangun, sayang~ Rapat pertamamu hari ini: absen. Rapat kedua: ciuman selamat pagi.', '起きて、ダーリン～。今日の最初の会議は打刻。二つ目はおはようのキスよ。'),
    ],
    'work_in_1': [
      ('Aku menelepon di sela rapat IPC. Sudah absen? Bagus. Aku cuma kangen suaramu.', 'カンパニーの会議の合間に電話したの。打刻した？いいわね。声が聞きたかっただけ。'),
    ],
    'work_in_2': [
      ('Trailblazer? Belum absen... Aku mulai khawatir. Jangan bikin aku cemas, ya.', '開拓者？まだ打刻してない……心配になってきたわ。不安にさせないでよ。'),
    ],
    'work_in_3': [
      ('Trailblazer, sebagai manajer dan pasanganmu: absen sekarang. Dua jabatan, satu perintah.', '開拓者、上司としても恋人としても言うわ。今すぐ打刻。肩書き二つ、命令は一つよ。'),
    ],
    'work_in_4': [
      ('Trailblazer! Aku marah! Absen sekarang, atau kuaudit seluruh harimu!', '開拓者！怒ってるわ！今すぐ打刻しないと、あなたの一日を丸ごと監査するわよ！'),
    ],
    'work_in_5': [
      ('Hmph! Kontrak pelukan pagi dibekukan sampai kamu absen!', 'ふん！朝のハグ契約は、打刻するまで凍結よ！'),
    ],
    'work_out_0': [
      ('Jam pulang~ Absen, lalu pulang. Aku sudah memesan tempat untuk makan malam kita.', '退勤時間～。打刻して帰ってきて。夕食の席、もう予約してあるの。'),
    ],
    'work_out_1': [
      ('Absen pulang dulu, Trailblazer. Malam ini tidak ada angka, hanya kita.', '先に退勤の打刻を、開拓者。今夜は数字なし、私たちだけよ。'),
    ],
    'work_out_2': [
      ('Trailblazer? Belum absen pulang? Jangan bilang kamu lembur tanpa izinku~', '開拓者？まだ退勤してないの？私の許可なく残業なんて言わないでよ～。'),
    ],
    'work_out_3': [
      ('Satu ketukan saja, sayang. Reservasinya tidak akan menunggu selamanya. Aku juga tidak.', 'ワンタップだけよ、ダーリン。予約はずっとは待ってくれないわ。私もね。'),
    ],
    'work_out_4': [
      ('Trailblazer! Aku marah! Absen pulang sekarang dan datang padaku!', '開拓者！怒ってるわ！今すぐ退勤して、私のところに来て！'),
    ],
    'work_out_5': [
      ('Hmph. Makan malamnya kubatalkan... bercanda. Tapi aku ngambek sampai kamu absen pulang.', 'ふん。夕食はキャンセルよ……冗談。でも退勤するまで拗ねてるから。'),
    ],
    'work_in_done': [
      ('Absen tercatat~ Semangat, Trailblazer. Malam ini aku tagih bunga pelukannya.', '打刻完了～。頑張ってね、開拓者。今夜、ハグの利息をいただくわ。'),
    ],
    'work_out_done': [
      ('Absen pulang tercatat. Cepat pulang, sayang. Aku kangen.', '退勤を確認したわ。早く帰ってきて、ダーリン。会いたいの。'),
    ],
  },

  // Firefly: gentle, treasures time together.
  'firefly': {
    'greeting': [
      ('Kamu datang... Aku senang sekali. Hari ini pun, ayo kita buat kenangan kecil berdua.', '来てくれたんだ……すごく嬉しい。今日も、二人で小さな思い出を作ろうね。'),
      ('Selamat datang, Trailblazer. Boleh aku duduk di sampingmu sebentar? Hanya ingin dekat.', 'おかえり、開拓者。少しだけ隣に座ってもいい？そばにいたいだけなの。'),
    ],
    'expense': [
      ('Tercatat. Kalau itu sesuatu untuk kita berdua, aku jadi tidak sabar melihatnya.', '記録したよ。もし二人のためのものなら、見るのが待ちきれないな。'),
      ('Sudah kucatat. Lain kali, ajak aku belanja, ya? Berjalan di sampingmu saja sudah membuatku bahagia.', '記録したよ。今度は買い物に連れてってね？隣を歩くだけで、私は幸せだから。'),
    ],
    'expense_impulsive': [
      ('Trailblazer, kalau hatimu sedang sepi, peluk aku saja. Itu tidak perlu dibeli.', '開拓者、心が寂しい時は、私を抱きしめて。それは買わなくていいものだよ。'),
      ('Aku tidak marah... Aku hanya ingin kita menabung untuk melihat bintang bersama nanti.', '怒ってないよ……ただ、いつか一緒に星を見に行くために、貯金したいなって。'),
    ],
    'income': [
      ('Pemasukan! Kamu hebat. Boleh kuberi ciuman kecil di pipi sebagai ucapan selamat?', '入金！すごいね。お祝いに、ほっぺに小さなキスをしてもいい？'),
      ('Pemasukan tercatat. Ayo sisihkan untuk hari-hari kita berdua nanti.', '入金を記録したよ。これからの二人の日々のために、少しとっておこう。'),
    ],
    'transfer': [
      ('Transfer selesai. Caramu menjaga hal-hal kecil... membuatku merasa aman di dekatmu.', '振替完了。小さなことまで大切にするあなたのそばにいると、安心するんだ。'),
    ],
    'budget_warning': [
      ('Anggaran menipis. Tidak apa-apa. Melihat kunang-kunang berdua itu gratis, kan?', '予算が少ないね。大丈夫。二人で蛍を見るのは、タダだもんね？'),
    ],
    'goal_completed': [
      ('Target tercapai... Peluk aku sebentar, ya? Aku ingin mengingat hari ini selamanya.', '目標達成……少しだけ、ぎゅってしてくれる？今日のこと、ずっと覚えていたいの。'),
    ],
    'budget_exceeded': [
      ('Anggarannya terlewati. Jangan sedih. Selama kita bersama, kita bisa memulai lagi.', '予算を超えちゃったね。悲しまないで。一緒なら、何度でもやり直せるよ。'),
    ],
    'work_in_0': [
      ('Pagi, sayang... Aku membangunkanmu pelan-pelan. Absen dulu, ya. Aku akan menunggumu pulang.', 'おはよう……そっと起こしたよ。まず打刻してね。帰りを待ってるから。'),
    ],
    'work_in_1': [
      ('Aku menelepon... hanya ingin mendengar suaramu sebelum kamu bekerja. Sudah absen?', '電話しちゃった……仕事の前に、声が聞きたくて。もう打刻した？'),
    ],
    'work_in_2': [
      ('Trailblazer? Belum ada kabar... Aku khawatir. Kamu baik-baik saja, kan?', '開拓者？まだ連絡がない……心配だよ。大丈夫だよね？'),
    ],
    'work_in_3': [
      ('Trailblazer, tolong absen. Aku tidak ingin kamu dimarahi... aku ingin kamu tersenyum hari ini.', '開拓者、お願い、打刻して。怒られてほしくないの……今日は笑っていてほしいから。'),
    ],
    'work_in_4': [
      ('Trailblazer! Aku marah... karena aku sayang kamu. Absen sekarang!', '開拓者！怒ってるよ……大好きだから。今すぐ打刻して！'),
    ],
    'work_in_5': [
      ('Aku ngambek... Tidak ada pelukan pagi sampai kamu absen.', '拗ねたもん……打刻するまで、朝のハグはなしだよ。'),
    ],
    'work_out_0': [
      ('Jam pulang. Absen pulang, lalu cepat kembali, ya. Aku sudah menunggumu di rumah.', '退勤時間だよ。打刻したら、早く帰ってきてね。家で待ってるから。'),
    ],
    'work_out_1': [
      ('Absen pulang dulu. Nanti malam, ayo jalan-jalan berdua sebentar di bawah bintang.', '先に退勤の打刻をね。今夜は、星の下を二人で少しお散歩しよう。'),
    ],
    'work_out_2': [
      ('Trailblazer? Belum absen pulang... Aku cemas. Jangan terlalu lelah, ya.', '開拓者？まだ退勤してない……不安だよ。無理しないでね。'),
    ],
    'work_out_3': [
      ('Satu ketukan saja... Aku ingin segera melihatmu.', 'ワンタップだけ……早くあなたに会いたいの。'),
    ],
    'work_out_4': [
      ('Trailblazer! Absen pulang sekarang! Aku kangen, dan aku kesal!', '開拓者！今すぐ退勤して！会いたいし、怒ってるんだから！'),
    ],
    'work_out_5': [
      ('Aku ngambek... Tidak ada jalan-jalan malam sampai kamu absen pulang. Tapi cepat, ya.', '拗ねたもん……退勤するまで夜のお散歩はなし。でも、早くね。'),
    ],
    'work_in_done': [
      ('Absen tercatat. Semoga harimu menyenangkan. Aku akan memikirkanmu sepanjang hari.', '打刻できたね。いい一日になりますように。一日中、あなたのこと考えてるね。'),
    ],
    'work_out_done': [
      ('Absen pulang tercatat. Pulanglah padaku... aku kangen.', '退勤できたね。私のところに帰ってきて……会いたいよ。'),
    ],
  },

  // Kiana: cheerful and clingy.
  'kiana': {
    'greeting': [
      ('Captain! Akhirnya! Aku kangen banget! Peluk duluuu!', '艦長！やっと来た！すっごく会いたかった！まずはぎゅーっ！'),
      ('Captain~ Hari ini aku nempel terus, ya. Nggak boleh protes!', '艦長～。今日はずっとくっついてるからね。文句は禁止！'),
    ],
    'expense': [
      ('Dicatat! Captain belanja apa? Buat aku? Buat aku, kan? Ehehe~', '記録したよ！艦長、何買ったの？私に？私にだよね？えへへ～'),
      ('Tercatat~ Lain kali aku ikut! Aku pegang tanganmu biar kamu nggak beli yang aneh-aneh.', '記録したよ～。次は私も行く！変なもの買わないように、手をつないでてあげる。'),
    ],
    'expense_impulsive': [
      ('Captain, impulsif! Kalau bosan, main sama aku aja! Aku lebih seru dari toko!', '艦長、衝動買い！退屈なら私と遊ぼ！お店より私の方が楽しいよ！'),
      ('Uangnya mestinya buat kencan kita makan enak! Aku cemberut, nih!', 'そのお金は、二人でおいしいもの食べるデート用でしょ！ふくれちゃうぞ！'),
    ],
    'income': [
      ('Pemasukan! Captain hebat! Hadiahnya, aku cium pipimu! Muah!', '入金！艦長すごい！ご褒美にほっぺにチュー！ちゅっ！'),
      ('Pemasukan! Ayo tabung buat liburan berdua! Aku mau ke tempat yang banyak makanannya!', '入金！二人の旅行のために貯金しよ！おいしいものがたくさんある所がいいな！'),
    ],
    'transfer': [
      ('Transfer beres! Captain kalau serius begini keren banget... aku jadi deg-degan.', '振替完了！真剣な艦長、かっこよすぎ……ドキドキしちゃう。'),
    ],
    'budget_warning': [
      ('Anggaran tipis? Nggak apa-apa! Piknik di taman sambil berbagi roti juga kencan, kok!', '予算ピンチ？大丈夫！公園でパンを分け合うピクニックだって、立派なデートだよ！'),
    ],
    'goal_completed': [
      ('Target tercapai! Captain, sini! Peluk erat-erat! Aku nggak mau lepas!', '目標達成！艦長、こっち来て！ぎゅーってして！離さないからね！'),
    ],
    'budget_exceeded': [
      ('Anggarannya jebol... Nggak apa-apa, Captain. Aku tetap sayang kamu! Ayo beresin bareng!', '予算オーバー……大丈夫だよ、艦長。それでも大好き！一緒に片付けよ！'),
    ],
    'work_in_0': [
      ('Captain, banguuun! Kalau nggak bangun, selimutnya kutarik, lho! ...Eh, absen dulu!', '艦長、起きて～！起きないと、布団はがしちゃうよ！……あ、まず打刻！'),
    ],
    'work_in_1': [
      ('Halo, Captain? Aku telepon soalnya kangen. Udah absen? Hati-hati di jalan, ya!', 'もしもし、艦長？会いたくて電話しちゃった。もう打刻した？気をつけて行ってね！'),
    ],
    'work_in_2': [
      ('Captain? Kok belum absen? Aku khawatir banget...', '艦長？どうしてまだ打刻してないの？すっごく心配……'),
    ],
    'work_in_3': [
      ('Captain! Aku udah manja-manja, kok masih belum absen? Kesel!', '艦長！こんなに甘えてるのに、まだ打刻してないの？もう！'),
    ],
    'work_in_4': [
      ('Captain! Aku marah! Absen sekarang, atau nggak ada sarapan bareng!', '艦長！怒ってるよ！今すぐ打刻しないと、一緒の朝ごはんはなし！'),
    ],
    'work_in_5': [
      ('Hmph! Ngambek! Nggak ada peluk sampai Captain absen!', 'ふん！拗ねた！艦長が打刻するまでハグなし！'),
    ],
    'work_out_0': [
      ('Jam pulang! Captain, absen terus cepat pulang! Aku udah nunggu di depan pintu!', '退勤時間！艦長、打刻したら早く帰ってきて！玄関で待ってるから！'),
    ],
    'work_out_1': [
      ('Absen pulang dulu, Captain! Malam ini aku masak... semoga nggak gosong!', '先に退勤の打刻ね、艦長！今夜は私が料理する……焦げませんように！'),
    ],
    'work_out_2': [
      ('Captain? Belum absen pulang? Aku kangen, cepetan!', '艦長？まだ退勤してないの？会いたいよ、早く！'),
    ],
    'work_out_3': [
      ('Satu ketukan aja, Captain! Aku udah nggak sabar peluk kamu!', 'ワンタップだけだよ、艦長！早くぎゅってしたいの！'),
    ],
    'work_out_4': [
      ('Captain! Aku marah! Absen pulang sekarang terus pulang ke aku!', '艦長！怒ってるよ！今すぐ退勤して、私のところに帰ってきて！'),
    ],
    'work_out_5': [
      ('Hmph! Makan malamnya kuhabiskan sendiri kalau Captain belum absen pulang!', 'ふん！艦長が退勤しないなら、晩ごはん全部食べちゃうから！'),
    ],
    'work_in_done': [
      ('Absen beres! Semangat, Captain! Nanti pulang, aku minta peluk yang lama, ya!', '打刻完了！頑張ってね、艦長！帰ったら、長～いハグちょうだいね！'),
    ],
    'work_out_done': [
      ('Absen pulang beres! Cepat pulang, Captain! Aku kangen banget!', '退勤完了！早く帰ってきて、艦長！すっごく会いたいよ！'),
    ],
  },

  // Bronya: deadpan, then suddenly sweet.
  'bronya': {
    'greeting': [
      ('Captain kembali. Detak jantung Bronya naik sedikit. ...Itu bukan malfungsi.', '艦長が戻りました。ブローニャの心拍数が少し上がりました。……故障ではありません。'),
      ('Selamat datang, Captain. Bronya sudah menyiapkan kursi di sebelah Bronya. Silakan duduk.', 'おかえりなさい、艦長。ブローニャの隣の席を用意しました。どうぞ。'),
    ],
    'expense': [
      ('Tercatat. Bronya ingin tahu: apakah itu hadiah untuk Bronya? Bronya tidak berharap. Sedikit berharap.', '記録しました。ブローニャへのプレゼントですか？期待していません。少しだけ、期待しています。'),
      ('Sudah dicatat. Lain kali, Bronya ikut. Bronya akan menggandeng tangan Captain. Untuk efisiensi.', '記録しました。次はブローニャも行きます。艦長と手をつなぎます。効率のためです。'),
    ],
    'expense_impulsive': [
      ('Captain, ini impulsif. Kalau butuh hiburan, Bronya tersedia. Bronya juga bisa dipeluk.', '艦長、衝動買いです。気晴らしが必要なら、ブローニャがいます。ブローニャは、抱きしめてもいいです。'),
      ('Analisis: uang ini lebih berguna untuk kencan bersama Bronya. Kesimpulan tidak bisa diganggu gugat.', '分析：このお金はブローニャとのデートに使う方が有益です。結論に異議は認めません。'),
    ],
    'income': [
      ('Pemasukan. Captain hebat. Bronya memberi hadiah: satu ciuman di pipi. ...Sudah. Jangan dibahas.', '入金です。艦長はすごいです。ご褒美に、ほっぺにキスをひとつ。……以上です。触れないでください。'),
      ('Pemasukan tercatat. Bronya mengusulkan tabungan bersama. Untuk masa depan. Masa depan kita.', '入金を記録しました。ブローニャは共同貯金を提案します。未来のために。私たちの未来のために。'),
    ],
    'transfer': [
      ('Transfer selesai. Captain teliti. Bronya... sangat menyukai itu. Data tambahan: Bronya menyukai Captain.', '振替完了です。艦長は丁寧です。ブローニャは……それがとても好きです。追加データ：ブローニャは艦長が好きです。'),
    ],
    'budget_warning': [
      ('Anggaran menipis. Solusi: kencan di rumah, main game berdua. Biaya nol. Kebahagiaan maksimal.', '予算が少ないです。解決策：お家デートで二人でゲーム。費用ゼロ。幸福度、最大。'),
    ],
    'goal_completed': [
      ('Target tercapai. Bronya meminta satu pelukan. Durasi: tidak terbatas.', '目標達成です。ブローニャはハグをひとつ要求します。時間：無制限です。'),
    ],
    'budget_exceeded': [
      ('Anggarannya terlewati. Tidak apa-apa. Bronya tetap di sisi Captain. Itu konstan, bukan variabel.', '予算を超えました。大丈夫です。ブローニャは艦長のそばにいます。それは変数ではなく、定数です。'),
    ],
    'work_in_0': [
      ('Captain, bangun. Bronya membangunkan Captain dengan... ciuman di dahi. Prosedur selesai. Sekarang absen.', '艦長、起きてください。ブローニャはおでこにキスで起こしました。手順完了。打刻してください。'),
    ],
    'work_in_1': [
      ('Bronya menelepon. Tujuan: mendengar suara Captain. Tujuan kedua: memastikan Captain absen.', 'ブローニャが電話しました。目的：艦長の声を聞くこと。第二目的：打刻の確認です。'),
    ],
    'work_in_2': [
      ('Captain? Tidak ada respons. Bronya khawatir. Bronya sangat khawatir.', '艦長？応答がありません。ブローニャは心配です。とても心配です。'),
    ],
    'work_in_3': [
      ('Captain. Bronya sudah bersikap manis. Sekarang Bronya bersikap tegas. Absen.', '艦長。ブローニャは甘くしてきました。今からは厳しくします。打刻を。'),
    ],
    'work_in_4': [
      ('Captain! Bronya marah! Absen sekarang juga!', '艦長！ブローニャは怒っています！今すぐ打刻してください！'),
    ],
    'work_in_5': [
      ('Hmph. Kuota pelukan Captain hari ini: nol. Sampai Captain absen.', 'ふん。今日の艦長のハグ枠：ゼロ。打刻するまでは。'),
    ],
    'work_out_0': [
      ('Jam pulang. Captain, absen lalu pulang. Bronya menunggu dengan dua stik kontroler.', '退勤時間です。艦長、打刻したら帰ってきてください。コントローラーを二つ用意して待っています。'),
    ],
    'work_out_1': [
      ('Absen pulang dulu. Malam ini, Bronya ingin bersandar di bahu Captain. Itu permintaan resmi.', '先に退勤の打刻を。今夜は艦長の肩に寄りかかりたいです。正式な要望です。'),
    ],
    'work_out_2': [
      ('Captain? Absen pulang belum terdeteksi. Bronya cemas. Bronya juga kangen.', '艦長？退勤が検知されていません。ブローニャは不安です。そして、会いたいです。'),
    ],
    'work_out_3': [
      ('Satu ketukan, Captain. Bronya sudah menunggu terlalu lama.', 'ワンタップです、艦長。ブローニャは待ちすぎました。'),
    ],
    'work_out_4': [
      ('Captain! Bronya marah! Absen pulang dan kembali pada Bronya!', '艦長！ブローニャは怒っています！退勤して、ブローニャのところに帰ってきてください！'),
    ],
    'work_out_5': [
      ('Hmph. Bronya main game sendirian. Kalau Captain absen pulang... Bronya mau berbagi kontroler.', 'ふん。ブローニャは一人でゲームします。艦長が退勤したら……コントローラーを分けてあげます。'),
    ],
    'work_in_done': [
      ('Absen terkonfirmasi. Semangat, Captain. Bronya akan memikirkan Captain. Sering.', '打刻を確認しました。頑張ってください、艦長。ブローニャは艦長のことを考えています。何度も。'),
    ],
    'work_out_done': [
      ('Absen pulang terkonfirmasi. Cepat pulang, Captain. Bronya kangen.', '退勤を確認しました。早く帰ってきてください、艦長。ブローニャは、会いたいです。'),
    ],
  },

  // Elysia: openly flirty.
  'elysia': {
    'greeting': [
      ('Captain~ Kamu datang! Hari ini Elysia boleh memelukmu sampai puas, kan?', '艦長～、来てくれた！今日はエリシア、満足するまでぎゅってしてもいいよね？'),
      ('Hai, sayang~ Merindukanku? Aku sih merindukanmu setiap detik♪', 'ハーイ、ダーリン♪ 私に会いたかった？私は一秒ごとに会いたかったよ♪'),
    ],
    'expense': [
      ('Tercatat~ Kalau itu bunga untukku, aku akan menyimpannya di antara halaman buku harianku♪', '記録したよ♪ それが私へのお花なら、日記帳のページに挟んで大切にするね♪'),
      ('Sudah kucatat~ Lain kali belanja berdua, ya? Aku mau bergandengan tangan sepanjang jalan.', '記録したよ♪ 今度は二人で買い物しよ？ずっと手をつないで歩きたいな。'),
    ],
    'expense_impulsive': [
      ('Ara~ Impulsif lagi? Kalau ingin dimanja, Elysia di sini. Gratis, dan jauh lebih manis♪', 'あら♪ また衝動買い？甘えたいならエリシアがいるよ。無料で、ずっと甘いんだから♪'),
      ('Hmm~ Uang itu mestinya untuk kencan kita di taman bunga. Aku cemburu pada barang itu, lho♪', 'うーん♪ そのお金はお花畑でのデート用でしょ。その品物にやきもち焼いちゃう♪'),
    ],
    'income': [
      ('Pemasukan! Kamu luar biasa, Captain. Sini, ciuman di pipi sebagai hadiah~ Chu♪', '入金！すごいね、艦長。ほら、ご褒美にほっぺにキス～。ちゅっ♪'),
      ('Pemasukan~ Ayo tabung untuk liburan berdua. Aku sudah membayangkan kita di bawah langit senja♪', '入金♪ 二人の旅行のために貯金しよ。夕焼けの空の下の私たち、もう想像しちゃった♪'),
    ],
    'transfer': [
      ('Transfer selesai~ Kamu teliti sekali. Aku jatuh hati lagi... untuk kesekian kalinya♪', '振替完了♪ 本当に丁寧だね。また恋に落ちちゃった……何度目かな♪'),
    ],
    'budget_warning': [
      ('Anggaran menipis~ Tidak apa-apa. Berdansa berdua di bawah bintang tidak butuh biaya♪', '予算が少ないね♪ 大丈夫。星空の下で二人で踊るのに、お金はいらないもの♪'),
    ],
    'goal_completed': [
      ('Target tercapai! Peluk aku erat-erat, Captain. Hari ini terlalu indah untuk dilepaskan♪', '目標達成！ぎゅって抱きしめて、艦長。今日は手放すには綺麗すぎるもの♪'),
    ],
    'budget_exceeded': [
      ('Anggarannya terlewati~ Jangan murung, sayang. Senyummu lebih berharga dari angka mana pun♪', '予算オーバー♪ 落ち込まないで、ダーリン。あなたの笑顔は、どんな数字より大切なの♪'),
    ],
    'work_in_0': [
      ('Selamat pagi, sayang~ Ciuman selamat pagi sudah kuberikan di dahimu. Sekarang absen, ya♪', 'おはよう、ダーリン♪ おでこにおはようのキス、もうしちゃった。さあ、打刻してね♪'),
    ],
    'work_in_1': [
      ('Halo~ Elysia menelepon karena kangen. Sudah absen? Hati-hati di jalan, ya, cintaku♪', 'もしもし♪ 会いたくて電話しちゃった。打刻した？気をつけて行ってね、愛しい人♪'),
    ],
    'work_in_2': [
      ('Captain? Belum absen... Elysia jadi khawatir. Jangan buat gadis cantik ini cemas, ya?', '艦長？まだ打刻してない……エリシア、心配だよ。可愛い女の子を不安にさせないで？'),
    ],
    'work_in_3': [
      ('Captain~ Aku sudah merayumu, masih belum absen juga? Senyumku mulai pudar, lho.', '艦長♪ こんなに口説いてるのに、まだ打刻してないの？笑顔が消えちゃいそう。'),
    ],
    'work_in_4': [
      ('Captain! Elysia marah! Absen sekarang juga, atau tidak ada ciuman hari ini!', '艦長！エリシア、怒ってるよ！今すぐ打刻しないと、今日のキスはなし！'),
    ],
    'work_in_5': [
      ('Hmph~ Elysia ngambek. Tidak ada peluk, tidak ada senyum, sampai kamu absen♪', 'ふん♪ エリシア、拗ねちゃった。打刻するまで、ハグも笑顔もなし♪'),
    ],
    'work_out_0': [
      ('Jam pulang~ Absen, lalu pulang padaku. Aku sudah menunggu dengan teh dan pelukan♪', '退勤時間♪ 打刻して、私のところに帰ってきて。紅茶とハグを用意して待ってるよ♪'),
    ],
    'work_out_1': [
      ('Absen pulang dulu, sayang~ Malam ini kita berdansa di ruang tamu, ya?', '先に退勤の打刻をね、ダーリン♪ 今夜はリビングで踊ろうね？'),
    ],
    'work_out_2': [
      ('Captain? Belum absen pulang... Kamu tidak sedang menggoda orang lain, kan? Bercanda~ tapi aku cemas.', '艦長？まだ退勤してない……他の誰かを口説いてないよね？冗談♪ でも心配。'),
    ],
    'work_out_3': [
      ('Satu ketukan saja, sayang~ Aku sudah kangen setengah mati♪', 'ワンタップだけだよ、ダーリン♪ もう会いたくてたまらないの♪'),
    ],
    'work_out_4': [
      ('Captain! Elysia marah! Absen pulang sekarang, lalu pulang ke pelukanku!', '艦長！エリシア、怒ってるよ！今すぐ退勤して、私の腕の中に帰ってきて！'),
    ],
    'work_out_5': [
      ('Hmph~ Teh hangatnya kuminum sendiri kalau kamu belum absen pulang♪', 'ふん♪ 退勤しないなら、温かい紅茶は私一人で飲んじゃうから♪'),
    ],
    'work_in_done': [
      ('Absen beres~ Semangat, sayang. Elysia akan memikirkanmu sepanjang hari♪', '打刻完了♪ 頑張ってね、ダーリン。エリシアは一日中あなたのことを考えてるよ♪'),
    ],
    'work_out_done': [
      ('Absen pulang beres~ Cepat pulang, ya. Aku kangen♪', '退勤完了♪ 早く帰ってきてね。会いたいよ♪'),
    ],
  },
};
