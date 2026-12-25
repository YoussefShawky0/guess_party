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
  String get bootstrapErrorTitle => 'تعذر تشغيل Guess Party';

  @override
  String get settings => 'الإعدادات';

  @override
  String get settingsGuestAccount => 'حساب ضيف';

  @override
  String get settingsMoreGroup => 'أكتر';

  @override
  String get howToPlay => 'طريقة اللعب';

  @override
  String get soundEffects => 'المؤثرات الصوتية';

  @override
  String get vibration => 'الاهتزاز';

  @override
  String get language => 'اللغة';

  @override
  String get chooseLanguage => 'اختر اللغة';

  @override
  String get systemDefaultLanguage => 'لغة النظام';

  @override
  String get english => 'الإنجليزية';

  @override
  String get arabic => 'العربية';

  @override
  String get theme => 'السمة';

  @override
  String get chooseTheme => 'اختر السمة';

  @override
  String get demo => 'تجريبي';

  @override
  String get dark => 'داكن';

  @override
  String get light => 'فاتح';

  @override
  String get systemDefault => 'إعداد النظام';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountTitle => 'حذف حسابك؟';

  @override
  String get deleteAccountMessage =>
      'سيؤدي ذلك إلى إزالة حسابك وبيانات اللعبة المرتبطة به نهائيًا. لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get deleteAccountFailed => 'تعذر حذف الحساب';

  @override
  String get appVersion => 'إصدار التطبيق';

  @override
  String get developer => 'المطوّر';

  @override
  String get checkForUpdates => 'البحث عن تحديثات';

  @override
  String get privacyPolicy => 'سياسة الخصوصية';

  @override
  String get updateAvailable => 'يتوفر تحديث';

  @override
  String get updateAvailableMessage =>
      'يتوفر إصدار جديد من جيس بارتي. هل تريد تحديثه الآن؟';

  @override
  String get later => 'لاحقًا';

  @override
  String get update => 'تحديث';

  @override
  String get updateNow => 'حدّث الآن';

  @override
  String get ok => 'حسنًا';

  @override
  String get gotIt => 'فهمت';

  @override
  String get cancel => 'إلغاء';

  @override
  String get submit => 'إرسال';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get goBack => 'رجوع';

  @override
  String get goHome => 'الصفحة الرئيسية';

  @override
  String get leave => 'مغادرة';

  @override
  String get exit => 'خروج';

  @override
  String get skip => 'تخطي';

  @override
  String get game => 'اللعبة';

  @override
  String get sharedDeviceGame => 'لعبة الجهاز المشترك';

  @override
  String get preparing => 'جارٍ التحضير...';

  @override
  String get createRoom => 'إنشاء غرفة';

  @override
  String get modeOnlineLabel => 'أونلاين';

  @override
  String get modeSharedLabel => 'جهاز مشترك';

  @override
  String get modeOnlineHint => 'كل واحد من موبايله. من 4 لـ 10 لاعيبة.';

  @override
  String get modeSharedHint => 'موبايل واحد بيلف عليكم. لازم نت.';

  @override
  String get createCategoryQuestion => 'هتلعبوا على إيه؟';

  @override
  String createAllCategories(int count) {
    return 'كل الفئات ($count)';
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
  String get hintTimeTitle => 'وقت التلميحات في الجولة';

  @override
  String hintTimeChip(int count) {
    return '$count د';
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
  String get moreSettings => 'إعدادات أكتر';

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
  String get joinRoom => 'الانضمام إلى غرفة';

  @override
  String get userNotAuthenticated => 'المستخدم غير مسجّل الدخول';

  @override
  String get somethingWentWrong => 'حدث خطأ ما';

  @override
  String get hostClosedRoom =>
      'أغلق المضيف الغرفة. ستتم العودة إلى الصفحة الرئيسية.';

  @override
  String get roomCode => 'رمز الغرفة';

  @override
  String get copyRoomCode => 'نسخ رمز الغرفة';

  @override
  String get shareRoom => 'مشاركة الغرفة';

  @override
  String get players => 'اللاعبون';

  @override
  String get host => 'المضيف';

  @override
  String get online => 'متصل';

  @override
  String get offline => 'غير متصل';

  @override
  String get startGame => 'بدء اللعبة';

  @override
  String get startGameHint => 'ابدأ اللعبة عند اتصال عدد كافٍ من اللاعبين';

  @override
  String get onlineMode => 'اللعب عبر الإنترنت';

  @override
  String get sharedDeviceMode => 'جهاز مشترك';

  @override
  String get sharedDeviceRequiresInternet =>
      'يستخدم جهازًا واحدًا مشتركًا ويتطلب اتصالًا بالإنترنت وجلسة نشطة.';

  @override
  String get chooseCategory => 'اختر الفئة';

  @override
  String get maxPlayers => 'الحد الأقصى للاعيبة';

  @override
  String get rounds => 'الجولات';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get signUp => 'إنشاء حساب';

  @override
  String get continueAsGuest => 'المتابعة كضيف';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get username => 'اسم المستخدم';

  @override
  String get displayName => 'الاسم الظاهر';

  @override
  String get forgotPassword => 'هل نسيت كلمة المرور؟';

  @override
  String get resetPassword => 'إعادة تعيين كلمة المرور';

  @override
  String get resetPasswordPrompt =>
      'أدخل بريدك الإلكتروني الموثّق. إذا كان الحساب موجودًا فسنرسل تعليمات الاسترداد.';

  @override
  String get sendLink => 'إرسال الرابط';

  @override
  String get chooseNewPassword => 'اختر كلمة مرور جديدة';

  @override
  String get updatePassword => 'تحديث كلمة المرور';

  @override
  String get returnToLogin => 'العودة إلى تسجيل الدخول';

  @override
  String get secureYourAccount => 'تأمين حسابك';

  @override
  String get mutePlayer => 'كتم هذا اللاعب';

  @override
  String get reportMessage => 'الإبلاغ عن الرسالة';

  @override
  String get reportReason => 'سبب الإبلاغ';

  @override
  String get chat => 'الدردشة';

  @override
  String get chatMessageHint => 'اكتب رسالة';

  @override
  String get sendMessage => 'إرسال الرسالة';

  @override
  String get loadOlderMessages => 'تحميل رسائل أقدم';

  @override
  String get noMessagesYet => 'لا توجد رسائل بعد';

  @override
  String roundNumber(int current, int total) {
    return 'الجولة $current من $total';
  }

  @override
  String get votingPhase => 'التصويت';

  @override
  String get resultsPhase => 'النتائج';

  @override
  String get submitHint => 'إرسال التلميح';

  @override
  String get hintInput => 'أدخل تلميحًا مفيدًا';

  @override
  String voteForPlayer(String name) {
    return 'التصويت للاعب $name';
  }

  @override
  String get confirmVote => 'تأكيد التصويت';

  @override
  String get skipHints => 'تخطي التلميحات؟';

  @override
  String get skipVoting => 'تخطي التصويت؟';

  @override
  String skipPhaseConfirmation(String phase) {
    return 'هل تريد بالتأكيد التخطي إلى $phase؟';
  }

  @override
  String timeRemaining(int seconds) {
    return 'متبقٍ $seconds ثانية';
  }

  @override
  String get reconnecting => 'جارٍ إعادة الاتصال...';

  @override
  String get backOnline => 'تمت استعادة الاتصال';

  @override
  String get connectionLost => 'انقطع الاتصال. جارٍ محاولة الاتصال مجددًا.';

  @override
  String get passDevice => 'مرّر الجهاز';

  @override
  String get readyToReveal => 'جاهز للكشف';

  @override
  String get hideRole => 'إخفاء الدور';

  @override
  String get revealRole => 'كشف الدور';

  @override
  String get secretRoleHidden => 'الدور السري مخفي';

  @override
  String get innocent => 'بريء';

  @override
  String get imposter => 'الإمبوستر';

  @override
  String get leaderboard => 'لوحة الصدارة';

  @override
  String get gameOver => 'انتهت اللعبة';

  @override
  String get playAgain => 'العب مجددًا';

  @override
  String get winner => 'الفائز';

  @override
  String scorePoints(int score) {
    return '$score نقطة';
  }

  @override
  String connectedPlayersRequired(int count) {
    return 'لا يوجد عدد كافٍ من اللاعبين المتصلين. يلزم $count على الأقل للتخطي أو التقدم.';
  }

  @override
  String get couldNotStartSafely => 'تعذر بدء اللعبة بأمان. حاول مرة أخرى.';

  @override
  String get routeNotFound => 'الصفحة غير موجودة';

  @override
  String routeLabel(String route) {
    return 'المسار: $route';
  }

  @override
  String get checkingForUpdates => 'جارٍ البحث عن تحديثات...';

  @override
  String get pleaseWait => 'يرجى الانتظار قليلًا.';

  @override
  String get upToDate => 'التطبيق محدّث';

  @override
  String latestVersionMessage(String version) {
    return 'أنت تستخدم أحدث إصدار من جيس بارتي ($version).';
  }

  @override
  String get playStoreUpdateMessage =>
      'يتوفر إصدار أحدث من جيس بارتي على متجر Google Play.';

  @override
  String get updateCheckFailed => 'تعذر البحث عن تحديث';

  @override
  String get updateCheckFailedMessage =>
      'تعذر البحث عن تحديثات الآن. حاول مرة أخرى لاحقًا.';

  @override
  String get chooseMode => 'اختر نمط اللعب';

  @override
  String get chooseModeDescription =>
      'يستخدم اللعب عبر الإنترنت جهازًا لكل لاعب. أما نمط الجهاز المشترك فيعتمد على تمرير جهاز واحد، ويتطلب اتصالًا بالإنترنت وجلسة مسجّلة.';

  @override
  String get createOrJoinRoom => 'أنشئ غرفة أو انضم إليها';

  @override
  String get createOrJoinRoomDescription =>
      'ابدأ لعبة جديدة أو انضم إلى غرفة عبر الإنترنت مع أصدقائك.';

  @override
  String get getYourRole => 'اعرف دورك';

  @override
  String get getYourRoleDescription =>
      'سيتم تعيينك كلاعب بريء أو إمبوستر. في نمط الجهاز المشترك، مرّر الجهاز بشكل خاص لكشف دور كل لاعب.';

  @override
  String get hintsAndVoting => 'التلميحات والتصويت';

  @override
  String get hintsAndVotingDescription =>
      'قدّم تلميحات ثم صوّت لمن تعتقد أنه الإمبوستر.';

  @override
  String get resultsAndScoring => 'النتائج والنقاط';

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
  String get howPlayShared => 'جهاز مشترك';

  @override
  String get howPlaySharedBody => 'موبايل واحد بيلف';

  @override
  String get howPlayAction => 'يلا نلعب';

  @override
  String get resultsAndScoringDescription =>
      'كل اللي يصوّت على الإمبوستر ياخد 10 نقط. ولو الإمبوستر هرب، ياخد هو 20 نقطة.';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String errorWithMessage(String message) {
    return 'خطأ: $message';
  }

  @override
  String get linkRecoveryEmail => 'ربط بريد استرداد حقيقي';

  @override
  String get secureFinishAccount => 'كمّل تأمين حسابك';

  @override
  String get createAccount => 'إنشاء حساب';

  @override
  String get legacyAccount => 'حساب قديم';

  @override
  String get welcomeBack => 'مرحبًا بعودتك';

  @override
  String get legacyAccountHelp =>
      'استخدم هذا الخيار فقط لحساب موجود يعتمد اسم المستخدم. بعد تسجيل الدخول، اربط بريدًا حقيقيًا من الصفحة الرئيسية.';

  @override
  String get legacyUsername => 'اسم المستخدم القديم';

  @override
  String get legacyLogin => 'دخول بالحساب القديم';

  @override
  String get alreadyHaveAccount => 'لديك حساب بالفعل؟ سجّل الدخول';

  @override
  String get alreadyHaveAccountPrompt => 'لديك حساب بالفعل؟';

  @override
  String get createVerifiedAccount => 'إنشاء حساب ببريد إلكتروني موثّق';

  @override
  String get backToEmailLogin => 'العودة إلى الدخول بالبريد';

  @override
  String get useLegacyAccount => 'استخدام حساب قديم باسم المستخدم';

  @override
  String get sessionEnded => 'انتهت جلستك. سجّل الدخول مرة أخرى.';

  @override
  String get findTheImposter => 'اكتشف الإمبوستر';

  @override
  String get findTheImposterOwnTheRoom => 'اكتشف الإمبوستر وسيطر على اللعبة.';

  @override
  String get playAsGuest => 'العب كضيف';

  @override
  String get noAccountRequired => 'لا حاجة إلى حساب';

  @override
  String welcomeUser(String username) {
    return 'مرحبًا، $username!';
  }

  @override
  String get readyToFindImposter => 'هل أنت مستعد لاكتشاف الإمبوستر؟';

  @override
  String get startPlaying => 'ابدأ اللعب';

  @override
  String get enterUsername => 'أدخل اسم المستخدم';

  @override
  String get enterNewPassword => 'أدخل كلمة مرور جديدة لحسابك الموثّق.';

  @override
  String get newPassword => 'كلمة المرور الجديدة';

  @override
  String get confirmPassword => 'تأكيد كلمة المرور';

  @override
  String get passwordsDoNotMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get recoveryLinkExpired => 'رابط استرداد كلمة المرور لم يعد صالحًا.';

  @override
  String get gameMode => 'نمط اللعب';

  @override
  String get noInternet =>
      'لا يوجد اتصال بالإنترنت. تحقق من الشبكة وحاول مجددًا.';

  @override
  String get categoriesLoadFailed => 'تعذر تحميل الفئات. حاول مرة أخرى.';

  @override
  String get enterRoomCode => 'أدخل رمز الغرفة';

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
  String get roomNotFound => 'الغرفة غير موجودة';

  @override
  String get roomNotFoundHelp =>
      'الغرفة غير موجودة. تحقق من الرمز وحاول مرة أخرى.';

  @override
  String get waitingRoom => 'غرفة الانتظار';

  @override
  String get waitingStageTitle => 'الغرفة';

  @override
  String get waitingStageSendCode => 'ابعت الكود لأصحابك';

  @override
  String get waitingStageShare => 'شارك الكود';

  @override
  String get waitingStageInvite => 'ادعي صاحب';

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
  String get copyCode => 'نسخ الرمز';

  @override
  String get shareRoomCode => 'مشاركة رمز الغرفة';

  @override
  String shareRoomMessage(String code) {
    return 'انضم إلى غرفتي في جيس بارتي!\n\nرمز الغرفة: $code\n\nأدخل هذا الرمز في التطبيق للانضمام إلى اللعبة!';
  }

  @override
  String playersNeededToStart(int count) {
    return 'يلزم $count لاعب إضافي لبدء اللعبة';
  }

  @override
  String get numberOfRounds => 'عدد الجولات';

  @override
  String roundCount(int count) {
    return '$count جولات';
  }

  @override
  String playerCount(int count) {
    return '$count لاعبين';
  }

  @override
  String get enterRoomCodeValidation => 'يرجى إدخال رمز الغرفة';

  @override
  String get roomCodeLengthValidation => 'يجب أن يتكون رمز الغرفة من 6 أرقام';

  @override
  String get categoryPlaces => 'أماكن';

  @override
  String get categoryAnimals => 'حيوانات';

  @override
  String get categoryFootballPlayers => 'لاعبو كرة القدم';

  @override
  String get categoryIslamicFigures => 'شخصيات إسلامية';

  @override
  String get categoryDailyProducts => 'منتجات يومية';

  @override
  String get categoryFoods => 'أطعمة';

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
  String get leaveGameTitle => 'مغادرة اللعبة؟';

  @override
  String get leaveGameMessage =>
      'هل تريد بالتأكيد المغادرة؟ سيؤثر ذلك في اللعبة الحالية.';

  @override
  String get stay => 'البقاء';

  @override
  String get syncingPlayer => 'جارٍ مزامنة اللاعب. حاول مرة أخرى.';

  @override
  String get backOnlineSynced => 'عاد الاتصال وتمت مزامنة اللعبة.';

  @override
  String get loadingGame => 'جارٍ تحميل اللعبة...';

  @override
  String get waitingForPlayers => 'في انتظار اللاعبين...';

  @override
  String get syncingRole => 'جارٍ مزامنة دورك...';

  @override
  String get skipHintsConfirmation => 'هل تريد بالتأكيد الانتقال إلى التصويت؟';

  @override
  String get skipVotingConfirmation => 'هل تريد بالتأكيد الانتقال إلى النتائج؟';

  @override
  String get character => 'الشخصية';

  @override
  String get youAreImposter => 'أنت الإمبوستر';

  @override
  String get waitingForHostLeaderboard =>
      'في انتظار المضيف لعرض لوحة الصدارة...';

  @override
  String get waitingForHostNextRound =>
      'في انتظار المضيف لبدء الجولة التالية...';

  @override
  String get finalLeaderboard => 'لوحة الصدارة النهائية';

  @override
  String get backToHome => 'العودة إلى الرئيسية';

  @override
  String get exitRoleReveal => 'الخروج من كشف الدور؟';

  @override
  String get exitRoleRevealMessage =>
      'هل تريد بالتأكيد الخروج؟ سيتم إلغاء اللعبة.';

  @override
  String get loadingSharedSession => 'جارٍ تحميل جلسة الجهاز المشترك...';

  @override
  String playerProgress(int current, int total) {
    return 'اللاعب $current من $total';
  }

  @override
  String get passPhoneTo => 'مرّر الهاتف إلى';

  @override
  String get protectRole => 'تأكد من ألا يرى الآخرون!';

  @override
  String get scratchToReveal => 'اخربش عشان تعرف دورك';

  @override
  String get youAreThe => 'أنت';

  @override
  String get imposterUpper => 'الإمبوستر!';

  @override
  String get innocentUpper => 'البريء!';

  @override
  String get blendIn => 'اندمج مع الآخرين! لا تدعهم يكتشفونك!';

  @override
  String get nextPlayer => 'اللاعب التالي';

  @override
  String get startGameExclamation => 'ابدأ اللعبة!';

  @override
  String get revealMyRole => 'اكشف دوري';

  @override
  String get unableToLoadPlayerInfo => 'تعذر تحميل معلومات اللاعبين';

  @override
  String get cannotVoteForSelf => 'لا يمكنك التصويت لنفسك';

  @override
  String get cannotVoteSelf => 'لا يمكنك التصويت لنفسك';

  @override
  String get finalizingResults => 'جارٍ إنهاء النتائج...';

  @override
  String get reportReasonHint => 'أخبرنا بما حدث';

  @override
  String get noMessages => 'لا توجد رسائل بعد';

  @override
  String get loadingMessages => 'جارٍ التحميل...';

  @override
  String get typeMessage => 'اكتب رسالة...';

  @override
  String get pageNotFound => 'الصفحة غير موجودة';

  @override
  String get gameDataUnavailable => 'بيانات اللعبة غير متاحة.';

  @override
  String get enterUsernameShort => 'أدخل اسم المستخدم';

  @override
  String get yourUsername => 'اسم المستخدم';

  @override
  String get usernameRequired => 'يرجى إدخال اسم المستخدم';

  @override
  String get usernameTooShort => 'يجب ألا يقل اسم المستخدم عن حرفين';

  @override
  String get noPlayersYet => 'لا يوجد لاعبون بعد';

  @override
  String get reconnectingToGame => 'جارٍ إعادة الاتصال باللعبة...';

  @override
  String get voteSubmittedWaiting => 'تم إرسال التصويت! في انتظار النتائج...';

  @override
  String get syncingPlayerInfoHelp =>
      'جارٍ مزامنة معلومات اللاعب... يرجى الانتظار.';

  @override
  String get allVotesWaitingHost => 'اكتملت الأصوات! في انتظار المضيف...';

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
  String get creatingRound => 'جارٍ إنشاء الجولة...';

  @override
  String get viewFinalLeaderboard => 'عرض لوحة المتصدرين النهائية';

  @override
  String get errUnknown => 'حدث خطأ ما. حاول مرة أخرى.';

  @override
  String get errNetwork => 'انقطع الاتصال. جارٍ إعادة الاتصال...';

  @override
  String get errUnauthorized => 'ليس لديك صلاحية للقيام بذلك.';

  @override
  String get errDuplicateAction => 'لقد قمت بهذا الإجراء بالفعل.';

  @override
  String get errInvalidInput => 'المدخلات غير صحيحة. تحقق منها وحاول مرة أخرى.';

  @override
  String get errAuthRequired => 'سجّل الدخول للمتابعة.';

  @override
  String get errHostRequired => 'هذا الإجراء متاح للمضيف فقط.';

  @override
  String get errRoomMemberRequired =>
      'يجب أن تكون داخل هذه الغرفة للقيام بذلك.';

  @override
  String get errRoomParticipantRequired => 'أنت لست لاعبًا في هذه الغرفة.';

  @override
  String get errRoundParticipantRequired => 'أنت لا تشارك في هذه الجولة.';

  @override
  String get errRoundNotFound => 'هذه الجولة لم تعد متاحة.';

  @override
  String get errPlayerNotFound => 'تعذّر العثور على هذا اللاعب.';

  @override
  String get errRoomFull => 'هذه الغرفة ممتلئة.';

  @override
  String get errRoomAlreadyStarted => 'بدأت هذه الغرفة بالفعل.';

  @override
  String get errRoomNotActive => 'هذه الغرفة لم تعد نشطة.';

  @override
  String get errNotEnoughPlayers => 'لا يوجد عدد كافٍ من اللاعبين للمتابعة.';

  @override
  String get errOnlineRoomRequired =>
      'هذا الإجراء متاح في الغرف عبر الإنترنت فقط.';

  @override
  String get errInvalidRoomSettings => 'إعدادات الغرفة غير صالحة.';

  @override
  String get errInvalidStaleSeconds =>
      'تعذّر تحديث حالة اللاعب. حاول مرة أخرى.';

  @override
  String get errChatRateLimited => 'تمهّل قليلًا قبل إرسال رسالة أخرى.';

  @override
  String get errInvalidChatContent => 'يجب ألا تتجاوز الرسالة 500 حرف.';

  @override
  String get errInvalidReportReason =>
      'يرجى وصف المشكلة حتى نتمكن من مراجعتها.';

  @override
  String get errPlayerColumnUpdateForbidden =>
      'هذا التعديل على اللاعب غير مسموح.';

  @override
  String get errWrongPhase => 'هذا الإجراء غير متاح في هذه المرحلة.';

  @override
  String get errVotesIncomplete => 'بانتظار تصويت جميع اللاعبين.';

  @override
  String get errUsernameTaken => 'هذا الاسم مستخدم بالفعل. جرّب اسمًا آخر.';

  @override
  String get errInvalidUsername => 'هذا الاسم غير صالح. جرّب اسمًا آخر.';

  @override
  String get errInvalidCredentials => 'بيانات تسجيل الدخول غير صحيحة';

  @override
  String get errEmailNotConfirmed =>
      'يلزم تأكيد البريد الإلكتروني. تحقق من صندوق الوارد.';

  @override
  String get errWeakPassword => 'كلمة المرور ضعيفة. استخدم 8 أحرف على الأقل.';

  @override
  String get errEmailAlreadyRegistered =>
      'يوجد حساب مسجّل بهذا البريد الإلكتروني. جرّب تسجيل الدخول.';

  @override
  String get errRateLimited => 'محاولات كثيرة. حاول مرة أخرى لاحقًا.';

  @override
  String get errInvalidEmail => 'عنوان البريد الإلكتروني غير صالح';

  @override
  String get errAccountAlreadyUpgraded =>
      'هذا الحساب يستخدم بريدًا إلكترونيًا حقيقيًا بالفعل.';

  @override
  String get errChatLoadFailed => 'تعذّر تحميل المحادثة. حاول مرة أخرى.';

  @override
  String get errChatLoadOlderFailed => 'تعذّر تحميل الرسائل الأقدم.';

  @override
  String get errChatSendFailed => 'تعذّر إرسال الرسالة. حاول مرة أخرى.';

  @override
  String get errChatMuteFailed => 'تعذّر تحديث إعداد الكتم.';

  @override
  String get errChatConnectionInterrupted => 'انقطع الاتصال بالمحادثة.';

  @override
  String get errReportFailed => 'تعذّر إرسال البلاغ.';

  @override
  String get errEmailVerificationRequired =>
      'تحقق من بريدك الإلكتروني لتأكيد حسابك، ثم سجّل الدخول.';

  @override
  String get errPasswordResetRequested =>
      'إذا كان هناك حساب بهذا البريد الإلكتروني، فقد أرسلنا رابط إعادة تعيين كلمة المرور.';

  @override
  String get errAccountUpgradeComplete => 'تمت ترقية حسابك بنجاح.';

  @override
  String get errReportSubmitted => 'تم إرسال البلاغ للمراجعة.';

  @override
  String playerLeftGame(String name) {
    return 'غادر $name اللعبة';
  }

  @override
  String playersLeftGame(String names) {
    return 'غادر $names اللعبة';
  }

  @override
  String playerIsNowHost(String name) {
    return '$name أصبح المضيف الآن';
  }

  @override
  String get aPlayerFallbackName => 'لاعب';

  @override
  String get countdownGo => 'يلا!';

  @override
  String rematchInviteTitle(String host) {
    return '$host عايز يلعب تاني';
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
  String statsImposterLine(String rounds) {
    return 'كنت الإمبوستر في $rounds';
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
  String get statsGuestCardTitle => 'اعمل حساب عشان إحصائياتك تفضل معاك للأبد';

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
  String get badgeChampionDescription => 'فوز في 10 جيمات';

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
  String get profileTitle => 'الملف الشخصي';

  @override
  String badgeCountSemantics(int unlocked, int total) {
    return '$unlocked من $total أوسمة';
  }

  @override
  String get guestBannerText => 'أمّن حسابك عشان إحصائياتك تفضل معاك';

  @override
  String get dismiss => 'إخفاء';

  @override
  String get guestLogoutWarning =>
      'إنت بتلعب كضيف. لو سجلت خروج مش هتقدر ترجّع الحساب ده ولا إحصائياته.';

  @override
  String get secureAccount => 'أمّن الحساب';

  @override
  String get logoutAnyway => 'سجّل خروج برضه';

  @override
  String get syncingYourPlayer => 'بنزامن بيانات لاعبك...';

  @override
  String get chooseAvatar => 'اختر صورتك';

  @override
  String get changeAvatar => 'غيّر صورتك';

  @override
  String avatarOption(int index) {
    return 'صورة $index';
  }

  @override
  String get avatarSaveFailed => 'تعذّر حفظ صورتك. حاول مرة أخرى.';

  @override
  String get friendsTitle => 'الأصحاب';

  @override
  String get friendsEntryTooltip => 'الأصحاب';

  @override
  String friendsEntryRequestsTooltip(int count) {
    return 'الأصحاب، $count مستنيينك';
  }

  @override
  String get friendsMyCodeTitle => 'كودك إنت';

  @override
  String get friendsMyCodeHelp => 'ابعته لأصحابك عشان يضيفوك.';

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
  String get friendsListTitle => 'الأصحاب';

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
  String friendInviteCardText(String name) {
    return '$name عزمك تلعبوا';
  }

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
  String get inviteFriendsButton => 'اعزم أصحابك';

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
  String get friendHistoryYou => 'أنت';

  @override
  String friendHistoryOpenLabel(String name) {
    return 'افتح تاريخك مع $name';
  }

  @override
  String get friendHistoryHigherScoreTitle => 'مين نتيجته أعلى أكتر؟';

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
  String challengesRowSummary(int done, int total, String timeLeft) {
    return 'خلّصت $done من $total · $timeLeft';
  }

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
  String get challengesStreakTitle => 'السلسلة';

  @override
  String get challengesStreakNone => 'لسه مفيش سلسلة';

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
      'خلّص تحديين من التلاتة كل أسبوع عشان سلسلتك تكبر';

  @override
  String get challengesStreakSafe => 'سلسلتك في أمان الأسبوع ده';

  @override
  String get challengesPerfectWeek => 'أسبوع كامل! خلّصت التلاتة';

  @override
  String get challengesNewOnSaturday => 'تحديات جديدة يوم السبت';

  @override
  String get challengesInviteFriends => 'اعمل غرفة وادعي أصحابك';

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
      'إنت في 5 كاسات شغالة بالفعل. اخرج من واحد أو استنى لما واحد يخلص.';

  @override
  String get errCupFull => 'الكاس ده فيه 12 عضو بالفعل.';

  @override
  String get errCupNotFound =>
      'مش لاقيين الكاس ده. يمكن الكود غلط، أو الكاس خلص، أو إنت سيبته.';

  @override
  String get errCupRoomLocked =>
      'المضيف بس هو اللي يقدر يختار الكاس، وطول ما الغرفة لسه مستنية.';

  @override
  String get cupsTitle => 'الكاسات';

  @override
  String get cupsEntrySubtitle => 'احسبوا النقط مع شلّتكم لمدة أسبوعين';

  @override
  String get cupsCreateButton => 'اعمل كاس';

  @override
  String get cupsJoinButton => 'انضم بكود';

  @override
  String get cupsRunningTitle => 'الكاسات الشغالة';

  @override
  String get cupsFinishedTitle => 'الكاسات اللي خلصت';

  @override
  String get cupsEmptyTitle => 'لسه معندكش كاسات';

  @override
  String get cupsEmptyBody => 'اعمل كاس لشلّتك، أو انضم لكاس بالكود بتاعه.';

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
      'النتايج اللي اتسجلت بالفعل هتفضل وتتحسب. تقدر تنضم تاني بالكود طول ما الكاس شغال.';

  @override
  String get cupLeftNotice => 'خرجت من الكاس';

  @override
  String get cupPlayFor => 'العبوا على كاس';

  @override
  String cupPlayingFor(String name) {
    return 'بتلعبوا على: $name';
  }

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
  String get storePassTitle => 'بارتي باس';

  @override
  String get storePassBody =>
      'من غير إعلان بعد الجيم، وكمان باكيت التنكّر وباكيت الحيوانات.';

  @override
  String get storePassOnePayment => 'دفعة واحدة، من غير اشتراك';

  @override
  String storePassFaces(int count) {
    return '$count أفاتار جديد';
  }

  @override
  String storeSaving(int percent) {
    return 'أوفر $percent% من إنك تشتريهم واحد واحد';
  }

  @override
  String get storeRemoveAdsTitle => 'شيل الإعلانات';

  @override
  String get storeRemoveAdsBody =>
      'من غير إعلان بعد الجيم. والإعلان اللي بتختار تشوفه بيفضل اختياري. اللعبة نفسها زي ما هي.';

  @override
  String get storeDisguisesTitle => 'باكيت التنكّر';

  @override
  String get storeDisguisesBody => '12 أفاتار لشخصية اللعبة وهي متنكرة.';

  @override
  String get storeAnimalsTitle => 'باكيت الحيوانات';

  @override
  String get storeAnimalsBody => '12 أفاتار حيوانات.';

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
    return 'بيشتري $pack';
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
  String get lockedAvatarClose => 'إغلاق';

  @override
  String get avatarTrialOver => 'الـ24 ساعة بتوع الأفاتار ده خلصوا.';

  @override
  String get avatarTrialOverAction => 'شوف الباكيت';

  @override
  String get removeAdsLine => 'شيل الإعلانات';

  @override
  String get removeAdsLineHide => 'إخفاء';

  @override
  String get secureHeroTitle => 'احفظ حسابك';

  @override
  String get secureHeroBody => 'اربطه بإيميلك عشان ميضيعش مع الموبايل.';

  @override
  String get secureKeepsStats => 'إحصائياتك وشاراتك';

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
  String get roundTalkTitle => 'اتكلموا واكشفوه';

  @override
  String get roundTalkHelp => 'كل واحد يقول تلميح من غير ما يفضح الكلمة';

  @override
  String get roundSpeakingOrder => 'دور الكلام';

  @override
  String get roundStarts => 'يبدأ';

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
  String get roundWhoSuspect => 'شاكك في مين؟';

  @override
  String get roundPickSuspect => 'اختار واحد الأول';

  @override
  String roundConfirmVote(String name) {
    return 'أأكد: $name';
  }

  @override
  String get roundAllVoted => 'كله صوّت!';

  @override
  String get roundAllVotedHelp => 'جاهزين تعرفوا مين؟';

  @override
  String get roundShowResult => 'اعرفوا النتيجة';

  @override
  String get roundSkipVoting => 'نكتفي بالأصوات دي';

  @override
  String roundResultTitle(int number) {
    return 'نتيجة الجولة $number';
  }

  @override
  String get roundImposterEscaped => 'الإمبوستر هرب!';

  @override
  String get roundImposterCaught => 'مسكتوا الإمبوستر!';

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
  String get roundNext => 'الجولة التالية';

  @override
  String get roundYourWord => 'كلمتك (دوس عشان تخبّيها)';

  @override
  String get roundYourRole => 'دورك (دوس عشان تخبّيه)';

  @override
  String get roundCardHidden => 'مخفي';

  @override
  String get roundTapToShow => 'دوس عشان تشوف دورك';

  @override
  String get roundTime => 'الوقت';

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
  String get profileGames => 'لعبة';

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
  String get cupsHookBody => 'العبوا أسبوعين، وأحسن 5 لعبات ليك بتتحسب.';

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
  String get profileBadges => 'أوسمة';
}
