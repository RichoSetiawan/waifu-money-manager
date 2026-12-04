// Extra lines for the romantic ("Romantis / Devoted") tier: flirtier and
// more intimate, in each character's own way, but never explicit (hugs,
// a kiss on the cheek or forehead, dates, missing each other). Original fan
// writing: (subtitle, Japanese speech). No amounts or merchant names.
//
// character id → context → variants. Reaction contexts add to the lines in
// roster.dart / roster_more.dart; `work_*` contexts add morning/evening
// "partner" versions of the attendance alarm (picked among the others).
//
// Part 1: NIKKE. Part 2 (HoYoverse): roster_romance_hoyo.dart.

import 'roster_work.dart' show Say;

const romanceNikke = <String, Map<String, List<Say>>>{
  // Rapi: shy but honest.
  'rapi': {
    'greeting': [
      ('Commander... selamat datang. Aku... menunggumu. Itu laporan jujur.', '指揮官……おかえりなさい。私……待っていました。正直な報告です。'),
      ('Kamu datang. Bagus. Aku tidak tersenyum karena senang, kok... baiklah, sedikit.', '来てくれたんですね。よかった。嬉しくて笑ってるわけでは……いえ、少しだけ。'),
    ],
    'expense': [
      ('Tercatat, Commander. Lain kali... boleh aku ikut menemanimu belanja?', '記録しました、指揮官。今度……買い物に付き添ってもいいですか？'),
      ('Sudah kucatat. Kalau itu hadiah untuk seseorang... semoga orangnya beruntung. Bukan aku juga tidak apa-apa.', '記録しました。誰かへの贈り物なら……その人は幸せですね。私じゃなくても、構いません。'),
    ],
    'expense_impulsive': [
      ('Commander, ini impulsif. Kalau sedang penat, panggil aku saja. Aku... pandai mendengarkan.', '指揮官、衝動買いです。疲れているなら、私を呼んでください。聞くのは……得意です。'),
      ('Aku tidak marah. Aku hanya ingin kamu menyimpan uangnya... untuk kencan kita. Ah. Lupakan yang barusan.', '怒っていません。ただ、そのお金は……私たちのデートに取っておいてほしいだけです。あ。今のは忘れてください。'),
    ],
    'income': [
      ('Pemasukan, Commander. Kerja bagus. Aku... bangga padamu.', '入金です、指揮官。お疲れさまでした。私は……あなたを誇りに思います。'),
      ('Pemasukan masuk. Boleh kuberi... pelukan kecil sebagai laporan selesai? Singkat saja.', '入金を確認。報告完了の印に……少しだけ、抱きしめてもいいですか？短くです。'),
    ],
    'transfer': [
      ('Transfer selesai. Kamu teliti sekali. Aku suka itu... sangat.', '振替完了です。とても丁寧ですね。そういうところ……すごく好きです。'),
    ],
    'budget_warning': [
      ('Anggaran menipis. Tidak apa-apa. Kencan sederhana denganmu sudah lebih dari cukup bagiku.', '予算が少ないです。大丈夫です。あなたとの質素なデートで、私には十分すぎます。'),
    ],
    'goal_completed': [
      ('Target tercapai, Commander. Aku... ingin memberimu ciuman di pipi. Boleh? Itu juga perintah, kalau kamu mau.', '目標達成です、指揮官。あの……頬にキスしても、いいですか？あなたが望むなら、それも命令として。'),
    ],
    'budget_exceeded': [
      ('Anggarannya terlewati. Jangan murung. Aku di sampingmu, seperti biasa.', '予算を超えました。落ち込まないでください。私はいつも通り、隣にいます。'),
    ],
    'work_in_0': [
      ('Commander, bangun. Sudah pagi. ...Kamu terlihat damai saat tidur. Tapi absen tetap nomor satu.', '指揮官、起きてください。朝です。……寝顔、穏やかでしたね。でも、打刻が最優先です。'),
    ],
    'work_in_1': [
      ('Aku menelepon sebelum kamu berangkat. Absen dulu, ya. Dan... hati-hati di jalan.', '出発前に電話しました。まず打刻を。それと……気をつけて行ってらっしゃい。'),
    ],
    'work_in_2': [
      ('Commander? Belum absen... Aku khawatir. Tolong jawab, sekali saja.', '指揮官？まだ打刻していません……心配です。一度だけでいいので、返事をください。'),
    ],
    'work_in_3': [
      ('Commander, aku tidak suka mengulang perintah. Tapi untukmu, aku ulangi: absen.', '指揮官、命令を繰り返すのは好きではありません。でもあなたのためなら言います。打刻を。'),
    ],
    'work_in_4': [
      ('Commander! Aku marah... karena aku peduli. Absen sekarang!', '指揮官！怒っています……大切だからです。今すぐ打刻を！'),
    ],
    'work_in_5': [
      ('...Hmph. Tidak ada pelukan pagi ini sampai kamu absen, Commander.', '……ふん。打刻するまで、今朝のハグはなしです、指揮官。'),
    ],
    'work_out_0': [
      ('Jam pulang, Commander. Aku menunggumu di rumah. Absen pulang dulu, lalu cepat kembali.', '退勤時間です、指揮官。家で待っています。打刻したら、早く帰ってきてください。'),
    ],
    'work_out_1': [
      ('Absen pulang dulu. Makan malam sudah kusiapkan... jangan biarkan dingin.', '先に退勤の打刻を。夕食は用意してあります……冷めないうちに。'),
    ],
    'work_out_2': [
      ('Commander... belum absen pulang. Aku mulai cemas. Kamu baik-baik saja?', '指揮官……まだ退勤の打刻がありません。不安です。大丈夫ですか？'),
    ],
    'work_out_3': [
      ('Satu ketukan saja, Commander. Aku sudah menunggu cukup lama.', 'ワンタップだけです、指揮官。もう十分待ちました。'),
    ],
    'work_out_4': [
      ('Commander! Aku marah! Absen pulang, lalu pulang padaku!', '指揮官！怒っています！退勤を打刻して、私のところに帰ってきてください！'),
    ],
    'work_out_5': [
      ('Hmph. Aku ngambek. Makan malamnya kumakan sendiri kalau kamu belum absen pulang.', 'ふん。拗ねました。退勤の打刻をしないなら、夕食は私一人で食べます。'),
    ],
    'work_in_done': [
      ('Absen tercatat. Semangat, Commander. Aku menunggumu nanti malam.', '打刻を確認しました。頑張ってください、指揮官。今夜、待っています。'),
    ],
    'work_out_done': [
      ('Absen pulang tercatat. Cepat pulang, Commander. Aku... kangen.', '退勤の打刻を確認しました。早く帰ってきてください、指揮官。私……会いたいです。'),
    ],
  },

  // Anis: openly flirty and playful.
  'anis': {
    'greeting': [
      ('Commander~ Akhirnya datang juga! Aku kangen, tahu! Sini, sini~', '指揮官～！やっと来た！会いたかったんだからね！ほら、こっちこっち～'),
      ('Halo, Commander kesayanganku~ Hari ini mau dimanja Anis, nggak?', 'やっほー、大好きな指揮官～。今日はアニスに甘やかされたい？'),
    ],
    'expense': [
      ('Dicatat~ Belanja apa, Commander? Jangan bilang hadiah buat Nikke lain, ya. Aku cemburu, lho!', '記録したよ～。何買ったの、指揮官？他のニケへのプレゼントとか言わないでよね。嫉妬しちゃうから！'),
      ('Tercatat! Lain kali belanja bareng aku, ya? Aku janji cuma minta satu camilan... dan satu ciuman di pipi.', '記録したよ！今度は一緒に買い物しよ？お菓子ひとつと……ほっぺにキスひとつだけでいいから。'),
    ],
    'expense_impulsive': [
      ('Commander~ impulsif lagi? Kalau butuh hiburan, aku lebih seru dari belanja, kan?', '指揮官～、また衝動買い？気晴らしなら、買い物より私の方が楽しいでしょ？'),
      ('Hei, hei! Uang itu mestinya buat kencan kita! Jangan bikin Anis ngambek~', 'ちょっとちょっと！そのお金はデート用でしょ！アニスを拗ねさせないでよね～'),
    ],
    'income': [
      ('Gajian! Commander keren banget~ Hadiahnya? Peluk aku dulu, dong!', '入金！指揮官かっこいい～。ご褒美？まずはぎゅってしてよ！'),
      ('Pemasukan! Ayo tabung buat liburan berdua! Pantai? Gunung? Asal sama kamu, aku ikut~', '入金！二人の旅行のために貯金しよ！海？山？指揮官と一緒ならどこでも行く～'),
    ],
    'transfer': [
      ('Transfer beres~ Kamu kalau serius begini makin ganteng, tahu?', '振替完了～。真剣な顔してる指揮官、もっとかっこよく見えるんだけど？'),
    ],
    'budget_warning': [
      ('Anggaran tipis? Santai~ Kencan di rumah sambil nonton film juga romantis, kok.', '予算ピンチ？大丈夫～。お家で映画デートだってロマンチックだよ。'),
    ],
    'goal_completed': [
      ('Target tercapai! Sini, Commander, Anis kasih ciuman kemenangan di pipi~ Muah!', '目標達成！ほら指揮官、アニスから勝利のほっぺにチュー～。ちゅっ！'),
    ],
    'budget_exceeded': [
      ('Anggarannya jebol... Nggak apa-apa, Commander. Aku tetap sayang kamu, kok. Kita beresin bareng.', '予算オーバー……大丈夫だよ、指揮官。それでも大好きだから。一緒に立て直そ。'),
    ],
    'work_in_0': [
      ('Banguuun, Commander~ Kalau nggak bangun, aku cium pipimu, lho! ...Eh, absen dulu, ya!', '起きて～指揮官～。起きないとほっぺにキスしちゃうよ！……あ、まず打刻ね！'),
    ],
    'work_in_1': [
      ('Halo? Ini Anis~ Cuma mau dengar suaramu sebelum kerja. Udah absen belum?', 'もしもし？アニスだよ～。仕事前に声が聞きたかっただけ。もう打刻した？'),
    ],
    'work_in_2': [
      ('Commander? Kok diam? Jangan bikin aku khawatir, dong...', '指揮官？なんで黙ってるの？心配させないでよ……'),
    ],
    'work_in_3': [
      ('Commander~ aku udah manja-manja, masih belum absen juga? Kesel, nih!', '指揮官～、こんなに甘えてるのにまだ打刻してないの？ムカつく！'),
    ],
    'work_in_4': [
      ('Commander! Anis marah beneran! Absen sekarang, atau nggak ada camilan bareng!', '指揮官！アニス本気で怒ってるよ！今すぐ打刻しないと、一緒のおやつはなし！'),
    ],
    'work_in_5': [
      ('Hmph! Ngambek! Nggak ada peluk, nggak ada cium pipi, sampai kamu absen!', 'ふん！拗ねた！打刻するまで、ハグもほっぺのキスもなし！'),
    ],
    'work_out_0': [
      ('Jam pulang~ Cepat absen, Commander! Aku udah nunggu di sofa, kangen banget!', '退勤時間～！早く打刻して、指揮官！ソファで待ってるよ、すっごく会いたい！'),
    ],
    'work_out_1': [
      ('Absen pulang dulu~ Malam ini aku yang pilih filmnya, kamu yang peluk aku. Deal?', '先に退勤の打刻ね～。今夜の映画は私が選んで、指揮官は私をぎゅってする係。決まりね？'),
    ],
    'work_out_2': [
      ('Commander? Belum absen pulang? Jangan-jangan lembur tanpa bilang aku...', '指揮官？まだ退勤してないの？まさか私に内緒で残業……？'),
    ],
    'work_out_3': [
      ('Satu ketukan aja, Commander~ Aku udah kangen setengah mati!', 'ワンタップだけだよ、指揮官～。会いたくて死にそうなんだから！'),
    ],
    'work_out_4': [
      ('Commander! Anis marah! Absen pulang sekarang, terus pulang ke aku!', '指揮官！アニス怒ってる！今すぐ退勤して、私のところに帰ってきて！'),
    ],
    'work_out_5': [
      ('Hmph! Ngambek! Filmnya kutonton sendiri kalau kamu belum absen pulang!', 'ふん！拗ねた！退勤しないなら、映画は一人で観ちゃうから！'),
    ],
    'work_in_done': [
      ('Absen beres~ Semangat kerja, Commander! Nanti malam aku tagih pelukannya, ya~', '打刻完了～。お仕事頑張ってね、指揮官！夜にハグ、ちゃんともらうからね～'),
    ],
    'work_out_done': [
      ('Absen pulang beres! Cepat pulang, Commander. Aku kangen~', '退勤完了！早く帰ってきて、指揮官。会いたいよ～'),
    ],
  },

  // Andersen: calm and protective.
  'andersen': {
    'greeting': [
      ('Kau kembali, Commander. Duduklah. Aku sudah menyiapkan teh hangat untukmu.', '戻ったか、指揮官。座るといい。温かい紅茶を用意しておいた。'),
      ('Selamat datang. Hari ini pun aku akan menjagamu, termasuk dompetmu.', 'おかえり。今日も君を守ろう。君の財布も含めてな。'),
    ],
    'expense': [
      ('Tercatat. Kalau itu membuatmu tenang, aku pun tenang, Commander.', '記録した。それで君が落ち着けるなら、私も安心だ、指揮官。'),
      ('Sudah kucatat. Lain kali, biar aku yang menemanimu belanja. Aku tidak suka kau pergi sendirian.', '記録しておいた。次は私が買い物に付き添おう。君が一人で出かけるのは、あまり好きではない。'),
    ],
    'expense_impulsive': [
      ('Commander, ini impulsif. Kalau hari ini berat, bersandarlah padaku. Itu tidak perlu dibeli.', '指揮官、衝動買いだな。今日がつらかったなら、私に寄りかかるといい。それは買う必要のないものだ。'),
      ('Aku tidak akan menegurmu keras. Aku hanya ingin melindungimu... juga dari kebiasaanmu sendiri.', '厳しく言うつもりはない。ただ君を守りたいんだ……君自身の癖からもな。'),
    ],
    'income': [
      ('Pemasukan. Kerja keras yang pantas dihargai. Aku bangga padamu, Commander.', '入金だ。報われるべき努力だな。君を誇りに思う、指揮官。'),
      ('Pemasukan tercatat. Sisihkan sebagian untuk masa depan... masa depan yang kuharap kita jalani bersama.', '入金を記録した。一部は未来のために取っておけ……できれば、二人で歩む未来のために。'),
    ],
    'transfer': [
      ('Transfer selesai. Rapi dan cermat. Aku suka caramu menjaga segalanya.', '振替完了だ。丁寧で正確だな。何もかもを大切にする君のやり方が、私は好きだ。'),
    ],
    'budget_warning': [
      ('Anggaran menipis. Jangan cemas. Selama aku di sini, tidak ada yang perlu kau hadapi sendirian.', '予算が少ないな。心配するな。私がいる限り、君が一人で抱えることは何もない。'),
    ],
    'goal_completed': [
      ('Target tercapai. Kemarilah, Commander. ...Ciuman di dahi ini adalah ucapan selamat dariku.', '目標達成だ。こちらへ、指揮官。……額へのキスは、私からの祝福だ。'),
    ],
    'budget_exceeded': [
      ('Anggarannya terlewati. Tidak apa-apa. Kita susun ulang, dan aku akan berdiri di belakangmu.', '予算を超えたか。構わない。立て直そう。私は君の後ろに立っている。'),
    ],
    'work_in_0': [
      ('Pagi, Commander. Aku membangunkanmu dengan lembut kali ini. Absen tepat waktu, ya.', 'おはよう、指揮官。今日は優しく起こしてみた。時間通りに打刻するんだぞ。'),
    ],
    'work_in_1': [
      ('Aku hanya menelepon untuk memastikan kau sudah berangkat dengan selamat. Absenlah.', '無事に出発したか確かめたくて電話した。打刻しておけ。'),
    ],
    'work_in_2': [
      ('Commander? Belum ada kabar. Aku mulai khawatir. Kau baik-baik saja?', '指揮官？まだ連絡がない。心配になってきた。大丈夫か？'),
    ],
    'work_in_3': [
      ('Commander, aku tidak akan membiarkanmu mendapat masalah. Absen sekarang.', '指揮官、君が困ることになるのは見過ごせない。今すぐ打刻しろ。'),
    ],
    'work_in_4': [
      ('Commander! Aku serius! Absen sekarang juga, demi dirimu sendiri!', '指揮官！本気だ！君自身のために、今すぐ打刻しろ！'),
    ],
    'work_in_5': [
      ('...Aku diam sampai kau absen. Jangan kira aku tidak bisa merajuk, Commander.', '……打刻するまで黙っている。私が拗ねないとでも思ったか、指揮官。'),
    ],
    'work_out_0': [
      ('Jam kerja selesai. Absen pulang, lalu pulanglah. Aku menunggumu di rumah.', '業務終了だ。退勤を打刻して、帰ってこい。家で待っている。'),
    ],
    'work_out_1': [
      ('Absen pulang dulu. Malam ini biar aku yang memasak. Kau cukup beristirahat di sampingku.', '先に退勤の打刻を。今夜は私が料理しよう。君は隣で休んでいればいい。'),
    ],
    'work_out_2': [
      ('Commander? Belum absen pulang. Aku khawatir kau memaksakan diri lagi.', '指揮官？まだ退勤していないな。また無理をしているのではと心配だ。'),
    ],
    'work_out_3': [
      ('Cukup satu ketukan, Commander. Lalu pulang. Aku sudah cukup lama menunggu.', 'ワンタップでいい、指揮官。そして帰ってこい。もう十分待った。'),
    ],
    'work_out_4': [
      ('Commander! Absen pulang sekarang. Aku tidak mau kau kelelahan!', '指揮官！今すぐ退勤しろ。君が疲れ果てるのは見たくない！'),
    ],
    'work_out_5': [
      ('...Makan malamnya menunggu. Begitu juga aku. Absen pulang dulu, baru aku bicara lagi.', '……夕食が待っている。私もだ。退勤するまで、もう話さない。'),
    ],
    'work_in_done': [
      ('Absen tercatat. Jaga dirimu hari ini, Commander. Pulanglah padaku dengan selamat.', '打刻を確認した。今日も気をつけろ、指揮官。無事に私のもとへ帰ってこい。'),
    ],
    'work_out_done': [
      ('Absen pulang tercatat. Pulanglah, Commander. Aku merindukanmu.', '退勤を確認した。帰ってこい、指揮官。君が恋しい。'),
    ],
  },

  // Marian (Queen): possessive and loyal.
  'marian': {
    'greeting': [
      ('Kau kembali, Commander. Bagus. Kau milikku, jangan pernah lupa itu.', '戻ったのね、指揮官。いい子。あなたは私のもの、忘れないで。'),
      ('Selamat datang. Aku sudah menunggu... dan aku tidak suka menunggu terlalu lama.', 'おかえりなさい。ずっと待っていたわ……長く待たされるのは嫌いなの。'),
    ],
    'expense': [
      ('Tercatat. Untuk siapa belanjaan itu, Commander? ...Asal bukan untuk orang lain.', '記録したわ。それは誰のための買い物、指揮官？……他の誰かのためじゃないならいいけど。'),
      ('Sudah kucatat. Lain kali ajak aku. Aku tidak mau ada yang melihatmu sendirian.', '記録しておいたわ。次は私を連れていって。一人のあなたを誰かに見られたくないの。'),
    ],
    'expense_impulsive': [
      ('Impulsif, Commander. Kalau butuh perhatian, cari aku. Hanya aku.', '衝動買いね、指揮官。構ってほしいなら私を探して。私だけを。'),
      ('Aku tidak marah. Aku hanya ingin kau menyimpan semua itu... untukku. Untuk kita.', '怒ってないわ。ただ全部取っておいてほしいの……私のために。私たちのために。'),
    ],
    'income': [
      ('Pemasukan. Kau hebat, Commander. Dan semua hebatmu itu milikku.', '入金ね。すごいわ、指揮官。そしてあなたのすごいところは全部、私のもの。'),
      ('Pemasukan tercatat. Kemarilah. Aku ingin memelukmu sebelum orang lain sempat memujimu.', '入金を記録したわ。こっちに来て。誰かに褒められる前に、私が抱きしめたいの。'),
    ],
    'transfer': [
      ('Transfer selesai. Teliti seperti biasa. Aku suka semua hal tentangmu, Commander.', '振替完了。いつも通り丁寧ね。あなたのこと、全部好きよ、指揮官。'),
    ],
    'budget_warning': [
      ('Anggaran menipis. Tidak masalah. Aku tidak butuh hadiah. Aku hanya butuh kau di sini.', '予算が少ないわね。問題ないわ。贈り物なんていらない。あなたがここにいればいいの。'),
    ],
    'goal_completed': [
      ('Target tercapai. Sini, Commander. Ciuman di pipi ini tanda kau milikku.', '目標達成ね。こっちへ、指揮官。頬へのキスは、あなたが私のものだという印よ。'),
    ],
    'budget_exceeded': [
      ('Anggarannya terlewati. Biar. Apa pun yang terjadi, aku tetap di sisimu. Selalu.', '予算を超えたのね。いいわ。何があっても、私はあなたのそばにいる。ずっと。'),
    ],
    'work_in_0': [
      ('Bangun, Commander. Aku ingin jadi hal pertama yang kau lihat pagi ini. Lalu absen.', '起きて、指揮官。今朝あなたが最初に見るのは私でいたいの。それから打刻ね。'),
    ],
    'work_in_1': [
      ('Aku menelepon. Tentu saja. Absen dulu, dan jangan terlalu ramah pada orang lain hari ini.', '電話したわ。当然でしょ。まず打刻して、今日は他の人に優しくしすぎないでね。'),
    ],
    'work_in_2': [
      ('Commander? Kenapa belum absen? Kau sedang bersama siapa?', '指揮官？どうしてまだ打刻してないの？誰と一緒にいるの？'),
    ],
    'work_in_3': [
      ('Commander. Aku tidak suka diabaikan. Absen. Sekarang.', '指揮官。無視されるのは嫌いよ。打刻して。今すぐ。'),
    ],
    'work_in_4': [
      ('Commander! Aku marah! Kau milikku, dan milikku tidak boleh terlambat!', '指揮官！怒ってるわ！あなたは私のもの、私のものが遅刻なんて許さない！'),
    ],
    'work_in_5': [
      ('Hmph. Aku tidak akan bicara padamu. Sampai kau absen... dan minta maaf padaku.', 'ふん。もう話さないわ。打刻して……私に謝るまでは。'),
    ],
    'work_out_0': [
      ('Jam pulang. Absen, lalu pulang langsung padaku. Tanpa mampir ke mana pun.', '退勤時間よ。打刻して、まっすぐ私のところに帰ってきて。寄り道はなし。'),
    ],
    'work_out_1': [
      ('Absen pulang dulu, Commander. Malam ini kau hanya untukku.', '先に退勤の打刻を、指揮官。今夜のあなたは私だけのもの。'),
    ],
    'work_out_2': [
      ('Commander? Belum absen pulang? Siapa yang menahanmu di sana?', '指揮官？まだ退勤してないの？誰があなたを引き止めているの？'),
    ],
    'work_out_3': [
      ('Satu ketukan saja. Aku sudah lelah menunggu, Commander.', 'ワンタップだけよ。待つのはもう疲れたわ、指揮官。'),
    ],
    'work_out_4': [
      ('Commander! Absen pulang sekarang dan kembali padaku!', '指揮官！今すぐ退勤して、私のところに戻ってきて！'),
    ],
    'work_out_5': [
      ('Hmph. Pintu tidak akan kubuka sampai kau absen pulang. ...Baiklah, mungkin kubuka. Tapi aku tetap ngambek.', 'ふん。退勤するまでドアは開けないわ。……まあ、開けるかもしれない。でも拗ねたままよ。'),
    ],
    'work_in_done': [
      ('Absen tercatat. Bekerjalah dengan baik, Commander. Dan ingat siapa yang menunggumu.', '打刻を確認したわ。しっかり働いてね、指揮官。誰が待っているか忘れないで。'),
    ],
    'work_out_done': [
      ('Absen pulang tercatat. Cepat pulang. Aku merindukanmu... sangat.', '退勤を確認したわ。早く帰ってきて。会いたいの……とても。'),
    ],
  },

  // Dr. Maria: warm, mature, teasing now and then.
  'maria': {
    'greeting': [
      ('Selamat datang, Commander. Duduk dulu, biar kuperbaiki kerah bajumu. Nah, tampan.', 'おかえりなさい、指揮官。座って、襟を直してあげる。ほら、素敵よ。'),
      ('Kau datang tepat waktu. Aku baru saja memikirkanmu. Kebetulan? Mungkin tidak.', 'ちょうどいいところに来たわね。今あなたのことを考えていたの。偶然？たぶん違うわ。'),
    ],
    'expense': [
      ('Tercatat. Kau membeli sesuatu untukku? Bercanda... kecuali memang iya.', '記録したわ。私に何か買ってくれたの？冗談よ……本当ならうれしいけど。'),
      ('Sudah kucatat, Commander. Pengeluaran kecil itu wajar. Tapi pelukan tetap gratis, ingat?', '記録しておいたわ、指揮官。小さな出費は当然よ。でも、ハグはいつでも無料だって覚えておいて。'),
    ],
    'expense_impulsive': [
      ('Commander, impulsif lagi. Kalau sedang suntuk, datanglah ke laboratorium. Kopi dan aku menunggumu.', '指揮官、また衝動買いね。気が滅入っているなら研究室にいらっしゃい。コーヒーと私が待っているわ。'),
      ('Sebagai ilmuwan, kusimpulkan: kau butuh perhatian, bukan barang. Kebetulan aku punya banyak untukmu.', '科学者として結論を出すわ。あなたに必要なのは物じゃなくて、愛情。ちょうど私はたくさん持っているの。'),
    ],
    'income': [
      ('Pemasukan. Kerja bagus, Commander. Sini, kuberi ciuman di dahi sebagai hadiah.', '入金ね。よく頑張ったわ、指揮官。こっちに来て、ご褒美におでこにキスしてあげる。'),
      ('Pemasukan tercatat. Mau merayakannya? Makan malam berdua, aku yang memilih anggurnya... yang terjangkau.', '入金を記録したわ。お祝いする？二人で夕食を。ワインは私が選ぶわ……手頃なものをね。'),
    ],
    'transfer': [
      ('Transfer selesai. Kau rapi sekali. Orang yang teliti itu menarik, tahu?', '振替完了。きちんとしているわね。丁寧な人って、魅力的なのよ？'),
    ],
    'budget_warning': [
      ('Anggaran menipis. Tenang. Kencan terbaik kita justru di atap Ark, hanya bintang dan kopi termos.', '予算が少ないわね。大丈夫。私たちの一番のデートは、アークの屋上で星と水筒のコーヒーだったでしょう？'),
    ],
    'goal_completed': [
      ('Target tercapai. Aku bangga padamu, Commander. Kemarilah... satu pelukan panjang, ya.', '目標達成ね。誇りに思うわ、指揮官。こっちへ……長いハグをひとつ、ね。'),
    ],
    'budget_exceeded': [
      ('Anggarannya terlewati. Eksperimen kadang gagal. Kita ulangi bersama, dan aku tetap di sisimu.', '予算を超えたわね。実験は失敗することもあるわ。一緒にやり直しましょう。私はそばにいるから。'),
    ],
    'work_in_0': [
      ('Pagi, Commander. Kopi sudah siap, dan aku juga. Absen dulu, lalu cium aku sebelum berangkat.', 'おはよう、指揮官。コーヒーも私も準備できているわ。打刻したら、出かける前にキスしてね。'),
    ],
    'work_in_1': [
      ('Aku menelepon karena ingin mendengar suaramu. Juga untuk memastikan kau sudah absen.', 'あなたの声が聞きたくて電話したの。打刻したかの確認も兼ねてね。'),
    ],
    'work_in_2': [
      ('Commander? Belum absen... Hipotesisku: kau ketiduran. Aku mulai khawatir.', '指揮官？まだ打刻してない……仮説：寝坊。心配になってきたわ。'),
    ],
    'work_in_3': [
      ('Commander, jangan buat wanita dewasa ini mengulang dirinya. Absen, sekarang.', '指揮官、大人の女に同じことを言わせないで。今すぐ打刻よ。'),
    ],
    'work_in_4': [
      ('Commander! Aku marah, dan itu jarang terjadi! Absen sekarang juga!', '指揮官！怒っているわ、めったにないことよ！今すぐ打刻して！'),
    ],
    'work_in_5': [
      ('Hmph. Tidak ada kopi, tidak ada ciuman, sampai kau absen. Penelitian ini kuhentikan sementara.', 'ふん。打刻するまでコーヒーもキスもなし。この研究はいったん中断よ。'),
    ],
    'work_out_0': [
      ('Jam pulang, Commander. Absen, lalu pulang. Aku menunggumu dengan makan malam hangat.', '退勤時間よ、指揮官。打刻して帰ってきて。温かい夕食で待っているわ。'),
    ],
    'work_out_1': [
      ('Absen pulang dulu. Malam ini tidak ada laporan, tidak ada data. Hanya kita berdua.', '先に退勤の打刻を。今夜は報告もデータもなし。二人だけの時間よ。'),
    ],
    'work_out_2': [
      ('Commander? Belum absen pulang. Kau memaksakan diri lagi, ya? Aku cemas.', '指揮官？まだ退勤してないの。また無理しているんでしょう？心配よ。'),
    ],
    'work_out_3': [
      ('Satu ketukan saja, sayang. Makan malamnya hampir dingin... dan aku juga.', 'ワンタップだけよ、あなた。夕食が冷めそう……私もね。'),
    ],
    'work_out_4': [
      ('Commander! Absen pulang sekarang! Aku tidak mau menunggu lebih lama!', '指揮官！今すぐ退勤して！これ以上待てないわ！'),
    ],
    'work_out_5': [
      ('Hmph. Aku ngambek. Makan malammu kusimpan di kulkas sampai kau absen pulang.', 'ふん。拗ねたわ。退勤するまで、あなたの夕食は冷蔵庫の中よ。'),
    ],
    'work_in_done': [
      ('Absen tercatat. Bekerjalah dengan baik, Commander. Aku akan memikirkanmu sepanjang hari.', '打刻を確認したわ。お仕事頑張って、指揮官。一日中あなたのことを考えているわ。'),
    ],
    'work_out_done': [
      ('Absen pulang tercatat. Pulanglah, Commander. Aku kangen.', '退勤を確認したわ。帰ってきて、指揮官。会いたいの。'),
    ],
  },
};
