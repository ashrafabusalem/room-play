// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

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
      'ينضم عضوان للعب ويبدأ المضيف المباراة، ويمكن للبقية المشاهدة.';

  @override
  String get poolTitle => 'بلياردو 8';

  @override
  String get poolLocalMatch => 'لاعبان · هاتف واحد';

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
  String get bannerPlayGamesSubtitle => 'ملايين اللاعبين\nبانتظارك!';

  @override
  String get bannerPlayGamesCta => 'ابدأ الآن';

  @override
  String get bannerTournamentTitle => 'بطولة\nنهاية الأسبوع';

  @override
  String get bannerTournamentSubtitle =>
      'اربح الذهب في لودو ويونو\nطوال عطلة الأسبوع.';

  @override
  String get bannerTournamentCta => 'انضم';

  @override
  String get bannerHostTitle => 'استضف غرفة\nواربح المكافآت';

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
  String get roomRemoveMember => 'إزالة من الغرفة';

  @override
  String get roomBanMember => 'إزالة وحظر';

  @override
  String get roomBannedUsers => 'المستخدمون المحظورون';

  @override
  String get roomNoBannedUsers => 'لا يوجد مستخدمون محظورون من هذه الغرفة.';

  @override
  String get roomUnban => 'إلغاء الحظر';

  @override
  String get roomSettingsTitle => 'إعدادات الغرفة';

  @override
  String get roomLockEntry => 'قفل دخول الغرفة';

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
  String get roomLeaveConfirmTitle => 'مغادرة هذه الغرفة؟';

  @override
  String get roomLeaveConfirmBody =>
      'سيتم إخلاء مقعدك. يمكنك الانضمام إلى الغرفة مرة أخرى لاحقًا.';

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
  String get messagesVoiceNote => 'رسالة صوتية';

  @override
  String get profileTitle => 'حسابي';

  @override
  String get profileFollowing => 'يتابع';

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
  String get profileUnfollow => 'تتابعه';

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
  String get socialInvite => 'دعوة الأصدقاء';

  @override
  String get socialInvited => 'تم إرسال دعوة الغرفة.';

  @override
  String get socialEmptyFriends => 'لا يوجد أصدقاء بعد.';

  @override
  String get socialEmptyRequests => 'لا توجد طلبات صداقة معلقة.';

  @override
  String get socialEmptyInvites => 'لا توجد دعوات غرف معلقة.';

  @override
  String get socialJoinRoom => 'الانضمام للغرفة';

  @override
  String get roomsTitle => 'الغرف';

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
}
