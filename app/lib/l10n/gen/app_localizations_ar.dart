// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get roomLeaveFailed =>
      'تعذر تأكيد مغادرة الغرفة. تحقق من اتصالك وحاول مجددًا.';

  @override
  String get momentsTitle => 'لحظات';

  @override
  String get roomChatExpand => 'توسيع الدردشة';

  @override
  String get roomChatCollapse => 'تصغير الدردشة';

  @override
  String get momentsExplore => 'استكشف';

  @override
  String get momentsFollowing => 'أتابعهم';

  @override
  String get momentsNew => 'شارك لحظة';

  @override
  String get momentsCaption => 'ماذا يحدث معك؟';

  @override
  String get momentsPublish => 'نشر';

  @override
  String get momentsAddPhoto => 'إضافة صورة';

  @override
  String get momentsRemovePhoto => 'إزالة الصورة';

  @override
  String get momentsClosePhoto => 'إغلاق الصورة';

  @override
  String get momentsPhotoHint =>
      'حتى ٤ صور · JPG أو PNG أو WebP · ٢٤ ميجابايت للصورة · حتى 6000 × 6000 بكسل';

  @override
  String get momentsEmpty => 'لا توجد لحظات بعد. كن أول من يشارك!';

  @override
  String get momentsFollowingEmpty =>
      'تابع الأشخاص من ملفاتهم الشخصية لرؤية لحظاتهم هنا.';

  @override
  String get momentsError => 'تعذر إكمال العملية. تحقق من اتصالك وحاول مجددًا.';

  @override
  String get momentsMore => 'تحميل المزيد';

  @override
  String get momentsComments => 'التعليقات';

  @override
  String get momentsCommentHint => 'اكتب تعليقًا…';

  @override
  String get momentsReply => 'رد';

  @override
  String get momentsCancelReply => 'إلغاء الرد';

  @override
  String momentsReplyTo(String name) {
    return 'الرد على $name';
  }

  @override
  String get momentsSend => 'إرسال';

  @override
  String get momentsNoComments => 'كن أول من يعلق.';

  @override
  String get momentsDelete => 'حذف';

  @override
  String get momentsEdit => 'تعديل المنشور';

  @override
  String get momentsSave => 'حفظ التغييرات';

  @override
  String get momentsEditHint => 'عدّل نص المنشور. ستبقى الصور كما هي.';

  @override
  String get momentsDeleteConfirm => 'هل تريد حذف هذا المحتوى؟';

  @override
  String get momentsReport => 'الإبلاغ عن منشور أو تعليق';

  @override
  String get momentsReportHint =>
      'أخبرنا بما حدث. عند الإبلاغ عن تعليق، اذكر اسم صاحبه.';

  @override
  String get momentsReportSent => 'تم إرسال البلاغ للمراجعة.';

  @override
  String get momentsPhotoError =>
      'اختر صورة JPG أو PNG أو WebP بحجم لا يتجاوز 24 ميجابايت وأبعاد 6000 × 6000 بكسل.';

  @override
  String get momentsLike => 'إعجاب';

  @override
  String get momentsUnlike => 'إلغاء الإعجاب';

  @override
  String get momentsOptions => 'المزيد من الخيارات';

  @override
  String get momentsDiscard => 'تجاهل هذه المسودة؟';

  @override
  String get momentsKeep => 'متابعة التعديل';

  @override
  String get momentsPublic =>
      'المنشورات عامة ومتاحة للمجتمع. لا تشارك معلومات خاصة.';

  @override
  String get catalogSeatsHint =>
      'تحتاج هذه اللعبة للاعبين جالسين. ادخل الغرفة واختر مقعداً ثم اضغط لعبة.';

  @override
  String get catalogIntro => 'اختر لعبة واجمع أصدقاء غرفتك.';

  @override
  String get catalogSearch => 'ابحث عن لعبة';

  @override
  String get catalogLocal => 'على هذا الهاتف';

  @override
  String get catalogNoResults => 'لا توجد ألعاب تطابق بحثك.';

  @override
  String get catalogTwo => 'لاعبان';

  @override
  String get catalogTwoFour => '٢–٤ لاعبين';

  @override
  String get catalogThreePlus => '٣ لاعبين جالسين أو أكثر';

  @override
  String get catalogTwoPlus => 'لاعبان جالسان أو أكثر';

  @override
  String get catalogPool => 'صوّب ضربتك وتحكّم بالدوران وأدخل كراتك.';

  @override
  String get catalogLudo => 'سابق نحو النهاية والتقط قطع خصومك مع كل رمية.';

  @override
  String get catalogSpy => 'كلمة سرية وجاسوس متخفٍ. اكتشف من يخادع.';

  @override
  String get catalogTruth => 'تبادل الأسئلة الصريحة والتحديات المرحة.';

  @override
  String get catalogCards => 'طابق الألوان وغيّرها وكن أول من ينهي أوراقه.';

  @override
  String get catalogPending => 'غير متاحة بعد';

  @override
  String get catalogCreate => 'إنشاء لعبة';

  @override
  String get catalogJoin => 'انضم للعبة';

  @override
  String get catalogHostHint =>
      'اختر غرفتك ثم أنشئ أو استأنف ردهة اللعبة. ينضم اللاعبون قبل أن تبدأ.';

  @override
  String get catalogJoinHint =>
      'اختر غرفة لدخول لعبتها. يفتح صاحب الغرفة الردهة، وقد لا تكون المباراة بدأت بعد.';

  @override
  String get catalogNoHostRoom => 'ليس لديك غرفة مفتوحة بعد.';

  @override
  String get catalogNewRoom => 'إنشاء غرفة';

  @override
  String catalogMembers(int count) {
    return '$count أشخاص في الغرفة';
  }

  @override
  String get cardsTitle => 'Color Clash';

  @override
  String get cardsLobby => '٢–٤ لاعبين · أوراق خاصة · أول من ينهي أوراقه يفوز';

  @override
  String get cardsHand => 'أوراقك';

  @override
  String get cardsDraw => 'اسحب ورقة';

  @override
  String get cardsPass => 'احتفظ بالورقة ومرّر الدور';

  @override
  String get cardsDeclare => 'أعلن «واحدة!» قبل لعب ورقتك قبل الأخيرة';

  @override
  String get cardsChooseColor => 'اختر اللون التالي';

  @override
  String get cardsRed => 'أحمر';

  @override
  String get cardsGreen => 'أخضر';

  @override
  String get cardsYellow => 'أصفر';

  @override
  String get cardsBlue => 'أزرق';

  @override
  String get cardsWild => 'تغيير اللون';

  @override
  String get cardsSkip => 'تخطي';

  @override
  String get cardsReverse => 'عكس الاتجاه';

  @override
  String get cardsDrawTwo => 'سحب ورقتين';

  @override
  String get cardsDrawFour => 'تغيير اللون وسحب أربع';

  @override
  String cardsCount(int count) {
    return '$count أوراق';
  }

  @override
  String get cardsHint => 'اضغط ورقة مضيئة للعب. طابق اللون أو الرمز.';

  @override
  String get cardsRules =>
      'طابق اللون الحالي أو الرمز. أوراق تغيير اللون تتيح اختيار لون. سحب ورقتين أو أربع يجبر اللاعب التالي على السحب وتخطي دوره، ولا تتراكم العقوبات. سحب أربع مسموح فقط إن لم تكن لديك ورقة باللون الحالي. عكس الاتجاه يتخطى الخصم مع لاعبين. اسحب مرة ثم العب الورقة الجديدة فقط أو مرّر الدور. فعّل «واحدة!» قبل أن تبقى لك ورقة واحدة وإلا تسحب ورقتين كعقوبة. أول من ينهي أوراقه يفوز. هذه قواعد Color Clash الخاصة، دون تحديات أو احتساب نقاط المباريات.';

  @override
  String get ludoGameEnded => 'أنهى المضيف هذه اللعبة.';

  @override
  String get ludoTitle => 'لودو';

  @override
  String get ludoClose => 'إغلاق';

  @override
  String get ludoConnectionError =>
      'تعذر تحديث اللعبة. أعد الاتصال وحاول مجدداً.';

  @override
  String get ludoCreate => 'إنشاء لعبة';

  @override
  String ludoDiceValue(int value) {
    return 'النرد: $value';
  }

  @override
  String ludoHomeCount(int count) {
    return '$count/4 وصلت';
  }

  @override
  String get ludoJoin => 'الانضمام كلاعب';

  @override
  String get ludoLobbyBody =>
      'يمكن لعضوين إلى أربعة الانضمام. يبدأ المضيف اللعبة ويمكن للبقية المشاهدة.';

  @override
  String get ludoLobbyTitle => 'ردهة لودو';

  @override
  String get ludoLocalPractice => 'لعبة محلية · شارك هذا الهاتف';

  @override
  String ludoMoveToken(int number) {
    return 'تحريك القطعة $number';
  }

  @override
  String get ludoNewGame => 'لعبة جديدة';

  @override
  String ludoPlayer(int number) {
    return 'اللاعب $number';
  }

  @override
  String ludoPlayerCount(int count) {
    return '$count لاعبين';
  }

  @override
  String get ludoRetry => 'إعادة المحاولة';

  @override
  String get ludoRoll => 'ارمِ النرد';

  @override
  String get ludoRollHint => 'ارمِ النرد لبدء دورك.';

  @override
  String get ludoRulesTitle => 'طريقة اللعب';

  @override
  String get ludoRules =>
      'تحتاج إلى ستة لإخراج قطعة. تحرك مع عقارب الساعة ثم ادخل مسار بيتك. إذا وصلت إلى مربع الخصم، تعود قطعته إلى البداية. مربعات النجمة والبداية آمنة. تحتاج إلى رقم مطابق للوصول للنهاية. أوصل القطع الأربع للفوز.\n\nالستة أو التقاط قطعة أو إنهاء قطعة تمنح دوراً إضافياً. ثلاث ستات متتالية تفقدك الدور. يمكن للقطع مشاركة المربعات؛ لا توجد حواجز في هذه النسخة.';

  @override
  String get ludoSpectating => 'مشاهدة لعبة الغرفة';

  @override
  String get ludoStart => 'ابدأ اللعبة';

  @override
  String ludoTurn(String name) {
    return 'دور $name';
  }

  @override
  String get ludoWaitingHost => 'بانتظار المضيف…';

  @override
  String ludoWinner(String name) {
    return 'فاز $name!';
  }

  @override
  String get ludoChooseToken => 'اختر قطعة مضيئة.';

  @override
  String get ludoEndGame => 'إنهاء اللعبة';

  @override
  String get ludoEndConfirm => 'إنهاء هذه اللعبة للجميع؟';

  @override
  String get ludoConfirm => 'تأكيد';

  @override
  String get ludoCancel => 'إلغاء';

  @override
  String get boardGameLobby => 'ردهة اللعبة';

  @override
  String get boardGameRetry => 'إعادة المحاولة';

  @override
  String get boardGameCreate => 'إنشاء لعبة';

  @override
  String get boardGameJoin => 'الانضمام كلاعب';

  @override
  String get boardGameStart => 'ابدأ اللعبة';

  @override
  String get boardGameJoined => 'انضممت! بانتظار المضيف لبدء اللعبة.';

  @override
  String get boardGameWaitHost => 'بانتظار صاحب الغرفة لإنشاء اللعبة.';

  @override
  String get boardGameRoomMatch => 'مباراة الغرفة';

  @override
  String get boardGameLocal => 'اللعب على هذا الهاتف';

  @override
  String get boardGameSending => 'جارٍ تأكيد حركتك…';

  @override
  String get boardGameConnectionLost => 'انقطع الاتصال. جارٍ إعادة الاتصال…';

  @override
  String get boardGameActionFailed => 'لم تتأكد الحركة. جارٍ تحديث اللعبة…';

  @override
  String boardGameWinner(String name) {
    return 'فاز $name!';
  }

  @override
  String boardGameTurn(String name) {
    return 'دور $name · مشاهدة';
  }

  @override
  String get boardGameFinished => 'انتهت اللعبة';

  @override
  String get boardGameEnd => 'إنهاء اللعبة';

  @override
  String get boardGameEndConfirm =>
      'ستنتهي اللعبة الحالية للجميع. هل تريد المتابعة؟';

  @override
  String get boardGameConfirm => 'تأكيد';

  @override
  String get boardGameCancel => 'إلغاء';

  @override
  String get poolRoomLobbyHint =>
      'ينضم أربعة لاعبين لمباراة ٢ ضد ٢. المقعدان ١ و٣ للفريق الأول، و٢ و٤ للفريق الثاني. يبدأ المضيف بعد اكتمال اللاعبين.';

  @override
  String get poolRoomSinglesHint =>
      'ينضم لاعبان لمباراة ١ ضد ١. يبدأ المضيف بعد استعدادهما.';

  @override
  String get poolChooseFormat => 'اختر نظام المباراة';

  @override
  String get poolSinglesMatch => '١ ضد ١ · مباراة الغرفة';

  @override
  String get poolChangeFormat => 'تغيير نظام المباراة';

  @override
  String get poolChangeFormatConfirm =>
      'سيتم إغلاق غرفة الانتظار الحالية وسيحتاج اللاعبون إلى الانضمام مجدداً. هل تريد المتابعة؟';

  @override
  String get poolTitle => 'بلياردو 8';

  @override
  String get poolLocalMatch => 'لاعبان · هاتف واحد';

  @override
  String get poolDoublesMatch => '٢ ضد ٢ · مباراة الغرفة';

  @override
  String poolTeam(int number) {
    return 'الفريق $number';
  }

  @override
  String poolTeamWinner(int number) {
    return 'فاز الفريق $number!';
  }

  @override
  String poolPlayer(int number) {
    return 'اللاعب $number';
  }

  @override
  String poolWinner(int number) {
    return 'فاز اللاعب $number!';
  }

  @override
  String get poolOpenTable => 'طاولة مفتوحة';

  @override
  String get poolRolling => 'الكرات تتحرك…';

  @override
  String get poolBallInHand => 'المس مكاناً فارغاً لوضع الكرة البيضاء';

  @override
  String get poolNoContact => 'خطأ: لم تصطدم بأي كرة';

  @override
  String get poolWrongBall => 'خطأ: اصطدمت بالمجموعة الخطأ أولاً';

  @override
  String get poolNoRail => 'خطأ: لم تلمس كرة الحافة بعد الاصطدام';

  @override
  String get poolIllegalBreak => 'خطأ: ضربة افتتاح غير كافية';

  @override
  String get poolCallPocket => 'المس الجيب المقصود للكرة 8، ثم صوّب';

  @override
  String get poolBreakHint =>
      'صوّب نحو الكرات. اسحب شريط القوة لأسفل ثم أفلت لبدء الجولة.';

  @override
  String get poolAimHint => 'المس للتصويب · اسحب القوة لأسفل وأفلت للضرب';

  @override
  String get poolPullRelease => 'اسحب لأسفل لزيادة القوة وأفلت للضرب';

  @override
  String get poolFineAim => 'تصويب دقيق';

  @override
  String get poolSpin => 'دوران البيضاء';

  @override
  String get poolCenterSpin => 'المنتصف';

  @override
  String get poolMute => 'كتم الأصوات';

  @override
  String get poolUnmute => 'تشغيل الأصوات';

  @override
  String get poolHowTo => 'طريقة اللعب';

  @override
  String get poolBackToGame => 'العودة للعبة';

  @override
  String get poolModeHelp =>
      'تبدأ جولة جديدة؟ العب مع صديق على هذا الهاتف أو تدرّب بمفردك.';

  @override
  String get poolRulesHelp =>
      'المس الطاولة للتصويب، واستخدم التصويب الدقيق للتعديلات الصغيرة. اسحب شريط القوة لأسفل وأفلت للضرب. في كرة الدوران، الأعلى يدفع البيضاء للأمام والأسفل يسحبها للخلف والجانبان يضيفان دوراناً جانبياً.\n\nقواعد اللعب الثنائي المبسطة: تبقى الطاولة مفتوحة بعد الافتتاح. أول كرة ملونة تدخل بشكل قانوني تحدد مجموعة كل لاعب. يستمر دورك إذا أدخلت كرة من مجموعتك دون خطأ. دخول البيضاء أو اصطدامها بالمجموعة الخطأ أولاً أو عدم لمس الحافة بعد الاصطدام يعطي الخصم حرية وضع البيضاء. الافتتاح يحتاج إدخال كرة أو وصول أربع كرات ملونة للحواف.\n\nأدخل مجموعتك كاملة قبل محاولة الكرة 8 وحدد جيبها باللمس قبل الضرب. إدخالها مبكراً أو في جيب آخر أو مع خطأ يخسرك الجولة. تعاد الكرة 8 إلى الطاولة إذا دخلت في الافتتاح. تحديد الجيب مطلوب للكرة 8 فقط في هذا الوضع المبسط.\n\nالتدريب: أدخل جميع الكرات الملونة قبل الكرة 8 دون أدوار أو مجموعات.';

  @override
  String get poolDoublesRulesHelp =>
      'يلعب أربعة أشخاص في فريقين: المقعدان ١ و٣ ضد المقعدين ٢ و٤. يتشارك زميلا الفريق مجموعة الكرات نفسها، ويتبادلان الضربات عندما يستمر دور فريقهما. عند عدم إدخال كرة صحيحة أو ارتكاب خطأ ينتقل الدور إلى الفريق الآخر.\n\nتبقى الطاولة مفتوحة بعد ضربة الافتتاح، وأول كرة ملونة تدخل بشكل قانوني تحدد مجموعة كل فريق. دخول البيضاء أو الاصطدام أولاً بكرة من المجموعة الخطأ أو عدم لمس الحافة بعد الاصطدام يمنح الفريق الآخر حرية وضع البيضاء. يجب إدخال كرات فريقك قبل الكرة ٨ وتحديد جيبها باللمس. إدخالها مبكراً أو في جيب آخر أو مع خطأ يعني خسارة الفريق.\n\nالمس الطاولة للتصويب، ثم اسحب شريط القوة لأسفل وأفلته للضرب. استخدم التصويب الدقيق ودوران الكرة البيضاء للتحكم أكثر.';

  @override
  String get favoriteRooms => 'الغرف المفضلة';

  @override
  String get saveRoom => 'حفظ الغرفة';

  @override
  String get unsaveRoom => 'إزالة من المفضلة';

  @override
  String get noFavoriteRooms => 'احفظ الغرف بالنجمة لتجدها هنا.';

  @override
  String get friendsOnline => 'الأصدقاء المتصلون';

  @override
  String get friendOnline => 'متصل';

  @override
  String get friendOffline => 'غير متصل';

  @override
  String get joinFriend => 'انضم لصديقك';

  @override
  String get poolPractice => 'بلياردو 8 كرات · تدريب';

  @override
  String get poolInstructions =>
      'المس الطاولة للتصويب، حدد القوة ثم اضرب. أدخل جميع الكرات الملونة قبل الكرة 8. إذا دخلت الكرة البيضاء، المس مكاناً فارغاً لوضعها.';

  @override
  String get poolPower => 'قوة الضربة';

  @override
  String get poolShoot => 'اضرب';

  @override
  String get poolReset => 'جولة جديدة';

  @override
  String get poolWon => 'أكملت الطاولة!';

  @override
  String get poolLost => 'دخلت الكرة 8 مبكراً. جرّب جولة جديدة.';

  @override
  String get poolScratch => 'دخلت البيضاء — المس الطاولة لوضعها مجدداً.';

  @override
  String get languageName => 'العربية';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navRooms => 'الغرف';

  @override
  String get navMessages => 'الرسائل';

  @override
  String get navProfile => 'حسابي';

  @override
  String get notificationsTitle => 'الإشعارات';

  @override
  String get rankingsTitle => 'التصنيفات';

  @override
  String get rankingsWeekly => 'هذا الأسبوع';

  @override
  String get rankingsAllTime => 'كل الأوقات';

  @override
  String get rankingsTopSenders => 'الأكثر إرسالاً';

  @override
  String get rankingsTopReceivers => 'الأكثر استقبالاً';

  @override
  String get rankingsEmpty => 'لم يتم إرسال أي هدايا بعد';

  @override
  String rankingsGold(int amount) {
    return '$amount ذهب';
  }

  @override
  String get notificationsMarkAllRead => 'تحديد الكل كمقروء';

  @override
  String get notificationsEmpty => 'لا توجد إشعارات جديدة';

  @override
  String get notificationsSomeone => 'شخص ما';

  @override
  String notificationNewFollower(String name) {
    return 'بدأ $name بمتابعتك';
  }

  @override
  String notificationFriendRequest(String name) {
    return 'أرسل إليك $name طلب صداقة';
  }

  @override
  String notificationFriendAccepted(String name) {
    return 'قبل $name طلب صداقتك';
  }

  @override
  String notificationRoomInvitation(String name) {
    return 'دعاك $name إلى غرفة';
  }

  @override
  String notificationDirectMessage(String name) {
    return 'رسالة جديدة من $name';
  }

  @override
  String notificationRoomMention(String name, String room) {
    return 'ذكرك $name في $room';
  }

  @override
  String notificationRoomMessage(String name, String room) {
    return 'كتب $name في غرفتك $room';
  }

  @override
  String get notificationView => 'عرض';

  @override
  String get categoryGames => 'الألعاب';

  @override
  String get categoryVoiceRooms => 'الغرف الصوتية';

  @override
  String get categoryParty => 'حفلة';

  @override
  String get categoryEvents => 'الفعاليات';

  @override
  String get sectionPopularGames => 'الألعاب الشائعة';

  @override
  String get sectionRecommendedRooms => 'غرف مقترحة';

  @override
  String get homeRoomsLoading => 'جارٍ تحميل الغرف…';

  @override
  String get homeRoomsUnavailable =>
      'تعذّر تحميل الغرف. تحقق من اتصالك وحاول مجددًا.';

  @override
  String get homeRoomsRetry => 'حاول مجددًا';

  @override
  String get homeRoomsEmpty => 'لا توجد غرف نشطة الآن.';

  @override
  String get sectionQuickStart => 'بدء سريع';

  @override
  String get actionSeeAll => 'عرض الكل';

  @override
  String get actionMore => 'المزيد';

  @override
  String get actionSearch => 'بحث';

  @override
  String get searchTitle => 'البحث';

  @override
  String get searchHint => 'ابحث عن أشخاص أو غرف أو أرقام تعريف';

  @override
  String get searchPrompt =>
      'ابحث عن شخص باسمه أو معرّفه، أو عن غرفة باسمها أو رقمها.';

  @override
  String get searchRoomHint => 'اسم الغرفة أو رقمها';

  @override
  String get searchRoomPrompt =>
      'ابحث باسم الغرفة أو رقمها المكوّن من 6 أرقام، أو اختر غرفة مقترحة أدناه.';

  @override
  String get searchRoomSuggestions => 'غرف مقترحة';

  @override
  String get searchRoomNoSuggestions =>
      'لا توجد غرف مقترحة الآن. جرّب البحث باسم غرفة أو رقمها.';

  @override
  String get searchRoomEmpty =>
      'لم نجد غرفًا مطابقة. جرّب اسمًا أو رقم غرفة آخر.';

  @override
  String get searchClear => 'مسح البحث';

  @override
  String get searchPeople => 'الأشخاص';

  @override
  String get searchRooms => 'الغرف';

  @override
  String get searchEmpty => 'لا يوجد أشخاص أو غرف مطابقة';

  @override
  String searchUserId(String id) {
    return 'المعرّف $id';
  }

  @override
  String searchRoomDetails(String id, int count) {
    return 'الغرفة $id · $count أعضاء';
  }

  @override
  String get actionPlay => 'العب';

  @override
  String playersPlaying(String count) {
    return '$count يلعبون';
  }

  @override
  String get bannerPlayGamesTitle => 'العب الألعاب\nكوّن صداقات';

  @override
  String get bannerPlayGamesSubtitle => 'اختر لعبة وانضم لغرفة.\nالعبوا معاً.';

  @override
  String get bannerPlayGamesCta => 'ابدأ الآن';

  @override
  String get gameInvite => 'دعوة للعبة';

  @override
  String get gameInviteHint =>
      'ادعُ أصدقاءك أو أعضاء الغرفة للانضمام، أو للمشاهدة إذا بدأت المباراة.';

  @override
  String get gameInviteEmpty => 'لا يوجد أصدقاء أو أعضاء آخرون لدعوتهم بعد.';

  @override
  String get gameInviteFailed => 'تعذر إرسال الدعوة. حاول مجدداً.';

  @override
  String gameInvitation(String name) {
    return 'دعاك $name إلى لعبة';
  }

  @override
  String get gameInvitationExpired =>
      'انتهت صلاحية الدعوة أو الغرفة غير متاحة.';

  @override
  String gameRewardEarned(int gold) {
    return 'ربحت $gold ذهب';
  }

  @override
  String get gameRewardNotEligible =>
      'لم تُمنح مكافأة: لم تتحقق شروط المشاركة أو مدة المباراة أو الحد اليومي.';

  @override
  String get gameRewardHistory => 'مكافأة إكمال المباراة';

  @override
  String get homeLinkError => 'تعذر فتح هذا الرابط.';

  @override
  String get homeOffersTitle => 'الفعاليات والعروض';

  @override
  String get homeOffersEmpty =>
      'لا توجد فعاليات أو عروض نشطة حالياً. عد قريباً.';

  @override
  String get homeOffersError => 'تعذر تحميل العروض. حاول مجدداً.';

  @override
  String get homeOpenOffer => 'عرض التفاصيل';

  @override
  String get bannerTournamentTitle => 'العب مع\nأصدقائك';

  @override
  String get bannerTournamentSubtitle =>
      'اكتشف الجاسوس والصراحة أو الجرأة\nداخل غرفتك.';

  @override
  String get bannerTournamentCta => 'ألعاب جماعية';

  @override
  String get bannerHostTitle => 'غرفتك.\nأصدقاؤك.';

  @override
  String get bannerHostSubtitle => 'افتح غرفة صوتية\nووسّع جمهورك.';

  @override
  String get bannerHostCta => 'إنشاء غرفة';

  @override
  String roomIdLabel(String id) {
    return 'المعرّف: $id';
  }

  @override
  String get roomTagChatting => 'دردشة';

  @override
  String get roomFollow => 'متابعة';

  @override
  String get roomLike => 'إعجاب بالغرفة';

  @override
  String get roomUnlike => 'إلغاء الإعجاب بالغرفة';

  @override
  String get roomMuteMember => 'كتم الميكروفون';

  @override
  String get roomManageMembers => 'إدارة الأعضاء';

  @override
  String get roomMembers => 'الأعضاء';

  @override
  String get roomJoined => 'منضم';

  @override
  String get roomKeepGroup => 'احتفظ';

  @override
  String get roomKeepGroupBody => 'أبقِ الغرفة مفتوحة في فقاعة عائمة.';

  @override
  String roomReturnToRoom(String roomName) {
    return 'العودة إلى $roomName';
  }

  @override
  String get roomMusicTitle => 'موسيقى الغرفة';

  @override
  String get roomMusicShort => 'موسيقى';

  @override
  String get roomMusicLibrary => 'مكتبة الموسيقى';

  @override
  String get roomMusicYouTube => 'رابط يوتيوب';

  @override
  String get roomMusicLinkHint => 'ألصق رابط فيديو من يوتيوب';

  @override
  String get roomMusicStart => 'تشغيل للغرفة';

  @override
  String get roomMusicOwnerOnly =>
      'يمكن لمالك الغرفة والمشرفين اختيار الموسيقى والتحكم بها.';

  @override
  String get roomMusicNoTracks =>
      'لا توجد مقاطع معتمدة بعد. أضفها من لوحة الإدارة.';

  @override
  String get roomMusicTapPlay =>
      'إذا لم يبدأ التشغيل تلقائياً، اضغط تشغيل داخل الفيديو الظاهر.';

  @override
  String get roomMusicMovePlayer => 'اسحب الفيديو';

  @override
  String get roomMusicClosePlayer => 'إغلاق الفيديو وإيقاف الصوت هنا';

  @override
  String get roomMusicReopenPlayer => 'إظهار فيديو الغرفة مجدداً';

  @override
  String get roomMusicPause => 'إيقاف مؤقت';

  @override
  String get roomMusicPrevious => 'المقطع السابق';

  @override
  String get roomMusicNext => 'المقطع التالي';

  @override
  String get roomMusicResume => 'متابعة';

  @override
  String get roomMusicStop => 'إيقاف';

  @override
  String get roomMusicNotPlaying => 'لا توجد موسيقى قيد التشغيل';

  @override
  String get roomMusicInvalidLink => 'أدخل رابط فيديو يوتيوب صالحاً.';

  @override
  String get roomMusicUnavailable => 'تعذّر تحديث موسيقى الغرفة. حاول مجدداً.';

  @override
  String get roomMusicNowPlaying => 'قيد التشغيل الآن';

  @override
  String get roomMusicRightsNotice =>
      'يبقى فيديو يوتيوب ظاهراً أثناء التشغيل. يمكن تشغيل مقاطع المكتبة المعتمدة كصوت.';

  @override
  String get roomLeaveGroup => 'مغادرة المجموعة';

  @override
  String get roomLeaveGroupBody =>
      'أزل عضويتك وغادر الغرفة. لن تظهر المجموعة في غرفي.';

  @override
  String get roomLeaveRoomKeepMembership =>
      'غادر الغرفة فقط؛ ستبقى عضويتك في المجموعة.';

  @override
  String get roomMakeGroupMember => 'تعيين كعضو في المجموعة';

  @override
  String get roomGroupMemberAdded => 'تمت إضافته كعضو في المجموعة';

  @override
  String get profileSettingsTitle => 'إعدادات الملف الشخصي';

  @override
  String get roomFollowing => 'تمت المتابعة';

  @override
  String get roomSeatOpen => 'شاغر';

  @override
  String get roomSeatLocked => 'مقفل';

  @override
  String get roomTakeSeat => 'الجلوس هنا';

  @override
  String get roomLeaveSeat => 'مغادرة المقعد';

  @override
  String get roomLockSeat => 'قفل المقعد';

  @override
  String get roomUnlockSeat => 'فتح المقعد';

  @override
  String get roomViewProfile => 'عرض الملف الشخصي';

  @override
  String get roomRemoveFromSeat => 'إنزال من المقعد';

  @override
  String get roomCloseMicrophone => 'إغلاق المايك';

  @override
  String get roomOpenMicrophone => 'فتح المايك';

  @override
  String get roomRemoveMember => 'إزالة من الغرفة';

  @override
  String get roomBanMember => 'إزالة وحظر';

  @override
  String get roomBannedUsers => 'المستخدمون المحظورون';

  @override
  String get roomNoBannedUsers => 'لا يوجد مستخدمون محظورون من هذه الغرفة.';

  @override
  String get roomRestrictedUsers => 'القائمة السوداء للغرفة';

  @override
  String get roomBanPermanent => 'حظر دائم من الغرفة';

  @override
  String get roomKickFiveMinutes => 'طرد لمدة ٥ دقائق';

  @override
  String get roomKickFifteenMinutes => 'طرد لمدة ١٥ دقيقة';

  @override
  String get roomInviteToSpeak => 'دعوة للتحدث';

  @override
  String get roomSpeakerInviteTitle => 'دعوة للتحدث';

  @override
  String roomSpeakerInviteBody(String name) {
    return 'دعاك $name للصعود إلى مقعد. يبقى المايك مكتومًا حتى تشغّله.';
  }

  @override
  String get roomSpeakerIgnore => 'تجاهل';

  @override
  String get roomSpeakerAccept => 'قبول والصعود';

  @override
  String get roomSpeakerInviteSent => 'تم إرسال دعوة التحدث';

  @override
  String get roomSpeakerUnavailable => 'لم تعد الدعوة أو مقعد المايك متاحًا.';

  @override
  String get roomFavoriteUsers => 'من أعجبوا بالغرفة';

  @override
  String get roomNoFavoriteUsers => 'لا توجد إعجابات بهذه الغرفة بعد.';

  @override
  String notificationRoomFavorited(String name) {
    return 'أُعجب $name بغرفتك';
  }

  @override
  String roomRemovedUntil(String date) {
    return 'مُزال حتى $date';
  }

  @override
  String get roomUnban => 'إلغاء الحظر';

  @override
  String get roomSettingsTitle => 'إعدادات الغرفة';

  @override
  String get roomSettingsDetails => 'تفاصيل الغرفة';

  @override
  String get roomSettingsAccess => 'الظهور والدخول';

  @override
  String get roomSettingsAppearance => 'المظهر';

  @override
  String get roomSettingsManagement => 'الإدارة';

  @override
  String get roomLockEntry => 'قفل دخول الغرفة';

  @override
  String get roomPinSettings => 'رمز دخول الغرفة';

  @override
  String get roomPinProtected => 'تتطلب رمز دخول';

  @override
  String get roomPinEntryTitle => 'أدخل رمز الغرفة';

  @override
  String get roomPinEnter => 'دخول الغرفة';

  @override
  String get roomPinEntryBody =>
      'اطلب الرمز المكوّن من ستة أرقام من صاحب الغرفة أو أحد المشرفين.';

  @override
  String get roomPinHint => 'رمز من ستة أرقام';

  @override
  String get roomPinShow => 'إظهار الرمز';

  @override
  String get roomPinHide => 'إخفاء الرمز';

  @override
  String get roomPinInvalid => 'رمز الغرفة غير صحيح. حاول مجدداً.';

  @override
  String get roomPinTooMany => 'محاولات كثيرة جداً. حاول لاحقاً.';

  @override
  String get roomPinManageBody =>
      'يمكن لصاحب الغرفة والمشرفين فقط عرض رمز الدخول الحالي.';

  @override
  String get roomPinCurrent => 'رمز الدخول الحالي';

  @override
  String get roomPinNeedsReset => 'أعد تعيين الرمز مرة واحدة ليظهر هنا.';

  @override
  String get roomPinLoadFailed => 'تعذّر تحميل رمز الدخول الحالي.';

  @override
  String get roomPinRetry => 'حاول مجدداً';

  @override
  String get roomPinSet => 'تعيين الرمز';

  @override
  String get roomPinRemove => 'إزالة الرمز';

  @override
  String get roomPinSaved => 'تم تحديث رمز الغرفة';

  @override
  String get roomPinRemoved => 'تمت إزالة رمز الغرفة';

  @override
  String get roomCloseRoom => 'إغلاق الغرفة';

  @override
  String get roomCloseConfirmTitle => 'إغلاق هذه الغرفة؟';

  @override
  String get roomCloseConfirmBody =>
      'سيتم فصل الجميع ولن تظهر الغرفة في البحث بعد الآن.';

  @override
  String get roomLeaveRoom => 'مغادرة الغرفة';

  @override
  String get roomDropToLeave => 'أفلت للمغادرة';

  @override
  String get roomLeaveConfirmTitle => 'مغادرة هذه الغرفة؟';

  @override
  String get roomLeaveConfirmBody =>
      'سيتم إخلاء مقعدك. يمكنك الانضمام إلى الغرفة مرة أخرى لاحقًا.';

  @override
  String get roomLeaveAudienceConfirmBody =>
      'يمكنك الانضمام إلى الغرفة مرة أخرى لاحقًا.';

  @override
  String get gameRequestTitle => 'طلب لعبة';

  @override
  String gameRequestBody(String name, String game) {
    return 'يريد $name لعب $game.';
  }

  @override
  String get gameRequestAccept => 'قبول';

  @override
  String get gameRequestDecline => 'رفض';

  @override
  String get roomChatHint => 'اكتب رسالة...';

  @override
  String get giftSendTitle => 'إرسال هدية';

  @override
  String get giftRecipient => 'إرسال إلى';

  @override
  String get giftNoRecipients => 'لا يوجد شخص آخر في الغرفة بعد.';

  @override
  String giftPrice(int amount) {
    return '$amount ذهب';
  }

  @override
  String giftSent(String name) {
    return 'تم إرسال الهدية إلى $name';
  }

  @override
  String get giftFailed =>
      'تعذّر إرسال الهدية. تحقّق من رصيد الذهب وحاول مجدداً.';

  @override
  String giftLive(String sender, String gift, String recipient) {
    return 'أرسل $sender هدية $gift إلى $recipient';
  }

  @override
  String notificationGiftReceived(String name) {
    return 'أرسل إليك $name هدية';
  }

  @override
  String get roomSystemSender => 'النظام';

  @override
  String get roomDescription => 'رسالة تعريفية للغرفة';

  @override
  String get roomChooseImage => 'صورة الغرفة';

  @override
  String get roomChooseBackground => 'خلفية الغرفة';

  @override
  String get roomBackgroundPresets => 'اختر خلفية للغرفة';

  @override
  String get roomBackgroundMidnight => 'صالة منتصف الليل';

  @override
  String get roomBackgroundCelestial => 'سماء النجوم';

  @override
  String get roomBackgroundGarden => 'حديقة النيون';

  @override
  String get roomBackgroundUploadOwn => 'رفع صورة خاصة بي';

  @override
  String get roomImageSelected => 'تم الاختيار';

  @override
  String get roomMakeModerator => 'تعيين كمشرف';

  @override
  String get roomRemoveModerator => 'إلغاء الإشراف';

  @override
  String get roomInvitationPopupTitle => 'دعوة إلى غرفة';

  @override
  String roomInvitationPopupBody(String name, String room) {
    return 'دعاك $name للانضمام إلى $room';
  }

  @override
  String get roomInvitationDecline => 'رفض';

  @override
  String get roomInvitationJoin => 'الانضمام';

  @override
  String walletGiftSent(String emoji, String gift, String name) {
    return 'أرسلت $emoji $gift إلى $name';
  }

  @override
  String walletGiftReceived(String emoji, String gift, String name) {
    return 'استلمت $emoji $gift من $name';
  }

  @override
  String roomGiftAnnouncement(
    String sender,
    String emoji,
    String gift,
    String recipient,
  ) {
    return 'أرسل $sender $emoji $gift إلى $recipient';
  }

  @override
  String get roomControlMic => 'المايك';

  @override
  String get roomControlSound => 'الصوت';

  @override
  String get roomControlEffects => 'المؤثرات';

  @override
  String get roomEffectsTitle => 'إرسال مؤثر إلى الغرفة';

  @override
  String get roomEffectConfetti => 'احتفال';

  @override
  String get roomEffectHearts => 'قلوب';

  @override
  String get roomEffectStars => 'نجوم';

  @override
  String get roomEffectFireworks => 'ألعاب نارية';

  @override
  String get roomEffectAurora => 'أضواء الشفق';

  @override
  String get roomEffectBubbles => 'فقاعات';

  @override
  String get roomEffectComets => 'شهب';

  @override
  String get roomEffectSpotlight => 'أضواء مسرحية';

  @override
  String get roomEffectPetals => 'بتلات';

  @override
  String roomEffectAnnouncement(String sender, String emoji) {
    return 'أرسل $sender مؤثراً إلى الغرفة $emoji';
  }

  @override
  String roomLevelTitle(int level) {
    return 'مستوى الغرفة $level';
  }

  @override
  String roomLevelProgress(int gold, int level) {
    return 'متبقٍ $gold ذهب للمستوى $level';
  }

  @override
  String get roomLevelMax => 'وصلت هذه الغرفة إلى أعلى مستوى';

  @override
  String get roomLevelHelp =>
      'يرتفع مستوى الغرفة عندما يتبادل الموجودون الهدايا فيها.';

  @override
  String get roomMention => 'إشارة';

  @override
  String roomCardGiftCount(int count) {
    return 'الهدايا: $count';
  }

  @override
  String get roomSeatReserved => 'محجوز';

  @override
  String roomSeatReservedFor(String name) {
    return 'محجوز لـ $name';
  }

  @override
  String get roomLeaveSeatKeepBody =>
      'يمكنك تركه متاحًا للجميع، أو قفله ليبقى محجوزًا لك.';

  @override
  String get roomLeaveSeatOpen => 'تركه متاحًا';

  @override
  String get roomLeaveSeatReserve => 'احجزه لي';

  @override
  String get roomEffectSettings => 'إعدادات التأثيرات';

  @override
  String get roomEffectGifts => 'تأثير الهدايا';

  @override
  String get roomEffectSounds => 'أصوات الهدايا';

  @override
  String get roomEffectEntrances => 'تأثير الدخول';

  @override
  String get roomEffectBanners => 'لافتات الهدايا';

  @override
  String get roomEffectMusic => 'صوت موسيقى الغرفة';

  @override
  String get roomEffectSettingsHelp =>
      'تغيّر هذه الخيارات ما تراه وتسمعه أنت فقط.';

  @override
  String get roomToolsTitle => 'أدوات الغرفة';

  @override
  String roomBannerGift(String gift, String recipient) {
    return 'أرسل $gift إلى $recipient';
  }

  @override
  String get roomBannerEffect => 'أشعل أجواء الغرفة';

  @override
  String get roomControlGame => 'لعبة';

  @override
  String get roomControlMore => 'المزيد';

  @override
  String get roomRewardReady => 'جاهز';

  @override
  String roomRewardClaimed(int amount) {
    return 'تم استلام +$amount ذهب';
  }

  @override
  String get roomLiveBadge => 'مباشر';

  @override
  String roomGamePlaying(int count) {
    return 'جارية · يلعب $count';
  }

  @override
  String get roomActiveGamesTitle => 'الألعاب الجارية في هذه الغرفة';

  @override
  String roomGameLobby(int count, int capacity) {
    return 'الانتظار · $count/$capacity لاعبين';
  }

  @override
  String get roomGameJoin => 'انضم';

  @override
  String get roomGameWatch => 'شاهد';

  @override
  String get roomGameContinue => 'تابع';

  @override
  String get roomGameSpectating => 'تشاهد هذه اللعبة';

  @override
  String get roomGameJoinFailed =>
      'تعذر الانضمام. ربما امتلأت اللعبة أو بدأت بالفعل.';

  @override
  String get gamesTitle => 'الألعاب';

  @override
  String get filterAll => 'الكل';

  @override
  String get filterPopular => 'الشائع';

  @override
  String get filterNew => 'جديد';

  @override
  String get filterBoard => 'لوحية';

  @override
  String get filterParty => 'جماعية';

  @override
  String get filterAction => 'أكشن';

  @override
  String get gameCategoryBoard => 'لوحية';

  @override
  String get gameCategoryCard => 'ورق';

  @override
  String get gameCategoryParty => 'جماعية';

  @override
  String get gameCategoryPuzzle => 'ألغاز';

  @override
  String get gameCategoryAction => 'أكشن';

  @override
  String get gamesEmptyTitle => 'لا يوجد شيء هنا بعد';

  @override
  String get gamesEmptyBody => 'لا توجد ألعاب تطابق هذا التصنيف.';

  @override
  String get gameNotBuiltTitle => 'لم تُبنَ بعد';

  @override
  String get gameNotBuiltBody =>
      'هذه واجهة أولية. اللعبة نفسها تحتاج إلى محرّك قواعد وخادم يدير حالة المباراة.';

  @override
  String get gameSyncTurnBased => 'مخطط: مزامنة بالأدوار';

  @override
  String get gameSyncRealtime => 'مخطط: مزامنة فورية';

  @override
  String get gameChooseRoom => 'اختر غرفة للعب';

  @override
  String get gameNoRooms => 'لا توجد غرف مباشرة متاحة. أنشئ غرفة أولاً.';

  @override
  String get gameJoiningRoom => 'جارٍ الانضمام إلى الغرفة…';

  @override
  String get truthDareTitle => 'صراحة أم جرأة';

  @override
  String get truthDareNoGame =>
      'لا توجد لعبة صراحة أم جرأة جارية في هذه الغرفة.';

  @override
  String get truthDareCreate => 'إنشاء لعبة';

  @override
  String get truthDareLobbyTitle => 'ردهة اللعبة';

  @override
  String get truthDareLobbyBody =>
      'يجب أن يجلس لاعبان على الأقل قبل أن يبدأ المضيف.';

  @override
  String get truthDareStart => 'بدء اللعبة';

  @override
  String get truthDareWaitHost => 'بانتظار مضيف الغرفة…';

  @override
  String get truthDareYourChoice => 'دورك الآن. اختر صراحة أو جرأة.';

  @override
  String get truthDareWaitingChoice => 'بانتظار اختيار اللاعب الحالي…';

  @override
  String get truthDareTruth => 'صراحة';

  @override
  String get truthDareDare => 'جرأة';

  @override
  String get truthDareNext => 'الدور التالي';

  @override
  String get spyTitle => 'من هو الجاسوس؟';

  @override
  String get spyNoGame => 'لا توجد جولة جاسوس الآن.';

  @override
  String get spyCreate => 'إنشاء جولة';

  @override
  String get spyWaitHost => 'بانتظار مضيف الغرفة…';

  @override
  String get spyLobbyTitle => 'هل أنتم مستعدون للتحقيق؟';

  @override
  String get spyLobbyBody =>
      'يجب أن يجلس ثلاثة لاعبين على الأقل. يحصل الجميع على الكلمة نفسها ما عدا الجاسوس.';

  @override
  String get spyStart => 'توزيع الأدوار';

  @override
  String get spyYouAreSpy => 'أنت الجاسوس';

  @override
  String get spyYourWord => 'كلمتك السرية';

  @override
  String get spyBlendIn => 'استمع جيداً واندمج مع الآخرين كي لا يكتشفوك.';

  @override
  String get spyGiveClues =>
      'قدم تلميحات دون ذكر الكلمة، واكتشفوا الجاسوس معاً.';

  @override
  String get spyReveal => 'كشف الجاسوس';

  @override
  String spyRevealed(String name) {
    return 'الجاسوس هو $name';
  }

  @override
  String get spyRoundFinished =>
      'انتهت الجولة. يمكن للمضيف العودة وإنشاء جولة جديدة.';

  @override
  String get truthDareEnd => 'إنهاء اللعبة';

  @override
  String get truthDareOpen => 'فتح اللعبة';

  @override
  String get truthDareRoomOnlyTitle => 'العب داخل غرفة';

  @override
  String get truthDareRoomOnlyBody =>
      'انضم إلى غرفة واجلس على مقعد، ثم اضغط زر اللعبة في أعلى الغرفة.';

  @override
  String truthDareTurn(int number) {
    return 'الدور $number';
  }

  @override
  String get createTitle => 'إنشاء';

  @override
  String get createRoomTitle => 'إنشاء غرفة';

  @override
  String get createRoomSubtitle => 'ابدأ غرفة صوتية\nوادعُ أصدقاءك';

  @override
  String get createRoomCta => 'إنشاء غرفة';

  @override
  String get createRoomName => 'اسم الغرفة';

  @override
  String get createRoomNameHint => 'اختر اسماً للغرفة';

  @override
  String get createRoomLanguage => 'لغة الغرفة';

  @override
  String get createRoomTopic => 'الموضوع';

  @override
  String get createRoomTopicChatting => 'دردشة';

  @override
  String get createRoomTopicGaming => 'ألعاب';

  @override
  String get createRoomTopicMusic => 'موسيقى';

  @override
  String get createRoomTopicParty => 'حفلة';

  @override
  String get createRoomSubmit => 'فتح الغرفة';

  @override
  String get createRoomNameRequired => 'أدخل اسم الغرفة';

  @override
  String get createRoomNameShort => 'استخدم حرفين على الأقل';

  @override
  String get goLiveTitle => 'بث مباشر';

  @override
  String get goLiveSubtitle => 'شارك لحظاتك\nمع الجميع';

  @override
  String get goLiveCta => 'ابدأ البث';

  @override
  String get messagesTitle => 'الرسائل';

  @override
  String get messagesNewChat => 'رسالة جديدة';

  @override
  String get messagesSearchHint => 'ابحث في المحادثات';

  @override
  String get messagesEmpty => 'لا توجد رسائل بعد. ابدأ محادثة جديدة.';

  @override
  String get messagesDiscoverEmpty =>
      'لا توجد محادثات بعد. تعرّف على أشخاص جدد بالأسفل.';

  @override
  String get messagesSearchEmpty => 'لا توجد محادثات مطابقة.';

  @override
  String get messagesVoiceNote => 'رسالة صوتية';

  @override
  String get profileTitle => 'حسابي';

  @override
  String get profilePersonalTitle => 'ملفي الشخصي';

  @override
  String get profileOpenDetails => 'عرض الملف الشخصي';

  @override
  String get profileMyMoments => 'لحظاتي';

  @override
  String get profileNameTooShort => 'أدخل حرفين على الأقل.';

  @override
  String get profileFollowing => 'يتابع';

  @override
  String get profileVisitors => 'زوار ملفي';

  @override
  String get profileNoVisitors => 'لم يشاهد أحد ملفك الشخصي بعد.';

  @override
  String get profileWatchGame => 'مشاهدة اللعبة';

  @override
  String get profileWatchUnavailable => 'لا يمكن مشاهدة هذه اللعبة الآن.';

  @override
  String get profileFollowers => 'المتابعون';

  @override
  String get profileFriends => 'الأصدقاء';

  @override
  String get profileCoinBalance => 'رصيد الذهب';

  @override
  String get profileTopUp => 'شحن';

  @override
  String get walletTitle => 'محفظة الذهب';

  @override
  String get walletHistory => 'سجل المعاملات';

  @override
  String get walletEmpty => 'لا توجد معاملات ذهب بعد.';

  @override
  String get walletPurchasesLater =>
      'سيتم تفعيل شراء الذهب بعد ربط التحقق الآمن من إيصالات Apple وGoogle.';

  @override
  String get profileWallet => 'المحفظة';

  @override
  String get profileBackpack => 'الحقيبة';

  @override
  String get profileAchievements => 'الإنجازات';

  @override
  String get profileHelp => 'المساعدة والدعم';

  @override
  String get profileLanguage => 'اللغة';

  @override
  String get profileNotDesignedNote =>
      'هذه الشاشة لم تكن ضمن التصميم — التخطيط مقترح.';

  @override
  String get profileEdit => 'تعديل الحساب';

  @override
  String get profileChangePhoto => 'تغيير صورة الحساب';

  @override
  String get profilePhotoUpdated => 'تم تحديث صورة الحساب.';

  @override
  String get profilePhotoFailed =>
      'تعذّر رفع الصورة. اختر صورة JPG أو PNG بحجم لا يتجاوز 24 ميجابايت.';

  @override
  String get profileChangeBanner => 'تغيير صورة غلاف الحساب';

  @override
  String get profileBannerUpdated => 'تم تحديث صورة غلاف الحساب.';

  @override
  String get profileBannerFailed =>
      'تعذّر رفع صورة الغلاف. اختر صورة JPG أو PNG بحجم لا يتجاوز 24 ميجابايت.';

  @override
  String get profileUsePhoto => 'استخدام هذه الصورة';

  @override
  String get profileBio => 'النبذة';

  @override
  String get profileBioHint => 'اكتب نبذة قصيرة عن نفسك';

  @override
  String get profileSave => 'حفظ التغييرات';

  @override
  String get profileMessagePrivacy => 'من يمكنه مراسلتي';

  @override
  String get profilePrivacyEveryone => 'الجميع';

  @override
  String get profilePrivacyFollowers => 'المتابعون';

  @override
  String get profilePrivacyNobody => 'لا أحد';

  @override
  String get profileFollow => 'متابعة';

  @override
  String get profileUnfollow => 'إلغاء المتابعة';

  @override
  String get profileMessage => 'رسالة';

  @override
  String get profileBlock => 'حظر المستخدم';

  @override
  String get profileUnblock => 'إلغاء الحظر';

  @override
  String get privacySafetyTitle => 'الخصوصية والأمان';

  @override
  String get privacyMessagesDescription =>
      'اختر من يمكنه بدء محادثة مباشرة معك.';

  @override
  String get privacyBlockedAccounts => 'الحسابات المحظورة';

  @override
  String get privacyBlockedDescription =>
      'لا يمكن للمحظورين عرض ملفك أو مراسلتك أو متابعتك أو إرسال الدعوات.';

  @override
  String get privacyNoBlockedAccounts => 'لم تحظر أي شخص';

  @override
  String privacyUnblockTitle(String name) {
    return 'إلغاء حظر $name؟';
  }

  @override
  String get privacyUnblockBody =>
      'سيتمكن من العثور عليك والتواصل معك مجدداً وفق إعدادات الخصوصية.';

  @override
  String get profileActionFailed => 'تعذّر تنفيذ ذلك. حاول مرة أخرى.';

  @override
  String get profileMessagesClosed => 'هذا المستخدم لا يستقبل رسائلك.';

  @override
  String profileBlockTitle(String name) {
    return 'حظر $name؟';
  }

  @override
  String get profileBlockBody =>
      'سيُزال كل منكما من أصدقاء الآخر ومتابعيه وعلاقاته، ولن يتمكن من التواصل معك.';

  @override
  String get profileShowMore => 'عرض المزيد';

  @override
  String socialRemoveFriendTitle(String name) {
    return 'إزالة $name من الأصدقاء؟';
  }

  @override
  String get socialRemoveFriendBody =>
      'لتصبحا صديقين من جديد، ستحتاج إلى إرسال طلب جديد.';

  @override
  String get profileReport => 'الإبلاغ عن المستخدم';

  @override
  String get profileReportReason => 'السبب';

  @override
  String get profileReportDetails => 'تفاصيل إضافية';

  @override
  String get profileReportSent => 'تم إرسال البلاغ إلى فريق الإشراف.';

  @override
  String get profileReportHarassment => 'مضايقة';

  @override
  String get profileReportSpam => 'رسائل مزعجة';

  @override
  String get profileReportImpersonation => 'انتحال شخصية';

  @override
  String get profileReportInappropriate => 'محتوى غير لائق';

  @override
  String get profileReportOther => 'أخرى';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get socialTitle => 'الأصدقاء والتواصل';

  @override
  String get socialFriends => 'الأصدقاء';

  @override
  String get socialRequests => 'الطلبات';

  @override
  String get socialInvitations => 'دعوات الغرف';

  @override
  String get socialAccept => 'قبول';

  @override
  String get socialDecline => 'رفض';

  @override
  String get socialAddFriend => 'إضافة صديق';

  @override
  String get socialFindPeopleHint => 'الاسم أو رقم المستخدم';

  @override
  String get socialFindPeopleHelp =>
      'ابحث عن شخص باسمه أو برقم معرّفه المكوّن من 6 أرقام لإرسال طلب صداقة.';

  @override
  String get socialNoPeople =>
      'لم نجد أشخاصًا مطابقين. جرّب اسمًا أو رقمًا آخر.';

  @override
  String get socialRequested => 'تم الطلب';

  @override
  String get socialRequestUnavailable =>
      'تعذّر إرسال الطلب. ربما أنتما صديقان بالفعل.';

  @override
  String get socialRequestSent => 'تم إرسال طلب الصداقة.';

  @override
  String get socialRequestPending => 'الطلب معلّق';

  @override
  String get socialRequestReceived => 'طلب وارد';

  @override
  String get socialAlreadyFriends => 'أصدقاء';

  @override
  String get socialRemoveFriend => 'إزالة الصديق';

  @override
  String get socialRemoveFollower => 'إزالة المتابع';

  @override
  String get socialUnfollow => 'إلغاء المتابعة';

  @override
  String get roomJoinRequestPending => 'الطلب قيد المراجعة';

  @override
  String get roomJoinRequestSent => 'تم إرسال الطلب إلى مشرفي الغرفة';

  @override
  String get roomJoinRequests => 'طلبات العضوية';

  @override
  String get roomNoJoinRequests => 'لا توجد طلبات معلقة';

  @override
  String get photoCropTitle => 'قص الصورة';

  @override
  String get photoCropHint => 'اسحب الصورة وحدد الإطار، وقرّب بإصبعين';

  @override
  String get photoCropZoom => 'تكبير الصورة';

  @override
  String get socialInvite => 'دعوة الأصدقاء';

  @override
  String get roomInviteTitle => 'دعوة إلى الغرفة';

  @override
  String get roomInviteSearchHint => 'ابحث بالاسم أو رقم التعريف';

  @override
  String get roomInviteSearchShort => 'اكتب حرفين على الأقل للبحث.';

  @override
  String get roomInviteSearchResults => 'نتائج البحث';

  @override
  String get roomInviteNoFriends =>
      'لا يوجد أصدقاء لدعوتهم هنا. ابحث عن شخص بالاسم أو رقم التعريف.';

  @override
  String get roomInviteNoResults => 'لم يتم العثور على أشخاص.';

  @override
  String get roomInviteLoadError => 'تعذّر تحميل الأصدقاء.';

  @override
  String get roomInviteSearchError => 'تعذّر البحث عن الأشخاص. حاول مجددًا.';

  @override
  String get roomInviteAction => 'دعوة';

  @override
  String get roomInviteSent => 'تمت الدعوة';

  @override
  String get roomInviteSendError =>
      'تعذّر إرسال الدعوة. قد يكون هذا الشخص غير متاح.';

  @override
  String get roomInviteLoadingFriends => 'جارٍ تحميل الأصدقاء…';

  @override
  String get roomInviteSearching => 'جارٍ البحث…';

  @override
  String get socialInvited => 'تم إرسال دعوة الغرفة.';

  @override
  String get socialEmptyFriends => 'لا يوجد أصدقاء بعد.';

  @override
  String get socialEmptyRequests => 'لا توجد طلبات صداقة معلقة.';

  @override
  String get friendRequestPopupTitle => 'طلب صداقة';

  @override
  String friendRequestPopupBody(String name) {
    return 'يريد $name إضافتك صديقاً.';
  }

  @override
  String get friendRequestPopupLater => 'لاحقاً';

  @override
  String get friendRequestPopupDecline => 'رفض';

  @override
  String get friendRequestPopupAccept => 'قبول';

  @override
  String get friendRequestPopupUnavailable =>
      'تعذّر الرد على طلب الصداقة. حاول مجدداً.';

  @override
  String get socialEmptyInvites => 'لا توجد دعوات غرف معلقة.';

  @override
  String get socialJoinRoom => 'الانضمام للغرفة';

  @override
  String get roomsTitle => 'الغرف';

  @override
  String get roomsMine => 'غرفتي';

  @override
  String get roomsMemberships => 'عضوياتي';

  @override
  String get roomsFollowing => 'أتابعها';

  @override
  String get roomsFollowingEmpty => 'تظهر الغرف هنا بعد قبول عضويتك فيها.';

  @override
  String get roomsRecent => 'مؤخرًا';

  @override
  String get roomsRecentEmpty => 'ستظهر هنا الغرف التي تدخلها.';

  @override
  String get roomsLiked => 'الغرف التي أعجبتني';

  @override
  String get roomsLikedEmpty => 'اضغط القلب بجانب أي غرفة لتجدها هنا.';

  @override
  String get roomsLiveEmpty => 'لا توجد غرف مباشرة الآن.';

  @override
  String get roomsBrowseCountries => 'استكشاف الغرف حسب البلد';

  @override
  String get roomsExplore => 'استكشف';

  @override
  String get roomsCountry => 'البلد';

  @override
  String get roomsRecommended => 'مقترحة';

  @override
  String get roomsPk => 'مواجهة';

  @override
  String get roomsGames => 'ألعاب';

  @override
  String get roomsLive => 'مباشر';

  @override
  String get roomsMyGroups => 'غرفي';

  @override
  String get roomsJoined => 'الغرف المنضم إليها';

  @override
  String get roomsMineEmpty =>
      'لا توجد غرف هنا بعد. استكشف الغرف للانضمام إلى واحدة.';

  @override
  String get roomsExploreAction => 'استكشف الغرف';

  @override
  String get roomsExploreEmpty => 'لا توجد غرف تطابق هذا التصنيف حالياً.';

  @override
  String get roomsChooseCountry => 'اختر بلداً';

  @override
  String get roomsSearchCountries => 'ابحث عن بلد';

  @override
  String get roomsNoCountries => 'لم يتم العثور على بلدان.';

  @override
  String roomsCountryCount(int count) {
    return 'الغرف: $count';
  }

  @override
  String get roomsCountLabel => 'الغرف';

  @override
  String get roomsCountryEmpty => 'لا توجد غرف في هذا البلد بعد.';

  @override
  String get roomsCountrySelect => 'اختر بلداً لاستكشاف الغرف';

  @override
  String get roomsFeatured => 'غرف مميزة';

  @override
  String get roomsBrowseFeatured => 'اكتشف الغرف المباشرة';

  @override
  String get roomsCountryOptional => 'بلد الغرفة (اختياري)';

  @override
  String get roomsClearCountry => 'إزالة البلد';

  @override
  String get authCountry => 'بلدك';

  @override
  String get authCountryRequired => 'اختر بلدك للمتابعة.';

  @override
  String get languagePickerTitle => 'اللغة';

  @override
  String get languageSystemDefault => 'لغة النظام';

  @override
  String get authWelcomeTitle => 'مرحباً بعودتك';

  @override
  String get authWelcomeSubtitle => 'سجّل الدخول للعودة إلى غرفك';

  @override
  String get authSignUpTitle => 'أنشئ حسابك';

  @override
  String get authSignUpSubtitle => 'انضم إلى الغرف والألعاب';

  @override
  String get authUsername => 'اسم المستخدم';

  @override
  String get authEmail => 'البريد الإلكتروني';

  @override
  String get authPassword => 'كلمة المرور';

  @override
  String get authConfirmPassword => 'تأكيد كلمة المرور';

  @override
  String get authSignIn => 'تسجيل الدخول';

  @override
  String get authSignUp => 'إنشاء حساب';

  @override
  String get authForgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get authNoAccount => 'ليس لديك حساب؟';

  @override
  String get authHaveAccount => 'لديك حساب بالفعل؟';

  @override
  String get authSignUpLink => 'أنشئ حساباً';

  @override
  String get authSignInLink => 'سجّل الدخول';

  @override
  String get authSignOut => 'تسجيل الخروج';

  @override
  String get authTermsAgree => 'أوافق على شروط الاستخدام وسياسة الخصوصية';

  @override
  String get authResetTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get authResetBody =>
      'أدخل البريد الإلكتروني الذي سجّلت به وسنرسل لك رابطاً لتعيين كلمة مرور جديدة.';

  @override
  String get authResetSend => 'إرسال الرابط';

  @override
  String get authResetSentTitle => 'تحقّق من بريدك';

  @override
  String authResetSentBody(String email) {
    return 'أرسلنا رابط إعادة التعيين إلى $email';
  }

  @override
  String get authResetBackToSignIn => 'العودة لتسجيل الدخول';

  @override
  String get valUsernameRequired => 'اختر اسم مستخدم';

  @override
  String get valUsernameShort => '3 أحرف على الأقل';

  @override
  String get valEmailRequired => 'أدخل بريدك الإلكتروني';

  @override
  String get valEmailInvalid => 'هذا لا يبدو بريداً إلكترونياً صالحاً';

  @override
  String get valPasswordRequired => 'أدخل كلمة المرور';

  @override
  String get valPasswordShort => '8 أحرف على الأقل';

  @override
  String get valPasswordMismatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get valTermsRequired => 'يرجى الموافقة على الشروط للمتابعة';

  @override
  String get errorNetwork =>
      'تعذّر الوصول إلى الخادم. تحقّق من اتصالك وحاول مجدداً.';

  @override
  String get errorTimeout => 'استغرق الخادم وقتاً طويلاً في الرد. حاول مجدداً.';

  @override
  String get errorTooManyRequests =>
      'محاولات كثيرة. انتظر قليلاً ثم حاول مجدداً.';

  @override
  String get errorUnexpected => 'حدث خطأ ما. يرجى المحاولة مجدداً.';

  @override
  String roomWelcomeTitle(String name) {
    return 'مرحباً بك في $name';
  }

  @override
  String get roomWelcomeContinue => 'دخول الغرفة';

  @override
  String get roomInformation => 'معلومات الغرفة';

  @override
  String get roomInformationClose => 'إغلاق';

  @override
  String get roomNoDescription => 'مرحباً بك في الغرفة.';

  @override
  String get roomImageUploading => 'جارٍ رفع صورة الغرفة…';

  @override
  String get roomImageUpdated => 'تم تحديث صورة الغرفة.';

  @override
  String get roomImageUploadFailed =>
      'تعذر رفع الصورة. اختر صورة JPG أو PNG بحجم لا يتجاوز 24 ميغابايت.';

  @override
  String get achievementsIntro =>
      'العب وأنشئ الغرف وتعرّف على الأصدقاء لتحصل على الشارات.';

  @override
  String get achievementsEarned => 'مكتملة';

  @override
  String achievementsProgress(int progress, int target) {
    return '$progress من $target';
  }

  @override
  String get achievementsLoadFailed => 'تعذر تحميل الإنجازات. حاول مرة أخرى.';

  @override
  String get achievementFirstGame => 'اللعبة الأولى';

  @override
  String get achievementFirstGameHint => 'أكمل لعبة مع أصدقائك.';

  @override
  String get achievementFiveGames => 'لاعب متمرس';

  @override
  String get achievementFiveGamesHint => 'أكمل خمس ألعاب.';

  @override
  String get achievementFirstRoom => 'المضيف الأول';

  @override
  String get achievementFirstRoomHint => 'أنشئ غرفتك الأولى.';

  @override
  String get achievementThreeRooms => 'صانع الغرف';

  @override
  String get achievementThreeRoomsHint => 'أنشئ ثلاث غرف.';

  @override
  String get achievementFirstFriend => 'الصديق الأول';

  @override
  String get achievementFirstFriendHint => 'كوّن صداقة.';

  @override
  String get achievementFiveFriends => 'دائرة الأصدقاء';

  @override
  String get achievementFiveFriendsHint => 'كوّن خمس صداقات.';

  @override
  String get roomShareLink => 'مشاركة رابط الغرفة';

  @override
  String get roomLinkCopied => 'تم نسخ رابط الغرفة. أرسله إلى صديق!';

  @override
  String get roomLinkLoading => 'جارٍ فتح الغرفة…';

  @override
  String get roomLinkUnavailable => 'هذه الغرفة لم تعد متاحة.';

  @override
  String get roomLinkRetry => 'حاول مرة أخرى';

  @override
  String get homeFindFriends => 'تعرّف على أصدقاء';

  @override
  String get homeYourFriends => 'أصدقاؤك';

  @override
  String get homeOtherPeople => 'أشخاص آخرون';

  @override
  String get homeOtherPeopleEmpty => 'لا يوجد أشخاص جدد لاقتراحهم الآن.';

  @override
  String get homeFriendJoin => 'انضم';

  @override
  String homeFriendLevel(int level) {
    return 'المستوى $level';
  }

  @override
  String get profileDetails => 'التفاصيل';

  @override
  String profileIdLabel(String id) {
    return 'المعرّف: $id';
  }

  @override
  String get profileIdCopied => 'تم نسخ المعرّف';

  @override
  String profileMemberSince(int year) {
    return 'عضو منذ $year';
  }

  @override
  String get profileAboutTab => 'نبذة';

  @override
  String profileMomentsTab(int count) {
    return 'اللحظات ($count)';
  }

  @override
  String get profileChatRooms => 'غرف الدردشة';

  @override
  String get profileNoRooms => 'لا توجد غرف منضم إليها بعد.';

  @override
  String get profileGameStats => 'إحصاءات الألعاب';

  @override
  String get profileNoGames => 'لا توجد ألعاب مكتملة بعد.';

  @override
  String profileMatches(int count) {
    return '$count مباريات';
  }

  @override
  String get profileGiftsReceived => 'الهدايا المستلمة';

  @override
  String get profileNoGifts => 'لم تُستلم هدايا بعد.';

  @override
  String get profileNoMoments => 'لا توجد لحظات بعد.';

  @override
  String get profileRelationships => 'العلاقات';

  @override
  String get relationshipDating => 'في علاقة';

  @override
  String get relationshipEngaged => 'مخطوبان';

  @override
  String get relationshipMarried => 'متزوجان';

  @override
  String get relationshipBrotherhood => 'أخوّة';

  @override
  String get relationshipRequest => 'طلب علاقة';

  @override
  String get relationshipRequestTitle => 'اختر نوع العلاقة';

  @override
  String get relationshipPendingOutgoing => 'بانتظار الموافقة';

  @override
  String get relationshipPendingIncoming => 'بانتظار ردّك';

  @override
  String get relationshipChangeOutgoing => 'تم إرسال طلب التغيير';

  @override
  String get relationshipChangeIncoming => 'طلب تغيير بانتظار ردّك';

  @override
  String get relationshipAccept => 'قبول';

  @override
  String get relationshipDecline => 'رفض';

  @override
  String get relationshipCancel => 'إلغاء الطلب';

  @override
  String get relationshipChange => 'تغيير النوع';

  @override
  String get relationshipEnd => 'إنهاء العلاقة';

  @override
  String get relationshipEndConfirm => 'هل تريد إنهاء هذه العلاقة؟';

  @override
  String get relationshipUnavailable => 'تعذّر تحديث العلاقة. حاول مرة أخرى.';

  @override
  String get relationshipNoConnections => 'لا توجد علاقات بعد.';

  @override
  String get relationshipPopupTitle => 'طلب ارتباط';

  @override
  String relationshipPopupRequestBody(String name, String type) {
    return 'يريد $name الارتباط بك بصفة $type.';
  }

  @override
  String relationshipPopupChangeBody(String name, String type) {
    return 'يريد $name تغيير علاقتكما إلى $type.';
  }

  @override
  String get relationshipPopupLater => 'لاحقاً';

  @override
  String notificationRelationshipRequest(String name) {
    return 'أرسل لك $name طلب علاقة';
  }

  @override
  String notificationRelationshipChange(String name) {
    return 'طلب $name تغيير نوع العلاقة';
  }

  @override
  String notificationRelationshipAccepted(String name) {
    return 'وافق $name على العلاقة';
  }

  @override
  String notificationRelationshipDeclined(String name) {
    return 'رفض $name طلب العلاقة';
  }

  @override
  String get appearanceTitle => 'المظهر';

  @override
  String get appearanceLight => 'الوضع الفاتح';

  @override
  String get appearanceDark => 'الوضع الداكن';

  @override
  String get appearanceSystem => 'حسب إعدادات الجهاز';

  @override
  String get entranceTitle => 'مؤثرات دخول الغرفة';

  @override
  String get entranceHint =>
      'اختر المؤثر الذي يراه الجميع عند دخولك الغرفة. اضغط عليه لمعاينته. خيار الإيقاف يخفي مؤثر دخولك فقط.';

  @override
  String get entranceNova => 'شهاب';

  @override
  String get entranceRoyal => 'ملكي';

  @override
  String get entrancePulse => 'نبض';

  @override
  String get entranceOff => 'إيقاف';

  @override
  String get entranceYou => 'أنت';

  @override
  String get entranceJoined => 'انضمام إلى الغرفة';

  @override
  String get roomChatFilterTitle => 'عرض الرسائل';

  @override
  String get roomChatFilterAll => 'كل الرسائل';

  @override
  String get roomChatFilterMe => 'رسائلي فقط';

  @override
  String get roomChatFilterGifts => 'الهدايا';

  @override
  String get roomChatFilterActivity => 'نشاط الغرفة';

  @override
  String get roomChatFilterPerson => 'شخص محدد';

  @override
  String get roomChatFilterEmpty => 'لا توجد رسائل في هذا العرض بعد.';

  @override
  String get roomProfileViewFull => 'عرض الملف الشخصي الكامل';

  @override
  String get roomSeatCount => 'عدد المقاعد';

  @override
  String roomSeatCountOption(int count) {
    return '$count مقاعد';
  }

  @override
  String get roomSeatCountHint =>
      'عند تقليل عدد المقاعد، ينتقل الجالسون على المقاعد المُزالة إلى الحضور ويبقون في الغرفة.';

  @override
  String get roomKickInstant => 'طرد لحظي · يمكنه العودة فورًا';

  @override
  String get roomKickHour => 'طرد لمدة ساعة';

  @override
  String get roomKickDay => 'طرد لمدة ٢٤ ساعة';

  @override
  String get roomKickDuration => 'اختر مدة الطرد';

  @override
  String get roomYouWereRemoved => 'تم إخراجك من الغرفة.';

  @override
  String get roomGamesManagersOnly =>
      'يختار مالك الغرفة أو المشرف اللعبة. يمكنك الانضمام إليها أو مشاهدتها هنا بعد فتحها.';

  @override
  String get roomInviteMembership => 'دعوة لعضوية الغرفة';

  @override
  String get roomMembershipInviteSent => 'تم إرسال دعوة العضوية';

  @override
  String get roomMembershipInviteTitle => 'دعوة لعضوية الغرفة';

  @override
  String roomMembershipInviteBody(String name, String room) {
    return 'يدعوك $name لتصبح عضوًا في $room. تبقى عضويتك حتى بعد مغادرة الغرفة.';
  }

  @override
  String roomActivityFavorite(String name, String room) {
    return 'أُعجب $name بغرفة $room 💗';
  }

  @override
  String roomActivityMembershipRequested(String name, String room) {
    return 'قدّم $name طلب عضوية في غرفة $room';
  }

  @override
  String roomActivityMembershipInvited(String name, String target) {
    return 'دعا $name المستخدم $target ليصبح عضوًا في الغرفة';
  }

  @override
  String roomActivityMembershipAccepted(String name, String room) {
    return 'أصبح $name عضوًا في غرفة $room';
  }

  @override
  String roomMembershipDeclined(String name, String room) {
    return 'رفض $name طلب العضوية في غرفة $room';
  }

  @override
  String notificationRelationshipEnded(String name) {
    return 'أنهى $name العلاقة';
  }

  @override
  String get roomLeaveSeatConfirmTitle => 'هل تريد ترك هذا المقعد؟';

  @override
  String get roomLeaveSeatConfirmBody =>
      'ستنتقل إلى منطقة الحضور. ستبقى داخل الغرفة ولن تُلغى عضويتك.';

  @override
  String get roomLockMicrophone => 'قفل مايك المقعد';

  @override
  String get roomUnlockMicrophone => 'فك قفل مايك المقعد';

  @override
  String get roomMicrophoneLocked => 'المايك مقفل';

  @override
  String get roomMicrophoneLockedBody =>
      'قفل أحد مسؤولي الغرفة المايكروفون الخاص بك.';

  @override
  String get roomTakeSeatForMic => 'اختر مقعدًا أولًا لاستخدام المايكروفون.';

  @override
  String get roomCopyId => 'نسخ معرّف الغرفة';

  @override
  String get roomIdCopied => 'تم نسخ معرّف الغرفة';

  @override
  String get roomJoinRequestDeclined => 'رُفض طلب العضوية';

  @override
  String get roomJoinRequestDeclinedBody =>
      'رفض مسؤولو الغرفة طلبك. يمكنك إرسال طلب جديد.';

  @override
  String get roomJoinRequestAccepted => 'قُبلت العضوية';

  @override
  String get roomMembershipStatus => 'حالة عضويتك';

  @override
  String get roomRequestMembership => 'طلب العضوية';

  @override
  String get giftRecipientSelf => 'نفسي';

  @override
  String get giftInsufficientGold => 'رصيد الذهب لا يكفي لهذه الهدية.';

  @override
  String get giftSelfChargeNotice =>
      'الهدية لنفسك تخصم قيمتها من الذهب ثم تعيدها إلى رصيدك، فيبقى رصيدك النهائي كما هو.';

  @override
  String get dailyTitle => 'المهام اليومية';

  @override
  String get dailySubtitle => 'العب مع أصدقائك واكسب مكافآت كل يوم.';

  @override
  String get dailyCheckIn => 'سجّل حضورك اليوم';

  @override
  String get dailyPlayGame => 'أكمل لعبة';

  @override
  String get dailyPlayThree => 'تحدي الألعاب اليومي';

  @override
  String get dailyClaim => 'استلام';

  @override
  String get dailyClaimed => 'تم الاستلام';

  @override
  String get dailyInProgress => 'قيد الإنجاز';

  @override
  String get dailyStreak => 'أيام الحضور المتتالية';

  @override
  String get dailyReset => 'التجديد القادم';

  @override
  String get dailyRewardClaimed => 'تمت إضافة الذهب إلى رصيدك!';

  @override
  String get homeFriendsQuick => 'الأصدقاء';

  @override
  String get dailyLoginRewardTitle => 'مكافأة الدخول اليومي';

  @override
  String dailyLoginRewardAdded(int gold) {
    final intl.NumberFormat goldNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String goldString = goldNumberFormat.format(gold);

    return 'أُضيف إلى رصيدك $goldString ذهب';
  }

  @override
  String dailyLoginRewardStreak(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$daysString يومًا على التوالي',
      few: '$daysString أيام على التوالي',
      two: 'يومان على التوالي',
      one: 'يوم واحد على التوالي',
    );
    return '$_temp0';
  }

  @override
  String get dailyLoginRewardDone => 'متابعة';

  @override
  String get dailyRules =>
      'أكمل المباريات عبر الإنترنت وشارك بدورك لاحتساب التقدم. تتجدد المهام يومياً عند الساعة 00:00 بالتوقيت العالمي UTC.';

  @override
  String get dailyEmpty => 'ستظهر مهام جديدة هنا قريباً.';

  @override
  String get cosmeticsTitle => 'مجموعتي';

  @override
  String get cosmeticsSubtitle => 'إطارات تكسبها خلال رحلتك في اللعب.';

  @override
  String get cosmeticsEquip => 'استخدام الإطار';

  @override
  String get cosmeticsEquipped => 'مستخدم حالياً';

  @override
  String get cosmeticsRemove => 'إزالة الإطار';

  @override
  String get cosmeticsLocked => 'مقفل';

  @override
  String get cosmeticsCheckIns => 'أيام تسجيل الحضور';

  @override
  String get cosmeticsGames => 'ألعاب مكتملة';

  @override
  String get cosmeticsFriends => 'الأصدقاء';

  @override
  String get cosmeticsEmpty => 'ستتوفر عناصر جديدة قريباً.';

  @override
  String get cosmeticsSaved => 'تم تحديث إطار صورتك.';

  @override
  String get groupNew => 'مجموعة جديدة';

  @override
  String get groupName => 'اسم المجموعة';

  @override
  String get groupCreate => 'إنشاء مجموعة';

  @override
  String get groupSelectFriends => 'اختر أصدقاء لمجموعتك';

  @override
  String get groupMembers => 'الأعضاء';

  @override
  String get groupOwner => 'المالك';

  @override
  String get groupRename => 'تغيير اسم المجموعة';

  @override
  String get groupAddMembers => 'إضافة أصدقاء';

  @override
  String get groupLeave => 'مغادرة المجموعة';

  @override
  String get groupRemove => 'إزالة العضو';

  @override
  String get groupLeaveConfirm =>
      'هل تريد مغادرة المحادثة؟ إذا كنت المالك، تنتقل الملكية إلى أقدم عضو متبقٍ.';

  @override
  String get groupRemoveConfirm => 'هل تريد إزالة هذا العضو من المحادثة؟';

  @override
  String get groupUnavailable => 'هذه المحادثة غير متاحة أو لم تعد عضواً فيها.';

  @override
  String get groupSendError =>
      'لم تُرسل الرسالة. تم الاحتفاظ بنصك، حاول مجدداً.';

  @override
  String get groupFriendsEmpty => 'أضف أصدقاء أولاً لبدء محادثة جماعية.';

  @override
  String get groupAddedNotification => 'أضافك إلى مجموعة';

  @override
  String get groupMessageNotification => 'أرسل رسالة جماعية';

  @override
  String get engagementRetry => 'حاول مجدداً';

  @override
  String get engagementSave => 'حفظ';

  @override
  String get engagementConfirm => 'تأكيد';

  @override
  String get roomTypeTitle => 'تجربة الغرفة';

  @override
  String get roomTypeNormal => 'غرفة اجتماعية';

  @override
  String get roomTypeNormalBody => 'دردشة وألعاب وموسيقى مع الأصدقاء.';

  @override
  String get roomTypeWedding => 'حفل زفاف';

  @override
  String get roomTypeWeddingBody =>
      'ثيم الخواتم ومقعدان للعريس والعروس مع مقاعد للضيوف.';

  @override
  String get roomTypeCinema => 'سينما';

  @override
  String get roomTypeCinemaBody =>
      'شاهدوا يوتيوب معاً على شاشة فوق مقاعد الحضور.';

  @override
  String get roomWeddingTitle => 'معاً تحت الأضواء';

  @override
  String get roomWeddingGroom => 'العريس';

  @override
  String get roomWeddingBride => 'العروس';

  @override
  String get roomWeddingManage => 'اختيار العريس والعروس';

  @override
  String get roomWeddingUnassigned => 'لم يُحدّد بعد';

  @override
  String get roomWeddingReserved =>
      'هذا المقعد مخصص للعريس أو العروس بعد تعيينهما.';

  @override
  String get roomWeddingHint =>
      'يختار مالك الغرفة أو المشرف العريس والعروس، ويجلس كل منهما عندما يكون مستعداً.';

  @override
  String get roomCinemaScreen => 'يُعرض الآن';

  @override
  String get roomCinemaEmpty => 'الشاشة جاهزة لسهرة المشاهدة القادمة.';

  @override
  String get roomCinemaChoose => 'اختيار فيديو من يوتيوب';

  @override
  String get roomYoutubeSync => 'المزامنة مع الغرفة';

  @override
  String get roomYoutubePlayback => 'تشغيل الغرفة';

  @override
  String get roomYoutubePlayHint =>
      'إذا لم يبدأ الفيديو، اضغط تشغيل على الفيديو للانضمام إلى المشاهدة.';

  @override
  String get roomYoutubeSharedHint =>
      'أوامر تشغيل مالك الغرفة تُطبّق على جميع الحضور.';

  @override
  String get roomTypeCourtroom => 'المحكمة';

  @override
  String get roomTypeCourtroomBody =>
      'قاضٍ ومحاميان ومتهم وشاهد ومقاعد للحضور.';

  @override
  String get roomCourtJudge => 'القاضي';

  @override
  String get roomCourtLawyerOne => 'محامي المدعي';

  @override
  String get roomCourtLawyerTwo => 'محامي الدفاع';

  @override
  String get roomCourtDefendant => 'المدعى عليه';

  @override
  String get roomCourtClaimant => 'المدعي';

  @override
  String get roomCourtWitness => 'الشاهد';

  @override
  String get roomCourtAudience => 'الحضور';

  @override
  String get roomCourtManage => 'تعيين أدوار المحكمة';

  @override
  String get roomCourtUnassigned => 'غير معيّن';

  @override
  String get roomCourtReserved =>
      'هذا المقعد مخصص للشخص المعيّن لهذا الدور في المحكمة.';

  @override
  String get roomCourtRolesBody =>
      'اختر شخصاً مختلفاً من الغرفة لكل دور. يختار المشاركون الجلوس بأنفسهم.';

  @override
  String get roomSettingsTabDetails => 'التفاصيل';

  @override
  String get roomSettingsTabLayout => 'التخطيط';

  @override
  String get roomSettingsTabAccess => 'الوصول';

  @override
  String get roomSettingsSaving => 'جارٍ الحفظ…';

  @override
  String get roomSettingsLockHint => 'منع الزوار الجدد من دخول الغرفة.';

  @override
  String get roomSettingsNoPin => 'لم يتم تعيين رمز دخول';

  @override
  String get roomSettingsWorking => 'جارٍ تطبيق التغيير…';

  @override
  String get privacyOnlineTitle => 'إظهار حالة الاتصال';

  @override
  String get privacyOnlineHint =>
      'اسمح للآخرين برؤية اتصالك. عند الإيقاف ستظهر كغير متصل في ملفك وقوائم الأصدقاء.';

  @override
  String get friendsFilterAll => 'الكل';

  @override
  String get friendsFilterEmpty => 'لا يوجد أصدقاء ضمن هذا الفلتر';

  @override
  String get roomSeatReaction => 'تفاعل';

  @override
  String get roomReactionTakeSeat => 'اجلس على مقعد لاستخدام تفاعل المقعد';

  @override
  String get roomCelebrationsTitle => 'الهدايا والمؤثرات';

  @override
  String get roomBattleTitle => 'تحدي الفرق';

  @override
  String get roomBattleTeamA => 'الفريق الأول';

  @override
  String get roomBattleTeamB => 'الفريق الثاني';

  @override
  String get roomBattleStart => 'بدء التحدي';

  @override
  String get roomBattleStop => 'إنهاء التحدي';

  @override
  String get roomBattleDuration => 'المدة';

  @override
  String get roomBattleHelp =>
      'تُضاف قيمة الهدايا بالذهب لنقاط فريق المستلم. لا تُحسب الهدايا للنفس. النقاط لا تضيف أو تخصم ذهبًا إضافيًا.';

  @override
  String get roomBattleSelectTeams =>
      'اختر من شخص إلى ٥ أشخاص لكل فريق، دون تكرار.';

  @override
  String get roomBattleFinished => 'انتهى التحدي';

  @override
  String get roomBattleTie => 'تعادل';

  @override
  String get roomBattleDuration1 => 'دقيقة واحدة';

  @override
  String get roomBattleDuration3 => '٣ دقائق';

  @override
  String get roomBattleDuration5 => '٥ دقائق';

  @override
  String get roomBattleDuration10 => '١٠ دقائق';

  @override
  String get roomMusicUploadTitle => 'رفع أغنية';

  @override
  String get roomMusicChooseFile => 'اختيار ملف صوت أو فيديو';

  @override
  String get roomMusicUploadHint =>
      'MP3 أو M4A أو AAC أو OGG أو WAV أو MP4 أو MOV أو WebM. حتى ٢٤ ميجابايت. تُحوَّل مقاطع الفيديو حتى ٢٠ دقيقة إلى MP3.';

  @override
  String get roomMusicSongTitle => 'اسم الأغنية';

  @override
  String get roomMusicArtist => 'الفنان (اختياري)';

  @override
  String get roomMusicTitleRequired => 'أدخل اسم الأغنية';

  @override
  String get roomMusicUploadSize =>
      'اختر ملفًا غير فارغ لا يتجاوز ٢٤ ميجابايت.';

  @override
  String get roomMusicUploadType => 'اختر ملف صوت أو فيديو بصيغة مدعومة.';

  @override
  String get roomMusicUploadFailed => 'تعذّر رفع الملف. حاول مجددًا.';

  @override
  String get roomMusicUploading => 'جارٍ الرفع…';

  @override
  String get roomMusicUploadDenied =>
      'يمكن لمالك الغرفة والمشرفين فقط رفع الموسيقى.';

  @override
  String get roomMusicUploadReady => 'أُضيفت الأغنية إلى قائمة الغرفة';

  @override
  String get roomMusicConversionQueued =>
      'أُضيف الفيديو. سيبدأ تحويل الصوت قريبًا.';

  @override
  String get roomMusicConverting => 'جارٍ تحويل الفيديو إلى MP3…';

  @override
  String get roomMusicVideoNoAudio => 'لا يحتوي هذا الفيديو على مسار صوتي.';

  @override
  String get roomMusicVideoTooLong => 'اختر فيديو لا تتجاوز مدته ٢٠ دقيقة.';

  @override
  String get roomMusicConversionFailed =>
      'تعذّر تحويل الفيديو. جرّب ملفًا آخر.';

  @override
  String get roomMusicConversionUnavailable =>
      'تحويل الفيديو غير متاح مؤقتًا. يمكنك رفع ملف صوتي.';
}
