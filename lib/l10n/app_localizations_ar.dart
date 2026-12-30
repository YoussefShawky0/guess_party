// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'Guess Party';

  @override
  String get bootstrapErrorTitle => 'Guess Party مش راضي يفتح';

  @override
  String get settings => 'الإعدادات';

  @override
  String get settingsGuestAccount => 'حساب ضيف';

  @override
  String get howToPlay => 'طريقة اللعب';

  @override
  String get soundEffects => 'الأصوات';

  @override
  String get vibration => 'الاهتزاز';

  @override
  String get settingsSoundOn => 'شغّالة';

  @override
  String get settingsSoundOff => 'مقفولة';

  @override
  String get settingsVibrationOn => 'شغّال';

  @override
  String get settingsVibrationOff => 'مقفول';

  @override
  String get language => 'اللغة';

  @override
  String get systemDefaultLanguage => 'زي الموبايل';

  @override
  String get theme => 'الشكل';

  @override
  String get dark => 'غامق';

  @override
  String get light => 'فاتح';

  @override
  String get systemDefault => 'زي الموبايل';

  @override
  String get deleteAccount => 'امسح الحساب';

  @override
  String get deleteAccountTitle => 'تمسح حسابك؟';

  @override
  String get deleteAccountMessage =>
      'حسابك وكل بيانات لعبك هيتمسحوا خالص، ومش هتقدر ترجّعهم.';

  @override
  String get deleteAccountFailed => 'معرفناش نمسح الحساب';

  @override
  String get appVersion => 'نسخة';

  @override
  String get developer => 'المطوّر';

  @override
  String get checkForUpdates => 'دوّر على تحديثات';

  @override
  String get privacyPolicy => 'الخصوصية';

  @override
  String get updateAvailable => 'فيه تحديث جديد';

  @override
  String get updateAvailableMessage =>
      'فيه نسخة جديدة من جيس بارتي. تحب تحدّثها دلوقتي؟';

  @override
  String get later => 'بعدين';

  @override
  String get update => 'حدّث';

  @override
  String get updateNow => 'حدّث دلوقتي';

  @override
  String get ok => 'تمام';

  @override
  String get gotIt => 'فهمت';

  @override
  String get cancel => 'إلغاء';

  @override
  String get submit => 'ابعت';

  @override
  String get retry => 'جرّب تاني';

  @override
  String get goBack => 'ارجع';

  @override
  String get goHome => 'الرئيسية';

  @override
  String get leave => 'اخرج';

  @override
  String get exit => 'اخرج';

  @override
  String get skip => 'عدّي';

  @override
  String get game => 'اللعبة';

  @override
  String get sharedDeviceGame => 'لعبة على موبايل واحد';

  @override
  String get preparing => 'بنجهّز...';

  @override
  String get createRoom => 'افتح الغرفة';

  @override
  String get modeOnlineLabel => 'أونلاين';

  @override
  String get modeSharedLabel => 'موبايل واحد';

  @override
  String get modeOnlineHint => 'كل واحد من موبايله. من 4 لـ 10 لاعيبة.';

  @override
  String get modeSharedHint => 'موبايل واحد بيلف عليكم. محتاج نت.';

  @override
  String get createCategoryQuestion => 'هتلعبوا على إيه؟';

  @override
  String createAllCategories(int count) {
    return 'كل الفئات ($count)';
  }

  @override
  String get createPreviousCategory => 'الفئة اللي قبلها';

  @override
  String get createNextCategory => 'الفئة اللي بعدها';

  @override
  String get createRoundsTile => 'جولات';

  @override
  String get createHintTile => 'وقت التلميح';

  @override
  String get createPlayersTile => 'لاعيبة';

  @override
  String createUpTo(int count) {
    return 'لحد $count';
  }

  @override
  String get createSurpriseUs => 'فاجئنا';

  @override
  String get createCategoriesEmpty => 'مفيش فئات متاحة دلوقتي.';

  @override
  String get createBlockedCategories => 'الفئات لسه ما اتحمّلتش';

  @override
  String get createBlockedSetup => 'بنجهّز إعداداتك';

  @override
  String get stepperIncrease => 'زوّد';

  @override
  String get stepperDecrease => 'قلّل';

  @override
  String get hintTimeTitle => 'وقت التلميح في الجولة';

  @override
  String hintTimeChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دقيقة',
      many: '$count دقيقة',
      few: '$count دقايق',
      two: 'دقيقتين',
      one: 'دقيقة',
    );
    return '$_temp0';
  }

  @override
  String hintTimeFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دقيقة',
      many: '$count دقيقة',
      few: '$count دقايق',
      two: 'دقيقتين',
      one: 'دقيقة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get createNextWhoPlays => 'التالي: مين هيلعب؟';

  @override
  String get whoPlaysTitle => 'مين هيلعب؟';

  @override
  String get rosterPlayersHeading => 'اللاعيبة';

  @override
  String get rosterAddPlayer => 'ضيف لاعب';

  @override
  String rosterRemovePlayer(int number) {
    return 'شيل اللاعب $number';
  }

  @override
  String rosterClearPlayer(int number) {
    return 'امسح اسم اللاعب $number';
  }

  @override
  String rosterNameHint(int number) {
    return 'اسم اللاعب $number';
  }

  @override
  String get rosterStartGame => 'ابدأ اللعبة';

  @override
  String rosterMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاضل $count اسم',
      many: 'فاضل $count اسم',
      few: 'فاضل $count أسامي',
      two: 'فاضل اسمين',
      one: 'فاضل اسم لاعب واحد',
    );
    return '$_temp0';
  }

  @override
  String get rosterFixNames => 'صلّح الأسامي المعلّمة';

  @override
  String get rosterNameTooShort => 'الاسم قصير أوي';

  @override
  String get rosterNameTooLong => 'الاسم طويل أوي';

  @override
  String get rosterNameDuplicate => 'في لاعب تاني بنفس الاسم';

  @override
  String get sameGroupTitle => 'نفس الشلة اللي فاتت؟';

  @override
  String get sameGroupForget => 'امسحها';

  @override
  String get sameGroupForgetSemantics => 'امسح الشلة المحفوظة';

  @override
  String get joinRoom => 'ادخل بكود';

  @override
  String get userNotAuthenticated => 'إنت مش مسجّل دخول';

  @override
  String get somethingWentWrong => 'حصلت مشكلة';

  @override
  String get hostClosedRoom => 'صاحب الغرفة قفلها. هترجع للرئيسية.';

  @override
  String get roomCode => 'كود الغرفة';

  @override
  String get players => 'اللاعيبة';

  @override
  String get host => 'صاحب الغرفة';

  @override
  String get online => 'متصل';

  @override
  String get offline => 'مش متصل';

  @override
  String get startGame => 'ابدأ اللعبة';

  @override
  String get startGameHint => 'ابدأ لما عدد كفاية من اللاعيبة يدخل';

  @override
  String get maxPlayers => 'أقصى عدد لاعيبة';

  @override
  String get rounds => 'الجولات';

  @override
  String get login => 'سجّل دخول';

  @override
  String get signUp => 'اعمل حساب';

  @override
  String get email => 'الإيميل';

  @override
  String get password => 'كلمة السر';

  @override
  String get username => 'اسم المستخدم';

  @override
  String get displayName => 'الاسم الظاهر';

  @override
  String get forgotPassword => 'نسيت كلمة السر؟';

  @override
  String get resetPassword => 'كلمة سر جديدة';

  @override
  String get sendLink => 'ابعت الرابط';

  @override
  String get chooseNewPassword => 'اختار كلمة سر جديدة';

  @override
  String get updatePassword => 'غيّر كلمة السر';

  @override
  String get returnToLogin => 'ارجع لتسجيل الدخول';

  @override
  String get secureYourAccount => 'تأمين حسابك';

  @override
  String get chat => 'الشات';

  @override
  String get sendMessage => 'ابعت الرسالة';

  @override
  String get loadOlderMessages => 'حمّل رسايل أقدم';

  @override
  String roundNumber(int current, int total) {
    return 'الجولة $current من $total';
  }

  @override
  String get votingPhase => 'التصويت';

  @override
  String get resultsPhase => 'النتيجة';

  @override
  String get submitHint => 'ابعت التلميح';

  @override
  String get confirmVote => 'أكد التصويت';

  @override
  String get skipHints => 'نعدّي التلميحات؟';

  @override
  String get skipVoting => 'نعدّي التصويت؟';

  @override
  String skipPhaseConfirmation(String phase) {
    return 'متأكد إنك عايز تعدّي لـ $phase؟';
  }

  @override
  String timeRemaining(int seconds) {
    return 'فاضل $seconds ثانية';
  }

  @override
  String get reconnecting => 'بنرجّع الاتصال...';

  @override
  String get imposter => 'الإمبوستر';

  @override
  String get leaderboard => 'الترتيب';

  @override
  String get gameOver => 'اللعبة خلصت';

  @override
  String get playAgain => 'العبوا تاني';

  @override
  String get winner => 'الكسبان';

  @override
  String scorePoints(int score) {
    return '$score نقطة';
  }

  @override
  String connectedPlayersRequired(int count) {
    return 'اللاعيبة المتصلين مش كفاية. لازم $count على الأقل عشان نكمّل.';
  }

  @override
  String get couldNotStartSafely => 'معرفناش نبدأ اللعبة. جرّب تاني.';

  @override
  String get checkingForUpdates => 'بندوّر على تحديثات...';

  @override
  String get pleaseWait => 'استنى لحظة.';

  @override
  String get upToDate => 'معاك آخر نسخة';

  @override
  String latestVersionMessage(String version) {
    return 'معاك أحدث نسخة من جيس بارتي ($version).';
  }

  @override
  String get playStoreUpdateMessage =>
      'فيه نسخة أحدث من جيس بارتي على Google Play.';

  @override
  String get updateCheckFailed => 'معرفناش نشوف التحديثات';

  @override
  String get updateCheckFailedMessage =>
      'معرفناش نشوف التحديثات دلوقتي. جرّب بعدين.';

  @override
  String get howPlayWordTitle => 'كله بياخد نفس الكلمة';

  @override
  String get howPlayWordBody => 'إلا واحد: الإمبوستر. هو مش عارفها.';

  @override
  String get howPlayWordExample => 'بيتزا';

  @override
  String get howPlayHintTitle => 'كل واحد يقول تلميح';

  @override
  String get howPlayHintBody =>
      'لمّح من غير ما تفضح الكلمة. والإمبوستر بيمثّل.';

  @override
  String get howPlayVoteTitle => 'صوّتوا';

  @override
  String get howPlayVoteBody => 'مين فيكم اللي مش عارف؟';

  @override
  String get howPlayRevealTitle => 'اكشفوه';

  @override
  String howPlayRevealBody(int votePoints, int escapePoints) {
    return 'صوّت عليه صح؟ ليك $votePoints نقط. هرب؟ ياخد $escapePoints.';
  }

  @override
  String get howPlayOnline => 'أونلاين';

  @override
  String get howPlayOnlineBody => 'كل واحد من موبايله';

  @override
  String get howPlayShared => 'موبايل واحد';

  @override
  String get howPlaySharedBody => 'بيلف عليكم كلكم';

  @override
  String get howPlayAction => 'يلا نلعب';

  @override
  String get logout => 'سجّل خروج';

  @override
  String errorWithMessage(String message) {
    return 'خطأ: $message';
  }

  @override
  String get createAccount => 'اعمل حساب';

  @override
  String get legacyAccount => 'حساب قديم';

  @override
  String get welcomeBack => 'أهلًا بيك تاني';

  @override
  String get legacyAccountHelp =>
      'ده للحسابات القديمة اللي باسم مستخدم بس. بعد ما تدخل، اربط إيميل حقيقي من صفحة حسابك.';

  @override
  String get legacyUsername => 'اسم المستخدم القديم';

  @override
  String get legacyLogin => 'دخول بالحساب القديم';

  @override
  String get alreadyHaveAccount => 'عندك حساب؟ سجّل دخول';

  @override
  String get createVerifiedAccount => 'اعمل حساب بالإيميل';

  @override
  String get backToEmailLogin => 'ارجع للدخول بالإيميل';

  @override
  String get useLegacyAccount => 'ادخل بحساب قديم باسم مستخدم';

  @override
  String get sessionEnded => 'خرجت من حسابك. سجّل دخول تاني.';

  @override
  String get authLinkFailed => 'الرابط ده مش شغال. اطلب رابط جديد وجرّب تاني.';

  @override
  String get authStageTitle => 'مين الإمبوستر؟';

  @override
  String authStageSubtitle(int min, int max) {
    return 'لعبة الشلة. $min لـ $max لاعيبة';
  }

  @override
  String get authNameHeading => 'اسمك إيه؟';

  @override
  String get authNameCaption => 'أصحابك هيشوفوك بالاسم ده';

  @override
  String get authPlay => 'يلا نلعب';

  @override
  String get authHaveAccount => 'عندي حساب';

  @override
  String get enterNewPassword => 'اختار كلمة سر جديدة لحسابك.';

  @override
  String get newPassword => 'كلمة السر الجديدة';

  @override
  String get confirmPassword => 'اكتب كلمة السر تاني';

  @override
  String get passwordsDoNotMatch => 'الاتنين مش زي بعض';

  @override
  String get recoveryLinkExpired =>
      'الرابط ده مبقاش شغال. اطلب واحد جديد من صفحة الدخول.';

  @override
  String get gameMode => 'هتلعبوا إزاي؟';

  @override
  String get noInternet => 'مفيش نت. شوف الشبكة وجرّب تاني.';

  @override
  String get categoriesLoadFailed => 'معرفناش نجيب الفئات. جرّب تاني.';

  @override
  String get joinCodePageTitle => 'ادخل غرفة';

  @override
  String get joinCodeQuestion => 'الكود كام؟';

  @override
  String get joinCodeHelp => '6 أرقام عند صاحب الغرفة';

  @override
  String get joinCodePaste => 'الصق الكود';

  @override
  String get joinCodeAction => 'ادخل الغرفة';

  @override
  String joinCodeRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاضل $count أرقام',
      two: 'فاضل رقمين',
      one: 'فاضل رقم واحد',
    );
    return '$_temp0';
  }

  @override
  String get joinCodeInvites => 'دعوات من أصحابك';

  @override
  String get joinCodeInvite => 'دعوة لغرفة';

  @override
  String get roomNotFound => 'مش لاقيين الغرفة دي';

  @override
  String get roomNotFoundHelp => 'مش لاقيين الغرفة دي. راجع الكود وجرّب تاني.';

  @override
  String get waitingStageTitle => 'الغرفة';

  @override
  String get waitingStageSendCode => 'ابعت الكود لأصحابك';

  @override
  String get waitingStageShare => 'شارك الكود';

  @override
  String get waitingStageInvite => 'اعزم صاحب';

  @override
  String waitingStageJoined(int count) {
    return 'وصل $count';
  }

  @override
  String get waitingStageDetailSeparator => '، ';

  @override
  String get waitingStageOneNeeded => 'لازم واحد';

  @override
  String get waitingStageSeatNeeded => 'لازم لاعب';

  @override
  String get waitingStageStart => 'ابدأ اللعبة';

  @override
  String waitingStageStartNeeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ناقص $count لاعيبة عشان نبدأ',
      two: 'ناقص لاعبين عشان نبدأ',
      one: 'ناقص لاعب واحد عشان نبدأ',
    );
    return '$_temp0';
  }

  @override
  String get waitingStageStarting => 'اللعبة بتبدأ…';

  @override
  String get waitingStageGuest => 'مستنيين صاحب الغرفة';

  @override
  String get waitingStageCupChange => 'غيّر';

  @override
  String get copyCode => 'انسخ الكود';

  @override
  String shareRoomMessage(String code) {
    return 'تعالى العب معايا في جيس بارتي!\n\nكود الغرفة: $code\n\nافتح التطبيق واكتب الكود وادخل العب معانا!';
  }

  @override
  String get numberOfRounds => 'عدد الجولات';

  @override
  String roundCount(int count) {
    return '$count جولات';
  }

  @override
  String playerCount(int count) {
    return '$count لاعيبة';
  }

  @override
  String get categoryPlaces => 'أماكن';

  @override
  String get categoryAnimals => 'حيوانات';

  @override
  String get categoryFootballPlayers => 'لاعيبة الكورة';

  @override
  String get categoryIslamicFigures => 'شخصيات إسلامية';

  @override
  String get categoryDailyProducts => 'حاجات البيت';

  @override
  String get categoryFoods => 'أكلات';

  @override
  String get categoryProfessions => 'مهن';

  @override
  String get categorySports => 'رياضات';

  @override
  String get categoryTransport => 'مواصلات';

  @override
  String get categoryFruitsVegetables => 'خضار وفاكهة';

  @override
  String get categoryCountries => 'دول';

  @override
  String get categoryClothes => 'لبس';

  @override
  String get leaveGameTitle => 'تخرج من اللعبة؟';

  @override
  String get leaveGameMessage => 'متأكد إنك عايز تخرج؟ ده هيأثر على اللعبة.';

  @override
  String get stay => 'خليني';

  @override
  String get syncingPlayer => 'بنجهّز بياناتك. جرّب تاني.';

  @override
  String get backOnlineSynced => 'النت رجع، وإنت معانا تاني.';

  @override
  String get loadingGame => 'بنفتح اللعبة...';

  @override
  String get waitingForPlayers => 'مستنيين اللاعيبة...';

  @override
  String get syncingRole => 'بنجيب دورك...';

  @override
  String get skipHintsConfirmation => 'متأكد إنك عايز تعدّي للتصويت؟';

  @override
  String get skipVotingConfirmation => 'متأكد إنك عايز تعدّي للنتيجة؟';

  @override
  String get character => 'الشخصية';

  @override
  String get youAreImposter => 'إنت الإمبوستر';

  @override
  String get waitingForHostLeaderboard => 'مستنيين صاحب الغرفة يعرض الترتيب...';

  @override
  String get waitingForHostNextRound =>
      'مستنيين صاحب الغرفة يبدأ الجولة الجاية...';

  @override
  String get backToHome => 'ارجع للرئيسية';

  @override
  String get exitRoleReveal => 'تخرج من كشف الأدوار؟';

  @override
  String get exitRoleRevealMessage => 'متأكد إنك عايز تخرج؟ اللعبة هتتلغي.';

  @override
  String get loadingSharedSession => 'بنفتح اللعبة على موبايل واحد...';

  @override
  String playerProgress(int current, int total) {
    return 'اللاعب $current من $total';
  }

  @override
  String get passPhoneTo => 'ادّي الموبايل لـ';

  @override
  String get protectRole => 'اتأكد إن محدش شايف!';

  @override
  String get scratchToReveal => 'خربش عشان تعرف دورك';

  @override
  String get youAreThe => 'إنت';

  @override
  String get imposterUpper => 'الإمبوستر!';

  @override
  String get innocentUpper => 'البريء!';

  @override
  String get blendIn => 'مثّل إنك عارف، وأوعى تتقفش!';

  @override
  String get nextPlayer => 'اللاعب اللي بعده';

  @override
  String get startGameExclamation => 'ابدأ اللعبة!';

  @override
  String get revealMyRole => 'اكشف دوري';

  @override
  String get cannotVoteForSelf => 'مينفعش تصوّت لنفسك';

  @override
  String get cannotVoteSelf => 'مينفعش تصوّت لنفسك';

  @override
  String get finalizingResults => 'بنحسب النتيجة...';

  @override
  String get noMessages => 'لسه مفيش رسايل';

  @override
  String get loadingMessages => 'بنحمّل الرسايل...';

  @override
  String get typeMessage => 'اكتب رسالة...';

  @override
  String get pageNotFound => 'الصفحة دي مش موجودة';

  @override
  String get gameDataUnavailable => 'بيانات اللعبة مش متاحة.';

  @override
  String get reconnectingToGame => 'بنرجّعك للعبة...';

  @override
  String get syncingPlayerInfoHelp => 'بنجيب بيانات اللاعيبة... استنى لحظة.';

  @override
  String get allVotesWaitingHost => 'كله صوّت! مستنيين صاحب الغرفة...';

  @override
  String voteCountPlural(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صوت',
      few: '$count أصوات',
      two: 'صوتين',
      one: 'صوت واحد',
      zero: 'ولا صوت',
    );
    return '$_temp0';
  }

  @override
  String get creatingRound => 'بنجهّز الجولة...';

  @override
  String get viewFinalLeaderboard => 'شوف الترتيب النهائي';

  @override
  String get errUnknown => 'حصلت مشكلة. جرّب تاني.';

  @override
  String get errNetwork => 'النت قطع. بنرجّع الاتصال...';

  @override
  String get errUnauthorized => 'مش مسموحلك تعمل ده.';

  @override
  String get errDuplicateAction => 'إنت عملت ده قبل كده.';

  @override
  String get errInvalidInput => 'فيه حاجة غلط في اللي كتبته. راجعه وجرّب تاني.';

  @override
  String get errAuthRequired => 'سجّل دخول عشان تكمّل.';

  @override
  String get errHostRequired => 'صاحب الغرفة بس اللي يقدر يعمل ده.';

  @override
  String get errRoomMemberRequired => 'لازم تكون جوه الغرفة عشان تعمل ده.';

  @override
  String get errRoomParticipantRequired => 'إنت مش لاعب في الغرفة دي.';

  @override
  String get errRoundParticipantRequired => 'إنت مش لاعب في الجولة دي.';

  @override
  String get errRoundNotFound => 'الجولة دي مبقتش موجودة.';

  @override
  String get errPlayerNotFound => 'مش لاقيين اللاعب ده.';

  @override
  String get errRoomFull => 'الغرفة دي مليانة.';

  @override
  String get errRoomAlreadyStarted => 'اللعبة بدأت في الغرفة دي.';

  @override
  String get errRoomNotActive => 'الغرفة دي اتقفلت.';

  @override
  String get errNotEnoughPlayers => 'عدد اللاعيبة مش كفاية عشان نكمّل.';

  @override
  String get errOnlineRoomRequired => 'ده في غرف الأونلاين بس.';

  @override
  String get errInvalidRoomSettings => 'فيه حاجة غلط في إعدادات الغرفة.';

  @override
  String get errInvalidStaleSeconds => 'معرفناش نحدّث حالة اللاعب. جرّب تاني.';

  @override
  String get errChatRateLimited => 'استنى شوية قبل ما تبعت رسالة تانية.';

  @override
  String get errInvalidChatContent => 'الرسالة لازم تكون 500 حرف بالكتير.';

  @override
  String get errPlayerColumnUpdateForbidden => 'التعديل ده مش مسموح.';

  @override
  String get errWrongPhase => 'مينفعش تعمل ده دلوقتي.';

  @override
  String get errVotesIncomplete => 'مستنيين كل اللاعيبة يصوّتوا.';

  @override
  String get errUsernameTaken => 'الاسم ده متاخد. جرّب اسم تاني.';

  @override
  String get errInvalidUsername => 'الاسم ده مينفعش. جرّب اسم تاني.';

  @override
  String get errInvalidCredentials => 'الإيميل أو كلمة السر غلط';

  @override
  String get errEmailNotConfirmed =>
      'لازم تأكد إيميلك. شوف الرسايل اللي وصلتك.';

  @override
  String get errWeakPassword => 'كلمة السر ضعيفة. خليها 8 حروف على الأقل.';

  @override
  String get errEmailAlreadyRegistered =>
      'الإيميل ده عليه حساب. جرّب تسجّل دخول.';

  @override
  String get errRateLimited => 'محاولات كتير. جرّب بعد شوية.';

  @override
  String get errInvalidEmail => 'الإيميل ده مش صح';

  @override
  String get errAccountAlreadyUpgraded => 'الحساب ده مربوط بإيميل حقيقي خلاص.';

  @override
  String get errChatLoadFailed => 'معرفناش نفتح الشات. جرّب تاني.';

  @override
  String get errChatLoadOlderFailed => 'معرفناش نجيب الرسايل القديمة.';

  @override
  String get errChatSendFailed => 'الرسالة متبعتتش. جرّب تاني.';

  @override
  String get errContentNotAllowed => 'غيّر الكلام وجرّب تاني.';

  @override
  String get errChatMuteFailed => 'معرفناش نغيّر الكتم.';

  @override
  String get errChatConnectionInterrupted => 'الشات فصل.';

  @override
  String get errReportFailed => 'البلاغ متبعتش.';

  @override
  String get errEmailVerificationRequired =>
      'افتح إيميلك وأكد حسابك، وبعدها سجّل دخول.';

  @override
  String get errPasswordResetRequested =>
      'لو الإيميل ده عليه حساب، هتلاقي عليه رابط لكلمة سر جديدة.';

  @override
  String get errAccountUpgradeComplete => 'حسابك بقى متأمّن.';

  @override
  String get errAccountSuspended =>
      'اللعب أونلاين متوقف مؤقتًا، لكن اللعب على جهاز واحد شغّال زي ما هو.';

  @override
  String get errReportRateLimited =>
      'بلاغات كتير اتبعتت في وقت قصير. المحاولة تاني بعد شوية.';

  @override
  String get errReportTargetUnavailable =>
      'البلاغ عن اللاعب أو الرسالة دي مش متاح دلوقتي.';

  @override
  String get errFeatureUnavailable => 'ده لسه مش متاح.';

  @override
  String playerLeftGame(String name) {
    return '$name خرج من اللعبة';
  }

  @override
  String playersLeftGame(String names) {
    return '$names خرجوا من اللعبة';
  }

  @override
  String playerIsNowHost(String name) {
    return '$name بقى صاحب الغرفة';
  }

  @override
  String get countdownGo => 'يلا!';

  @override
  String rematchInviteTitle(String host) {
    return 'جيم تاني مع $host؟';
  }

  @override
  String get rematchInviteBody => 'انضم لجيم جديد مع نفس الشلة.';

  @override
  String get rematchJoin => 'انضم';

  @override
  String get rematchDecline => 'لا شكراً';

  @override
  String get invitedPlayers => 'اللاعيبة المدعوين';

  @override
  String get inviteStatusAccepted => 'انضم';

  @override
  String get inviteStatusPending => 'مستني…';

  @override
  String get inviteStatusDeclined => 'رفض';

  @override
  String get errRoomNotFinished => 'الجيم ده لسه مخلصش.';

  @override
  String get errInviteNotFound => 'الدعوة دي مبقتش متاحة.';

  @override
  String get errFriendCodeNotFound => 'مفيش لاعب بالكود ده. راجعه وجرّب تاني.';

  @override
  String get errCannotAddSelf => 'ده الكود بتاعك إنت.';

  @override
  String get errFriendLimitReached => 'عدد الأصحاب أو الطلبات وصل للحد الأقصى.';

  @override
  String get errFriendRequestNotFound => 'طلب الصداقة ده مبقاش موجود.';

  @override
  String get errNotFriends => 'تقدر تعزم أصحابك بس.';

  @override
  String get errUnblockFirst => 'إنت حاظر اللاعب ده. شيل الحظر الأول.';

  @override
  String get errInviteExpired => 'الدعوة دي انتهت.';

  @override
  String get statsTitle => 'إحصائياتي';

  @override
  String get statsWins => 'فوز';

  @override
  String get statsEscapes => 'هربت';

  @override
  String get statsCorrectVotes => 'كشفت الإمبوستر';

  @override
  String statsGamesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جيم',
      many: '$count جيم',
      few: '$count جيمات',
      two: 'جيمين',
      one: 'جيم واحد',
      zero: '0 جيم',
    );
    return '$_temp0';
  }

  @override
  String statsRoundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جولة',
      many: '$count جولة',
      few: '$count جولات',
      two: 'جولتين',
      one: 'جولة واحدة',
      zero: '0 جولة',
    );
    return '$_temp0';
  }

  @override
  String statsPlayedLine(String games, String rounds) {
    return 'لعبت $games و$rounds';
  }

  @override
  String badgeUnlockedCount(int unlocked, int total) {
    return '$unlocked من $total';
  }

  @override
  String badgeProgress(int current, int target) {
    return '$current من $target';
  }

  @override
  String get badgeYours => 'معاك';

  @override
  String get badgeLockedSemantics => 'لسه مقفول';

  @override
  String get badgeUnlockedSemantics => 'اتفتح';

  @override
  String get statsSecureAction => 'يلا';

  @override
  String get badgesTitle => 'الأوسمة';

  @override
  String get statsGuestCardTitle => 'عشان الأرقام دي متضيعش';

  @override
  String get newBadgeUnlocked => 'وسام جديد اتفتح!';

  @override
  String get badgeFirstGameName => 'أول جيم';

  @override
  String get badgeFirstGameDescription => 'العب أول جيم ليك';

  @override
  String get badgeRegularName => 'لاعب منتظم';

  @override
  String get badgeRegularDescription => 'العب 10 جيمات';

  @override
  String get badgeVeteranName => 'المحترف';

  @override
  String get badgeVeteranDescription => 'العب 50 جيم';

  @override
  String get badgeChampionName => 'البطل';

  @override
  String get badgeChampionDescription => 'اكسب 10 جيمات';

  @override
  String get badgeMasterOfDisguiseName => 'أستاذ التخفي';

  @override
  String get badgeMasterOfDisguiseDescription => 'اهرب 5 مرات وإنت الإمبوستر';

  @override
  String get badgeDetectiveName => 'المحقق';

  @override
  String get badgeDetectiveDescription => 'اكشف الإمبوستر صح 20 مرة';

  @override
  String get homeTitle => 'مين الإمبوستر؟';

  @override
  String badgeCountSemantics(int unlocked, int total) {
    return '$unlocked من $total أوسمة';
  }

  @override
  String get dismiss => 'اخفيها';

  @override
  String get guestLogoutWarning =>
      'إنت بتلعب كضيف. لو سجلت خروج مش هتقدر ترجّع الحساب ده ولا إحصائياته.';

  @override
  String get secureAccount => 'أمّن الحساب';

  @override
  String get logoutAnyway => 'سجّل خروج برضه';

  @override
  String get syncingYourPlayer => 'بنجهّز بياناتك...';

  @override
  String get chooseAvatar => 'اختار الأفاتار';

  @override
  String get changeAvatar => 'غيّر الأفاتار';

  @override
  String avatarOption(int index) {
    return 'أفاتار $index';
  }

  @override
  String get avatarSaveFailed => 'معرفناش نحفظ الأفاتار. جرّب تاني.';

  @override
  String friendsEntryRequestsTooltip(int count) {
    return 'الأصحاب، $count مستنيينك';
  }

  @override
  String get friendsMyCodeTitle => 'كودك إنت';

  @override
  String get friendCodeCopy => 'انسخ كود الصداقة';

  @override
  String get friendCodeCopied => 'الكود اتنسخ';

  @override
  String get friendCodeShare => 'شارك كودك';

  @override
  String friendCodeShareMessage(String code) {
    return 'ضيفني على Guess Party! كود صداقتي $code.';
  }

  @override
  String get friendsAddByCodeTitle => 'ضيف صاحب';

  @override
  String get friendCodeFieldLabel => 'الكود بتاعه';

  @override
  String get friendAddButton => 'ضيف';

  @override
  String get friendRequestSentNotice => 'الطلب اتبعت';

  @override
  String get friendRequestAcceptedNotice => 'بقيتوا أصحاب';

  @override
  String get friendsIncomingTitle => 'طلبات الصداقة';

  @override
  String get friendAccept => 'اقبل';

  @override
  String get friendDecline => 'ارفض';

  @override
  String friendsListCount(int count) {
    return 'أصحابك ($count)';
  }

  @override
  String get friendHistoryRecord => 'سجلّكم';

  @override
  String get friendsSentTitle => 'الطلبات اللي بعتّها';

  @override
  String get friendCancelRequest => 'إلغاء';

  @override
  String get friendsBlockedTitle => 'اللي حظرتهم';

  @override
  String get friendUnblock => 'شيل الحظر';

  @override
  String friendMenuTooltip(String name) {
    return 'خيارات $name';
  }

  @override
  String get friendRemove => 'شيل الصاحب';

  @override
  String get friendBlock => 'احظر';

  @override
  String friendRemoveTitle(String name) {
    return 'تشيل $name؟';
  }

  @override
  String get friendRemoveBody =>
      'مش هتبقوا أصحاب. تقدروا تضيفوا بعض تاني بعدين.';

  @override
  String get friendRemoveConfirm => 'شيل';

  @override
  String friendBlockTitle(String name) {
    return 'تحظر $name؟';
  }

  @override
  String get friendBlockBody =>
      'هيتشال من أصحابك، ومش هتوصلك طلباته ولا دعواته.';

  @override
  String get friendBlockConfirm => 'احظر';

  @override
  String get friendsEmptyTitle => 'لسه معندكش أصحاب';

  @override
  String get friendsEmptyBody => 'ابعت كود صداقتك، أو ضيف ناس بعد الجيم.';

  @override
  String get friendsGuestNudge =>
      'لو مسحت التطبيق، أصحابك هيضيعوا إلا لو أمّنت حسابك.';

  @override
  String get friendInviteJoin => 'انضم';

  @override
  String get friendInviteNotNow => 'مش دلوقتي';

  @override
  String friendAddToFriends(String name) {
    return 'ضيف $name كصاحب';
  }

  @override
  String friendAcceptRequestFrom(String name) {
    return 'اقبل طلب الصداقة من $name';
  }

  @override
  String get friendRequestSentLabel => 'طلب الصداقة اتبعت';

  @override
  String get friendAlreadyFriends => 'إنتوا أصحاب';

  @override
  String get inviteFriendsTitle => 'اعزم أصحابك';

  @override
  String get inviteFriendsEmpty =>
      'لسه معندكش أصحاب. ابعت كود صداقتك من شاشة الأصحاب، أو ضيف ناس بعد الجيم.';

  @override
  String get inviteFriendsAllHere => 'كل أصحابك موجودين في الغرفة دي.';

  @override
  String get inviteFriendAction => 'اعزم';

  @override
  String get inviteFriendInvited => 'اتعزم';

  @override
  String get friendHistoryTitle => 'تاريخكم سوا';

  @override
  String get friendHistoryYou => 'إنت';

  @override
  String friendHistoryOpenLabel(String name) {
    return 'افتح تاريخك مع $name';
  }

  @override
  String get friendHistoryHigherScoreTitle => 'مين كسب التاني أكتر؟';

  @override
  String friendHistoryTiedGames(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جيم متعادل',
      many: '$count جيم متعادل',
      few: '$count جيمات متعادلة',
      two: 'جيمين متعادلين',
      one: 'جيم واحد متعادل',
    );
    return '$_temp0';
  }

  @override
  String get friendHistoryFirstGameTitle => 'أول جيم لعبتوه سوا';

  @override
  String get friendHistoryLatestGameTitle => 'آخر جيم لعبتوه سوا';

  @override
  String friendHistoryIdentified(String name, int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'كشفت $name إنه الإمبوستر $count من $total مرة',
      many: 'كشفت $name إنه الإمبوستر $count من $total مرة',
      few: 'كشفت $name إنه الإمبوستر $count من $total مرات',
      two: 'كشفت $name إنه الإمبوستر $count من مرتين',
      one: 'كشفت $name إنه الإمبوستر $count من مرة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get friendHistoryGamesTogether => 'جيمات سوا';

  @override
  String get friendHistoryRoundsTogether => 'جولات سوا';

  @override
  String get friendHistoryRecentTitle => 'آخر الجيمات';

  @override
  String friendHistoryRounds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جولة',
      many: '$count جولة',
      few: '$count جولات',
      two: 'جولتين',
      one: 'جولة واحدة',
      zero: 'مفيش جولات',
    );
    return '$_temp0';
  }

  @override
  String get friendHistoryDifferentRounds => 'اتلعبت جولات مختلفة';

  @override
  String get friendHistoryPlayAgain => 'العبوا سوا تاني';

  @override
  String get friendHistoryEmptyTitle => 'لسه مخلصتوش جولة أونلاين سوا';

  @override
  String get friendHistoryCreateRoom => 'اعمل غرفة';

  @override
  String get friendHistoryUnavailable => 'التاريخ ده مش متاح';

  @override
  String get challengesTitle => 'تحديات الأسبوع';

  @override
  String get challengesRule =>
      'بتتحسب جولات الأونلاين اللي بتصوّت فيها، والجيم بيتحسب بعد 3 جولات منها.';

  @override
  String challengesTimeLeftDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاضل $count يوم',
      many: 'فاضل $count يوم',
      few: 'فاضل $count أيام',
      two: 'فاضل يومين',
      one: 'فاضل يوم',
    );
    return '$_temp0';
  }

  @override
  String challengesTimeLeftHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاضل $count ساعة',
      many: 'فاضل $count ساعة',
      few: 'فاضل $count ساعات',
      two: 'فاضل ساعتين',
      one: 'فاضل ساعة',
    );
    return '$_temp0';
  }

  @override
  String get challengesTimeLeftLessThanHour => 'فاضل أقل من ساعة';

  @override
  String challengePlayRounds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'العب $count جولة',
      many: 'العب $count جولة',
      few: 'العب $count جولات',
      two: 'العب جولتين',
      one: 'العب جولة واحدة',
    );
    return '$_temp0';
  }

  @override
  String challengePlayGames(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'العب $count جيم',
      many: 'العب $count جيم',
      few: 'العب $count جيمات',
      two: 'العب جيمين',
      one: 'العب جيم واحد',
    );
    return '$_temp0';
  }

  @override
  String challengePlayCategories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'العب في $count فئة مختلفة',
      many: 'العب في $count فئة مختلفة',
      few: 'العب في $count فئات مختلفة',
      two: 'العب في فئتين مختلفتين',
      one: 'العب في فئة واحدة',
    );
    return '$_temp0';
  }

  @override
  String challengeSpotImpostor(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اكشف الإمبوستر $count مرة',
      many: 'اكشف الإمبوستر $count مرة',
      few: 'اكشف الإمبوستر $count مرات',
      two: 'اكشف الإمبوستر مرتين',
      one: 'اكشف الإمبوستر مرة واحدة',
    );
    return '$_temp0';
  }

  @override
  String challengeScorePoints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اكسب $count نقطة',
      many: 'اكسب $count نقطة',
      few: 'اكسب $count نقط',
      two: 'اكسب نقطتين',
      one: 'اكسب نقطة واحدة',
    );
    return '$_temp0';
  }

  @override
  String challengeGamesWithFriend(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'العب $count جيم مع صاحب',
      many: 'العب $count جيم مع صاحب',
      few: 'العب $count جيمات مع صاحب',
      two: 'العب جيمين مع صاحب',
      one: 'العب جيم واحد مع صاحب',
    );
    return '$_temp0';
  }

  @override
  String challengeDifferentPlayers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'العب مع $count لاعب مختلف',
      many: 'العب مع $count لاعب مختلف',
      few: 'العب مع $count لاعبين مختلفين',
      two: 'العب مع لاعبين مختلفين',
      one: 'العب مع لاعب واحد مختلف',
    );
    return '$_temp0';
  }

  @override
  String challengeDifferentFriends(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'العب مع $count صاحب مختلف',
      many: 'العب مع $count صاحب مختلف',
      few: 'العب مع $count أصحاب مختلفين',
      two: 'العب مع صاحبين مختلفين',
      one: 'العب مع صاحب واحد مختلف',
    );
    return '$_temp0';
  }

  @override
  String challengeProgressOf(int progress, int target) {
    return '$progress من $target';
  }

  @override
  String get challengeDone => 'تم';

  @override
  String challengesStreakWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count أسبوع ورا بعض',
      many: '$count أسبوع ورا بعض',
      few: '$count أسابيع ورا بعض',
      two: 'أسبوعين ورا بعض',
      one: 'أسبوع واحد',
    );
    return '$_temp0';
  }

  @override
  String get challengesKeepStreakHint =>
      'خلّص تحديين من التلاتة كل أسبوع عشان الستريك يكبر';

  @override
  String get challengesStreakSafe => 'الستريك في أمان الأسبوع ده';

  @override
  String get challengesPerfectWeek => 'أسبوع كامل! خلّصت التلاتة';

  @override
  String get challengesNewOnSaturday => 'تحديات جديدة يوم السبت';

  @override
  String challengesCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'خلّصت $count تحدي!',
      many: 'خلّصت $count تحدي!',
      few: 'خلّصت $count تحديات!',
      two: 'خلّصت تحديين!',
      one: 'خلّصت تحدي!',
    );
    return '$_temp0';
  }

  @override
  String get errInvalidCupName => 'اسم الكاس لازم يكون من 2 لـ 24 حرف.';

  @override
  String get errCupLimitReached =>
      'إنت في 5 كاسات شغالة خلاص. اخرج من واحد أو استنى لما واحد يخلص.';

  @override
  String get errCupFull => 'الكاس ده كمل 12 عضو.';

  @override
  String get errCupNotFound =>
      'مش لاقيين الكاس ده. يمكن الكود غلط، أو الكاس خلص، أو إنت سيبته.';

  @override
  String get errCupRoomLocked =>
      'صاحب الغرفة بس اللي يقدر يختار الكاس، وقبل ما اللعبة تبدأ.';

  @override
  String get cupsTitle => 'الكاسات';

  @override
  String get cupsCreateButton => 'اعمل كاس';

  @override
  String get cupsJoinButton => 'انضم بكود';

  @override
  String get cupsFinishedTitle => 'الكاسات اللي خلصت';

  @override
  String get cupFinished => 'خلص';

  @override
  String cupMembersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عضو',
      many: '$count عضو',
      few: '$count أعضاء',
      two: 'عضوين',
      one: 'عضو واحد',
    );
    return '$_temp0';
  }

  @override
  String cupGamesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جيم',
      many: '$count جيم',
      few: '$count جيمات',
      two: 'جيمين',
      one: 'جيم واحد',
      zero: 'لسه مفيش جيمات',
    );
    return '$_temp0';
  }

  @override
  String cupPlace(int place) {
    return 'المركز $place';
  }

  @override
  String cupPoints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نقطة',
      many: '$count نقطة',
      few: '$count نقط',
      two: 'نقطتين',
      one: 'نقطة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get cupChampion => 'البطل';

  @override
  String cupChampionsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الأبطال',
      two: 'البطلين',
      one: 'البطل',
    );
    return '$_temp0';
  }

  @override
  String get cupMetadataComma => '،';

  @override
  String get cupPodiumNeedsMembers =>
      'المنصة بتظهر لما يبقى فيه 3 لاعيبة على الأقل.';

  @override
  String get cupPodiumWaiting =>
      'المنصة بتظهر لما 3 لاعيبة يبقى ليهم ترتيب وفيه نقط.';

  @override
  String get cupNoChampion =>
      'مفيش بطل المرة دي: الكاس محتاج جيمين على الأقل ولاعب معاه نقط.';

  @override
  String get cupCreateTitle => 'اعمل كاس';

  @override
  String get cupNameLabel => 'اسم الكاس';

  @override
  String get cupNameHelp => 'من 2 لـ 24 حرف. الكاس بيفضل شغال 14 يوم.';

  @override
  String get cupCreateAction => 'اعمل';

  @override
  String get cupJoinTitle => 'انضم بكود';

  @override
  String get cupJoinHelp => 'اسأل اللي عمل الكاس عن الكود بتاعه.';

  @override
  String get cupCodeFieldLabel => 'كود الكاس';

  @override
  String get cupJoinAction => 'انضم';

  @override
  String get cupStandingsTitle => 'الترتيب';

  @override
  String get cupYou => 'إنت';

  @override
  String get cupLeftTag => 'خرج';

  @override
  String get cupFormerPlayer => 'لاعب سابق';

  @override
  String get cupCodeTitle => 'كود الكاس';

  @override
  String get cupCodeHelp => 'ابعته عشان الناس تنضم لحد ما الكاس يخلص.';

  @override
  String get cupCodeCopy => 'انسخ كود الكاس';

  @override
  String get cupCodeShare => 'شارك كود الكاس';

  @override
  String get cupShareStandings => 'شارك الترتيب';

  @override
  String cupShareHeader(String name) {
    return 'ترتيب $name';
  }

  @override
  String cupShareLine(int place, String name, String points) {
    return 'المركز $place: $name، $points';
  }

  @override
  String cupShareFooter(String code) {
    return 'انضم بالكود $code على Guess Party.';
  }

  @override
  String cupShareCode(String name, String code) {
    return 'انضم للكاس بتاعي على Guess Party: $name. الكود $code.';
  }

  @override
  String get cupHowTitle => 'إزاي بيشتغل';

  @override
  String get cupHowEnds =>
      'الكاس بيستمر 14 يوم. تقدر تنضم بالكود بتاعه لحد ما يخلص.';

  @override
  String get cupHowGames =>
      'الجيم بيتحسب لو خلص قبل ما الكاس يخلص، و 3 أعضاء على الأقل من الكاس لعبوا فيه 3 جولات كاملة على الأقل. الجولة الكاملة فيها 3 أصوات على الأقل. لازم تنضم للكاس قبل ما الجيم يبدأ عشان يتحسبلك.';

  @override
  String get cupHowPoints =>
      'أعضاء الكاس بيترتبوا بنتيجتهم النهائية في الجيم. المركز 1 بياخد 3 نقط للكاس، والمركز 2 ياخد 2، والمركز 3 ياخد 1، والباقي صفر. لو النتيجة متساوية بياخدوا المركز الأعلى: اتنين متعادلين في المركز 1 ياخدوا 3 كل واحد، واللي بعدهم في المركز 3. اللي نتيجته النهائية صفر مابياخدش نقط.';

  @override
  String get cupHowBest =>
      'أحسن 5 جيمات ليك في الكاس هما اللي بيتحسبوا، فلو غبت سهرة مش هتحسم الكاس. اللي مجموعهم واحد بيشتركوا في نفس المركز. ومفيش كسر تعادل.';

  @override
  String get cupHowChampion =>
      'كل اللي في المركز 1 وليه أكتر من صفر نقطة بيبقى بطل، لو الكاس فيه جيمين على الأقل. غير كده مفيش بطل.';

  @override
  String get cupLeaveButton => 'اخرج من الكاس';

  @override
  String cupLeaveTitle(String name) {
    return 'تخرج من $name؟';
  }

  @override
  String get cupLeaveBody =>
      'النتايج اللي اتسجلت هتفضل وتتحسب. تقدر تنضم تاني بالكود طول ما الكاس شغال.';

  @override
  String get cupLeftNotice => 'خرجت من الكاس';

  @override
  String get cupPlayFor => 'العبوا على كاس';

  @override
  String get cupNeedMembers =>
      'لازم 3 أعضاء على الأقل من الكاس يكونوا في الغرفة عشان الجيم يتحسب.';

  @override
  String get cupNotMember =>
      'إنت مش في الكاس ده، فالجيم ده مش هيتحسبلك. انضم ليه بالكود.';

  @override
  String get cupPickerTitle => 'العبوا على كاس';

  @override
  String get cupPickerHelp =>
      'اختار واحد من كاساتك الشغالة. تقدر تغيّره لحد ما الجيم يبدأ.';

  @override
  String get cupPickerNone => 'من غير كاس';

  @override
  String cupGameOverPoints(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: 'خدت $points نقطة للكاس',
      many: 'خدت $points نقطة للكاس',
      few: 'خدت $points نقط للكاس',
      two: 'خدت نقطتين للكاس',
      one: 'خدت نقطة واحدة للكاس',
      zero: 'مفيش نقط للكاس المرة دي',
    );
    return '$_temp0';
  }

  @override
  String cupGameOverNow(int place) {
    return 'دلوقتي في المركز $place';
  }

  @override
  String get cupGameOverNotCounted => 'الجيم ده ماتحسبش للكاس';

  @override
  String get cupGameOverWhy =>
      'الجيم بيتحسب لو 3 أعضاء على الأقل من الكاس لعبوا 3 جولات كاملة على الأقل قبل ما الكاس يخلص. اضغط عشان تشوف القواعد.';

  @override
  String get storeTitle => 'المتجر';

  @override
  String get adPrivacyChoices => 'خيارات خصوصية الإعلانات';

  @override
  String get usageDataTitle => 'ساعدنا نحسّن اللعبة';

  @override
  String get usageDataSubtitle =>
      'ابعت تقارير الاستخدام والأعطال، من غير الشات ولا الكلمات';

  @override
  String get storePassTitle => 'الباقة الكاملة';

  @override
  String storeSaving(int percent) {
    return 'أوفر $percent% من شرائهم لوحدهم';
  }

  @override
  String get storeRemoveAdsTitle => 'شيل الإعلانات';

  @override
  String get storeRemoveAdsBody => 'مفيش إعلان بعد الجيم';

  @override
  String get storeDisguisesTitle => 'باكيت التنكّر';

  @override
  String get storeDisguisesBody => '12 أفاتار لشخصية اللعبة وهي متنكرة.';

  @override
  String get storeAnimalsTitle => 'عالم الحيوان';

  @override
  String get storeAnimalsBody => '12 أفاتار حيوانات.';

  @override
  String storePassLine(int count) {
    return 'من غير إعلانات بعد الجيم + $count أفاتار. تدفع مرة واحدة';
  }

  @override
  String storePackLine(int count) {
    return '$count أفاتار';
  }

  @override
  String get storeAdsOptional => 'الإعلان اللي بتختار تشوفه بيفضل اختياري';

  @override
  String get settingsSecureShort => 'أمّنه';

  @override
  String get statsSecureTitle => 'أمّن حسابك';

  @override
  String get storeOwned => 'ملكك';

  @override
  String get storePending => 'في الانتظار';

  @override
  String get storePendingBody => 'الدفع لسه بيتم. هيتفتح لوحده أول ما يخلص.';

  @override
  String get storeRestore => 'استرجع مشترياتك';

  @override
  String get storeRestoreFound => 'مشترياتك رجعت';

  @override
  String get storeRestoreNothing => 'مفيش مشتريات على حساب جوجل ده';

  @override
  String get storeRestoreUnreachable =>
      'ماقدرناش نوصل للمتجر. جرّب تاني بعد شوية.';

  @override
  String get storePurchased => 'شكراً! بقى ملكك.';

  @override
  String get storePurchasePending => 'الدفع لسه معلّق. هيتفتح أول ما يخلص.';

  @override
  String get storePurchaseFailed => 'الشراء ماتمش.';

  @override
  String get storeTestBanner => 'متجر تجريبي: مفيش فلوس حقيقية';

  @override
  String get storeResetTest => 'امسح المشتريات التجريبية';

  @override
  String get storeUnavailable => 'المتجر مش متاح دلوقتي.';

  @override
  String get storeTryAgain => 'جرّب تاني';

  @override
  String get storeAllOwned => 'عندك كل حاجة. شكراً!';

  @override
  String get avatarSectionFree => 'مجاني';

  @override
  String get avatarSectionDisguises => 'تنكّر';

  @override
  String get avatarSectionAnimals => 'حيوانات';

  @override
  String avatarLocked(int index) {
    return 'أفاتار $index، مقفول. اضغط تعرف تجيبه إزاي';
  }

  @override
  String avatarTrialOption(int index) {
    return 'أفاتار $index، تجربة 24 ساعة';
  }

  @override
  String get avatarTrialBadge => '24س';

  @override
  String lockedAvatarPreview(int index, String pack) {
    return 'أفاتار $index من $pack';
  }

  @override
  String lockedAvatarBuyHint(String pack) {
    return 'بييجي مع $pack';
  }

  @override
  String get lockedAvatarSeeStore => 'شوف المتجر';

  @override
  String get lockedAvatarWatchAd =>
      'شوف إعلان واحد واستخدم الأفاتار ده 24 ساعة';

  @override
  String get lockedAvatarAdUnavailable =>
      'مفيش إعلان متاح دلوقتي. جرّب تاني بعد شوية.';

  @override
  String get lockedAvatarClose => 'اقفل';

  @override
  String get avatarTrialOver => 'الـ24 ساعة بتوع الأفاتار ده خلصوا.';

  @override
  String get avatarTrialOverAction => 'شوف المجموعة';

  @override
  String get removeAdsLine => 'شيل الإعلانات';

  @override
  String get removeAdsLineHide => 'اخفيها';

  @override
  String get secureHeroTitle => 'احفظ حسابك';

  @override
  String get secureHeroBody => 'اربطه بإيميلك عشان ميضيعش مع الموبايل.';

  @override
  String get secureKeepsStats => 'إحصائياتك وأوسمتك';

  @override
  String get secureKeepsFriends => 'أصحابك وكاساتك';

  @override
  String get secureKeepsAccess => 'تدخل من أي موبايل';

  @override
  String get secureStepEmail => 'الإيميل';

  @override
  String get secureStepPassword => 'كلمة السر';

  @override
  String secureStepProgress(int step) {
    return 'خطوة $step من 2';
  }

  @override
  String get secureNameLabel => 'اسمك في اللعبة';

  @override
  String get secureEmailLabel => 'إيميلك';

  @override
  String get secureSendLink => 'ابعت رابط التأكيد';

  @override
  String get secureCheckInboxTitle => 'بص على إيميلك';

  @override
  String get secureCheckInboxBody => 'بعتنالك رابط تأكيد على:';

  @override
  String get secureCheckInboxNext =>
      'افتح الرابط من الموبايل ده، وبعدها ارجع هنا واختار كلمة سر.';

  @override
  String get secureChangeEmail => 'غيّر الإيميل أو ابعت تاني';

  @override
  String get secureChoosePasswordTitle => 'فاضل كلمة السر';

  @override
  String get secureChoosePasswordBody =>
      'إيميلك اتأكد. اختار كلمة سر عشان تدخل من أي موبايل:';

  @override
  String get securePasswordLabel => 'كلمة السر';

  @override
  String get securePasswordHint => '8 حروف على الأقل';

  @override
  String get secureShowPassword => 'ورّي كلمة السر';

  @override
  String get secureHidePassword => 'اخفي كلمة السر';

  @override
  String get secureFinish => 'أمّن الحساب';

  @override
  String get secureDoneTitle => 'حسابك في أمان';

  @override
  String get secureDoneBody => 'تقدر تدخل من أي موبايل بالإيميل ده:';

  @override
  String get secureDoneButton => 'تمام';

  @override
  String get secureErrorNameEmpty => 'اكتب اسمك';

  @override
  String get secureErrorNameLength => 'الاسم لازم يكون من 2 لـ 20 حرف';

  @override
  String get secureErrorNameInvalid =>
      'الاسم ده مينفعش. استخدم حروف وأرقام و _ بس.';

  @override
  String get secureErrorEmailEmpty => 'اكتب إيميلك';

  @override
  String get secureErrorEmailInvalid => 'الإيميل ده مش مظبوط. راجعه تاني.';

  @override
  String get secureErrorPasswordEmpty => 'اكتب كلمة سر';

  @override
  String get secureErrorPasswordLength => 'كلمة السر لازم تكون من 8 لـ 50 حرف';

  @override
  String gameOverWinner(String name) {
    return 'مبروك يا $name!';
  }

  @override
  String get gameOverTie => 'تعادل على المركز الأول!';

  @override
  String get gameOverNoWinner => 'محدش جمع نقط المرة دي';

  @override
  String get gameOverYou => 'إنت';

  @override
  String gameOverPlaceSemantics(String name, int place, String points) {
    return '$name، المركز $place، $points';
  }

  @override
  String roundOf(int number, int total) {
    return 'الجولة $number من $total';
  }

  @override
  String get roundTalkTitle => 'اتكلموا براحتكم';

  @override
  String get roundTalkHelp => 'الإمبوستر قاعد وسطكم، خلّي بالك من كلامه';

  @override
  String get roundFinishTalking => 'خلّصنا، نصوّت';

  @override
  String roundYourTurn(String name) {
    return 'دورك يا $name';
  }

  @override
  String get roundVotePrivate => 'محدش غيرك يبص على الشاشة';

  @override
  String roundVotedCount(int count, int total) {
    return 'صوّت $count من $total';
  }

  @override
  String roundConfirmVote(String name) {
    return '$name الإمبوستر!';
  }

  @override
  String roundConfirmVoteSemantics(String name) {
    return 'أكّد صوتك: $name الإمبوستر';
  }

  @override
  String get roundAllVoted => 'كله صوّت!';

  @override
  String get roundAllVotedHelp => 'جاهزين تعرفوا مين؟';

  @override
  String get roundShowResult => 'اعرفوا النتيجة';

  @override
  String get roundSkipVoting => 'نكمّل بالأصوات دي';

  @override
  String roundResultTitle(int number) {
    return 'نتيجة الجولة $number';
  }

  @override
  String get roundImposterEscaped => 'الإمبوستر هرب!';

  @override
  String get roundImposterCaught => 'مسكتوا الإمبوستر!';

  @override
  String get roundImposterDeleted => 'الإمبوستر مسح حسابه.';

  @override
  String get roundNeedsMorePlayers =>
      'لازم يكون فيه ٤ لاعبين أونلاين على الأقل عشان تبدأ الجولة الجاية.';

  @override
  String get roundEndGame => 'إنهاء اللعبة';

  @override
  String get roundWaitingToJoin => 'هتلعب معانا من الجولة الجاية.';

  @override
  String roundImposterVotes(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صوت من $total',
      few: '$count أصوات من $total',
      two: 'صوتين من $total',
      one: 'صوت واحد من $total',
      zero: 'ولا صوت من $total',
    );
    return '$_temp0';
  }

  @override
  String roundWordWas(String word) {
    return 'الكلمة كانت: $word';
  }

  @override
  String get roundRanking => 'الترتيب';

  @override
  String roundAfterRounds(int number, int total) {
    return 'بعد جولة $number من $total';
  }

  @override
  String roundGainSemantics(int points) {
    return 'كسب $points نقطة في الجولة دي';
  }

  @override
  String get roundNext => 'الجولة الجاية';

  @override
  String get roundYourWord => 'كلمتك (دوس عشان تخبّيها)';

  @override
  String get roundYourRole => 'دورك (دوس عشان تخبّيه)';

  @override
  String get roundCardHidden => 'مخفي';

  @override
  String get roundTapToShow => 'دوس عشان تشوف دورك';

  @override
  String chatAsking(String name) {
    return 'بتسأل $name';
  }

  @override
  String chatYouAsked(String name) {
    return 'سؤالك ل$name';
  }

  @override
  String chatAsksYou(String name) {
    return '$name بيسألك';
  }

  @override
  String chatAsksPlayer(String sender, String recipient) {
    return '$sender بيسأل $recipient';
  }

  @override
  String chatWaitingForAnswer(String name) {
    return '$name مستني ردّك';
  }

  @override
  String chatWriteAnswer(String name) {
    return 'اكتب ردّك على $name';
  }

  @override
  String get chatWriteQuestion => 'اكتب سؤالك';

  @override
  String get chatQuestionMark => '؟';

  @override
  String get chatDismissPrompt => 'اقفل السؤال';

  @override
  String get chatQuestionWaiting => 'فيه سؤال مستني رد';

  @override
  String get errInvalidChatTarget => 'اللاعب أو السؤال ده مش متاح دلوقتي.';

  @override
  String get talkYourWord => 'كلمتك';

  @override
  String get talkYourRole => 'دورك';

  @override
  String get chatFormerPlayer => 'لاعب غادر';

  @override
  String get roundWriteHint => 'اكتب تلميحك';

  @override
  String get roundVoteNow => 'نصوّت دلوقتي';

  @override
  String get profileTabTitle => 'أنا';

  @override
  String get profileChange => 'غيّر';

  @override
  String get profileFriendCode => 'كود الأصحاب';

  @override
  String get profileGames => 'جيم';

  @override
  String get profileWins => 'فوز';

  @override
  String get profileSecureTitle => 'احفظ تقدمك';

  @override
  String get profileSecureBody => 'نقطك وأصحابك معاك على أي موبايل';

  @override
  String get arenaTitle => 'الساحة';

  @override
  String get cupsHookTitle => 'مين هيخطف الكاس؟';

  @override
  String get cupsHookBody => 'العبوا أسبوعين، وأحسن 5 جيمات ليك بتتحسب.';

  @override
  String get cupYourPlace => 'ترتيبك';

  @override
  String get tabPlay => 'العب';

  @override
  String get tabCrew => 'الشلة';

  @override
  String get homeOpenRoom => 'افتح غرفة';

  @override
  String get homeEnterCode => 'ادخل بكود';

  @override
  String homeInviteTitle(String name) {
    return 'جولة جديدة مع $name!';
  }

  @override
  String get homeInviteBody => 'هتقفش ولا هتتقفش؟';

  @override
  String get homeInviteEnter => 'ادخل';

  @override
  String get lampTurnOff => 'اطفي اللمبة';

  @override
  String get lampTurnOn => 'نوّر اللمبة';

  @override
  String homeCupLastDay(String name) {
    return 'آخر يوم في $name!';
  }

  @override
  String homeCupSoon(String name) {
    return '$name قرّب يخلص!';
  }

  @override
  String get homeCupFirst => 'إنت الأول! حافظ على مكانك';

  @override
  String homeCupPlace(int place) {
    String _temp0 = intl.Intl.pluralLogic(
      place,
      locale: localeName,
      other: 'إنت في المركز $place',
      two: 'إنت في المركز التاني',
    );
    return '$_temp0';
  }

  @override
  String homeChallengeGoal(String timeLeft) {
    return 'كمّل التحدي، $timeLeft';
  }

  @override
  String challengeLeftRounds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاضل $count جولة!',
      many: 'فاضل $count جولة!',
      few: 'فاضل $count جولات!',
      two: 'فاضل جولتين!',
      one: 'فاضل جولة واحدة!',
    );
    return '$_temp0';
  }

  @override
  String challengeLeftGames(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاضل $count جيم!',
      many: 'فاضل $count جيم!',
      few: 'فاضل $count جيمات!',
      two: 'فاضل جيمين!',
      one: 'فاضل جيم واحد!',
    );
    return '$_temp0';
  }

  @override
  String challengeLeftCategories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاضل $count فئة!',
      many: 'فاضل $count فئة!',
      few: 'فاضل $count فئات!',
      two: 'فاضل فئتين!',
      one: 'فاضل فئة واحدة!',
    );
    return '$_temp0';
  }

  @override
  String challengeLeftImpostors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاضل $count إمبوستر!',
      many: 'فاضل $count إمبوستر!',
      few: 'فاضل $count إمبوستر!',
      two: 'فاضل اتنين إمبوستر!',
      one: 'فاضل إمبوستر واحد!',
    );
    return '$_temp0';
  }

  @override
  String challengeLeftPoints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاضل $count نقطة!',
      many: 'فاضل $count نقطة!',
      few: 'فاضل $count نقط!',
      two: 'فاضل نقطتين!',
      one: 'فاضل نقطة واحدة!',
    );
    return '$_temp0';
  }

  @override
  String challengeLeftPlayers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاضل $count لاعب!',
      many: 'فاضل $count لاعب!',
      few: 'فاضل $count لاعيبة!',
      two: 'فاضل لاعبين اتنين!',
      one: 'فاضل لاعب واحد!',
    );
    return '$_temp0';
  }

  @override
  String challengeLeftFriends(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاضل $count صاحب!',
      many: 'فاضل $count صاحب!',
      few: 'فاضل $count أصحاب!',
      two: 'فاضل صاحبين!',
      one: 'فاضل صاحب واحد!',
    );
    return '$_temp0';
  }

  @override
  String homeChallengeSpotOne(String timeLeft) {
    return 'اكشفه وكمّل التحدي، $timeLeft';
  }

  @override
  String get errTooManyAttempts =>
      'جرّبت أكواد غلط كتير. استنى شوية وجرّب تاني.';

  @override
  String get endGameShowScores => 'ننهي الجيم ونشوف النتيجة';

  @override
  String get phaseStepWord => 'الكلمة';

  @override
  String get phaseStepTalk => 'الكلام';

  @override
  String get phaseStepVote => 'التصويت';

  @override
  String get phaseStepResult => 'النتيجة';

  @override
  String phaseStepLabel(int step, int total, String name) {
    return 'الخطوة $step من $total: $name';
  }

  @override
  String get voteTapSuspect => 'مين عليه الشك؟';

  @override
  String get voteConfirmOrChange => 'أكّد، أو دوس على حد تاني';

  @override
  String get voteSentTitle => 'صوتك وصل';

  @override
  String get voteSentHelp => 'مفيش حاجة عليك دلوقتي';

  @override
  String voteWaitingFor(int count) {
    return 'مستنيين $count';
  }

  @override
  String get voteFaceVoted => 'صوّت';

  @override
  String get voteFaceThinking => 'بيفكر';

  @override
  String get voteSuspectPicked => 'مختار';

  @override
  String get profileBadges => 'أوسمة';

  @override
  String get statsOnlineOnlyNote =>
      'الفوز والهروب وكشف الإمبوستر بيتحسبوا من الأونلاين بس';

  @override
  String get profileWinsOnlineNote => 'الفوز بيتحسب من الأونلاين بس';

  @override
  String get badgeOnlineOnlyNote => 'بيتحسب من الأونلاين بس';

  @override
  String get rulesTitle => 'قواعد الشلة';

  @override
  String get rulesSubtitle => '4 حاجات بس عشان الكل ينبسط';

  @override
  String get rulesPointJokes => 'خلّي الهزار من غير شتيمة';

  @override
  String get rulesPointHarass => 'ماتضايقش حد ولا تهدده';

  @override
  String get rulesPointDetails => 'ماتكتبش بياناتك ولا بيانات غيرك';

  @override
  String get rulesPointSuspend => 'اللي يخالف ممكن نوقف حسابه';

  @override
  String get rulesReadFull => 'اقرا القواعد كاملة';

  @override
  String get rulesUsageSubtitle =>
      'اختياري: تقارير الاستخدام والأعطال، من غير الشات ولا الكلمات';

  @override
  String get rulesAgree => 'موافق على القواعد';

  @override
  String get rulesDecline => 'مش موافق';

  @override
  String get rulesDeclineTitle => 'من غير الموافقة مش هنقدر نلعب';

  @override
  String get rulesDeclineBodyAccount =>
      'القواعد بتحمي كل اللي في الغرفة، وحسابك زي ما هو.';

  @override
  String get rulesDeclineBodyGuest => 'القواعد بتحمي كل اللي في الغرفة.';

  @override
  String get rulesBackToRules => 'ارجع للقواعد';

  @override
  String get rulesSignOut => 'اخرج من الحساب';

  @override
  String get rulesDeleteMyAccount => 'امسح حسابي';

  @override
  String get rulesFullTitle => 'قواعد اللعب';

  @override
  String get rulesBack => 'رجوع';

  @override
  String get rulesBannedTitle => 'ممنوع تكتب إيه';

  @override
  String get rulesBannedBody =>
      'الشتيمة، والتحرش، والتهديد، والكلام الجنسي، والعنصرية أو السخرية من دين أو شكل أو إعاقة، والروابط والإعلانات المزعجة.';

  @override
  String get rulesScopeTitle => 'القواعد دي على إيه';

  @override
  String get rulesScopeBody =>
      'اسمك، والشات، والتلميحات، وأسماء الكاسات، وأسماء اللاعبين على الموبايل الواحد.';

  @override
  String get rulesPrivacyTitle => 'خصوصيتك وخصوصية غيرك';

  @override
  String get rulesPrivacyBody =>
      'ماتكتبش رقم تليفون أو عنوان أو باسورد، وماتنتحلش شخصية حد.';

  @override
  String get rulesBotheredTitle => 'لو حد ضايقك';

  @override
  String get rulesBotheredBody =>
      'دوس على النقط اللي جنب اسمه أو رسالته، واعمل بلاغ أو كتم أو حظر.';

  @override
  String get rulesBreakersTitle => 'لو حد خالف';

  @override
  String get rulesBreakersBody =>
      'بنراجع البلاغات، وممكن نمسح الكلام أو نوقف الحساب.';

  @override
  String get rulesAgeTitle => 'السن';

  @override
  String get rulesAgeBody => 'اللعبة لسن 13 سنة أو أكبر.';

  @override
  String get rulesContactTitle => 'للتواصل معانا';

  @override
  String get rulesContactBody =>
      'عندك سؤال، أو شايف إن حسابك اتوقف بالغلط؟ ابعتلنا على:';

  @override
  String get emailCopied => 'نسخنا الإيميل';

  @override
  String get framesTitle => 'إطار الأفاتار';

  @override
  String get framesEarnSection => 'اكسبه باللعب';

  @override
  String get framesOnlineOnly => 'الأونلاين بس';

  @override
  String get framesPackSection => 'التيجان';

  @override
  String get framesFlameSection => 'أفاتار النار';

  @override
  String get framesSoon => 'قريب';

  @override
  String get framesInUse => 'مستخدم';

  @override
  String get framesLocked => 'مقفول';

  @override
  String get framePlain => 'عادي';

  @override
  String get frameLaurel => 'الغار الدهبي';

  @override
  String get frameMoon => 'قمر الليل';

  @override
  String get frameCrown => 'تاج الملك';

  @override
  String get frameIce => 'تاج التلج';

  @override
  String get frameFlowers => 'تاج الورد';

  @override
  String framesGamesProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total جيم',
      many: '$total جيم',
      few: '$total جيمات',
      two: 'جيمين',
      one: 'جيم واحد',
    );
    return '$done من $_temp0';
  }

  @override
  String framesWeeksProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total أسبوع',
      many: '$total أسبوع',
      few: '$total أسابيع',
      two: 'أسبوعين',
      one: 'أسبوع واحد',
    );
    return '$done من $_temp0';
  }

  @override
  String framesDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يوم',
      few: '$count أيام',
      two: 'يومين',
      one: 'يوم',
    );
    return '$_temp0';
  }

  @override
  String framesDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاضل $count يوم',
      many: 'فاضل $count يوم',
      few: 'فاضل $count أيام',
      two: 'فاضل يومين',
      one: 'فاضل يوم',
    );
    return '$_temp0';
  }

  @override
  String get framesFlameLockedTitle => 'العب أسبوعين ورا بعض';

  @override
  String framesFlameLockedHint(String days) {
    return 'تحديين كل أسبوع، ويفتح $days';
  }

  @override
  String get framesFlameInUse => 'مستخدم';

  @override
  String get framesFlameUse => 'استخدمه';

  @override
  String get framesFlameStop => 'إيقاف';

  @override
  String get framesUnavailable => 'الإطارات مقفولة دلوقتي. جرّب تاني بعد شوية.';

  @override
  String get framesSaveFailed => 'ماقدرناش نحفظ اختيارك. جرّب تاني.';

  @override
  String framesEarnedTitle(String name) {
    return 'كسبت $name';
  }

  @override
  String get framesEarnedLaurel =>
      'لعبت 30 جيم مع الشلة، والإطار بقى بتاعك على طول.';

  @override
  String get framesEarnedMoon =>
      'خلصت تحديين كل أسبوع لمدة 4 أسابيع ورا بعض، والإطار بقى بتاعك على طول.';

  @override
  String get framesFlameEarnedTitle => 'فتحت أفاتار النار';

  @override
  String framesFlameEarned(String days) {
    return 'هيفضل معاك $days، وتقدر تستخدمه وقت ما تحب.';
  }

  @override
  String get framesUseIt => 'استخدمه';

  @override
  String playerOptionsLabel(String name) {
    return 'خيارات $name';
  }

  @override
  String get reportMuteTitle => 'كتم الرسايل';

  @override
  String get reportMuteBody => 'الرسايل بتختفي عندك بس، واللعب بيكمل عادي';

  @override
  String get reportSendTitle => 'إرسال بلاغ';

  @override
  String get reportSendBody => 'البلاغ سري، واللاعب مش هيعرف مين بعته';

  @override
  String get reportBlockTitle => 'حظر';

  @override
  String get reportBlockBody => 'الرسايل مش بتظهر، ومفيش إضافة أو دعوات بينكم';

  @override
  String get reportClose => 'قفل';

  @override
  String get reportBack => 'رجوع';

  @override
  String get reportReasonsTitle => 'إيه المشكلة؟';

  @override
  String get reportReasonAbuse => 'شتيمة أو كلام جارح';

  @override
  String get reportReasonHarassment => 'تحرش أو تهديد';

  @override
  String get reportReasonName => 'اسم مش لايق';

  @override
  String get reportReasonSpam => 'إزعاج أو إعلانات';

  @override
  String get reportReasonOther => 'حاجة تانية';

  @override
  String get reportSendButton => 'إرسال بلاغ';

  @override
  String get reportSentTitle => 'وصلنا البلاغ';

  @override
  String get reportSentBody => 'هنراجع البلاغ، والحظر بيخفي الرسايل.';

  @override
  String get reportKeepOpen => 'لأ، كده كفاية';

  @override
  String reportMutedNotice(String name) {
    return 'تم كتم رسايل $name';
  }

  @override
  String reportBlockedNotice(String name) {
    return 'تم حظر $name';
  }

  @override
  String get seasonFrameRoyal => 'الفريم الملكي';

  @override
  String get seasonRoadTitle => 'طريق الشهر';

  @override
  String get seasonAlbumTitle => 'ألبوم المواسم';

  @override
  String get seasonPharaohsName => 'موسم الفراعنة';

  @override
  String get seasonPharaohsShort => 'الفراعنة';

  @override
  String get seasonItemMummy => 'المومياء الشقية';

  @override
  String get seasonItemHippo => 'سيد قشطة الأزرق';

  @override
  String get seasonItemCroc => 'تمساح النيل';

  @override
  String get seasonItemPyramid => 'رقصة الهرم';

  @override
  String get seasonItemCat => 'القط الفرعوني';

  @override
  String seasonStepsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاضلك $count خطوة على شنطة الكوينز',
      many: 'فاضلك $count خطوة على شنطة الكوينز',
      few: 'فاضلك $count خطوات على شنطة الكوينز',
      two: 'فاضلك خطوتين على شنطة الكوينز',
      one: 'فاضلك خطوة على شنطة الكوينز',
    );
    return '$_temp0';
  }

  @override
  String get seasonRoadDone => 'خلصت الطريق وخدت الشنطة';

  @override
  String get seasonRuleDaily => 'افتح اللعبة كل يوم';

  @override
  String get seasonRuleDailyGain => 'خطوة و3 كوينز';

  @override
  String get seasonRuleWeekend => 'العب أونلاين في الويك إند';

  @override
  String get seasonRuleWeekendGain => 'لحد خطوتين زيادة';

  @override
  String seasonRoadSummary(int step) {
    return 'إنت في الخطوة $step من 30. الجوايز في الخطوات 7 و10 و14 و20 و21 و30';
  }

  @override
  String get seasonRoadWhich => 'الطريق اللي بيتحرك';

  @override
  String get seasonRoadChangeFailed => 'مقدرناش نغيّر الطريق، جرّب تاني';

  @override
  String seasonGainCoins(int coins) {
    return 'اتضافلك $coins كوينز';
  }

  @override
  String seasonGainSteps(int steps) {
    String _temp0 = intl.Intl.pluralLogic(
      steps,
      locale: localeName,
      other: '$steps خطوة',
      many: '$steps خطوة',
      few: '$steps خطوات',
      two: 'خطوتين',
      one: 'خطوة',
    );
    return 'اتضافلك $_temp0';
  }

  @override
  String seasonGainBoth(int coins, int steps) {
    String _temp0 = intl.Intl.pluralLogic(
      steps,
      locale: localeName,
      other: '$steps خطوة',
      many: '$steps خطوة',
      few: '$steps خطوات',
      two: 'خطوتين',
      one: 'خطوة',
    );
    return 'اتضافلك $coins كوينز و$_temp0';
  }

  @override
  String get seasonUnavailable => 'المواسم مش متاحة دلوقتي';

  @override
  String seasonStartsOn(int day, String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      '1': 'يناير',
      '2': 'فبراير',
      '3': 'مارس',
      '4': 'أبريل',
      '5': 'مايو',
      '6': 'يونيو',
      '7': 'يوليو',
      '8': 'أغسطس',
      '9': 'سبتمبر',
      '10': 'أكتوبر',
      '11': 'نوفمبر',
      '12': 'ديسمبر',
      'other': '',
    });
    return 'بيبدأ $day $_temp0';
  }

  @override
  String get seasonNotStarted => 'الموسم لسه مبدأش';

  @override
  String get seasonNoRoad => 'مفيش طريق شغال دلوقتي';

  @override
  String get seasonLegendaryHint =>
      'أسطوري، بيفتح لما تكمّل المجموعة وطريق الشهر';

  @override
  String get seasonOwned => 'معاك';

  @override
  String get seasonRoyalNote => 'هدية في الخطوة 20 من طريق الشهر';

  @override
  String get seasonStep20 => 'الخطوة 20 من طريق الشهر';

  @override
  String get seasonBuyAll => 'هات المجموعة كلها';

  @override
  String get seasonSoon => 'قريب';

  @override
  String get seasonLegendaryNote => 'القط الفرعوني مش بيتباع، بتكسبه من اللعب';

  @override
  String seasonItemForSale(String name, int price) {
    return '$name، $price كوينز';
  }

  @override
  String seasonItemOwned(String name) {
    return '$name، معاك';
  }

  @override
  String seasonBuyTitle(String name) {
    return 'تشتري $name؟';
  }

  @override
  String get seasonBuyConfirm => 'اشتري';

  @override
  String seasonBought(String name) {
    return 'بقى معاك $name';
  }

  @override
  String get seasonWearNow => 'البسه دلوقتي';

  @override
  String get seasonWearFailed => 'مقدرناش نغيّر الصورة، جرّب تاني';

  @override
  String seasonNeedMore(int missing) {
    return 'ناقصك $missing كوينز';
  }

  @override
  String get seasonPriceChanged => 'السعر اتغيّر. راجع السعر وجرّب تاني';

  @override
  String get seasonAlreadyOwned => 'ده معاك بالفعل';

  @override
  String get seasonActionFailed => 'حصلت مشكلة، جرّب تاني';

  @override
  String get seasonAvatarSection => 'شخصيات المواسم';

  @override
  String get seasonAlbumTagline => 'كمّل موسم، ومعاه شخصية أسطورية';

  @override
  String get seasonComplete => 'كامل';

  @override
  String seasonOwnedCount(int owned, int total) {
    return '$owned من $total';
  }

  @override
  String seasonAlbumCard(String name, int owned, int total) {
    return '$name، $owned من $total';
  }

  @override
  String seasonAlbumCardComplete(String name) {
    return '$name، كامل';
  }

  @override
  String get seasonAlbumUnavailable => 'الألبوم ده مش متاح';

  @override
  String seasonCoinsBalance(int coins) {
    return '$coins كوينز';
  }

  @override
  String seasonMilestoneCoins(int coins) {
    return 'خدت $coins كوينز';
  }

  @override
  String seasonMilestoneBody(int step) {
    return 'وصلت الخطوة $step من طريق الشهر';
  }

  @override
  String get seasonMilestoneGold => 'اسمك بقى دهبي';

  @override
  String get seasonMilestoneRoyal => 'الفريم الملكي بقى معاك';

  @override
  String get seasonLegendaryEarned => 'القط الفرعوني بقى معاك';

  @override
  String get seasonLegendaryEarnedBody => 'كمّلت المجموعة وطريق الشهر';

  @override
  String get seasonNameSticker => 'اسمك';

  @override
  String get seasonBuyPays => 'هتدفع';

  @override
  String get seasonBuyKeep => 'هيفضلك';

  @override
  String seasonWorn(String name) {
    return 'لبست $name';
  }

  @override
  String get seasonSwitchOn => 'شغّالة';

  @override
  String get seasonSwitchOff => 'مقفولة';

  @override
  String get seasonNameColorTitle => 'لون اسمك';

  @override
  String get seasonNameColorNormal => 'العادي';

  @override
  String get seasonNameColorGold => 'دهبي';

  @override
  String get seasonStep10 => 'الخطوة 10 في طريق الشهر';

  @override
  String get appIconTitle => 'أيقونة التطبيق';

  @override
  String get appIconFree => 'ببلاش';

  @override
  String get appIconPack => 'باقة الغموض';

  @override
  String get appIconSoon => 'قريب';

  @override
  String get appIconUse => 'استخدمها';

  @override
  String get appIconInUse => 'مستخدمة';

  @override
  String get appIconPackSoon => 'الباقة نازلة قريب';

  @override
  String get appIconNote =>
      'اللعبة هتقفل عشان الأيقونة تتغيّر، افتحها تاني عادي. ولو كنت حاططها على الشاشة الرئيسية، ممكن تحتاج تحطها تاني.';

  @override
  String get appIconFailed => 'ماقدرناش نغيّر الأيقونة. جرّب تاني.';

  @override
  String get appIconChanged => 'الأيقونة اتغيّرت. ممكن تاخد ثواني تظهر.';

  @override
  String get appIconClassic => 'الأصلي';

  @override
  String get appIconSunset => 'الغروب';

  @override
  String get appIconNight => 'نص الليل';

  @override
  String get appIconDoor => 'ورا الباب';

  @override
  String get appIconFace => 'الوش التاني';

  @override
  String get appIconShadow => 'الضل';

  @override
  String get appIconLens => 'العدسة';

  @override
  String get updateRequiredTitle => 'اللعبة محتاجة تحديث';

  @override
  String get updateRequiredBody =>
      'النسخة اللي معاك قديمة ومش هتعرف تلعب مع أصحابك. حدّثها وكمّل لعب.';

  @override
  String get updateRequiredAskFriend =>
      'اطلب النسخة الجديدة من صاحبك اللي بعتلك اللعبة.';

  @override
  String get updateRequiredUpdateNow => 'حدّث دلوقتي';

  @override
  String get updateRequiredTryAgain => 'جرّب تاني';

  @override
  String get updateRequiredStillOld => 'النسخة اللي معاك لسه قديمة.';

  @override
  String get updateRequiredNoAnswer => 'معرفناش نتأكد دلوقتي. جرّب كمان شوية.';

  @override
  String get roomClosedNotice => 'الغرفة اتقفلت. هترجع للرئيسية.';
}
