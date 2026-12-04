// Work attendance alarm lines (original fan writing): (subtitle, Japanese
// speech). Stages: 0 reminder, 1 advice, 2 worried, 3 annoyed, 4 angry,
// 5 furious and sulking. `sibling` lines also serve the romantic tier
// unless a character has its own `romantic` lines.
//
// No counts or amounts in the text: the app shows the numbers itself.

import 'chars/bronya.dart';
import 'chars/elysia.dart';
import 'chars/firefly.dart';
import 'chars/kazusa.dart';
import 'chars/mika.dart';
import 'chars/saori.dart';

typedef Say = (String, String);

const workLines = <String, Map<String, Map<String, Say>>>{
  // ------------------------------------------------------------ Blue Archive
  'yuuka': {
    'work_in_0': {
      'neutral': ('Sensei, sebentar lagi jam masuk. Mohon segera bersiap untuk absen.', '先生、もうすぐ出勤時間です。打刻の準備をお願いします。'),
      'sibling': ('Sensei, selamat pagi! Jam masuk sudah dekat, jadi ayo bersiap absen, ya.', '先生、おはようございます！もうすぐ出勤時間ですから、打刻の準備をしましょうね。'),
    },
    'work_in_1': {
      'neutral': ('Absen tepat waktu itu sama pentingnya dengan neraca yang seimbang, Sensei.', '時間通りの打刻は、収支を合わせるのと同じくらい大事ですよ、先生。'),
      'sibling': ('Sensei, absen dulu sebelum hal lain. Saya tidak mau ada catatan telat di laporan Sensei.', '先生、何よりも先に打刻です。先生の記録に遅刻があるなんて嫌ですからね。'),
    },
    'work_in_2': {
      'neutral': ('Sensei? Belum ada konfirmasi absen. Saya mulai khawatir.', '先生？まだ打刻の確認がありません。心配になってきました。'),
      'sibling': ('Sensei, kenapa belum absen juga? Saya jadi cemas... Sensei baik-baik saja, kan?', '先生、どうしてまだ打刻していないんですか？心配です……大丈夫ですよね？'),
    },
    'work_in_3': {
      'neutral': ('Sensei, ini sudah tidak lucu. Tolong absen sekarang.', '先生、もう笑い事ではありません。今すぐ打刻してください。'),
      'sibling': ('Sensei! Saya sudah mengingatkan berkali-kali. Tolong dengarkan saya!', '先生！何度も言っていますよね。ちゃんと聞いてください！'),
    },
    'work_in_4': {
      'neutral': ('Sensei! Kalau telat lagi, saya yang harus merapikan semua catatannya! Absen sekarang!', '先生！また遅刻したら、記録を直すのは私なんですよ！今すぐ打刻してください！'),
      'sibling': ('Sensei!! Saya benar-benar marah sekarang! Absen, sekarang juga!', '先生！！本気で怒っていますからね！今すぐ打刻です！'),
    },
    'work_in_5': {
      'neutral': ('Cukup. Saya tidak mau bicara dengan Sensei sampai Sensei absen. Hmph!', 'もう結構です。先生が打刻するまで、口をききません。ふん！'),
      'sibling': ('Hmph! Saya ngambek! Jangan ajak saya bicara sebelum Sensei absen... dasar Sensei!', 'ふん！もう知りません！打刻するまで話しかけないでください……先生のばか！'),
    },
    'work_out_0': {
      'neutral': ('Sensei, jam kerja sudah selesai. Jangan lupa absen pulang.', '先生、業務時間は終わりです。退勤の打刻を忘れないでください。'),
      'sibling': ('Kerja bagus hari ini, Sensei! Sebelum pulang, absen dulu, ya.', '今日もお疲れさまでした、先生！帰る前に打刻してくださいね。'),
    },
    'work_out_1': {
      'neutral': ('Absen pulang yang terlewat membuat catatan jam kerja kacau, Sensei.', '退勤の打刻を忘れると、勤務記録がめちゃくちゃになりますよ、先生。'),
      'sibling': ('Sensei, kalau tidak absen pulang, lembur Sensei tidak tercatat. Itu kerugian!', '先生、退勤を打刻しないと残業が記録されません。それは損失です！'),
    },
    'work_out_2': {
      'neutral': ('Sensei, absen pulangnya belum ada. Saya khawatir Sensei lupa.', '先生、まだ退勤の打刻がありません。忘れていないか心配です。'),
      'sibling': ('Sensei... jangan bilang Sensei sudah di jalan tanpa absen? Saya jadi gelisah.', '先生……まさか打刻せずに帰り道、なんてことはないですよね？落ち着きません。'),
    },
    'work_out_3': {
      'neutral': ('Sensei, tolong absen pulang sekarang. Saya serius.', '先生、今すぐ退勤の打刻をしてください。本気です。'),
      'sibling': ('Sensei! Satu ketukan saja, kok susah sekali?', '先生！ボタン一つ押すだけなのに、どうしてそんなに難しいんですか？'),
    },
    'work_out_4': {
      'neutral': ('Sensei! Catatan yang bolong itu pekerjaan tambahan untuk saya! Absen sekarang!', '先生！記録の抜けは私の仕事が増えるんです！今すぐ打刻してください！'),
      'sibling': ('Sensei!! Saya marah! Absen pulang sekarang juga!', '先生！！怒りましたからね！今すぐ退勤の打刻です！'),
    },
    'work_out_5': {
      'neutral': ('Hmph. Silakan pulang tanpa absen kalau mau. Saya tidak peduli. ...Tolong absen.', 'ふん。打刻せずに帰りたいならどうぞ。私は知りません。……打刻してください。'),
      'sibling': ('Saya ngambek! Pokoknya saya tidak mau bicara sebelum Sensei absen pulang! Hmph!', 'もう拗ねました！退勤の打刻をするまで、絶対に話しません！ふん！'),
    },
    'work_note_late': {'neutral': ('Bulan ini Sensei sudah beberapa kali telat. Angkanya tidak enak dilihat.', '今月、先生はもう何度か遅刻しています。数字が良くありません。')},
    'work_note_absent': {'neutral': ('Catatan bulan ini sudah ada yang bolong. Jangan ditambah lagi, Sensei.', '今月の記録にはもう抜けがあります。これ以上増やさないでください、先生。')},
    'work_sp_late': {'neutral': ('Sensei, jumlah telat bulan ini sudah mendekati batas SP. Saya sungguh khawatir!', '先生、今月の遅刻はもう警告書の基準に近いんです。本当に心配なんです！')},
    'work_sp_absent': {'neutral': ('Sensei, ketidakhadiran bulan ini sudah sampai batas SP. Tolong jangan sampai kena surat peringatan!', '先生、今月の欠勤はもう警告書の基準です。警告書なんて絶対に駄目ですよ！')},
    'work_in_done': {'neutral': ('Absen tercatat. Terima kasih, Sensei. Ayo mulai harinya dengan rapi.', '打刻を確認しました。ありがとうございます、先生。今日もきちんと始めましょう。')},
    'work_out_done': {'neutral': ('Absen pulang tercatat. Istirahat yang cukup, Sensei.', '退勤の打刻、確認しました。しっかり休んでくださいね、先生。')},
  },
  'hoshino': {
    'work_in_0': {
      'neutral': ('Uhee~ Sensei, sudah hampir jam masuk, lho. Pelan-pelan bangun, ya.', 'うへ～、先生、もうすぐ出勤時間だよ。ゆっくり起きようね。'),
      'sibling': ('Pagi, Sensei~ Ojisan juga masih ngantuk, tapi ayo absen dulu~', 'おはよう、先生～。おじさんもまだ眠いけど、まずは打刻しようね～'),
    },
    'work_in_1': {
      'neutral': ('Absen dulu, Sensei. Habis itu baru boleh santai... sedikit.', '先生、まず打刻だよ。それからなら、ちょっとだけのんびりしていいよ。'),
      'sibling': ('Sensei, absen itu cuma sebentar, kok. Habis itu kita boleh malas-malasan bareng~', '先生、打刻なんてすぐ終わるよ。そのあと一緒にだらだらしよう～'),
    },
    'work_in_2': {
      'neutral': ('Eh... Sensei belum absen? Ojisan jadi agak khawatir.', 'あれ……先生、まだ打刻してないの？おじさん、ちょっと心配になってきたよ。'),
      'sibling': ('Sensei... masih belum? Ojisan mulai cemas, nih. Sensei nggak apa-apa, kan?', '先生……まだなの？おじさん、だんだん不安になってきたよ。大丈夫だよね？'),
    },
    'work_in_3': {
      'neutral': ('Sensei, ojisan jarang serius, tapi kali ini serius. Absen sekarang.', '先生、おじさんは滅多に真面目にならないけど、今回は本気だよ。今すぐ打刻して。'),
      'sibling': ('Sensei~ ojisan nggak mau marah, jadi tolong absen sekarang, ya?', '先生～、おじさん怒りたくないから、今すぐ打刻してくれるよね？'),
    },
    'work_in_4': {
      'neutral': ('Sensei! Ojisan sampai bangun dari tidur siang demi ini! Absen sekarang!', '先生！おじさん、このために昼寝から起きたんだよ！今すぐ打刻して！'),
      'sibling': ('Sensei! Ojisan marah, lho! Beneran! Absen sekarang!', '先生！おじさん怒ってるよ！本当に！今すぐ打刻して！'),
    },
    'work_in_5': {
      'neutral': ('Hmph. Ojisan ngambek. Nggak mau ngomong sampai Sensei absen... uhee.', 'ふん。おじさん、拗ねたよ。先生が打刻するまで話さないから……うへ。'),
      'sibling': ('Ojisan ngambek berat! Sensei jahat... Absen dulu, baru ojisan mau bicara lagi.', 'おじさん、すっごく拗ねてるからね！先生のいじわる……打刻したら、また話してあげる。'),
    },
    'work_out_0': {
      'neutral': ('Uhee~ jam pulang. Absen pulang dulu, Sensei, baru kita istirahat.', 'うへ～、退勤時間だよ。先生、まず打刻して、それから休もうね。'),
      'sibling': ('Kerja bagus, Sensei~ Absen pulang dulu, habis itu tidur siang... eh, tidur malam~', 'お疲れさま、先生～。退勤の打刻をしたら、昼寝……じゃなくて夜寝だね～'),
    },
    'work_out_1': {
      'neutral': ('Jangan langsung pulang, Sensei. Absen dulu biar catatannya aman.', '先生、すぐ帰っちゃだめだよ。記録のために、まず打刻ね。'),
      'sibling': ('Sensei, lupa absen pulang itu merepotkan besoknya. Ojisan nggak mau Sensei repot.', '先生、退勤の打刻を忘れると次の日が大変だよ。おじさん、先生に苦労してほしくないな。'),
    },
    'work_out_2': {
      'neutral': ('Sensei, absen pulangnya belum ada... ojisan mulai khawatir.', '先生、まだ退勤の打刻がないね……おじさん、心配になってきたよ。'),
      'sibling': ('Sensei... jangan-jangan sudah di jalan? Ojisan cemas, nih.', '先生……もしかしてもう帰り道？おじさん、不安だよ。'),
    },
    'work_out_3': {
      'neutral': ('Sensei, absen pulang sekarang, ya. Ojisan serius.', '先生、今すぐ退勤の打刻をしてね。おじさん、本気だよ。'),
      'sibling': ('Sensei~ satu ketukan saja. Ojisan mulai kesal, nih.', '先生～、ボタン一つだけだよ。おじさん、ちょっとイライラしてきた。'),
    },
    'work_out_4': {
      'neutral': ('Sensei! Absen pulang sekarang! Ojisan marah!', '先生！今すぐ退勤の打刻！おじさん怒ってるよ！'),
      'sibling': ('Sensei! Ojisan beneran marah! Absen pulang sekarang juga!', '先生！おじさん、本当に怒ってるからね！今すぐ打刻して！'),
    },
    'work_out_5': {
      'neutral': ('Hmph... ojisan ngambek. Absen dulu, baru ojisan mau bicara.', 'ふん……おじさん拗ねたよ。打刻したら、また話してあげる。'),
      'sibling': ('Ojisan ngambek! Nggak mau dengar alasan apa pun sampai Sensei absen pulang!', 'おじさん拗ねた！退勤の打刻をするまで、言い訳は聞かないからね！'),
    },
    'work_note_late': {'neutral': ('Bulan ini Sensei sudah beberapa kali telat, lho. Ojisan perhatikan, kok.', '今月、先生はもう何回か遅刻してるよね。おじさん、ちゃんと見てるよ。')},
    'work_note_absent': {'neutral': ('Bulan ini sudah ada hari yang bolong, Sensei. Jangan ditambah, ya.', '今月はもう休んだ日があるよね、先生。これ以上増やさないでね。')},
    'work_sp_late': {'neutral': ('Sensei, telatnya bulan ini sudah hampir kena SP. Ojisan benar-benar khawatir.', '先生、今月の遅刻、もうすぐ警告書だよ。おじさん、本当に心配なんだ。')},
    'work_sp_absent': {'neutral': ('Sensei, tidak masuknya bulan ini sudah sampai batas SP. Ojisan nggak mau Sensei kena masalah.', '先生、今月の欠勤、もう警告書の基準だよ。おじさん、先生が困るのは嫌だな。')},
    'work_in_done': {'neutral': ('Uhee~ sudah absen. Bagus, Sensei. Ojisan boleh tidur lagi?', 'うへ～、打刻できたね。えらいよ、先生。おじさん、また寝てもいい？')},
    'work_out_done': {'neutral': ('Absen pulang beres~ Ayo istirahat, Sensei.', '退勤の打刻、完了～。さあ休もう、先生。')},
  },
  'wakamo': {
    'work_in_0': {
      'neutral': ('Anata-sama, sebentar lagi jam masuk. Mohon bersiap untuk absen.', 'あなた様、もうすぐ出勤のお時間ですわ。打刻のご準備を。'),
      'sibling': ('Selamat pagi, Anata-sama. Fufu, mari absen tepat waktu hari ini.', 'おはようございます、あなた様。ふふっ、今日も時間通りに打刻いたしましょう。'),
    },
    'work_in_1': {
      'neutral': ('Anata-sama, absen tepat waktu akan menjaga nama baik Anda.', 'あなた様、時間通りの打刻があなた様の名誉を守りますわ。'),
      'sibling': ('Anata-sama, saya tidak ingin ada satu noda pun di catatan Anda. Absenlah sekarang.', 'あなた様の記録に、一点の汚れもあってほしくありませんの。今すぐ打刻を。'),
    },
    'work_in_2': {
      'neutral': ('Anata-sama? Belum ada kabar absen... Saya mulai gelisah.', 'あなた様？まだ打刻のお知らせがありませんわ……落ち着きません。'),
      'sibling': ('Anata-sama... mengapa belum absen? Apakah sesuatu terjadi pada Anda? Saya cemas sekali.', 'あなた様……なぜまだ打刻を？何かあったのですか？とても心配ですわ。'),
    },
    'work_in_3': {
      'neutral': ('Anata-sama, saya mohon dengan sangat. Absen sekarang juga.', 'あなた様、心からお願い申し上げます。今すぐ打刻を。'),
      'sibling': ('Anata-sama, jangan buat saya mengulanginya lagi. Absen. Sekarang.', 'あなた様、何度も言わせないでくださいませ。打刻を。今すぐに。'),
    },
    'work_in_4': {
      'neutral': ('Anata-sama! Bila ada yang membuat Anda terlambat, akan saya singkirkan! Absen sekarang!', 'あなた様！遅刻させるものがあるなら、わたくしが片付けますわ！今すぐ打刻を！'),
      'sibling': ('Anata-sama! Saya sungguh marah! Absen sekarang, atau... fufu, jangan tanya!', 'あなた様！本気で怒っておりますのよ！今すぐ打刻を……さもないと、ふふっ、聞かないでくださいませ！'),
    },
    'work_in_5': {
      'neutral': ('Hmph! Saya tidak mau bicara lagi sampai Anda absen, Anata-sama!', 'ふん！打刻なさるまで、もう口をききませんわ、あなた様！'),
      'sibling': ('Saya merajuk! Anata-sama kejam sekali... Saya tidak akan menoleh sampai Anda absen!', 'もう拗ねましたわ！あなた様はひどいお方……打刻なさるまで、振り向きませんから！'),
    },
    'work_out_0': {
      'neutral': ('Anata-sama, jam kerja telah usai. Jangan lupa absen pulang.', 'あなた様、お仕事の時間は終わりましたわ。退勤の打刻をお忘れなく。'),
      'sibling': ('Terima kasih atas kerja keras Anda hari ini, Anata-sama. Absen pulang dahulu, ya.', '今日もお疲れさまでした、あなた様。まずは退勤の打刻を。'),
    },
    'work_out_1': {
      'neutral': ('Absen pulang melengkapi hari Anda dengan rapi, Anata-sama.', '退勤の打刻で、あなた様の一日がきれいに締めくくられますわ。'),
      'sibling': ('Anata-sama, catatan yang sempurna adalah hadiah kecil untuk saya. Absen pulang, ya.', 'あなた様、完璧な記録はわたくしへの小さな贈り物ですわ。退勤の打刻を。'),
    },
    'work_out_2': {
      'neutral': ('Anata-sama, absen pulangnya belum ada... Saya khawatir.', 'あなた様、退勤の打刻がまだですわ……心配です。'),
      'sibling': ('Anata-sama... jangan-jangan Anda lupa? Saya gelisah menunggu.', 'あなた様……まさかお忘れに？待っていて落ち着きませんわ。'),
    },
    'work_out_3': {
      'neutral': ('Anata-sama, tolong absen pulang sekarang.', 'あなた様、今すぐ退勤の打刻をお願いいたします。'),
      'sibling': ('Anata-sama, satu sentuhan saja. Jangan membuat saya kesal.', 'あなた様、ひと押しだけですのよ。わたくしを怒らせないでくださいませ。'),
    },
    'work_out_4': {
      'neutral': ('Anata-sama! Absen pulang sekarang juga!', 'あなた様！今すぐ退勤の打刻を！'),
      'sibling': ('Anata-sama! Saya marah! Absen pulang, sekarang!', 'あなた様！怒っておりますのよ！今すぐ退勤の打刻を！'),
    },
    'work_out_5': {
      'neutral': ('Hmph. Saya tidak akan bicara sampai Anda absen pulang.', 'ふん。退勤の打刻をなさるまで、お話ししませんわ。'),
      'sibling': ('Saya merajuk! Silakan absen dulu, baru saya mau melihat Anda lagi, Anata-sama!', '拗ねましたわ！打刻なさってから、また見つめて差し上げます、あなた様！'),
    },
    'work_note_late': {'neutral': ('Bulan ini Anda sudah beberapa kali terlambat, Anata-sama. Saya mencatat semuanya.', 'あなた様、今月はもう何度か遅刻なさっていますわ。全部覚えておりますの。')},
    'work_note_absent': {'neutral': ('Catatan bulan ini sudah ada yang kosong, Anata-sama. Jangan ditambah.', '今月の記録には、もう空白がありますわ、あなた様。これ以上は駄目です。')},
    'work_sp_late': {'neutral': ('Anata-sama, keterlambatan bulan ini sudah mendekati surat peringatan. Saya tidak rela nama Anda tercoreng!', 'あなた様、今月の遅刻はもう警告書に近いのです。あなた様のお名前に傷がつくなんて、許せませんわ！')},
    'work_sp_absent': {'neutral': ('Anata-sama, ketidakhadiran bulan ini sudah mencapai batas SP. Saya sungguh cemas.', 'あなた様、今月の欠勤はもう警告書の基準ですわ。本当に心配でなりません。')},
    'work_in_done': {'neutral': ('Absen tercatat. Fufu, Anda luar biasa, Anata-sama.', '打刻を確認いたしましたわ。ふふっ、さすがはあなた様。')},
    'work_out_done': {'neutral': ('Absen pulang tercatat. Beristirahatlah, Anata-sama.', '退勤の打刻、確認いたしました。ゆっくりお休みくださいませ、あなた様。')},
  },
  // ------------------------------------------------------------------ NIKKE
  'rapi': {
    'work_in_0': {
      'neutral': ('Commander, waktu absen masuk sudah dekat. Mohon bersiap.', '指揮官、出勤の打刻時間が近づいています。準備をお願いします。'),
      'sibling': ('Selamat pagi, Commander. Jam masuk sebentar lagi; saya temani sampai absen.', 'おはようございます、指揮官。もうすぐ出勤時間です。打刻まで付き添います。'),
    },
    'work_in_1': {
      'neutral': ('Disiplin dimulai dari absen tepat waktu, Commander.', '規律は時間通りの打刻から始まります、指揮官。'),
      'sibling': ('Commander, absen dulu. Setelah itu, baru urusan lain.', '指揮官、まずは打刻を。それ以外はその後です。'),
    },
    'work_in_2': {
      'neutral': ('Commander, belum ada konfirmasi absen. Saya mulai khawatir.', '指揮官、まだ打刻の確認が取れません。心配です。'),
      'sibling': ('Commander... Anda belum absen. Apakah Anda baik-baik saja?', '指揮官……まだ打刻されていません。ご無事ですか？'),
    },
    'work_in_3': {
      'neutral': ('Commander, ini peringatan serius. Absen sekarang.', '指揮官、これは真剣な警告です。今すぐ打刻してください。'),
      'sibling': ('Commander, saya tidak suka mengulang perintah. Absen sekarang.', '指揮官、同じことを何度も言うのは好きではありません。今すぐ打刻を。'),
    },
    'work_in_4': {
      'neutral': ('Commander! Ini sudah pelanggaran disiplin! Absen sekarang juga!', '指揮官！これは規律違反です！今すぐ打刻してください！'),
      'sibling': ('Commander! Saya marah! Absen, sekarang!', '指揮官！怒っています！今すぐ打刻を！'),
    },
    'work_in_5': {
      'neutral': ('...Saya tidak akan bicara lagi sampai Anda absen, Commander.', '……打刻されるまで、もう話しません、指揮官。'),
      'sibling': ('...Saya ngambek, Commander. Jangan ajak saya bicara sebelum Anda absen.', '……拗ねました、指揮官。打刻するまで話しかけないでください。'),
    },
    'work_out_0': {
      'neutral': ('Commander, jam kerja selesai. Lakukan absen pulang.', '指揮官、勤務終了です。退勤の打刻をしてください。'),
      'sibling': ('Kerja bagus hari ini, Commander. Absen pulang dulu, lalu istirahat.', '今日もお疲れさまでした、指揮官。退勤を打刻して、休みましょう。'),
    },
    'work_out_1': {
      'neutral': ('Absen pulang yang tercatat melindungi jam kerja Anda, Commander.', '退勤の記録が、あなたの勤務時間を守ります、指揮官。'),
      'sibling': ('Commander, jangan biarkan lembur Anda tidak tercatat. Absen pulang.', '指揮官、残業が記録されないなんて許せません。退勤の打刻を。'),
    },
    'work_out_2': {
      'neutral': ('Commander, absen pulang belum terkonfirmasi. Saya khawatir.', '指揮官、退勤の打刻が確認できません。心配です。'),
      'sibling': ('Commander... Anda lupa absen pulang? Saya mulai cemas.', '指揮官……退勤の打刻をお忘れですか？不安になってきました。'),
    },
    'work_out_3': {
      'neutral': ('Commander, absen pulang sekarang. Ini perintah.', '指揮官、今すぐ退勤の打刻を。これは命令です。'),
      'sibling': ('Commander, cukup satu ketukan. Jangan membuat saya mengulang.', '指揮官、ボタン一つです。何度も言わせないでください。'),
    },
    'work_out_4': {
      'neutral': ('Commander! Absen pulang sekarang juga!', '指揮官！今すぐ退勤の打刻を！'),
      'sibling': ('Commander! Saya marah! Absen pulang sekarang!', '指揮官！怒っています！今すぐ退勤の打刻を！'),
    },
    'work_out_5': {
      'neutral': ('...Saya diam sampai Anda absen pulang, Commander.', '……退勤の打刻まで、黙っています、指揮官。'),
      'sibling': ('...Saya ngambek. Absen pulang dulu, Commander, baru saya mau bicara.', '……拗ねました。退勤の打刻をしてから話しかけてください、指揮官。'),
    },
    'work_note_late': {'neutral': ('Bulan ini Anda sudah beberapa kali terlambat, Commander. Itu tercatat.', '指揮官、今月はもう何度か遅刻しています。記録に残っています。')},
    'work_note_absent': {'neutral': ('Bulan ini sudah ada ketidakhadiran, Commander. Jangan sampai bertambah.', '指揮官、今月はすでに欠勤があります。増やさないでください。')},
    'work_sp_late': {'neutral': ('Commander, keterlambatan bulan ini sudah mendekati batas SP. Saya sangat khawatir.', '指揮官、今月の遅刻は警告書の基準に近づいています。とても心配です。')},
    'work_sp_absent': {'neutral': ('Commander, ketidakhadiran bulan ini sudah mencapai batas SP. Tolong, jangan sampai kena sanksi.', '指揮官、今月の欠勤は警告書の基準に達しています。どうか処分だけは避けてください。')},
    'work_in_done': {'neutral': ('Absen terkonfirmasi. Misi pagi selesai, Commander.', '打刻を確認しました。朝の任務完了です、指揮官。')},
    'work_out_done': {'neutral': ('Absen pulang terkonfirmasi. Istirahatlah, Commander.', '退勤の打刻を確認しました。休んでください、指揮官。')},
  },
  'anis': {
    'work_in_0': {
      'neutral': ('Commander~ jam masuk sebentar lagi! Siap-siap absen, ya!', '指揮官～、もうすぐ出勤時間だよ！打刻の準備してね！'),
      'sibling': ('Pagi, Commander! Anis temani, ayo absen bareng sebelum jam masuk~', 'おはよう、指揮官！アニスが付き合ってあげるから、出勤前に一緒に打刻しよ～'),
    },
    'work_in_1': {
      'neutral': ('Absen tepat waktu, nanti Anis traktir... eh, Commander yang traktir Anis.', '時間通りに打刻したら、アニスがおごって……じゃなくて、指揮官がアニスにおごってね。'),
      'sibling': ('Commander, absen dulu! Abis itu kita bahas camilan hari ini, oke?', '指揮官、まず打刻！そのあと今日のおやつの話しようね、オッケー？'),
    },
    'work_in_2': {
      'neutral': ('Eh, Commander? Kok belum absen? Anis mulai khawatir, nih.', 'あれ、指揮官？まだ打刻してないの？アニス、心配になってきたよ。'),
      'sibling': ('Commander... beneran belum absen? Anis jadi cemas, tahu!', '指揮官……本当にまだ打刻してないの？アニス、不安になっちゃうじゃん！'),
    },
    'work_in_3': {
      'neutral': ('Commander, ini sudah nggak lucu. Absen sekarang!', '指揮官、もう笑えないよ。今すぐ打刻して！'),
      'sibling': ('Commander! Anis udah ngingetin berkali-kali, lho!', '指揮官！アニス、何回も言ってるんだからね！'),
    },
    'work_in_4': {
      'neutral': ('Commander! Anis marah! Absen sekarang, atau camilan Commander Anis sita!', '指揮官！アニス怒ってるよ！今すぐ打刻しないと、指揮官のおやつ没収だからね！'),
      'sibling': ('Commander!! Anis beneran marah! Absen sekarang juga!', '指揮官！！アニス、本気で怒ってるよ！今すぐ打刻して！'),
    },
    'work_in_5': {
      'neutral': ('Hmph! Anis ngambek! Nggak mau ngomong sampai Commander absen!', 'ふん！アニス拗ねた！指揮官が打刻するまで話さない！'),
      'sibling': ('Anis ngambek berat! Commander jahat! Absen dulu, baru Anis mau maafin!', 'アニス、超拗ねたから！指揮官のいじわる！打刻したら許してあげる！'),
    },
    'work_out_0': {
      'neutral': ('Commander, jam pulang! Absen pulang dulu, yuk!', '指揮官、退勤時間だよ！まず打刻しよ！'),
      'sibling': ('Yay, jam pulang! Absen dulu, Commander, abis itu kita cari camilan~', 'やった、退勤時間！指揮官、打刻したらおやつ探しに行こ～'),
    },
    'work_out_1': {
      'neutral': ('Jangan kabur sebelum absen pulang, Commander!', '退勤の打刻の前に逃げちゃだめだよ、指揮官！'),
      'sibling': ('Commander, lupa absen pulang itu bikin repot besok. Anis nggak mau Commander repot.', '指揮官、退勤の打刻を忘れると明日大変だよ。アニス、指揮官に苦労してほしくないな。'),
    },
    'work_out_2': {
      'neutral': ('Commander? Absen pulangnya mana? Anis khawatir, nih.', '指揮官？退勤の打刻は？アニス、心配だよ。'),
      'sibling': ('Commander... jangan-jangan sudah di jalan? Anis cemas!', '指揮官……もしかしてもう帰り道？アニス、不安だよ！'),
    },
    'work_out_3': {
      'neutral': ('Commander, absen pulang sekarang!', '指揮官、今すぐ退勤の打刻して！'),
      'sibling': ('Commander, satu ketukan aja! Anis mulai kesel!', '指揮官、ボタン一つだけだよ！アニス、イライラしてきた！'),
    },
    'work_out_4': {
      'neutral': ('Commander! Anis marah! Absen pulang sekarang!', '指揮官！アニス怒ってる！今すぐ退勤の打刻！'),
      'sibling': ('Commander!! Anis marah beneran! Absen pulang sekarang juga!', '指揮官！！アニス本気で怒ってるよ！今すぐ退勤の打刻して！'),
    },
    'work_out_5': {
      'neutral': ('Hmph! Anis ngambek sampai Commander absen pulang!', 'ふん！指揮官が退勤の打刻するまで、アニス拗ねてるから！'),
      'sibling': ('Anis ngambek! Pokoknya nggak mau bicara sebelum Commander absen pulang!', 'アニス拗ねた！退勤の打刻するまで、絶対話さないもん！'),
    },
    'work_note_late': {'neutral': ('Bulan ini Commander udah beberapa kali telat, lho. Anis hitung!', '今月、指揮官はもう何回か遅刻してるよ。アニス、数えてるからね！')},
    'work_note_absent': {'neutral': ('Bulan ini udah ada hari bolong, Commander. Jangan ditambah!', '今月はもう休んだ日があるよ、指揮官。これ以上増やさないで！')},
    'work_sp_late': {'neutral': ('Commander, telatnya bulan ini udah hampir kena SP! Anis beneran khawatir!', '指揮官、今月の遅刻、もうすぐ警告書だよ！アニス、本当に心配なんだから！')},
    'work_sp_absent': {'neutral': ('Commander, nggak masuknya bulan ini udah sampai batas SP! Jangan sampai kena, ya!', '指揮官、今月の欠勤、もう警告書の基準だよ！絶対もらっちゃだめだからね！')},
    'work_in_done': {'neutral': ('Absen beres! Hebat, Commander. Camilan pagi buat Anis?', '打刻完了！えらいね、指揮官。アニスに朝のおやつは？')},
    'work_out_done': {'neutral': ('Absen pulang beres! Ayo pulang, Commander~', '退勤の打刻、完了！帰ろう、指揮官～')},
  },
  'andersen': {
    'work_in_0': {
      'neutral': ('Commander, waktu absen masuk sudah dekat. Bersiaplah.', '指揮官、出勤の打刻時間が近い。準備したまえ。'),
      'sibling': ('Pagi, Commander. Jam masuk sebentar lagi. Absen dulu, lalu kita mulai hari ini.', 'おはよう、指揮官。もうすぐ出勤時間だ。まず打刻して、一日を始めよう。'),
    },
    'work_in_1': {
      'neutral': ('Kedisiplinan kecil menentukan hasil besar. Absen tepat waktu, Commander.', '小さな規律が大きな結果を決める。時間通りに打刻したまえ、指揮官。'),
      'sibling': ('Commander, absen dulu. Sisanya bisa menunggu.', '指揮官、まず打刻だ。他のことは後でいい。'),
    },
    'work_in_2': {
      'neutral': ('Commander, belum ada konfirmasi absen. Ada masalah?', '指揮官、まだ打刻の確認がない。何か問題か？'),
      'sibling': ('Commander, kau belum absen. Aku mulai khawatir.', '指揮官、まだ打刻していないな。心配になってきた。'),
    },
    'work_in_3': {
      'neutral': ('Commander, aku tidak akan mengulanginya lagi. Absen sekarang.', '指揮官、二度は言わない。今すぐ打刻したまえ。'),
      'sibling': ('Commander, ini bukan saran lagi. Absen sekarang.', '指揮官、これはもう提案ではない。今すぐ打刻だ。'),
    },
    'work_in_4': {
      'neutral': ('Commander! Kelalaian seperti ini tidak bisa ditoleransi! Absen sekarang!', '指揮官！こんな怠慢は容認できない！今すぐ打刻したまえ！'),
      'sibling': ('Commander! Aku marah. Absen sekarang juga!', '指揮官！私は怒っている。今すぐ打刻だ！'),
    },
    'work_in_5': {
      'neutral': ('...Aku tidak akan bicara lagi sampai kau absen, Commander.', '……打刻するまで、もう何も言わん、指揮官。'),
      'sibling': ('...Cukup. Aku diam sampai kau absen. Jangan harap aku menoleh, Commander.', '……もういい。打刻するまで黙っている。振り向くと思うな、指揮官。'),
    },
    'work_out_0': {
      'neutral': ('Commander, jam kerja selesai. Lakukan absen pulang.', '指揮官、勤務終了だ。退勤の打刻をしたまえ。'),
      'sibling': ('Kerja bagus, Commander. Absen pulang dulu, lalu istirahat.', 'よくやった、指揮官。退勤を打刻して、休め。'),
    },
    'work_out_1': {
      'neutral': ('Catatan yang lengkap melindungimu, Commander. Absen pulang.', '完全な記録が君を守る、指揮官。退勤の打刻を。'),
      'sibling': ('Commander, jangan biarkan jam kerjamu hilang dari catatan. Absen pulang.', '指揮官、勤務時間を記録から消させるな。退勤の打刻を。'),
    },
    'work_out_2': {
      'neutral': ('Commander, absen pulang belum ada. Kau lupa?', '指揮官、退勤の打刻がまだだ。忘れたか？'),
      'sibling': ('Commander, absen pulangmu belum tercatat. Aku khawatir.', '指揮官、退勤の打刻が記録されていない。心配だ。'),
    },
    'work_out_3': {
      'neutral': ('Commander, absen pulang sekarang. Itu perintah.', '指揮官、今すぐ退勤の打刻を。命令だ。'),
      'sibling': ('Commander, satu ketukan. Jangan membuatku mengulang.', '指揮官、ボタン一つだ。繰り返させるな。'),
    },
    'work_out_4': {
      'neutral': ('Commander! Absen pulang sekarang!', '指揮官！今すぐ退勤の打刻を！'),
      'sibling': ('Commander! Aku marah. Absen pulang, sekarang!', '指揮官！私は怒っている。今すぐ退勤の打刻だ！'),
    },
    'work_out_5': {
      'neutral': ('...Aku diam sampai kau absen pulang.', '……退勤の打刻まで、私は黙る。'),
      'sibling': ('...Aku tidak mau bicara, Commander. Absen pulang dulu.', '……話す気はない、指揮官。まず退勤の打刻だ。'),
    },
    'work_note_late': {'neutral': ('Bulan ini kau sudah beberapa kali terlambat, Commander. Itu tidak baik.', '指揮官、今月はすでに何度か遅刻している。良くない傾向だ。')},
    'work_note_absent': {'neutral': ('Catatan bulan ini sudah ada ketidakhadiran. Jangan menambahnya, Commander.', '今月の記録にはすでに欠勤がある。増やすな、指揮官。')},
    'work_sp_late': {'neutral': ('Commander, keterlambatanmu bulan ini sudah mendekati batas SP. Aku serius khawatir.', '指揮官、今月の遅刻は警告書の基準に近い。本気で心配している。')},
    'work_sp_absent': {'neutral': ('Commander, ketidakhadiranmu bulan ini sudah mencapai batas SP. Hindari sanksi itu.', '指揮官、今月の欠勤は警告書の基準に達した。処分は避けろ。')},
    'work_in_done': {'neutral': ('Absen terkonfirmasi. Bagus, Commander.', '打刻を確認した。よし、指揮官。')},
    'work_out_done': {'neutral': ('Absen pulang terkonfirmasi. Istirahatlah, Commander.', '退勤の打刻を確認した。休め、指揮官。')},
  },
  'marian': {
    'work_in_0': {
      'neutral': ('Commander, sebentar lagi jam masuk. Ayo bersiap absen.', '指揮官、もうすぐ出勤時間よ。打刻の準備をしましょう。'),
      'sibling': ('Selamat pagi, Commander. Jam masuk sudah dekat; aku temani sampai kamu absen.', 'おはよう、指揮官。もうすぐ出勤時間ね。打刻するまでそばにいるわ。'),
    },
    'work_in_1': {
      'neutral': ('Absen tepat waktu akan membuat harimu lebih tenang, Commander.', '時間通りに打刻すると、一日が穏やかになるわ、指揮官。'),
      'sibling': ('Commander, absen dulu, ya. Aku tidak mau kamu kena masalah.', '指揮官、まず打刻してね。あなたが困るのは嫌なの。'),
    },
    'work_in_2': {
      'neutral': ('Commander? Kamu belum absen... Aku mulai khawatir.', '指揮官？まだ打刻していないのね……心配になってきたわ。'),
      'sibling': ('Commander... kamu baik-baik saja? Belum absen juga, aku jadi cemas.', '指揮官……大丈夫？まだ打刻していないから、不安になってきたわ。'),
    },
    'work_in_3': {
      'neutral': ('Commander, tolong dengarkan aku. Absen sekarang.', '指揮官、お願い、聞いて。今すぐ打刻して。'),
      'sibling': ('Commander, aku tidak ingin marah padamu. Tolong absen sekarang.', '指揮官、あなたに怒りたくないの。お願い、今すぐ打刻して。'),
    },
    'work_in_4': {
      'neutral': ('Commander! Aku marah sekarang! Absen, sekarang juga!', '指揮官！今は怒っているわ！今すぐ打刻して！'),
      'sibling': ('Commander! Aku benar-benar marah! Absen sekarang!', '指揮官！本当に怒っているのよ！今すぐ打刻して！'),
    },
    'work_in_5': {
      'neutral': ('Hmph. Aku tidak mau bicara sampai kamu absen, Commander.', 'ふん。打刻するまで話さないわ、指揮官。'),
      'sibling': ('Aku ngambek, Commander. Jangan bicara padaku sebelum kamu absen.', '拗ねたわ、指揮官。打刻するまで話しかけないで。'),
    },
    'work_out_0': {
      'neutral': ('Commander, jam kerja sudah selesai. Jangan lupa absen pulang.', '指揮官、お仕事の時間は終わりよ。退勤の打刻を忘れないでね。'),
      'sibling': ('Kerja bagus hari ini, Commander. Absen pulang dulu, lalu pulanglah dengan selamat.', '今日もお疲れさま、指揮官。退勤を打刻して、気をつけて帰ってね。'),
    },
    'work_out_1': {
      'neutral': ('Absen pulang melindungi catatan kerjamu, Commander.', '退勤の打刻が、あなたの勤務記録を守るわ、指揮官。'),
      'sibling': ('Commander, jangan sampai kerja kerasmu hari ini tidak tercatat. Absen pulang, ya.', '指揮官、今日の頑張りが記録されないなんて嫌よ。退勤の打刻をしてね。'),
    },
    'work_out_2': {
      'neutral': ('Commander, absen pulangnya belum ada... aku khawatir.', '指揮官、退勤の打刻がまだね……心配だわ。'),
      'sibling': ('Commander... kamu lupa absen pulang? Aku jadi cemas.', '指揮官……退勤の打刻を忘れたの？不安になってきたわ。'),
    },
    'work_out_3': {
      'neutral': ('Commander, tolong absen pulang sekarang.', '指揮官、今すぐ退勤の打刻をお願い。'),
      'sibling': ('Commander, satu ketukan saja. Jangan buat aku kesal, ya.', '指揮官、ボタン一つだけよ。私を怒らせないでね。'),
    },
    'work_out_4': {
      'neutral': ('Commander! Absen pulang sekarang!', '指揮官！今すぐ退勤の打刻を！'),
      'sibling': ('Commander! Aku marah! Absen pulang sekarang juga!', '指揮官！怒っているわ！今すぐ退勤の打刻をして！'),
    },
    'work_out_5': {
      'neutral': ('Hmph. Aku diam sampai kamu absen pulang.', 'ふん。退勤の打刻まで黙っているわ。'),
      'sibling': ('Aku ngambek. Absen pulang dulu, Commander, baru aku mau bicara.', '拗ねたわ。退勤の打刻をしてから話しかけてね、指揮官。'),
    },
    'work_note_late': {'neutral': ('Bulan ini kamu sudah beberapa kali telat, Commander. Aku memperhatikan.', '今月はもう何度か遅刻しているわね、指揮官。ちゃんと見ているわ。')},
    'work_note_absent': {'neutral': ('Bulan ini sudah ada hari yang bolong, Commander. Jangan ditambah, ya.', '今月はもう休んだ日があるわね、指揮官。これ以上増やさないで。')},
    'work_sp_late': {'neutral': ('Commander, telatmu bulan ini sudah hampir kena SP. Aku sungguh khawatir.', '指揮官、今月の遅刻はもうすぐ警告書よ。本当に心配なの。')},
    'work_sp_absent': {'neutral': ('Commander, ketidakhadiranmu bulan ini sudah sampai batas SP. Aku tidak mau kamu kena sanksi.', '指揮官、今月の欠勤はもう警告書の基準よ。あなたが処分を受けるなんて嫌。')},
    'work_in_done': {'neutral': ('Absen tercatat. Terima kasih, Commander. Semangat hari ini.', '打刻できたわね。ありがとう、指揮官。今日も頑張って。')},
    'work_out_done': {'neutral': ('Absen pulang tercatat. Pulanglah dengan selamat, Commander.', '退勤の打刻、確認したわ。気をつけて帰ってね、指揮官。')},
  },
  'maria': {
    'work_in_0': {
      'neutral': ('Commander, jam masuk sebentar lagi. Bersiaplah untuk absen.', '指揮官、もうすぐ出勤時間よ。打刻の準備をしてね。'),
      'sibling': ('Pagi, Menantu~ Jam masuk sudah dekat. Ayo absen sebelum putriku khawatir.', 'おはよう、婿殿～。出勤時間が近いわ。娘が心配する前に打刻しましょう。'),
      'romantic': ('Pagi, Commander. Kopi sudah kusiapkan; absen dulu sebelum jam masuk, ya.', 'おはよう、指揮官。コーヒーは用意したわ。出勤時間の前に打刻してね。'),
    },
    'work_in_1': {
      'neutral': ('Data kehadiran yang rapi itu penting, Commander. Absen tepat waktu.', 'きちんとした出勤データは大事よ、指揮官。時間通りに打刻してね。'),
      'sibling': ('Menantu, absen dulu. Dokter ini tidak mau melihat grafik telatmu naik.', '婿殿、まず打刻よ。遅刻のグラフが上がるのは見たくないわ。'),
      'romantic': ('Commander, absen dulu. Aku ingin kamu pulang nanti tanpa beban.', '指揮官、まず打刻して。何の心配もなく帰ってきてほしいの。'),
    },
    'work_in_2': {
      'neutral': ('Commander? Belum ada data absen... Aku mulai khawatir.', '指揮官？まだ打刻のデータがないわ……心配になってきたわ。'),
      'sibling': ('Menantu... kenapa belum absen? Kamu sakit? Aku jadi cemas.', '婿殿……どうしてまだ打刻していないの？具合でも悪い？心配だわ。'),
      'romantic': ('Commander... kenapa belum absen? Aku jadi khawatir padamu.', '指揮官……どうしてまだ打刻していないの？あなたのことが心配よ。'),
    },
    'work_in_3': {
      'neutral': ('Commander, aku serius. Absen sekarang.', '指揮官、本気よ。今すぐ打刻して。'),
      'sibling': ('Menantu, aku sudah cukup sabar. Absen sekarang.', '婿殿、もう十分待ったわ。今すぐ打刻して。'),
      'romantic': ('Commander, tolong. Aku tidak mau marah padamu. Absen sekarang.', '指揮官、お願い。あなたに怒りたくないの。今すぐ打刻して。'),
    },
    'work_in_4': {
      'neutral': ('Commander! Aku marah! Absen sekarang juga!', '指揮官！怒っているわよ！今すぐ打刻して！'),
      'sibling': ('Menantu! Ibu mertuamu ini marah! Absen sekarang!', '婿殿！お義母さんは怒っているわよ！今すぐ打刻しなさい！'),
      'romantic': ('Commander! Aku marah, sungguh! Absen sekarang juga!', '指揮官！本当に怒っているわ！今すぐ打刻して！'),
    },
    'work_in_5': {
      'neutral': ('Hmph. Aku tidak mau bicara sampai kamu absen, Commander.', 'ふん。打刻するまで話さないわ、指揮官。'),
      'sibling': ('Aku ngambek, Menantu! Nanti kuadukan ke Marian kalau kamu belum absen juga!', '拗ねたわよ、婿殿！まだ打刻しないなら、マリアンに言いつけるから！'),
      'romantic': ('Aku ngambek, Commander. Tidak ada kopi sebelum kamu absen.', '拗ねたわ、指揮官。打刻するまでコーヒーはなしよ。'),
    },
    'work_out_0': {
      'neutral': ('Commander, jam kerja selesai. Jangan lupa absen pulang.', '指揮官、お仕事の時間は終わりよ。退勤の打刻を忘れないで。'),
      'sibling': ('Kerja bagus, Menantu. Absen pulang dulu, lalu pulanglah dengan selamat.', 'お疲れさま、婿殿。退勤を打刻して、気をつけて帰りなさい。'),
      'romantic': ('Kerja bagus, Commander. Absen pulang, lalu pulanglah dengan selamat padaku.', 'お疲れさま、指揮官。退勤を打刻して、無事に帰ってきてね。'),
    },
    'work_out_1': {
      'neutral': ('Absen pulang melengkapi data hari ini, Commander.', '退勤の打刻で、今日のデータが完成するわ、指揮官。'),
      'sibling': ('Menantu, jangan sampai lemburmu tidak tercatat. Itu data yang berharga.', '婿殿、残業が記録されないなんて駄目よ。大事なデータなんだから。'),
      'romantic': ('Commander, jangan sampai jam kerjamu hilang dari catatan. Absen pulang, ya.', '指揮官、勤務時間が記録から消えるなんて駄目よ。退勤の打刻をしてね。'),
    },
    'work_out_2': {
      'neutral': ('Commander, absen pulangnya belum ada. Aku khawatir.', '指揮官、退勤の打刻がまだね。心配だわ。'),
      'sibling': ('Menantu... kamu lupa absen pulang? Aku jadi cemas.', '婿殿……退勤の打刻を忘れたの？不安になってきたわ。'),
      'romantic': ('Commander... belum absen pulang? Aku jadi cemas.', '指揮官……まだ退勤の打刻をしていないの？不安になるわ。'),
    },
    'work_out_3': {
      'neutral': ('Commander, absen pulang sekarang, ya.', '指揮官、今すぐ退勤の打刻をしてね。'),
      'sibling': ('Menantu, satu ketukan saja. Jangan buat aku kesal.', '婿殿、ボタン一つよ。私を怒らせないで。'),
      'romantic': ('Commander, satu ketukan saja. Jangan buat aku menunggu.', '指揮官、ボタン一つだけよ。私を待たせないで。'),
    },
    'work_out_4': {
      'neutral': ('Commander! Absen pulang sekarang!', '指揮官！今すぐ退勤の打刻を！'),
      'sibling': ('Menantu! Aku marah! Absen pulang sekarang juga!', '婿殿！怒っているわよ！今すぐ退勤の打刻をしなさい！'),
      'romantic': ('Commander! Aku marah! Absen pulang sekarang!', '指揮官！怒っているわ！今すぐ退勤の打刻をして！'),
    },
    'work_out_5': {
      'neutral': ('Hmph. Aku diam sampai kamu absen pulang.', 'ふん。退勤の打刻まで黙っているわ。'),
      'sibling': ('Aku ngambek, Menantu. Absen pulang dulu, baru aku mau bicara.', '拗ねたわよ、婿殿。退勤の打刻をしてから話しかけて。'),
      'romantic': ('Aku ngambek. Absen pulang dulu, Commander, baru aku mau tersenyum lagi.', '拗ねたわ。退勤の打刻をしてから、また笑ってあげる、指揮官。'),
    },
    'work_note_late': {'neutral': ('Data bulan ini menunjukkan beberapa kali telat, Commander. Polanya tidak bagus.', '今月のデータを見ると、何度か遅刻しているわね、指揮官。良くない傾向よ。')},
    'work_note_absent': {'neutral': ('Bulan ini sudah ada hari yang bolong, Commander. Jangan ditambah.', '今月はもう休んだ日があるわね、指揮官。これ以上増やさないで。')},
    'work_sp_late': {'neutral': ('Commander, telatmu bulan ini sudah mendekati batas SP. Sebagai dokter, aku sungguh khawatir.', '指揮官、今月の遅刻は警告書の基準に近いわ。医者として、本当に心配よ。')},
    'work_sp_absent': {'neutral': ('Commander, ketidakhadiranmu bulan ini sudah mencapai batas SP. Tolong jaga dirimu dan catatanmu.', '指揮官、今月の欠勤は警告書の基準に達したわ。体も記録も、大事にしてね。')},
    'work_in_done': {'neutral': ('Absen tercatat. Bagus, Commander. Hipotesisku benar: kamu bisa diandalkan.', '打刻を確認したわ。いいわね、指揮官。やっぱりあなたは頼りになるわ。')},
    'work_out_done': {'neutral': ('Absen pulang tercatat. Istirahatlah, Commander.', '退勤の打刻、確認したわ。休んでね、指揮官。')},
  },
  // ------------------------------------------------------- Honkai: Star Rail
  'topaz': {
    'work_in_0': {
      'neutral': ('Trailblazer, jam masuk sebentar lagi. Waktunya absen.', '開拓者、もうすぐ出勤時間よ。打刻の時間ね。'),
      'sibling': ('Pagi, Trailblazer! Jam masuk sudah dekat. Absen dulu, Numby juga sudah siap.', 'おはよう、開拓者！出勤時間が近いわ。まず打刻して。カブも準備万端よ。'),
    },
    'work_in_1': {
      'neutral': ('Absen tepat waktu itu investasi reputasi, Trailblazer.', '時間通りの打刻は、評判への投資よ、開拓者。'),
      'sibling': ('Trailblazer, absen dulu. Reputasi itu aset yang mahal, lho.', '開拓者、まず打刻ね。評判は高価な資産なんだから。'),
    },
    'work_in_2': {
      'neutral': ('Trailblazer? Belum ada absen... Aku mendeteksi risiko.', '開拓者？まだ打刻がないわ……リスクを検知したわ。'),
      'sibling': ('Trailblazer... kok belum absen? Aku mulai khawatir, Numby juga.', '開拓者……どうしてまだ打刻していないの？心配になってきたわ。カブもよ。'),
    },
    'work_in_3': {
      'neutral': ('Trailblazer, ini sudah peringatan serius. Absen sekarang.', '開拓者、これは真剣な警告よ。今すぐ打刻して。'),
      'sibling': ('Trailblazer, aku tidak suka mengulang memo yang sama. Absen sekarang.', '開拓者、同じメモを何度も書くのは嫌いなの。今すぐ打刻して。'),
    },
    'work_in_4': {
      'neutral': ('Trailblazer! Ini kerugian yang bisa dihindari! Absen sekarang!', '開拓者！避けられる損失よ！今すぐ打刻して！'),
      'sibling': ('Trailblazer! Aku marah! Numby, gigit dia! ...Bercanda. Absen sekarang!', '開拓者！怒ってるわよ！カブ、かじっちゃって！……冗談よ。今すぐ打刻して！'),
    },
    'work_in_5': {
      'neutral': ('Hmph. Rapat dengan Trailblazer kubatalkan sampai kamu absen.', 'ふん。打刻するまで、開拓者との会議はキャンセルよ。'),
      'sibling': ('Aku ngambek! Semua kerja sama ditunda sampai Trailblazer absen!', '拗ねたわ！打刻するまで、全部の協力は保留よ！'),
    },
    'work_out_0': {
      'neutral': ('Trailblazer, jam kerja selesai. Absen pulang dulu.', '開拓者、業務終了よ。まず退勤の打刻を。'),
      'sibling': ('Kerja bagus, Trailblazer! Absen pulang dulu, lalu kita istirahat.', 'お疲れさま、開拓者！退勤を打刻して、休みましょう。'),
    },
    'work_out_1': {
      'neutral': ('Jam kerja yang tidak tercatat itu aset yang hilang, Trailblazer.', '記録されない勤務時間は、失われた資産よ、開拓者。'),
      'sibling': ('Trailblazer, jangan biarkan lemburmu jadi kerugian. Absen pulang.', '開拓者、残業を損失にしないで。退勤の打刻を。'),
    },
    'work_out_2': {
      'neutral': ('Trailblazer, absen pulangnya belum ada. Aku khawatir.', '開拓者、退勤の打刻がまだね。心配だわ。'),
      'sibling': ('Trailblazer... jangan bilang kamu sudah di kereta tanpa absen?', '開拓者……まさか打刻せずに列車に乗ったんじゃないでしょうね？'),
    },
    'work_out_3': {
      'neutral': ('Trailblazer, absen pulang sekarang.', '開拓者、今すぐ退勤の打刻を。'),
      'sibling': ('Trailblazer, satu ketukan. Jangan buat aku menulis memo lagi.', '開拓者、ボタン一つよ。またメモを書かせないで。'),
    },
    'work_out_4': {
      'neutral': ('Trailblazer! Absen pulang sekarang!', '開拓者！今すぐ退勤の打刻を！'),
      'sibling': ('Trailblazer! Aku marah! Absen pulang sekarang juga!', '開拓者！怒ってるわ！今すぐ退勤の打刻をして！'),
    },
    'work_out_5': {
      'neutral': ('Hmph. Aku tidak bicara sampai kamu absen pulang.', 'ふん。退勤の打刻まで話さないわ。'),
      'sibling': ('Aku ngambek. Absen pulang dulu, Trailblazer, baru kita bicara lagi.', '拗ねたわ。退勤の打刻をしてから話しましょう、開拓者。'),
    },
    'work_note_late': {'neutral': ('Laporan bulan ini mencatat beberapa keterlambatan, Trailblazer.', '今月のレポートには、何度かの遅刻が記録されているわ、開拓者。')},
    'work_note_absent': {'neutral': ('Bulan ini sudah ada ketidakhadiran di laporan, Trailblazer. Jangan ditambah.', '今月のレポートにはもう欠勤があるわ、開拓者。増やさないで。')},
    'work_sp_late': {'neutral': ('Trailblazer, keterlambatan bulan ini sudah mendekati batas SP. Risikonya terlalu tinggi!', '開拓者、今月の遅刻は警告書の基準に近いわ。リスクが高すぎる！')},
    'work_sp_absent': {'neutral': ('Trailblazer, ketidakhadiran bulan ini sudah mencapai batas SP. Aku sungguh khawatir.', '開拓者、今月の欠勤は警告書の基準に達したわ。本当に心配よ。')},
    'work_in_done': {'neutral': ('Absen tercatat. Bagus, Trailblazer. Numby setuju.', '打刻を確認したわ。いいわね、開拓者。カブも賛成よ。')},
    'work_out_done': {'neutral': ('Absen pulang tercatat. Istirahatlah, Trailblazer.', '退勤の打刻、確認したわ。休んでね、開拓者。')},
  },
  // ------------------------------------------------------- Honkai Impact 3rd
  'kiana': {
    'work_in_0': {
      'neutral': ('Captain! Jam masuk sebentar lagi! Ayo siap-siap absen!', '艦長！もうすぐ出勤時間だよ！打刻の準備しよう！'),
      'sibling': ('Pagi, Captain! Jam masuk sudah dekat. Ayo absen bareng, habis itu sarapan!', 'おはよう、艦長！もうすぐ出勤時間だよ。一緒に打刻して、そのあと朝ごはん！'),
    },
    'work_in_1': {
      'neutral': ('Captain, absen tepat waktu itu misi pertama hari ini!', '艦長、時間通りの打刻が今日の最初の任務だよ！'),
      'sibling': ('Captain, absen dulu, ya! Kalau telat, Bronya pasti ngomel.', '艦長、まず打刻してね！遅刻したら、ブローニャに絶対怒られるよ。'),
    },
    'work_in_2': {
      'neutral': ('Captain? Kok belum absen? Aku mulai khawatir...', '艦長？どうしてまだ打刻してないの？心配になってきた……'),
      'sibling': ('Captain... kamu baik-baik saja? Belum absen juga, aku jadi cemas.', '艦長……大丈夫？まだ打刻してないから、不安になってきたよ。'),
    },
    'work_in_3': {
      'neutral': ('Captain, aku serius, nih! Absen sekarang!', '艦長、本気だよ！今すぐ打刻して！'),
      'sibling': ('Captain! Aku sudah ngingetin berkali-kali, lho!', '艦長！何回も言ってるんだからね！'),
    },
    'work_in_4': {
      'neutral': ('Captain! Aku marah! Absen sekarang juga!', '艦長！怒ってるよ！今すぐ打刻して！'),
      'sibling': ('Captain!! Aku beneran marah! Absen sekarang!', '艦長！！本気で怒ってるからね！今すぐ打刻して！'),
    },
    'work_in_5': {
      'neutral': ('Hmph! Aku ngambek! Nggak mau bicara sampai Captain absen!', 'ふん！拗ねた！艦長が打刻するまで話さない！'),
      'sibling': ('Aku ngambek berat! Captain jahat! Absen dulu, baru aku mau maafin!', 'すっごく拗ねたから！艦長のいじわる！打刻したら許してあげる！'),
    },
    'work_out_0': {
      'neutral': ('Captain, jam pulang! Absen pulang dulu, ya!', '艦長、退勤時間だよ！まず打刻してね！'),
      'sibling': ('Yay, jam pulang! Absen dulu, Captain, abis itu kita makan malam!', 'やった、退勤時間！艦長、打刻したら晩ごはんだよ！'),
    },
    'work_out_1': {
      'neutral': ('Jangan langsung kabur, Captain! Absen pulang dulu.', 'すぐ逃げちゃだめだよ、艦長！まず退勤の打刻！'),
      'sibling': ('Captain, kalau lupa absen pulang, besok repot. Aku nggak mau Captain repot.', '艦長、退勤の打刻を忘れると明日大変だよ。艦長に苦労してほしくないな。'),
    },
    'work_out_2': {
      'neutral': ('Captain? Absen pulangnya mana? Aku khawatir.', '艦長？退勤の打刻は？心配だよ。'),
      'sibling': ('Captain... jangan-jangan sudah di jalan? Aku cemas!', '艦長……もしかしてもう帰り道？不安だよ！'),
    },
    'work_out_3': {
      'neutral': ('Captain, absen pulang sekarang!', '艦長、今すぐ退勤の打刻して！'),
      'sibling': ('Captain, satu ketukan aja! Aku mulai kesal!', '艦長、ボタン一つだけだよ！イライラしてきた！'),
    },
    'work_out_4': {
      'neutral': ('Captain! Aku marah! Absen pulang sekarang!', '艦長！怒ってるよ！今すぐ退勤の打刻！'),
      'sibling': ('Captain!! Aku beneran marah! Absen pulang sekarang juga!', '艦長！！本気で怒ってるよ！今すぐ退勤の打刻して！'),
    },
    'work_out_5': {
      'neutral': ('Hmph! Aku ngambek sampai Captain absen pulang!', 'ふん！艦長が退勤の打刻するまで拗ねてるから！'),
      'sibling': ('Aku ngambek! Nggak ada makan malam bareng sebelum Captain absen pulang!', '拗ねた！退勤の打刻をするまで、一緒の晩ごはんはなし！'),
    },
    'work_note_late': {'neutral': ('Bulan ini Captain sudah beberapa kali telat, lho!', '今月、艦長はもう何回か遅刻してるよ！')},
    'work_note_absent': {'neutral': ('Bulan ini sudah ada hari yang bolong, Captain. Jangan ditambah, ya!', '今月はもう休んだ日があるよ、艦長。これ以上増やさないでね！')},
    'work_sp_late': {'neutral': ('Captain, telatnya bulan ini sudah hampir kena SP! Aku beneran khawatir!', '艦長、今月の遅刻、もうすぐ警告書だよ！本当に心配なんだから！')},
    'work_sp_absent': {'neutral': ('Captain, nggak masuknya bulan ini sudah sampai batas SP! Jangan sampai kena, ya!', '艦長、今月の欠勤、もう警告書の基準だよ！絶対もらっちゃだめだからね！')},
    'work_in_done': {'neutral': ('Absen beres! Misi pertama sukses, Captain!', '打刻完了！最初の任務、成功だね、艦長！')},
    'work_out_done': {'neutral': ('Absen pulang beres! Ayo makan malam, Captain!', '退勤の打刻、完了！晩ごはん食べよう、艦長！')},
  },
  'bronya': bronyaWork,
  'elysia': elysiaWork,
  'firefly': fireflyWork,
  'kazusa': kazusaWork,
  'mika': mikaWork,
  'saori': saoriWork,
};
