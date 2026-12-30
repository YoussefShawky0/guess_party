import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Guess Party'**
  String get appName;

  /// No description provided for @bootstrapErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Guess Party could not start'**
  String get bootstrapErrorTitle;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @settingsGuestAccount.
  ///
  /// In en, this message translates to:
  /// **'Guest account'**
  String get settingsGuestAccount;

  /// No description provided for @howToPlay.
  ///
  /// In en, this message translates to:
  /// **'How to Play'**
  String get howToPlay;

  /// No description provided for @soundEffects.
  ///
  /// In en, this message translates to:
  /// **'Sounds'**
  String get soundEffects;

  /// No description provided for @vibration.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get vibration;

  /// No description provided for @settingsSoundOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingsSoundOn;

  /// No description provided for @settingsSoundOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsSoundOff;

  /// No description provided for @settingsVibrationOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingsVibrationOn;

  /// No description provided for @settingsVibrationOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsVibrationOff;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @systemDefaultLanguage.
  ///
  /// In en, this message translates to:
  /// **'Like phone'**
  String get systemDefaultLanguage;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @systemDefault.
  ///
  /// In en, this message translates to:
  /// **'Like phone'**
  String get systemDefault;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountMessage.
  ///
  /// In en, this message translates to:
  /// **'This permanently removes your account and associated game data. This action cannot be undone.'**
  String get deleteAccountMessage;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Account deletion failed'**
  String get deleteAccountFailed;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get appVersion;

  /// No description provided for @developer.
  ///
  /// In en, this message translates to:
  /// **'Developer'**
  String get developer;

  /// No description provided for @checkForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for Updates'**
  String get checkForUpdates;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacyPolicy;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Update Available'**
  String get updateAvailable;

  /// No description provided for @updateAvailableMessage.
  ///
  /// In en, this message translates to:
  /// **'A new version of Guess Party is available. Would you like to update now?'**
  String get updateAvailableMessage;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update Now'**
  String get updateNow;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @gotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it!'**
  String get gotIt;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @goBack.
  ///
  /// In en, this message translates to:
  /// **'Go Back'**
  String get goBack;

  /// No description provided for @goHome.
  ///
  /// In en, this message translates to:
  /// **'Go Home'**
  String get goHome;

  /// No description provided for @leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leave;

  /// No description provided for @exit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exit;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @game.
  ///
  /// In en, this message translates to:
  /// **'Game'**
  String get game;

  /// No description provided for @sharedDeviceGame.
  ///
  /// In en, this message translates to:
  /// **'Shared-Device Game'**
  String get sharedDeviceGame;

  /// No description provided for @preparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing...'**
  String get preparing;

  /// No description provided for @createRoom.
  ///
  /// In en, this message translates to:
  /// **'Create Room'**
  String get createRoom;

  /// No description provided for @modeOnlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get modeOnlineLabel;

  /// No description provided for @modeSharedLabel.
  ///
  /// In en, this message translates to:
  /// **'Shared device'**
  String get modeSharedLabel;

  /// No description provided for @modeOnlineHint.
  ///
  /// In en, this message translates to:
  /// **'Everyone on their own phone. 4 to 10 players.'**
  String get modeOnlineHint;

  /// No description provided for @modeSharedHint.
  ///
  /// In en, this message translates to:
  /// **'One phone goes around. Needs internet.'**
  String get modeSharedHint;

  /// No description provided for @createCategoryQuestion.
  ///
  /// In en, this message translates to:
  /// **'What will you play?'**
  String get createCategoryQuestion;

  /// No description provided for @createAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories ({count})'**
  String createAllCategories(int count);

  /// No description provided for @createPreviousCategory.
  ///
  /// In en, this message translates to:
  /// **'Previous category'**
  String get createPreviousCategory;

  /// No description provided for @createNextCategory.
  ///
  /// In en, this message translates to:
  /// **'Next category'**
  String get createNextCategory;

  /// No description provided for @createRoundsTile.
  ///
  /// In en, this message translates to:
  /// **'Rounds'**
  String get createRoundsTile;

  /// No description provided for @createHintTile.
  ///
  /// In en, this message translates to:
  /// **'Hint time'**
  String get createHintTile;

  /// No description provided for @createPlayersTile.
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get createPlayersTile;

  /// No description provided for @createUpTo.
  ///
  /// In en, this message translates to:
  /// **'Up to {count}'**
  String createUpTo(int count);

  /// No description provided for @createSurpriseUs.
  ///
  /// In en, this message translates to:
  /// **'Surprise us'**
  String get createSurpriseUs;

  /// No description provided for @createCategoriesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No categories are available right now.'**
  String get createCategoriesEmpty;

  /// No description provided for @createBlockedCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories are not loaded yet'**
  String get createBlockedCategories;

  /// No description provided for @createBlockedSetup.
  ///
  /// In en, this message translates to:
  /// **'Getting your settings ready'**
  String get createBlockedSetup;

  /// No description provided for @stepperIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get stepperIncrease;

  /// No description provided for @stepperDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get stepperDecrease;

  /// No description provided for @hintTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Hint time per round'**
  String get hintTimeTitle;

  /// No description provided for @hintTimeChip.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String hintTimeChip(int count);

  /// No description provided for @hintTimeFull.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String hintTimeFull(int count);

  /// No description provided for @createNextWhoPlays.
  ///
  /// In en, this message translates to:
  /// **'Next: who is playing?'**
  String get createNextWhoPlays;

  /// No description provided for @whoPlaysTitle.
  ///
  /// In en, this message translates to:
  /// **'Who is playing?'**
  String get whoPlaysTitle;

  /// No description provided for @rosterPlayersHeading.
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get rosterPlayersHeading;

  /// No description provided for @rosterAddPlayer.
  ///
  /// In en, this message translates to:
  /// **'Add player'**
  String get rosterAddPlayer;

  /// No description provided for @rosterRemovePlayer.
  ///
  /// In en, this message translates to:
  /// **'Remove player {number}'**
  String rosterRemovePlayer(int number);

  /// No description provided for @rosterClearPlayer.
  ///
  /// In en, this message translates to:
  /// **'Clear the name of player {number}'**
  String rosterClearPlayer(int number);

  /// No description provided for @rosterNameHint.
  ///
  /// In en, this message translates to:
  /// **'Player {number} name'**
  String rosterNameHint(int number);

  /// No description provided for @rosterStartGame.
  ///
  /// In en, this message translates to:
  /// **'Start game'**
  String get rosterStartGame;

  /// No description provided for @rosterMissing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more player name needed} other{{count} more player names needed}}'**
  String rosterMissing(int count);

  /// No description provided for @rosterFixNames.
  ///
  /// In en, this message translates to:
  /// **'Fix the marked names'**
  String get rosterFixNames;

  /// No description provided for @rosterNameTooShort.
  ///
  /// In en, this message translates to:
  /// **'This name is too short'**
  String get rosterNameTooShort;

  /// No description provided for @rosterNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'This name is too long'**
  String get rosterNameTooLong;

  /// No description provided for @rosterNameDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Another player already has this name'**
  String get rosterNameDuplicate;

  /// No description provided for @sameGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Same group as last time?'**
  String get sameGroupTitle;

  /// No description provided for @sameGroupForget.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get sameGroupForget;

  /// No description provided for @sameGroupForgetSemantics.
  ///
  /// In en, this message translates to:
  /// **'Forget the saved group'**
  String get sameGroupForgetSemantics;

  /// No description provided for @joinRoom.
  ///
  /// In en, this message translates to:
  /// **'Join Room'**
  String get joinRoom;

  /// No description provided for @userNotAuthenticated.
  ///
  /// In en, this message translates to:
  /// **'User not authenticated'**
  String get userNotAuthenticated;

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get somethingWentWrong;

  /// No description provided for @hostClosedRoom.
  ///
  /// In en, this message translates to:
  /// **'Host has closed the room. Returning to home.'**
  String get hostClosedRoom;

  /// No description provided for @roomCode.
  ///
  /// In en, this message translates to:
  /// **'Room Code'**
  String get roomCode;

  /// No description provided for @players.
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get players;

  /// No description provided for @host.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get host;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// No description provided for @startGame.
  ///
  /// In en, this message translates to:
  /// **'Start Game'**
  String get startGame;

  /// No description provided for @startGameHint.
  ///
  /// In en, this message translates to:
  /// **'Start the game when enough players are connected'**
  String get startGameHint;

  /// No description provided for @maxPlayers.
  ///
  /// In en, this message translates to:
  /// **'Maximum players'**
  String get maxPlayers;

  /// No description provided for @rounds.
  ///
  /// In en, this message translates to:
  /// **'Rounds'**
  String get rounds;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Log In'**
  String get login;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUp;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @displayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get displayName;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// No description provided for @sendLink.
  ///
  /// In en, this message translates to:
  /// **'Send link'**
  String get sendLink;

  /// No description provided for @chooseNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get chooseNewPassword;

  /// No description provided for @updatePassword.
  ///
  /// In en, this message translates to:
  /// **'Update password'**
  String get updatePassword;

  /// No description provided for @returnToLogin.
  ///
  /// In en, this message translates to:
  /// **'Return to login'**
  String get returnToLogin;

  /// No description provided for @secureYourAccount.
  ///
  /// In en, this message translates to:
  /// **'Secure your account'**
  String get secureYourAccount;

  /// No description provided for @chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat;

  /// No description provided for @sendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get sendMessage;

  /// No description provided for @loadOlderMessages.
  ///
  /// In en, this message translates to:
  /// **'Load older messages'**
  String get loadOlderMessages;

  /// No description provided for @roundNumber.
  ///
  /// In en, this message translates to:
  /// **'Round {current} of {total}'**
  String roundNumber(int current, int total);

  /// No description provided for @votingPhase.
  ///
  /// In en, this message translates to:
  /// **'Voting'**
  String get votingPhase;

  /// No description provided for @resultsPhase.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get resultsPhase;

  /// No description provided for @submitHint.
  ///
  /// In en, this message translates to:
  /// **'Submit Hint'**
  String get submitHint;

  /// No description provided for @confirmVote.
  ///
  /// In en, this message translates to:
  /// **'Confirm Vote'**
  String get confirmVote;

  /// No description provided for @skipHints.
  ///
  /// In en, this message translates to:
  /// **'Skip hints?'**
  String get skipHints;

  /// No description provided for @skipVoting.
  ///
  /// In en, this message translates to:
  /// **'Skip voting?'**
  String get skipVoting;

  /// No description provided for @skipPhaseConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to skip to {phase}?'**
  String skipPhaseConfirmation(String phase);

  /// No description provided for @timeRemaining.
  ///
  /// In en, this message translates to:
  /// **'{seconds} seconds remaining'**
  String timeRemaining(int seconds);

  /// No description provided for @reconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting...'**
  String get reconnecting;

  /// No description provided for @imposter.
  ///
  /// In en, this message translates to:
  /// **'Imposter'**
  String get imposter;

  /// No description provided for @leaderboard.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboard;

  /// No description provided for @gameOver.
  ///
  /// In en, this message translates to:
  /// **'Game Over'**
  String get gameOver;

  /// No description provided for @playAgain.
  ///
  /// In en, this message translates to:
  /// **'Play Again'**
  String get playAgain;

  /// No description provided for @winner.
  ///
  /// In en, this message translates to:
  /// **'Winner'**
  String get winner;

  /// No description provided for @scorePoints.
  ///
  /// In en, this message translates to:
  /// **'{score} points'**
  String scorePoints(int score);

  /// No description provided for @connectedPlayersRequired.
  ///
  /// In en, this message translates to:
  /// **'Not enough connected players. Minimum {count} required to skip or advance.'**
  String connectedPlayersRequired(int count);

  /// No description provided for @couldNotStartSafely.
  ///
  /// In en, this message translates to:
  /// **'Could not start safely. Please try again.'**
  String get couldNotStartSafely;

  /// No description provided for @checkingForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates...'**
  String get checkingForUpdates;

  /// No description provided for @pleaseWait.
  ///
  /// In en, this message translates to:
  /// **'Please wait a moment.'**
  String get pleaseWait;

  /// No description provided for @upToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to Date!'**
  String get upToDate;

  /// No description provided for @latestVersionMessage.
  ///
  /// In en, this message translates to:
  /// **'You are running the latest version of Guess Party ({version}).'**
  String latestVersionMessage(String version);

  /// No description provided for @playStoreUpdateMessage.
  ///
  /// In en, this message translates to:
  /// **'A newer version of Guess Party is available on the Play Store.'**
  String get playStoreUpdateMessage;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Update Check Failed'**
  String get updateCheckFailed;

  /// No description provided for @updateCheckFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'We could not check for updates right now. Please try again later.'**
  String get updateCheckFailedMessage;

  /// No description provided for @howPlayWordTitle.
  ///
  /// In en, this message translates to:
  /// **'Everyone gets the same word'**
  String get howPlayWordTitle;

  /// No description provided for @howPlayWordBody.
  ///
  /// In en, this message translates to:
  /// **'Except the imposter, who doesn’t know it.'**
  String get howPlayWordBody;

  /// No description provided for @howPlayWordExample.
  ///
  /// In en, this message translates to:
  /// **'Pizza'**
  String get howPlayWordExample;

  /// No description provided for @howPlayHintTitle.
  ///
  /// In en, this message translates to:
  /// **'Everyone gives a hint'**
  String get howPlayHintTitle;

  /// No description provided for @howPlayHintBody.
  ///
  /// In en, this message translates to:
  /// **'Hint without giving the word away. The imposter bluffs.'**
  String get howPlayHintBody;

  /// No description provided for @howPlayVoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Vote'**
  String get howPlayVoteTitle;

  /// No description provided for @howPlayVoteBody.
  ///
  /// In en, this message translates to:
  /// **'Who among you doesn’t know the word?'**
  String get howPlayVoteBody;

  /// No description provided for @howPlayRevealTitle.
  ///
  /// In en, this message translates to:
  /// **'Reveal the imposter'**
  String get howPlayRevealTitle;

  /// No description provided for @howPlayRevealBody.
  ///
  /// In en, this message translates to:
  /// **'A correct vote gets {votePoints} points. If the imposter escapes, they get {escapePoints}.'**
  String howPlayRevealBody(int votePoints, int escapePoints);

  /// No description provided for @howPlayOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get howPlayOnline;

  /// No description provided for @howPlayOnlineBody.
  ///
  /// In en, this message translates to:
  /// **'Everyone on their own phone'**
  String get howPlayOnlineBody;

  /// No description provided for @howPlayShared.
  ///
  /// In en, this message translates to:
  /// **'Shared device'**
  String get howPlayShared;

  /// No description provided for @howPlaySharedBody.
  ///
  /// In en, this message translates to:
  /// **'Pass one phone around'**
  String get howPlaySharedBody;

  /// No description provided for @howPlayAction.
  ///
  /// In en, this message translates to:
  /// **'Let’s play'**
  String get howPlayAction;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @errorWithMessage.
  ///
  /// In en, this message translates to:
  /// **'Error: {message}'**
  String errorWithMessage(String message);

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// No description provided for @legacyAccount.
  ///
  /// In en, this message translates to:
  /// **'Legacy Account'**
  String get legacyAccount;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get welcomeBack;

  /// No description provided for @legacyAccountHelp.
  ///
  /// In en, this message translates to:
  /// **'Use this only for an existing username account. After signing in, link a real email from Home.'**
  String get legacyAccountHelp;

  /// No description provided for @legacyUsername.
  ///
  /// In en, this message translates to:
  /// **'Legacy username'**
  String get legacyUsername;

  /// No description provided for @legacyLogin.
  ///
  /// In en, this message translates to:
  /// **'Legacy login'**
  String get legacyLogin;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Log in'**
  String get alreadyHaveAccount;

  /// No description provided for @createVerifiedAccount.
  ///
  /// In en, this message translates to:
  /// **'Create a verified-email account'**
  String get createVerifiedAccount;

  /// No description provided for @backToEmailLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to email login'**
  String get backToEmailLogin;

  /// No description provided for @useLegacyAccount.
  ///
  /// In en, this message translates to:
  /// **'Use a legacy username account'**
  String get useLegacyAccount;

  /// No description provided for @sessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Your session ended. Please sign in again.'**
  String get sessionEnded;

  /// No description provided for @authLinkFailed.
  ///
  /// In en, this message translates to:
  /// **'That link didn\'t work. Ask for a new one and try again.'**
  String get authLinkFailed;

  /// No description provided for @authStageTitle.
  ///
  /// In en, this message translates to:
  /// **'Who\'s the imposter?'**
  String get authStageTitle;

  /// No description provided for @authStageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The crew\'s game. {min} to {max} players'**
  String authStageSubtitle(int min, int max);

  /// No description provided for @authNameHeading.
  ///
  /// In en, this message translates to:
  /// **'What\'s your name?'**
  String get authNameHeading;

  /// No description provided for @authNameCaption.
  ///
  /// In en, this message translates to:
  /// **'Your friends will see this name'**
  String get authNameCaption;

  /// No description provided for @authPlay.
  ///
  /// In en, this message translates to:
  /// **'Let\'s play'**
  String get authPlay;

  /// No description provided for @authHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'I have an account'**
  String get authHaveAccount;

  /// No description provided for @enterNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter a new password for your verified account.'**
  String get enterNewPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// No description provided for @recoveryLinkExpired.
  ///
  /// In en, this message translates to:
  /// **'This password recovery link is no longer valid.'**
  String get recoveryLinkExpired;

  /// No description provided for @gameMode.
  ///
  /// In en, this message translates to:
  /// **'Game Mode'**
  String get gameMode;

  /// No description provided for @noInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your network and try again.'**
  String get noInternet;

  /// No description provided for @categoriesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load categories. Please try again.'**
  String get categoriesLoadFailed;

  /// No description provided for @joinCodePageTitle.
  ///
  /// In en, this message translates to:
  /// **'Join a room'**
  String get joinCodePageTitle;

  /// No description provided for @joinCodeQuestion.
  ///
  /// In en, this message translates to:
  /// **'What’s the code?'**
  String get joinCodeQuestion;

  /// No description provided for @joinCodeHelp.
  ///
  /// In en, this message translates to:
  /// **'Ask the host for the 6 digits'**
  String get joinCodeHelp;

  /// No description provided for @joinCodePaste.
  ///
  /// In en, this message translates to:
  /// **'Paste the code'**
  String get joinCodePaste;

  /// No description provided for @joinCodeAction.
  ///
  /// In en, this message translates to:
  /// **'Join the room'**
  String get joinCodeAction;

  /// No description provided for @joinCodeRemaining.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 digit left} other{{count} digits left}}'**
  String joinCodeRemaining(int count);

  /// No description provided for @joinCodeInvites.
  ///
  /// In en, this message translates to:
  /// **'Invites from friends'**
  String get joinCodeInvites;

  /// No description provided for @joinCodeInvite.
  ///
  /// In en, this message translates to:
  /// **'Room invite'**
  String get joinCodeInvite;

  /// No description provided for @roomNotFound.
  ///
  /// In en, this message translates to:
  /// **'Room not found'**
  String get roomNotFound;

  /// No description provided for @roomNotFoundHelp.
  ///
  /// In en, this message translates to:
  /// **'Room not found. Check the code and try again.'**
  String get roomNotFoundHelp;

  /// No description provided for @waitingStageTitle.
  ///
  /// In en, this message translates to:
  /// **'The room'**
  String get waitingStageTitle;

  /// No description provided for @waitingStageSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send the code to your friends'**
  String get waitingStageSendCode;

  /// No description provided for @waitingStageShare.
  ///
  /// In en, this message translates to:
  /// **'Share the code'**
  String get waitingStageShare;

  /// No description provided for @waitingStageInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite a friend'**
  String get waitingStageInvite;

  /// No description provided for @waitingStageJoined.
  ///
  /// In en, this message translates to:
  /// **'{count} joined'**
  String waitingStageJoined(int count);

  /// No description provided for @waitingStageDetailSeparator.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get waitingStageDetailSeparator;

  /// No description provided for @waitingStageOneNeeded.
  ///
  /// In en, this message translates to:
  /// **'One more needed'**
  String get waitingStageOneNeeded;

  /// No description provided for @waitingStageSeatNeeded.
  ///
  /// In en, this message translates to:
  /// **'Needed'**
  String get waitingStageSeatNeeded;

  /// No description provided for @waitingStageStart.
  ///
  /// In en, this message translates to:
  /// **'Start the game'**
  String get waitingStageStart;

  /// No description provided for @waitingStageStartNeeds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One more player needed to start} other{{count} more players needed to start}}'**
  String waitingStageStartNeeds(int count);

  /// No description provided for @waitingStageStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get waitingStageStarting;

  /// No description provided for @waitingStageGuest.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the host'**
  String get waitingStageGuest;

  /// No description provided for @waitingStageCupChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get waitingStageCupChange;

  /// No description provided for @copyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy Code'**
  String get copyCode;

  /// No description provided for @shareRoomMessage.
  ///
  /// In en, this message translates to:
  /// **'Join my Guess Party room!\n\nRoom Code: {code}\n\nEnter this code in the app to join the game!'**
  String shareRoomMessage(String code);

  /// No description provided for @numberOfRounds.
  ///
  /// In en, this message translates to:
  /// **'Number of Rounds'**
  String get numberOfRounds;

  /// No description provided for @roundCount.
  ///
  /// In en, this message translates to:
  /// **'{count} rounds'**
  String roundCount(int count);

  /// No description provided for @playerCount.
  ///
  /// In en, this message translates to:
  /// **'{count} players'**
  String playerCount(int count);

  /// No description provided for @categoryPlaces.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get categoryPlaces;

  /// No description provided for @categoryAnimals.
  ///
  /// In en, this message translates to:
  /// **'Animals'**
  String get categoryAnimals;

  /// No description provided for @categoryFootballPlayers.
  ///
  /// In en, this message translates to:
  /// **'Football Players'**
  String get categoryFootballPlayers;

  /// No description provided for @categoryIslamicFigures.
  ///
  /// In en, this message translates to:
  /// **'Islamic Figures'**
  String get categoryIslamicFigures;

  /// No description provided for @categoryDailyProducts.
  ///
  /// In en, this message translates to:
  /// **'Daily Products'**
  String get categoryDailyProducts;

  /// No description provided for @categoryFoods.
  ///
  /// In en, this message translates to:
  /// **'Foods'**
  String get categoryFoods;

  /// No description provided for @categoryProfessions.
  ///
  /// In en, this message translates to:
  /// **'Professions'**
  String get categoryProfessions;

  /// No description provided for @categorySports.
  ///
  /// In en, this message translates to:
  /// **'Sports'**
  String get categorySports;

  /// No description provided for @categoryTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get categoryTransport;

  /// No description provided for @categoryFruitsVegetables.
  ///
  /// In en, this message translates to:
  /// **'Fruits & Vegetables'**
  String get categoryFruitsVegetables;

  /// No description provided for @categoryCountries.
  ///
  /// In en, this message translates to:
  /// **'Countries'**
  String get categoryCountries;

  /// No description provided for @categoryClothes.
  ///
  /// In en, this message translates to:
  /// **'Clothes'**
  String get categoryClothes;

  /// No description provided for @leaveGameTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave Game?'**
  String get leaveGameTitle;

  /// No description provided for @leaveGameMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to leave? This will affect the current game.'**
  String get leaveGameMessage;

  /// No description provided for @stay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get stay;

  /// No description provided for @syncingPlayer.
  ///
  /// In en, this message translates to:
  /// **'Syncing your player. Try again.'**
  String get syncingPlayer;

  /// No description provided for @backOnlineSynced.
  ///
  /// In en, this message translates to:
  /// **'Back online. Game synced.'**
  String get backOnlineSynced;

  /// No description provided for @loadingGame.
  ///
  /// In en, this message translates to:
  /// **'Loading game...'**
  String get loadingGame;

  /// No description provided for @waitingForPlayers.
  ///
  /// In en, this message translates to:
  /// **'Waiting for players...'**
  String get waitingForPlayers;

  /// No description provided for @syncingRole.
  ///
  /// In en, this message translates to:
  /// **'Syncing your role...'**
  String get syncingRole;

  /// No description provided for @skipHintsConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to skip to voting?'**
  String get skipHintsConfirmation;

  /// No description provided for @skipVotingConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to skip to results?'**
  String get skipVotingConfirmation;

  /// No description provided for @character.
  ///
  /// In en, this message translates to:
  /// **'Character'**
  String get character;

  /// No description provided for @youAreImposter.
  ///
  /// In en, this message translates to:
  /// **'You are the Imposter'**
  String get youAreImposter;

  /// No description provided for @waitingForHostLeaderboard.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the host to show the leaderboard...'**
  String get waitingForHostLeaderboard;

  /// No description provided for @waitingForHostNextRound.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the host to start the next round...'**
  String get waitingForHostNextRound;

  /// No description provided for @backToHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get backToHome;

  /// No description provided for @exitRoleReveal.
  ///
  /// In en, this message translates to:
  /// **'Exit Role Reveal?'**
  String get exitRoleReveal;

  /// No description provided for @exitRoleRevealMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to exit? The game will be cancelled.'**
  String get exitRoleRevealMessage;

  /// No description provided for @loadingSharedSession.
  ///
  /// In en, this message translates to:
  /// **'Loading shared-device session...'**
  String get loadingSharedSession;

  /// No description provided for @playerProgress.
  ///
  /// In en, this message translates to:
  /// **'Player {current} of {total}'**
  String playerProgress(int current, int total);

  /// No description provided for @passPhoneTo.
  ///
  /// In en, this message translates to:
  /// **'Pass the phone to'**
  String get passPhoneTo;

  /// No description provided for @protectRole.
  ///
  /// In en, this message translates to:
  /// **'Make sure others cannot see!'**
  String get protectRole;

  /// No description provided for @scratchToReveal.
  ///
  /// In en, this message translates to:
  /// **'Scratch to see your role'**
  String get scratchToReveal;

  /// No description provided for @youAreThe.
  ///
  /// In en, this message translates to:
  /// **'You are the'**
  String get youAreThe;

  /// No description provided for @imposterUpper.
  ///
  /// In en, this message translates to:
  /// **'IMPOSTER!'**
  String get imposterUpper;

  /// No description provided for @innocentUpper.
  ///
  /// In en, this message translates to:
  /// **'INNOCENT!'**
  String get innocentUpper;

  /// No description provided for @blendIn.
  ///
  /// In en, this message translates to:
  /// **'Blend in! Do not get caught!'**
  String get blendIn;

  /// No description provided for @nextPlayer.
  ///
  /// In en, this message translates to:
  /// **'Next Player'**
  String get nextPlayer;

  /// No description provided for @startGameExclamation.
  ///
  /// In en, this message translates to:
  /// **'Start Game!'**
  String get startGameExclamation;

  /// No description provided for @revealMyRole.
  ///
  /// In en, this message translates to:
  /// **'Reveal My Role'**
  String get revealMyRole;

  /// No description provided for @cannotVoteForSelf.
  ///
  /// In en, this message translates to:
  /// **'Cannot vote for self'**
  String get cannotVoteForSelf;

  /// No description provided for @cannotVoteSelf.
  ///
  /// In en, this message translates to:
  /// **'You cannot vote for yourself'**
  String get cannotVoteSelf;

  /// No description provided for @finalizingResults.
  ///
  /// In en, this message translates to:
  /// **'Finalizing Results...'**
  String get finalizingResults;

  /// No description provided for @noMessages.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get noMessages;

  /// No description provided for @loadingMessages.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loadingMessages;

  /// No description provided for @typeMessage.
  ///
  /// In en, this message translates to:
  /// **'Type a message...'**
  String get typeMessage;

  /// No description provided for @pageNotFound.
  ///
  /// In en, this message translates to:
  /// **'Page Not Found'**
  String get pageNotFound;

  /// No description provided for @gameDataUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Game data unavailable.'**
  String get gameDataUnavailable;

  /// No description provided for @reconnectingToGame.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting to game...'**
  String get reconnectingToGame;

  /// No description provided for @syncingPlayerInfoHelp.
  ///
  /// In en, this message translates to:
  /// **'Syncing player info... Please wait.'**
  String get syncingPlayerInfoHelp;

  /// No description provided for @allVotesWaitingHost.
  ///
  /// In en, this message translates to:
  /// **'All votes in! Waiting for host...'**
  String get allVotesWaitingHost;

  /// No description provided for @voteCountPlural.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 vote} other{{count} votes}}'**
  String voteCountPlural(int count);

  /// No description provided for @creatingRound.
  ///
  /// In en, this message translates to:
  /// **'Creating Round...'**
  String get creatingRound;

  /// No description provided for @viewFinalLeaderboard.
  ///
  /// In en, this message translates to:
  /// **'View Final Leaderboard'**
  String get viewFinalLeaderboard;

  /// No description provided for @errUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errUnknown;

  /// No description provided for @errNetwork.
  ///
  /// In en, this message translates to:
  /// **'Connection lost. Reconnecting...'**
  String get errNetwork;

  /// No description provided for @errUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to do that.'**
  String get errUnauthorized;

  /// No description provided for @errDuplicateAction.
  ///
  /// In en, this message translates to:
  /// **'You already did that.'**
  String get errDuplicateAction;

  /// No description provided for @errInvalidInput.
  ///
  /// In en, this message translates to:
  /// **'That does not look right. Check your input and try again.'**
  String get errInvalidInput;

  /// No description provided for @errAuthRequired.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to continue.'**
  String get errAuthRequired;

  /// No description provided for @errHostRequired.
  ///
  /// In en, this message translates to:
  /// **'Only the host can do that.'**
  String get errHostRequired;

  /// No description provided for @errRoomMemberRequired.
  ///
  /// In en, this message translates to:
  /// **'You need to be in this room to do that.'**
  String get errRoomMemberRequired;

  /// No description provided for @errRoomParticipantRequired.
  ///
  /// In en, this message translates to:
  /// **'You are not a player in this room.'**
  String get errRoomParticipantRequired;

  /// No description provided for @errRoundParticipantRequired.
  ///
  /// In en, this message translates to:
  /// **'You are not taking part in this round.'**
  String get errRoundParticipantRequired;

  /// No description provided for @errRoundNotFound.
  ///
  /// In en, this message translates to:
  /// **'This round is no longer available.'**
  String get errRoundNotFound;

  /// No description provided for @errPlayerNotFound.
  ///
  /// In en, this message translates to:
  /// **'We could not find that player.'**
  String get errPlayerNotFound;

  /// No description provided for @errRoomFull.
  ///
  /// In en, this message translates to:
  /// **'This room is full.'**
  String get errRoomFull;

  /// No description provided for @errRoomAlreadyStarted.
  ///
  /// In en, this message translates to:
  /// **'This room has already started.'**
  String get errRoomAlreadyStarted;

  /// No description provided for @errRoomNotActive.
  ///
  /// In en, this message translates to:
  /// **'This room is no longer active.'**
  String get errRoomNotActive;

  /// No description provided for @errNotEnoughPlayers.
  ///
  /// In en, this message translates to:
  /// **'Not enough players to continue.'**
  String get errNotEnoughPlayers;

  /// No description provided for @errOnlineRoomRequired.
  ///
  /// In en, this message translates to:
  /// **'This is only available in online rooms.'**
  String get errOnlineRoomRequired;

  /// No description provided for @errInvalidRoomSettings.
  ///
  /// In en, this message translates to:
  /// **'Those room settings are not valid.'**
  String get errInvalidRoomSettings;

  /// No description provided for @errInvalidStaleSeconds.
  ///
  /// In en, this message translates to:
  /// **'Could not update player status. Please try again.'**
  String get errInvalidStaleSeconds;

  /// No description provided for @errChatRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Slow down a little before sending another message.'**
  String get errChatRateLimited;

  /// No description provided for @errInvalidChatContent.
  ///
  /// In en, this message translates to:
  /// **'Message must be 500 characters or less.'**
  String get errInvalidChatContent;

  /// No description provided for @errPlayerColumnUpdateForbidden.
  ///
  /// In en, this message translates to:
  /// **'That player change is not allowed.'**
  String get errPlayerColumnUpdateForbidden;

  /// No description provided for @errWrongPhase.
  ///
  /// In en, this message translates to:
  /// **'That action is not available in this phase.'**
  String get errWrongPhase;

  /// No description provided for @errVotesIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Waiting for every player to vote.'**
  String get errVotesIncomplete;

  /// No description provided for @errUsernameTaken.
  ///
  /// In en, this message translates to:
  /// **'That name is already taken. Try another one.'**
  String get errUsernameTaken;

  /// No description provided for @errInvalidUsername.
  ///
  /// In en, this message translates to:
  /// **'That name is not valid. Try another one.'**
  String get errInvalidUsername;

  /// No description provided for @errInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid sign-in details'**
  String get errInvalidCredentials;

  /// No description provided for @errEmailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Email confirmation required. Check your inbox.'**
  String get errEmailNotConfirmed;

  /// No description provided for @errWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Password is too weak. Use at least 8 characters.'**
  String get errWeakPassword;

  /// No description provided for @errEmailAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'An account already uses this email. Try signing in instead.'**
  String get errEmailAlreadyRegistered;

  /// No description provided for @errRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get errRateLimited;

  /// No description provided for @errInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Invalid email address'**
  String get errInvalidEmail;

  /// No description provided for @errAccountAlreadyUpgraded.
  ///
  /// In en, this message translates to:
  /// **'This account already uses a real email.'**
  String get errAccountAlreadyUpgraded;

  /// No description provided for @errChatLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to load chat. Please try again.'**
  String get errChatLoadFailed;

  /// No description provided for @errChatLoadOlderFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to load older messages.'**
  String get errChatLoadOlderFailed;

  /// No description provided for @errChatSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to send message. Please try again.'**
  String get errChatSendFailed;

  /// No description provided for @errContentNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Please change the wording and try again.'**
  String get errContentNotAllowed;

  /// No description provided for @errChatMuteFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to update mute setting.'**
  String get errChatMuteFailed;

  /// No description provided for @errChatConnectionInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Chat connection interrupted.'**
  String get errChatConnectionInterrupted;

  /// No description provided for @errReportFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to submit report.'**
  String get errReportFailed;

  /// No description provided for @errEmailVerificationRequired.
  ///
  /// In en, this message translates to:
  /// **'Check your email to verify your account, then sign in.'**
  String get errEmailVerificationRequired;

  /// No description provided for @errPasswordResetRequested.
  ///
  /// In en, this message translates to:
  /// **'If an account exists for that email, a password reset link has been sent.'**
  String get errPasswordResetRequested;

  /// No description provided for @errAccountUpgradeComplete.
  ///
  /// In en, this message translates to:
  /// **'Your account upgrade is complete.'**
  String get errAccountUpgradeComplete;

  /// No description provided for @errAccountSuspended.
  ///
  /// In en, this message translates to:
  /// **'Online access is temporarily restricted, but Shared-Device Mode still works.'**
  String get errAccountSuspended;

  /// No description provided for @errReportRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Lots of reports were sent in a short time. Please try again a little later.'**
  String get errReportRateLimited;

  /// No description provided for @errReportTargetUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This player or message can\'t be reported right now.'**
  String get errReportTargetUnavailable;

  /// No description provided for @errFeatureUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t available yet.'**
  String get errFeatureUnavailable;

  /// No description provided for @playerLeftGame.
  ///
  /// In en, this message translates to:
  /// **'{name} has left the game'**
  String playerLeftGame(String name);

  /// No description provided for @playersLeftGame.
  ///
  /// In en, this message translates to:
  /// **'{names} have left the game'**
  String playersLeftGame(String names);

  /// No description provided for @playerIsNowHost.
  ///
  /// In en, this message translates to:
  /// **'{name} is now the host'**
  String playerIsNowHost(String name);

  /// No description provided for @countdownGo.
  ///
  /// In en, this message translates to:
  /// **'GO!'**
  String get countdownGo;

  /// No description provided for @rematchInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'{host} wants to play again'**
  String rematchInviteTitle(String host);

  /// No description provided for @rematchInviteBody.
  ///
  /// In en, this message translates to:
  /// **'Join a new game with the same group.'**
  String get rematchInviteBody;

  /// No description provided for @rematchJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get rematchJoin;

  /// No description provided for @rematchDecline.
  ///
  /// In en, this message translates to:
  /// **'No thanks'**
  String get rematchDecline;

  /// No description provided for @invitedPlayers.
  ///
  /// In en, this message translates to:
  /// **'Invited players'**
  String get invitedPlayers;

  /// No description provided for @inviteStatusAccepted.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get inviteStatusAccepted;

  /// No description provided for @inviteStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting…'**
  String get inviteStatusPending;

  /// No description provided for @inviteStatusDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get inviteStatusDeclined;

  /// No description provided for @errRoomNotFinished.
  ///
  /// In en, this message translates to:
  /// **'This game hasn\'t finished yet.'**
  String get errRoomNotFinished;

  /// No description provided for @errInviteNotFound.
  ///
  /// In en, this message translates to:
  /// **'This invite is no longer available.'**
  String get errInviteNotFound;

  /// No description provided for @errFriendCodeNotFound.
  ///
  /// In en, this message translates to:
  /// **'No player has this code. Check it and try again.'**
  String get errFriendCodeNotFound;

  /// No description provided for @errCannotAddSelf.
  ///
  /// In en, this message translates to:
  /// **'That is your own code.'**
  String get errCannotAddSelf;

  /// No description provided for @errFriendLimitReached.
  ///
  /// In en, this message translates to:
  /// **'The friends or requests limit is reached.'**
  String get errFriendLimitReached;

  /// No description provided for @errFriendRequestNotFound.
  ///
  /// In en, this message translates to:
  /// **'This friend request is no longer available.'**
  String get errFriendRequestNotFound;

  /// No description provided for @errNotFriends.
  ///
  /// In en, this message translates to:
  /// **'You can only invite your friends.'**
  String get errNotFriends;

  /// No description provided for @errUnblockFirst.
  ///
  /// In en, this message translates to:
  /// **'You blocked this player. Unblock them first.'**
  String get errUnblockFirst;

  /// No description provided for @errInviteExpired.
  ///
  /// In en, this message translates to:
  /// **'This invite has expired.'**
  String get errInviteExpired;

  /// No description provided for @statsTitle.
  ///
  /// In en, this message translates to:
  /// **'My Stats'**
  String get statsTitle;

  /// No description provided for @statsWins.
  ///
  /// In en, this message translates to:
  /// **'Wins'**
  String get statsWins;

  /// No description provided for @statsEscapes.
  ///
  /// In en, this message translates to:
  /// **'Escapes'**
  String get statsEscapes;

  /// No description provided for @statsCorrectVotes.
  ///
  /// In en, this message translates to:
  /// **'Imposter spotted'**
  String get statsCorrectVotes;

  /// No description provided for @statsGamesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 game} other{{count} games}}'**
  String statsGamesCount(int count);

  /// No description provided for @statsRoundsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 round} other{{count} rounds}}'**
  String statsRoundsCount(int count);

  /// No description provided for @statsPlayedLine.
  ///
  /// In en, this message translates to:
  /// **'Played {games} and {rounds}'**
  String statsPlayedLine(String games, String rounds);

  /// No description provided for @badgeUnlockedCount.
  ///
  /// In en, this message translates to:
  /// **'{unlocked} of {total}'**
  String badgeUnlockedCount(int unlocked, int total);

  /// No description provided for @badgeProgress.
  ///
  /// In en, this message translates to:
  /// **'{current} of {target}'**
  String badgeProgress(int current, int target);

  /// No description provided for @badgeYours.
  ///
  /// In en, this message translates to:
  /// **'Yours'**
  String get badgeYours;

  /// No description provided for @badgeLockedSemantics.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get badgeLockedSemantics;

  /// No description provided for @badgeUnlockedSemantics.
  ///
  /// In en, this message translates to:
  /// **'Unlocked'**
  String get badgeUnlockedSemantics;

  /// No description provided for @statsSecureAction.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get statsSecureAction;

  /// No description provided for @badgesTitle.
  ///
  /// In en, this message translates to:
  /// **'Badges'**
  String get badgesTitle;

  /// No description provided for @statsGuestCardTitle.
  ///
  /// In en, this message translates to:
  /// **'So you never lose these numbers'**
  String get statsGuestCardTitle;

  /// No description provided for @newBadgeUnlocked.
  ///
  /// In en, this message translates to:
  /// **'New badge unlocked!'**
  String get newBadgeUnlocked;

  /// No description provided for @badgeFirstGameName.
  ///
  /// In en, this message translates to:
  /// **'First Game'**
  String get badgeFirstGameName;

  /// No description provided for @badgeFirstGameDescription.
  ///
  /// In en, this message translates to:
  /// **'Play your first game'**
  String get badgeFirstGameDescription;

  /// No description provided for @badgeRegularName.
  ///
  /// In en, this message translates to:
  /// **'Regular'**
  String get badgeRegularName;

  /// No description provided for @badgeRegularDescription.
  ///
  /// In en, this message translates to:
  /// **'Play 10 games'**
  String get badgeRegularDescription;

  /// No description provided for @badgeVeteranName.
  ///
  /// In en, this message translates to:
  /// **'Veteran'**
  String get badgeVeteranName;

  /// No description provided for @badgeVeteranDescription.
  ///
  /// In en, this message translates to:
  /// **'Play 50 games'**
  String get badgeVeteranDescription;

  /// No description provided for @badgeChampionName.
  ///
  /// In en, this message translates to:
  /// **'Champion'**
  String get badgeChampionName;

  /// No description provided for @badgeChampionDescription.
  ///
  /// In en, this message translates to:
  /// **'Win 10 games'**
  String get badgeChampionDescription;

  /// No description provided for @badgeMasterOfDisguiseName.
  ///
  /// In en, this message translates to:
  /// **'Master of Disguise'**
  String get badgeMasterOfDisguiseName;

  /// No description provided for @badgeMasterOfDisguiseDescription.
  ///
  /// In en, this message translates to:
  /// **'Escape as the imposter 5 times'**
  String get badgeMasterOfDisguiseDescription;

  /// No description provided for @badgeDetectiveName.
  ///
  /// In en, this message translates to:
  /// **'Detective'**
  String get badgeDetectiveName;

  /// No description provided for @badgeDetectiveDescription.
  ///
  /// In en, this message translates to:
  /// **'Vote for the imposter correctly 20 times'**
  String get badgeDetectiveDescription;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Who\'s the Imposter?'**
  String get homeTitle;

  /// No description provided for @badgeCountSemantics.
  ///
  /// In en, this message translates to:
  /// **'{unlocked} of {total} badges'**
  String badgeCountSemantics(int unlocked, int total);

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @guestLogoutWarning.
  ///
  /// In en, this message translates to:
  /// **'You\'re playing as a guest. If you log out, you can\'t get this account or its stats back.'**
  String get guestLogoutWarning;

  /// No description provided for @secureAccount.
  ///
  /// In en, this message translates to:
  /// **'Secure account'**
  String get secureAccount;

  /// No description provided for @logoutAnyway.
  ///
  /// In en, this message translates to:
  /// **'Log out anyway'**
  String get logoutAnyway;

  /// No description provided for @syncingYourPlayer.
  ///
  /// In en, this message translates to:
  /// **'Syncing your player...'**
  String get syncingYourPlayer;

  /// No description provided for @chooseAvatar.
  ///
  /// In en, this message translates to:
  /// **'Choose your avatar'**
  String get chooseAvatar;

  /// No description provided for @changeAvatar.
  ///
  /// In en, this message translates to:
  /// **'Change avatar'**
  String get changeAvatar;

  /// No description provided for @avatarOption.
  ///
  /// In en, this message translates to:
  /// **'Avatar {index}'**
  String avatarOption(int index);

  /// No description provided for @avatarSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your avatar. Try again.'**
  String get avatarSaveFailed;

  /// No description provided for @friendsEntryRequestsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Friends, {count} waiting for you'**
  String friendsEntryRequestsTooltip(int count);

  /// No description provided for @friendsMyCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your friend code'**
  String get friendsMyCodeTitle;

  /// No description provided for @friendCodeCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy friend code'**
  String get friendCodeCopy;

  /// No description provided for @friendCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get friendCodeCopied;

  /// No description provided for @friendCodeShare.
  ///
  /// In en, this message translates to:
  /// **'Share your code'**
  String get friendCodeShare;

  /// No description provided for @friendCodeShareMessage.
  ///
  /// In en, this message translates to:
  /// **'Add me on Guess Party! My friend code is {code}.'**
  String friendCodeShareMessage(String code);

  /// No description provided for @friendsAddByCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a friend'**
  String get friendsAddByCodeTitle;

  /// No description provided for @friendCodeFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Friend code'**
  String get friendCodeFieldLabel;

  /// No description provided for @friendAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get friendAddButton;

  /// No description provided for @friendRequestSentNotice.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get friendRequestSentNotice;

  /// No description provided for @friendRequestAcceptedNotice.
  ///
  /// In en, this message translates to:
  /// **'You are now friends'**
  String get friendRequestAcceptedNotice;

  /// No description provided for @friendsIncomingTitle.
  ///
  /// In en, this message translates to:
  /// **'Friend requests'**
  String get friendsIncomingTitle;

  /// No description provided for @friendAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get friendAccept;

  /// No description provided for @friendDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get friendDecline;

  /// No description provided for @friendsListCount.
  ///
  /// In en, this message translates to:
  /// **'Your friends ({count})'**
  String friendsListCount(int count);

  /// No description provided for @friendHistoryRecord.
  ///
  /// In en, this message translates to:
  /// **'Your record'**
  String get friendHistoryRecord;

  /// No description provided for @friendsSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Sent requests'**
  String get friendsSentTitle;

  /// No description provided for @friendCancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get friendCancelRequest;

  /// No description provided for @friendsBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked people'**
  String get friendsBlockedTitle;

  /// No description provided for @friendUnblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get friendUnblock;

  /// No description provided for @friendMenuTooltip.
  ///
  /// In en, this message translates to:
  /// **'Options for {name}'**
  String friendMenuTooltip(String name);

  /// No description provided for @friendRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove friend'**
  String get friendRemove;

  /// No description provided for @friendBlock.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get friendBlock;

  /// No description provided for @friendRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String friendRemoveTitle(String name);

  /// No description provided for @friendRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'You will no longer be friends. You can add each other again later.'**
  String get friendRemoveBody;

  /// No description provided for @friendRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get friendRemoveConfirm;

  /// No description provided for @friendBlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Block {name}?'**
  String friendBlockTitle(String name);

  /// No description provided for @friendBlockBody.
  ///
  /// In en, this message translates to:
  /// **'They will be removed from your friends, and you won\'t get their requests or invites.'**
  String get friendBlockBody;

  /// No description provided for @friendBlockConfirm.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get friendBlockConfirm;

  /// No description provided for @friendsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No friends yet'**
  String get friendsEmptyTitle;

  /// No description provided for @friendsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Share your friend code, or add people after a game.'**
  String get friendsEmptyBody;

  /// No description provided for @friendsGuestNudge.
  ///
  /// In en, this message translates to:
  /// **'If you remove the app, your friends are lost unless you secure your account.'**
  String get friendsGuestNudge;

  /// No description provided for @friendInviteJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get friendInviteJoin;

  /// No description provided for @friendInviteNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get friendInviteNotNow;

  /// No description provided for @friendAddToFriends.
  ///
  /// In en, this message translates to:
  /// **'Add {name} as a friend'**
  String friendAddToFriends(String name);

  /// No description provided for @friendAcceptRequestFrom.
  ///
  /// In en, this message translates to:
  /// **'Accept friend request from {name}'**
  String friendAcceptRequestFrom(String name);

  /// No description provided for @friendRequestSentLabel.
  ///
  /// In en, this message translates to:
  /// **'Friend request sent'**
  String get friendRequestSentLabel;

  /// No description provided for @friendAlreadyFriends.
  ///
  /// In en, this message translates to:
  /// **'You are friends'**
  String get friendAlreadyFriends;

  /// No description provided for @inviteFriendsTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite friends'**
  String get inviteFriendsTitle;

  /// No description provided for @inviteFriendsEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have no friends yet. Share your friend code from the Friends screen, or add people after a game.'**
  String get inviteFriendsEmpty;

  /// No description provided for @inviteFriendsAllHere.
  ///
  /// In en, this message translates to:
  /// **'All your friends are already in this room.'**
  String get inviteFriendsAllHere;

  /// No description provided for @inviteFriendAction.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get inviteFriendAction;

  /// No description provided for @inviteFriendInvited.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get inviteFriendInvited;

  /// No description provided for @friendHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'History together'**
  String get friendHistoryTitle;

  /// No description provided for @friendHistoryYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get friendHistoryYou;

  /// No description provided for @friendHistoryOpenLabel.
  ///
  /// In en, this message translates to:
  /// **'Open your history with {name}'**
  String friendHistoryOpenLabel(String name);

  /// No description provided for @friendHistoryHigherScoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Who scored higher more often'**
  String get friendHistoryHigherScoreTitle;

  /// No description provided for @friendHistoryTiedGames.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tied game} other{{count} tied games}}'**
  String friendHistoryTiedGames(int count);

  /// No description provided for @friendHistoryFirstGameTitle.
  ///
  /// In en, this message translates to:
  /// **'Your first game together'**
  String get friendHistoryFirstGameTitle;

  /// No description provided for @friendHistoryLatestGameTitle.
  ///
  /// In en, this message translates to:
  /// **'Your latest game together'**
  String get friendHistoryLatestGameTitle;

  /// No description provided for @friendHistoryIdentified.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{You spotted {name} as the imposter {count} of {total} time} other{You spotted {name} as the imposter {count} of {total} times}}'**
  String friendHistoryIdentified(String name, int count, int total);

  /// No description provided for @friendHistoryGamesTogether.
  ///
  /// In en, this message translates to:
  /// **'Games together'**
  String get friendHistoryGamesTogether;

  /// No description provided for @friendHistoryRoundsTogether.
  ///
  /// In en, this message translates to:
  /// **'Rounds together'**
  String get friendHistoryRoundsTogether;

  /// No description provided for @friendHistoryRecentTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent games'**
  String get friendHistoryRecentTitle;

  /// No description provided for @friendHistoryRounds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 round} other{{count} rounds}}'**
  String friendHistoryRounds(int count);

  /// No description provided for @friendHistoryDifferentRounds.
  ///
  /// In en, this message translates to:
  /// **'Different rounds played'**
  String get friendHistoryDifferentRounds;

  /// No description provided for @friendHistoryPlayAgain.
  ///
  /// In en, this message translates to:
  /// **'Play together again'**
  String get friendHistoryPlayAgain;

  /// No description provided for @friendHistoryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t finished an online round together yet'**
  String get friendHistoryEmptyTitle;

  /// No description provided for @friendHistoryCreateRoom.
  ///
  /// In en, this message translates to:
  /// **'Create a room'**
  String get friendHistoryCreateRoom;

  /// No description provided for @friendHistoryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This history isn\'t available'**
  String get friendHistoryUnavailable;

  /// No description provided for @challengesTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly challenges'**
  String get challengesTitle;

  /// No description provided for @challengesRule.
  ///
  /// In en, this message translates to:
  /// **'Online rounds you vote in count. A game counts after 3 of them.'**
  String get challengesRule;

  /// No description provided for @challengesTimeLeftDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day left} other{{count} days left}}'**
  String challengesTimeLeftDays(int count);

  /// No description provided for @challengesTimeLeftHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour left} other{{count} hours left}}'**
  String challengesTimeLeftHours(int count);

  /// No description provided for @challengesTimeLeftLessThanHour.
  ///
  /// In en, this message translates to:
  /// **'Less than an hour left'**
  String get challengesTimeLeftLessThanHour;

  /// No description provided for @challengePlayRounds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Play 1 round} other{Play {count} rounds}}'**
  String challengePlayRounds(int count);

  /// No description provided for @challengePlayGames.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Play 1 game} other{Play {count} games}}'**
  String challengePlayGames(int count);

  /// No description provided for @challengePlayCategories.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Play 1 category} other{Play {count} different categories}}'**
  String challengePlayCategories(int count);

  /// No description provided for @challengeSpotImpostor.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Spot the imposter 1 time} other{Spot the imposter {count} times}}'**
  String challengeSpotImpostor(int count);

  /// No description provided for @challengeScorePoints.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Score 1 point} other{Score {count} points}}'**
  String challengeScorePoints(int count);

  /// No description provided for @challengeGamesWithFriend.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Play 1 game with a friend} other{Play {count} games with a friend}}'**
  String challengeGamesWithFriend(int count);

  /// No description provided for @challengeDifferentPlayers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Play with 1 different player} other{Play with {count} different players}}'**
  String challengeDifferentPlayers(int count);

  /// No description provided for @challengeDifferentFriends.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Play with 1 different friend} other{Play with {count} different friends}}'**
  String challengeDifferentFriends(int count);

  /// No description provided for @challengeProgressOf.
  ///
  /// In en, this message translates to:
  /// **'{progress} of {target}'**
  String challengeProgressOf(int progress, int target);

  /// No description provided for @challengeDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get challengeDone;

  /// No description provided for @challengesStreakWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 week in a row} other{{count} weeks in a row}}'**
  String challengesStreakWeeks(int count);

  /// No description provided for @challengesKeepStreakHint.
  ///
  /// In en, this message translates to:
  /// **'Finish 2 of the 3 every week to grow your streak'**
  String get challengesKeepStreakHint;

  /// No description provided for @challengesStreakSafe.
  ///
  /// In en, this message translates to:
  /// **'Your streak is safe this week'**
  String get challengesStreakSafe;

  /// No description provided for @challengesPerfectWeek.
  ///
  /// In en, this message translates to:
  /// **'Perfect week! You finished all 3'**
  String get challengesPerfectWeek;

  /// No description provided for @challengesNewOnSaturday.
  ///
  /// In en, this message translates to:
  /// **'New challenges on Saturday'**
  String get challengesNewOnSaturday;

  /// No description provided for @challengesCompleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Challenge complete!} other{{count} challenges complete!}}'**
  String challengesCompleted(int count);

  /// No description provided for @errInvalidCupName.
  ///
  /// In en, this message translates to:
  /// **'A cup name needs 2 to 24 characters.'**
  String get errInvalidCupName;

  /// No description provided for @errCupLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You are in 5 running cups already. Leave one or wait for one to end.'**
  String get errCupLimitReached;

  /// No description provided for @errCupFull.
  ///
  /// In en, this message translates to:
  /// **'This cup already has 12 members.'**
  String get errCupFull;

  /// No description provided for @errCupNotFound.
  ///
  /// In en, this message translates to:
  /// **'We could not find this cup. The code may be wrong, the cup may have ended, or you may have left it.'**
  String get errCupNotFound;

  /// No description provided for @errCupRoomLocked.
  ///
  /// In en, this message translates to:
  /// **'Only the host can choose the cup, and only while the room is waiting.'**
  String get errCupRoomLocked;

  /// No description provided for @cupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Cups'**
  String get cupsTitle;

  /// No description provided for @cupsCreateButton.
  ///
  /// In en, this message translates to:
  /// **'Create a cup'**
  String get cupsCreateButton;

  /// No description provided for @cupsJoinButton.
  ///
  /// In en, this message translates to:
  /// **'Join with a code'**
  String get cupsJoinButton;

  /// No description provided for @cupsFinishedTitle.
  ///
  /// In en, this message translates to:
  /// **'Finished cups'**
  String get cupsFinishedTitle;

  /// No description provided for @cupFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get cupFinished;

  /// No description provided for @cupMembersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String cupMembersCount(int count);

  /// No description provided for @cupGamesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No games yet} =1{1 game} other{{count} games}}'**
  String cupGamesCount(int count);

  /// No description provided for @cupPlace.
  ///
  /// In en, this message translates to:
  /// **'Place {place}'**
  String cupPlace(int place);

  /// No description provided for @cupPoints.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 point} other{{count} points}}'**
  String cupPoints(int count);

  /// No description provided for @cupChampion.
  ///
  /// In en, this message translates to:
  /// **'Champion'**
  String get cupChampion;

  /// No description provided for @cupChampionsTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Champion} other{Champions}}'**
  String cupChampionsTitle(int count);

  /// No description provided for @cupMetadataComma.
  ///
  /// In en, this message translates to:
  /// **','**
  String get cupMetadataComma;

  /// No description provided for @cupPodiumNeedsMembers.
  ///
  /// In en, this message translates to:
  /// **'The podium appears when the cup has at least 3 members.'**
  String get cupPodiumNeedsMembers;

  /// No description provided for @cupPodiumWaiting.
  ///
  /// In en, this message translates to:
  /// **'The podium appears when 3 players have a place and points are on the board.'**
  String get cupPodiumWaiting;

  /// No description provided for @cupNoChampion.
  ///
  /// In en, this message translates to:
  /// **'No champion this time: a cup needs at least 2 games and a player with points.'**
  String get cupNoChampion;

  /// No description provided for @cupCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create a cup'**
  String get cupCreateTitle;

  /// No description provided for @cupNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Cup name'**
  String get cupNameLabel;

  /// No description provided for @cupNameHelp.
  ///
  /// In en, this message translates to:
  /// **'2 to 24 characters. The cup runs for 14 days.'**
  String get cupNameHelp;

  /// No description provided for @cupCreateAction.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get cupCreateAction;

  /// No description provided for @cupJoinTitle.
  ///
  /// In en, this message translates to:
  /// **'Join with a code'**
  String get cupJoinTitle;

  /// No description provided for @cupJoinHelp.
  ///
  /// In en, this message translates to:
  /// **'Ask the person who made the cup for its code.'**
  String get cupJoinHelp;

  /// No description provided for @cupCodeFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Cup code'**
  String get cupCodeFieldLabel;

  /// No description provided for @cupJoinAction.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get cupJoinAction;

  /// No description provided for @cupStandingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Standings'**
  String get cupStandingsTitle;

  /// No description provided for @cupYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get cupYou;

  /// No description provided for @cupLeftTag.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get cupLeftTag;

  /// No description provided for @cupFormerPlayer.
  ///
  /// In en, this message translates to:
  /// **'Former player'**
  String get cupFormerPlayer;

  /// No description provided for @cupCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Cup code'**
  String get cupCodeTitle;

  /// No description provided for @cupCodeHelp.
  ///
  /// In en, this message translates to:
  /// **'Share it so others can join until the cup ends.'**
  String get cupCodeHelp;

  /// No description provided for @cupCodeCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy cup code'**
  String get cupCodeCopy;

  /// No description provided for @cupCodeShare.
  ///
  /// In en, this message translates to:
  /// **'Share cup code'**
  String get cupCodeShare;

  /// No description provided for @cupShareStandings.
  ///
  /// In en, this message translates to:
  /// **'Share standings'**
  String get cupShareStandings;

  /// No description provided for @cupShareHeader.
  ///
  /// In en, this message translates to:
  /// **'{name} standings'**
  String cupShareHeader(String name);

  /// No description provided for @cupShareLine.
  ///
  /// In en, this message translates to:
  /// **'Place {place}: {name}, {points}'**
  String cupShareLine(int place, String name, String points);

  /// No description provided for @cupShareFooter.
  ///
  /// In en, this message translates to:
  /// **'Join with the code {code} on Guess Party.'**
  String cupShareFooter(String code);

  /// No description provided for @cupShareCode.
  ///
  /// In en, this message translates to:
  /// **'Join my cup on Guess Party: {name}. The code is {code}.'**
  String cupShareCode(String name, String code);

  /// No description provided for @cupHowTitle.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get cupHowTitle;

  /// No description provided for @cupHowEnds.
  ///
  /// In en, this message translates to:
  /// **'A cup lasts 14 days. You can join with its code until it ends.'**
  String get cupHowEnds;

  /// No description provided for @cupHowGames.
  ///
  /// In en, this message translates to:
  /// **'A game counts when it ends before the cup does and at least 3 cup members play at least 3 full rounds in it. A full round has at least 3 votes. Join the cup before the game starts, or that game will not count for you.'**
  String get cupHowGames;

  /// No description provided for @cupHowPoints.
  ///
  /// In en, this message translates to:
  /// **'Cup members are ranked by their final score in the game. Place 1 gets 3 cup points, place 2 gets 2, place 3 gets 1, and everyone else gets 0. Equal scores share the higher place: two players tied for place 1 get 3 each, and the next player is in place 3. A final score of 0 gets 0 points.'**
  String get cupHowPoints;

  /// No description provided for @cupHowBest.
  ///
  /// In en, this message translates to:
  /// **'Your best 5 cup games count, so missing an evening does not decide the cup. Players with the same total share the place. There is no tie-breaker.'**
  String get cupHowBest;

  /// No description provided for @cupHowChampion.
  ///
  /// In en, this message translates to:
  /// **'Everyone in place 1 with more than 0 points is champion, if the cup has at least 2 cup games. Otherwise there is no champion.'**
  String get cupHowChampion;

  /// No description provided for @cupLeaveButton.
  ///
  /// In en, this message translates to:
  /// **'Leave this cup'**
  String get cupLeaveButton;

  /// No description provided for @cupLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave {name}?'**
  String cupLeaveTitle(String name);

  /// No description provided for @cupLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'Results that are already recorded stay and still count. You can join again with the code while the cup runs.'**
  String get cupLeaveBody;

  /// No description provided for @cupLeftNotice.
  ///
  /// In en, this message translates to:
  /// **'You left the cup'**
  String get cupLeftNotice;

  /// No description provided for @cupPlayFor.
  ///
  /// In en, this message translates to:
  /// **'Play for a cup'**
  String get cupPlayFor;

  /// No description provided for @cupNeedMembers.
  ///
  /// In en, this message translates to:
  /// **'At least 3 cup members must be in the room for the game to count.'**
  String get cupNeedMembers;

  /// No description provided for @cupNotMember.
  ///
  /// In en, this message translates to:
  /// **'You are not in this cup, so this game will not count for you. Join it with its code.'**
  String get cupNotMember;

  /// No description provided for @cupPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Play for a cup'**
  String get cupPickerTitle;

  /// No description provided for @cupPickerHelp.
  ///
  /// In en, this message translates to:
  /// **'Pick one of your running cups. You can change it until the game starts.'**
  String get cupPickerHelp;

  /// No description provided for @cupPickerNone.
  ///
  /// In en, this message translates to:
  /// **'No cup'**
  String get cupPickerNone;

  /// No description provided for @cupGameOverPoints.
  ///
  /// In en, this message translates to:
  /// **'{points, plural, =0{No cup points this time} =1{You got 1 cup point} other{You got {points} cup points}}'**
  String cupGameOverPoints(int points);

  /// No description provided for @cupGameOverNow.
  ///
  /// In en, this message translates to:
  /// **'Now in place {place}'**
  String cupGameOverNow(int place);

  /// No description provided for @cupGameOverNotCounted.
  ///
  /// In en, this message translates to:
  /// **'This game did not count for the cup'**
  String get cupGameOverNotCounted;

  /// No description provided for @cupGameOverWhy.
  ///
  /// In en, this message translates to:
  /// **'A game counts when at least 3 cup members play at least 3 full rounds before the cup ends. Tap to see the rules.'**
  String get cupGameOverWhy;

  /// No description provided for @storeTitle.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get storeTitle;

  /// No description provided for @adPrivacyChoices.
  ///
  /// In en, this message translates to:
  /// **'Ad privacy choices'**
  String get adPrivacyChoices;

  /// No description provided for @usageDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Help improve the game'**
  String get usageDataTitle;

  /// No description provided for @usageDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Send usage and crash reports. No chat or words.'**
  String get usageDataSubtitle;

  /// No description provided for @storePassTitle.
  ///
  /// In en, this message translates to:
  /// **'Full pack'**
  String get storePassTitle;

  /// No description provided for @storeSaving.
  ///
  /// In en, this message translates to:
  /// **'Save {percent}% over buying them alone'**
  String storeSaving(int percent);

  /// No description provided for @storeRemoveAdsTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove ads'**
  String get storeRemoveAdsTitle;

  /// No description provided for @storeRemoveAdsBody.
  ///
  /// In en, this message translates to:
  /// **'No ad after a game'**
  String get storeRemoveAdsBody;

  /// No description provided for @storeDisguisesTitle.
  ///
  /// In en, this message translates to:
  /// **'Disguises pack'**
  String get storeDisguisesTitle;

  /// No description provided for @storeDisguisesBody.
  ///
  /// In en, this message translates to:
  /// **'12 avatars of the game\'s character in disguise.'**
  String get storeDisguisesBody;

  /// No description provided for @storeAnimalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Animal world'**
  String get storeAnimalsTitle;

  /// No description provided for @storeAnimalsBody.
  ///
  /// In en, this message translates to:
  /// **'12 animal avatars.'**
  String get storeAnimalsBody;

  /// No description provided for @storePassLine.
  ///
  /// In en, this message translates to:
  /// **'No ads after a game + {count} avatars. Pay once'**
  String storePassLine(int count);

  /// No description provided for @storePackLine.
  ///
  /// In en, this message translates to:
  /// **'{count} avatars'**
  String storePackLine(int count);

  /// No description provided for @storeAdsOptional.
  ///
  /// In en, this message translates to:
  /// **'Ads you choose to watch stay optional'**
  String get storeAdsOptional;

  /// No description provided for @settingsSecureShort.
  ///
  /// In en, this message translates to:
  /// **'Secure'**
  String get settingsSecureShort;

  /// No description provided for @statsSecureTitle.
  ///
  /// In en, this message translates to:
  /// **'Secure your account'**
  String get statsSecureTitle;

  /// No description provided for @storeOwned.
  ///
  /// In en, this message translates to:
  /// **'Owned'**
  String get storeOwned;

  /// No description provided for @storePending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get storePending;

  /// No description provided for @storePendingBody.
  ///
  /// In en, this message translates to:
  /// **'Your payment is still going through. This unlocks by itself when it clears.'**
  String get storePendingBody;

  /// No description provided for @storeRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get storeRestore;

  /// No description provided for @storeRestoreFound.
  ///
  /// In en, this message translates to:
  /// **'Your purchases are back'**
  String get storeRestoreFound;

  /// No description provided for @storeRestoreNothing.
  ///
  /// In en, this message translates to:
  /// **'No purchases found on this Google account'**
  String get storeRestoreNothing;

  /// No description provided for @storeRestoreUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the store. Try again later.'**
  String get storeRestoreUnreachable;

  /// No description provided for @storePurchased.
  ///
  /// In en, this message translates to:
  /// **'Thank you! It\'s yours now.'**
  String get storePurchased;

  /// No description provided for @storePurchasePending.
  ///
  /// In en, this message translates to:
  /// **'Payment is pending. It unlocks when it clears.'**
  String get storePurchasePending;

  /// No description provided for @storePurchaseFailed.
  ///
  /// In en, this message translates to:
  /// **'The purchase didn\'t go through.'**
  String get storePurchaseFailed;

  /// No description provided for @storeTestBanner.
  ///
  /// In en, this message translates to:
  /// **'Test store: no real money'**
  String get storeTestBanner;

  /// No description provided for @storeResetTest.
  ///
  /// In en, this message translates to:
  /// **'Reset test purchases'**
  String get storeResetTest;

  /// No description provided for @storeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The store isn\'t available right now.'**
  String get storeUnavailable;

  /// No description provided for @storeTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get storeTryAgain;

  /// No description provided for @storeAllOwned.
  ///
  /// In en, this message translates to:
  /// **'You have everything. Thank you!'**
  String get storeAllOwned;

  /// No description provided for @avatarSectionFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get avatarSectionFree;

  /// No description provided for @avatarSectionDisguises.
  ///
  /// In en, this message translates to:
  /// **'Disguises'**
  String get avatarSectionDisguises;

  /// No description provided for @avatarSectionAnimals.
  ///
  /// In en, this message translates to:
  /// **'Animals'**
  String get avatarSectionAnimals;

  /// No description provided for @avatarLocked.
  ///
  /// In en, this message translates to:
  /// **'Avatar {index}, locked. Shows how to get it'**
  String avatarLocked(int index);

  /// No description provided for @avatarTrialOption.
  ///
  /// In en, this message translates to:
  /// **'Avatar {index}, on a 24-hour trial'**
  String avatarTrialOption(int index);

  /// No description provided for @avatarTrialBadge.
  ///
  /// In en, this message translates to:
  /// **'24h'**
  String get avatarTrialBadge;

  /// No description provided for @lockedAvatarPreview.
  ///
  /// In en, this message translates to:
  /// **'Avatar {index} from the {pack}'**
  String lockedAvatarPreview(int index, String pack);

  /// No description provided for @lockedAvatarBuyHint.
  ///
  /// In en, this message translates to:
  /// **'Buys the {pack}'**
  String lockedAvatarBuyHint(String pack);

  /// No description provided for @lockedAvatarSeeStore.
  ///
  /// In en, this message translates to:
  /// **'See the store'**
  String get lockedAvatarSeeStore;

  /// No description provided for @lockedAvatarWatchAd.
  ///
  /// In en, this message translates to:
  /// **'Watch one ad to use this avatar for 24 hours'**
  String get lockedAvatarWatchAd;

  /// No description provided for @lockedAvatarAdUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No ad is available right now. Try again later.'**
  String get lockedAvatarAdUnavailable;

  /// No description provided for @lockedAvatarClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get lockedAvatarClose;

  /// No description provided for @avatarTrialOver.
  ///
  /// In en, this message translates to:
  /// **'Your 24 hours with this avatar are over.'**
  String get avatarTrialOver;

  /// No description provided for @avatarTrialOverAction.
  ///
  /// In en, this message translates to:
  /// **'See the pack'**
  String get avatarTrialOverAction;

  /// No description provided for @removeAdsLine.
  ///
  /// In en, this message translates to:
  /// **'Remove ads'**
  String get removeAdsLine;

  /// No description provided for @removeAdsLineHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get removeAdsLineHide;

  /// No description provided for @secureHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep your account'**
  String get secureHeroTitle;

  /// No description provided for @secureHeroBody.
  ///
  /// In en, this message translates to:
  /// **'Link your email so you never lose it with your phone.'**
  String get secureHeroBody;

  /// No description provided for @secureKeepsStats.
  ///
  /// In en, this message translates to:
  /// **'Your stats and badges'**
  String get secureKeepsStats;

  /// No description provided for @secureKeepsFriends.
  ///
  /// In en, this message translates to:
  /// **'Your friends and cups'**
  String get secureKeepsFriends;

  /// No description provided for @secureKeepsAccess.
  ///
  /// In en, this message translates to:
  /// **'Log in from any phone'**
  String get secureKeepsAccess;

  /// No description provided for @secureStepEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get secureStepEmail;

  /// No description provided for @secureStepPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get secureStepPassword;

  /// No description provided for @secureStepProgress.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of 2'**
  String secureStepProgress(int step);

  /// No description provided for @secureNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Your name in the game'**
  String get secureNameLabel;

  /// No description provided for @secureEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Your email'**
  String get secureEmailLabel;

  /// No description provided for @secureSendLink.
  ///
  /// In en, this message translates to:
  /// **'Send the link'**
  String get secureSendLink;

  /// No description provided for @secureCheckInboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get secureCheckInboxTitle;

  /// No description provided for @secureCheckInboxBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a confirmation link to:'**
  String get secureCheckInboxBody;

  /// No description provided for @secureCheckInboxNext.
  ///
  /// In en, this message translates to:
  /// **'Open the link on this phone, then come back here and choose a password.'**
  String get secureCheckInboxNext;

  /// No description provided for @secureChangeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change email or send again'**
  String get secureChangeEmail;

  /// No description provided for @secureChoosePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Just the password left'**
  String get secureChoosePasswordTitle;

  /// No description provided for @secureChoosePasswordBody.
  ///
  /// In en, this message translates to:
  /// **'Your email is confirmed. Choose a password to sign in on any phone:'**
  String get secureChoosePasswordBody;

  /// No description provided for @securePasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get securePasswordLabel;

  /// No description provided for @securePasswordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get securePasswordHint;

  /// No description provided for @secureShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get secureShowPassword;

  /// No description provided for @secureHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get secureHidePassword;

  /// No description provided for @secureFinish.
  ///
  /// In en, this message translates to:
  /// **'Secure account'**
  String get secureFinish;

  /// No description provided for @secureDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account is safe'**
  String get secureDoneTitle;

  /// No description provided for @secureDoneBody.
  ///
  /// In en, this message translates to:
  /// **'You can log in from any phone with this email:'**
  String get secureDoneBody;

  /// No description provided for @secureDoneButton.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get secureDoneButton;

  /// No description provided for @secureErrorNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get secureErrorNameEmpty;

  /// No description provided for @secureErrorNameLength.
  ///
  /// In en, this message translates to:
  /// **'Use 2 to 20 characters'**
  String get secureErrorNameLength;

  /// No description provided for @secureErrorNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'That name can\'t be used. Use letters, numbers and _ only.'**
  String get secureErrorNameInvalid;

  /// No description provided for @secureErrorEmailEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get secureErrorEmailEmpty;

  /// No description provided for @secureErrorEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'That email doesn\'t look right. Check it again.'**
  String get secureErrorEmailInvalid;

  /// No description provided for @secureErrorPasswordEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter a password'**
  String get secureErrorPasswordEmpty;

  /// No description provided for @secureErrorPasswordLength.
  ///
  /// In en, this message translates to:
  /// **'Use 8 to 50 characters'**
  String get secureErrorPasswordLength;

  /// No description provided for @gameOverWinner.
  ///
  /// In en, this message translates to:
  /// **'{name} wins!'**
  String gameOverWinner(String name);

  /// No description provided for @gameOverTie.
  ///
  /// In en, this message translates to:
  /// **'It\'s a tie for first!'**
  String get gameOverTie;

  /// No description provided for @gameOverNoWinner.
  ///
  /// In en, this message translates to:
  /// **'Nobody scored this time'**
  String get gameOverNoWinner;

  /// No description provided for @gameOverYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get gameOverYou;

  /// No description provided for @gameOverPlaceSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name}, place {place}, {points}'**
  String gameOverPlaceSemantics(String name, int place, String points);

  /// No description provided for @roundOf.
  ///
  /// In en, this message translates to:
  /// **'Round {number} of {total}'**
  String roundOf(int number, int total);

  /// No description provided for @roundTalkTitle.
  ///
  /// In en, this message translates to:
  /// **'Talk it out'**
  String get roundTalkTitle;

  /// No description provided for @roundTalkHelp.
  ///
  /// In en, this message translates to:
  /// **'The Imposter is sitting with you. Listen closely.'**
  String get roundTalkHelp;

  /// No description provided for @roundFinishTalking.
  ///
  /// In en, this message translates to:
  /// **'We\'re done, let\'s vote'**
  String get roundFinishTalking;

  /// No description provided for @roundYourTurn.
  ///
  /// In en, this message translates to:
  /// **'Your turn, {name}'**
  String roundYourTurn(String name);

  /// No description provided for @roundVotePrivate.
  ///
  /// In en, this message translates to:
  /// **'Nobody else looks at the screen'**
  String get roundVotePrivate;

  /// No description provided for @roundVotedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} voted'**
  String roundVotedCount(int count, int total);

  /// No description provided for @roundConfirmVote.
  ///
  /// In en, this message translates to:
  /// **'It\'s {name}!'**
  String roundConfirmVote(String name);

  /// No description provided for @roundConfirmVoteSemantics.
  ///
  /// In en, this message translates to:
  /// **'Confirm your vote: {name} is the imposter'**
  String roundConfirmVoteSemantics(String name);

  /// No description provided for @roundAllVoted.
  ///
  /// In en, this message translates to:
  /// **'Everyone voted!'**
  String get roundAllVoted;

  /// No description provided for @roundAllVotedHelp.
  ///
  /// In en, this message translates to:
  /// **'Ready to find out who?'**
  String get roundAllVotedHelp;

  /// No description provided for @roundShowResult.
  ///
  /// In en, this message translates to:
  /// **'Show the result'**
  String get roundShowResult;

  /// No description provided for @roundSkipVoting.
  ///
  /// In en, this message translates to:
  /// **'Finish with these votes'**
  String get roundSkipVoting;

  /// No description provided for @roundResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Round {number} result'**
  String roundResultTitle(int number);

  /// No description provided for @roundImposterEscaped.
  ///
  /// In en, this message translates to:
  /// **'The imposter escaped!'**
  String get roundImposterEscaped;

  /// No description provided for @roundImposterCaught.
  ///
  /// In en, this message translates to:
  /// **'You caught the imposter!'**
  String get roundImposterCaught;

  /// No description provided for @roundImposterDeleted.
  ///
  /// In en, this message translates to:
  /// **'The imposter deleted their account.'**
  String get roundImposterDeleted;

  /// No description provided for @roundNeedsMorePlayers.
  ///
  /// In en, this message translates to:
  /// **'You need at least 4 players online to start the next round.'**
  String get roundNeedsMorePlayers;

  /// No description provided for @roundEndGame.
  ///
  /// In en, this message translates to:
  /// **'End game'**
  String get roundEndGame;

  /// No description provided for @roundWaitingToJoin.
  ///
  /// In en, this message translates to:
  /// **'You’ll join in the next round.'**
  String get roundWaitingToJoin;

  /// No description provided for @roundImposterVotes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No votes out of {total}} =1{1 vote out of {total}} other{{count} votes out of {total}}}'**
  String roundImposterVotes(int count, int total);

  /// No description provided for @roundWordWas.
  ///
  /// In en, this message translates to:
  /// **'The word was: {word}'**
  String roundWordWas(String word);

  /// No description provided for @roundRanking.
  ///
  /// In en, this message translates to:
  /// **'Ranking'**
  String get roundRanking;

  /// No description provided for @roundAfterRounds.
  ///
  /// In en, this message translates to:
  /// **'After round {number} of {total}'**
  String roundAfterRounds(int number, int total);

  /// No description provided for @roundGainSemantics.
  ///
  /// In en, this message translates to:
  /// **'Won {points} points this round'**
  String roundGainSemantics(int points);

  /// No description provided for @roundNext.
  ///
  /// In en, this message translates to:
  /// **'Next round'**
  String get roundNext;

  /// No description provided for @roundYourWord.
  ///
  /// In en, this message translates to:
  /// **'Your word (tap to hide)'**
  String get roundYourWord;

  /// No description provided for @roundYourRole.
  ///
  /// In en, this message translates to:
  /// **'Your role (tap to hide)'**
  String get roundYourRole;

  /// No description provided for @roundCardHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get roundCardHidden;

  /// No description provided for @roundTapToShow.
  ///
  /// In en, this message translates to:
  /// **'Tap to see your role'**
  String get roundTapToShow;

  /// No description provided for @chatAsking.
  ///
  /// In en, this message translates to:
  /// **'Asking {name}'**
  String chatAsking(String name);

  /// No description provided for @chatYouAsked.
  ///
  /// In en, this message translates to:
  /// **'You asked {name}'**
  String chatYouAsked(String name);

  /// No description provided for @chatAsksYou.
  ///
  /// In en, this message translates to:
  /// **'{name} asks you'**
  String chatAsksYou(String name);

  /// No description provided for @chatAsksPlayer.
  ///
  /// In en, this message translates to:
  /// **'{sender} asks {recipient}'**
  String chatAsksPlayer(String sender, String recipient);

  /// No description provided for @chatWaitingForAnswer.
  ///
  /// In en, this message translates to:
  /// **'{name} is waiting for your answer'**
  String chatWaitingForAnswer(String name);

  /// No description provided for @chatWriteAnswer.
  ///
  /// In en, this message translates to:
  /// **'Write your answer to {name}'**
  String chatWriteAnswer(String name);

  /// No description provided for @chatWriteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Write your question'**
  String get chatWriteQuestion;

  /// No description provided for @chatQuestionMark.
  ///
  /// In en, this message translates to:
  /// **'?'**
  String get chatQuestionMark;

  /// No description provided for @chatDismissPrompt.
  ///
  /// In en, this message translates to:
  /// **'Close question prompt'**
  String get chatDismissPrompt;

  /// No description provided for @chatQuestionWaiting.
  ///
  /// In en, this message translates to:
  /// **'Question waiting'**
  String get chatQuestionWaiting;

  /// No description provided for @errInvalidChatTarget.
  ///
  /// In en, this message translates to:
  /// **'That player or question is no longer available.'**
  String get errInvalidChatTarget;

  /// No description provided for @talkYourWord.
  ///
  /// In en, this message translates to:
  /// **'Your word'**
  String get talkYourWord;

  /// No description provided for @talkYourRole.
  ///
  /// In en, this message translates to:
  /// **'Your role'**
  String get talkYourRole;

  /// No description provided for @chatFormerPlayer.
  ///
  /// In en, this message translates to:
  /// **'a former player'**
  String get chatFormerPlayer;

  /// No description provided for @roundWriteHint.
  ///
  /// In en, this message translates to:
  /// **'Write your hint'**
  String get roundWriteHint;

  /// No description provided for @roundVoteNow.
  ///
  /// In en, this message translates to:
  /// **'Vote now'**
  String get roundVoteNow;

  /// No description provided for @profileTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get profileTabTitle;

  /// No description provided for @profileChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get profileChange;

  /// No description provided for @profileFriendCode.
  ///
  /// In en, this message translates to:
  /// **'Friend code'**
  String get profileFriendCode;

  /// No description provided for @profileGames.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get profileGames;

  /// No description provided for @profileWins.
  ///
  /// In en, this message translates to:
  /// **'Wins'**
  String get profileWins;

  /// No description provided for @profileSecureTitle.
  ///
  /// In en, this message translates to:
  /// **'Save your progress'**
  String get profileSecureTitle;

  /// No description provided for @profileSecureBody.
  ///
  /// In en, this message translates to:
  /// **'Your points and friends on any phone'**
  String get profileSecureBody;

  /// No description provided for @arenaTitle.
  ///
  /// In en, this message translates to:
  /// **'Arena'**
  String get arenaTitle;

  /// No description provided for @cupsHookTitle.
  ///
  /// In en, this message translates to:
  /// **'Who will grab the cup?'**
  String get cupsHookTitle;

  /// No description provided for @cupsHookBody.
  ///
  /// In en, this message translates to:
  /// **'Play for two weeks. Your best 5 games count.'**
  String get cupsHookBody;

  /// No description provided for @cupYourPlace.
  ///
  /// In en, this message translates to:
  /// **'Your place'**
  String get cupYourPlace;

  /// No description provided for @tabPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get tabPlay;

  /// No description provided for @tabCrew.
  ///
  /// In en, this message translates to:
  /// **'Crew'**
  String get tabCrew;

  /// No description provided for @homeOpenRoom.
  ///
  /// In en, this message translates to:
  /// **'Open a room'**
  String get homeOpenRoom;

  /// No description provided for @homeEnterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter a code'**
  String get homeEnterCode;

  /// No description provided for @homeInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'New round with {name}!'**
  String homeInviteTitle(String name);

  /// No description provided for @homeInviteBody.
  ///
  /// In en, this message translates to:
  /// **'Catch or get caught?'**
  String get homeInviteBody;

  /// No description provided for @homeInviteEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get homeInviteEnter;

  /// No description provided for @lampTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn the lamp off'**
  String get lampTurnOff;

  /// No description provided for @lampTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn the lamp on'**
  String get lampTurnOn;

  /// No description provided for @homeCupLastDay.
  ///
  /// In en, this message translates to:
  /// **'Last day of {name}!'**
  String homeCupLastDay(String name);

  /// No description provided for @homeCupSoon.
  ///
  /// In en, this message translates to:
  /// **'{name} ends soon!'**
  String homeCupSoon(String name);

  /// No description provided for @homeCupFirst.
  ///
  /// In en, this message translates to:
  /// **'You are first! Hold your place'**
  String get homeCupFirst;

  /// No description provided for @homeCupPlace.
  ///
  /// In en, this message translates to:
  /// **'{place, plural, =2{You are in 2nd place} other{You are in place {place}}}'**
  String homeCupPlace(int place);

  /// No description provided for @homeChallengeGoal.
  ///
  /// In en, this message translates to:
  /// **'Finish the challenge, {timeLeft}'**
  String homeChallengeGoal(String timeLeft);

  /// No description provided for @challengeLeftRounds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One round to go!} other{{count} rounds to go!}}'**
  String challengeLeftRounds(int count);

  /// No description provided for @challengeLeftGames.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One game to go!} other{{count} games to go!}}'**
  String challengeLeftGames(int count);

  /// No description provided for @challengeLeftCategories.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One category to go!} other{{count} categories to go!}}'**
  String challengeLeftCategories(int count);

  /// No description provided for @challengeLeftImpostors.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One imposter to go!} other{{count} imposters to go!}}'**
  String challengeLeftImpostors(int count);

  /// No description provided for @challengeLeftPoints.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One point to go!} other{{count} points to go!}}'**
  String challengeLeftPoints(int count);

  /// No description provided for @challengeLeftPlayers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One player to go!} other{{count} players to go!}}'**
  String challengeLeftPlayers(int count);

  /// No description provided for @challengeLeftFriends.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One friend to go!} other{{count} friends to go!}}'**
  String challengeLeftFriends(int count);

  /// No description provided for @homeChallengeSpotOne.
  ///
  /// In en, this message translates to:
  /// **'Spot them to finish, {timeLeft}'**
  String homeChallengeSpotOne(String timeLeft);

  /// No description provided for @errTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes. Wait a little, then try again.'**
  String get errTooManyAttempts;

  /// No description provided for @endGameShowScores.
  ///
  /// In en, this message translates to:
  /// **'End the game and show the scores'**
  String get endGameShowScores;

  /// No description provided for @phaseStepWord.
  ///
  /// In en, this message translates to:
  /// **'Word'**
  String get phaseStepWord;

  /// No description provided for @phaseStepTalk.
  ///
  /// In en, this message translates to:
  /// **'Talk'**
  String get phaseStepTalk;

  /// No description provided for @phaseStepVote.
  ///
  /// In en, this message translates to:
  /// **'Vote'**
  String get phaseStepVote;

  /// No description provided for @phaseStepResult.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get phaseStepResult;

  /// No description provided for @phaseStepLabel.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}: {name}'**
  String phaseStepLabel(int step, int total, String name);

  /// No description provided for @voteTapSuspect.
  ///
  /// In en, this message translates to:
  /// **'Tap the one you suspect'**
  String get voteTapSuspect;

  /// No description provided for @voteConfirmOrChange.
  ///
  /// In en, this message translates to:
  /// **'Confirm, or tap someone else'**
  String get voteConfirmOrChange;

  /// No description provided for @voteSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Your vote is in'**
  String get voteSentTitle;

  /// No description provided for @voteSentHelp.
  ///
  /// In en, this message translates to:
  /// **'Nothing left for you to do'**
  String get voteSentHelp;

  /// No description provided for @voteWaitingFor.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {count}'**
  String voteWaitingFor(int count);

  /// No description provided for @voteFaceVoted.
  ///
  /// In en, this message translates to:
  /// **'Voted'**
  String get voteFaceVoted;

  /// No description provided for @voteFaceThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking'**
  String get voteFaceThinking;

  /// No description provided for @voteSuspectPicked.
  ///
  /// In en, this message translates to:
  /// **'Picked'**
  String get voteSuspectPicked;

  /// No description provided for @profileBadges.
  ///
  /// In en, this message translates to:
  /// **'Badges'**
  String get profileBadges;

  /// No description provided for @statsOnlineOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'Wins, escapes and spotted imposters count from Online games only'**
  String get statsOnlineOnlyNote;

  /// No description provided for @profileWinsOnlineNote.
  ///
  /// In en, this message translates to:
  /// **'Wins count from Online games only'**
  String get profileWinsOnlineNote;

  /// No description provided for @badgeOnlineOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'Counts Online games only'**
  String get badgeOnlineOnlyNote;

  /// No description provided for @rulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Crew rules'**
  String get rulesTitle;

  /// No description provided for @rulesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Just 4 things so everyone has fun'**
  String get rulesSubtitle;

  /// No description provided for @rulesPointJokes.
  ///
  /// In en, this message translates to:
  /// **'Keep the jokes free of insults'**
  String get rulesPointJokes;

  /// No description provided for @rulesPointHarass.
  ///
  /// In en, this message translates to:
  /// **'Don\'t harass or threaten anyone'**
  String get rulesPointHarass;

  /// No description provided for @rulesPointDetails.
  ///
  /// In en, this message translates to:
  /// **'Don\'t share your details or anyone else\'s'**
  String get rulesPointDetails;

  /// No description provided for @rulesPointSuspend.
  ///
  /// In en, this message translates to:
  /// **'Breaking the rules can suspend your account'**
  String get rulesPointSuspend;

  /// No description provided for @rulesReadFull.
  ///
  /// In en, this message translates to:
  /// **'Read the full rules'**
  String get rulesReadFull;

  /// No description provided for @rulesUsageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Optional: usage and crash reports, no chat or words'**
  String get rulesUsageSubtitle;

  /// No description provided for @rulesAgree.
  ///
  /// In en, this message translates to:
  /// **'I agree to the rules'**
  String get rulesAgree;

  /// No description provided for @rulesDecline.
  ///
  /// In en, this message translates to:
  /// **'I don\'t agree'**
  String get rulesDecline;

  /// No description provided for @rulesDeclineTitle.
  ///
  /// In en, this message translates to:
  /// **'Without agreeing, we can\'t play'**
  String get rulesDeclineTitle;

  /// No description provided for @rulesDeclineBodyAccount.
  ///
  /// In en, this message translates to:
  /// **'The rules protect everyone in the room, and your account stays as it is.'**
  String get rulesDeclineBodyAccount;

  /// No description provided for @rulesDeclineBodyGuest.
  ///
  /// In en, this message translates to:
  /// **'The rules protect everyone in the room.'**
  String get rulesDeclineBodyGuest;

  /// No description provided for @rulesBackToRules.
  ///
  /// In en, this message translates to:
  /// **'Back to the rules'**
  String get rulesBackToRules;

  /// No description provided for @rulesSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get rulesSignOut;

  /// No description provided for @rulesDeleteMyAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get rulesDeleteMyAccount;

  /// No description provided for @rulesFullTitle.
  ///
  /// In en, this message translates to:
  /// **'Playing rules'**
  String get rulesFullTitle;

  /// No description provided for @rulesBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get rulesBack;

  /// No description provided for @rulesBannedTitle.
  ///
  /// In en, this message translates to:
  /// **'What you can\'t write'**
  String get rulesBannedTitle;

  /// No description provided for @rulesBannedBody.
  ///
  /// In en, this message translates to:
  /// **'Insults, harassment, threats, sexual talk, racism or mocking someone\'s religion, looks or disability, and spam links and ads.'**
  String get rulesBannedBody;

  /// No description provided for @rulesScopeTitle.
  ///
  /// In en, this message translates to:
  /// **'What these rules cover'**
  String get rulesScopeTitle;

  /// No description provided for @rulesScopeBody.
  ///
  /// In en, this message translates to:
  /// **'Your name, chat, hints, cup names, and player names on a shared phone.'**
  String get rulesScopeBody;

  /// No description provided for @rulesPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your privacy and other people\'s'**
  String get rulesPrivacyTitle;

  /// No description provided for @rulesPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'Don\'t write a phone number, address or password, and don\'t pretend to be someone else.'**
  String get rulesPrivacyBody;

  /// No description provided for @rulesBotheredTitle.
  ///
  /// In en, this message translates to:
  /// **'If someone bothers you'**
  String get rulesBotheredTitle;

  /// No description provided for @rulesBotheredBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the dots next to their name or message to report, mute or block them.'**
  String get rulesBotheredBody;

  /// No description provided for @rulesBreakersTitle.
  ///
  /// In en, this message translates to:
  /// **'If someone breaks the rules'**
  String get rulesBreakersTitle;

  /// No description provided for @rulesBreakersBody.
  ///
  /// In en, this message translates to:
  /// **'We review reports. We may delete the text or suspend the account.'**
  String get rulesBreakersBody;

  /// No description provided for @rulesAgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get rulesAgeTitle;

  /// No description provided for @rulesAgeBody.
  ///
  /// In en, this message translates to:
  /// **'The game is for ages 13 and up.'**
  String get rulesAgeBody;

  /// No description provided for @rulesContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get rulesContactTitle;

  /// No description provided for @rulesContactBody.
  ///
  /// In en, this message translates to:
  /// **'Have a question, or think your account was suspended by mistake? Write to us at:'**
  String get rulesContactBody;

  /// No description provided for @emailCopied.
  ///
  /// In en, this message translates to:
  /// **'Email copied'**
  String get emailCopied;

  /// No description provided for @framesTitle.
  ///
  /// In en, this message translates to:
  /// **'Your frame'**
  String get framesTitle;

  /// No description provided for @framesEarnSection.
  ///
  /// In en, this message translates to:
  /// **'Earn it by playing'**
  String get framesEarnSection;

  /// No description provided for @framesOnlineOnly.
  ///
  /// In en, this message translates to:
  /// **'Online only'**
  String get framesOnlineOnly;

  /// No description provided for @framesPackSection.
  ///
  /// In en, this message translates to:
  /// **'Crowns'**
  String get framesPackSection;

  /// No description provided for @framesFlameSection.
  ///
  /// In en, this message translates to:
  /// **'Flame picture'**
  String get framesFlameSection;

  /// No description provided for @framesSoon.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get framesSoon;

  /// No description provided for @framesInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get framesInUse;

  /// No description provided for @framesLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get framesLocked;

  /// No description provided for @framePlain.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get framePlain;

  /// No description provided for @frameLaurel.
  ///
  /// In en, this message translates to:
  /// **'Golden laurel'**
  String get frameLaurel;

  /// No description provided for @frameMoon.
  ///
  /// In en, this message translates to:
  /// **'Night moon'**
  String get frameMoon;

  /// No description provided for @frameCrown.
  ///
  /// In en, this message translates to:
  /// **'King\'s crown'**
  String get frameCrown;

  /// No description provided for @frameIce.
  ///
  /// In en, this message translates to:
  /// **'Ice crown'**
  String get frameIce;

  /// No description provided for @frameFlowers.
  ///
  /// In en, this message translates to:
  /// **'Flower crown'**
  String get frameFlowers;

  /// No description provided for @framesGamesProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total, plural, =1{1 game} other{{total} games}}'**
  String framesGamesProgress(int done, int total);

  /// No description provided for @framesWeeksProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total, plural, =1{1 week} other{{total} weeks}}'**
  String framesWeeksProgress(int done, int total);

  /// No description provided for @framesDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String framesDays(int count);

  /// No description provided for @framesDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day left} other{{count} days left}}'**
  String framesDaysLeft(int count);

  /// No description provided for @framesFlameLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Play two weeks in a row'**
  String get framesFlameLockedTitle;

  /// No description provided for @framesFlameLockedHint.
  ///
  /// In en, this message translates to:
  /// **'Two challenges each week unlock it for {days}'**
  String framesFlameLockedHint(String days);

  /// No description provided for @framesFlameInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get framesFlameInUse;

  /// No description provided for @framesFlameUse.
  ///
  /// In en, this message translates to:
  /// **'Use it'**
  String get framesFlameUse;

  /// No description provided for @framesFlameStop.
  ///
  /// In en, this message translates to:
  /// **'Stop using'**
  String get framesFlameStop;

  /// No description provided for @framesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Frames are locked for now. Try again in a bit.'**
  String get framesUnavailable;

  /// No description provided for @framesSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your choice. Try again.'**
  String get framesSaveFailed;

  /// No description provided for @framesEarnedTitle.
  ///
  /// In en, this message translates to:
  /// **'You earned {name}'**
  String framesEarnedTitle(String name);

  /// No description provided for @framesEarnedLaurel.
  ///
  /// In en, this message translates to:
  /// **'You played 30 games with the crew. The frame is yours for good.'**
  String get framesEarnedLaurel;

  /// No description provided for @framesEarnedMoon.
  ///
  /// In en, this message translates to:
  /// **'You finished two challenges a week for 4 weeks in a row. The frame is yours for good.'**
  String get framesEarnedMoon;

  /// No description provided for @framesFlameEarnedTitle.
  ///
  /// In en, this message translates to:
  /// **'You unlocked the flame picture'**
  String get framesFlameEarnedTitle;

  /// No description provided for @framesFlameEarned.
  ///
  /// In en, this message translates to:
  /// **'It stays with you for {days}, and you can use it whenever you like.'**
  String framesFlameEarned(String days);

  /// No description provided for @framesUseIt.
  ///
  /// In en, this message translates to:
  /// **'Use it'**
  String get framesUseIt;

  /// No description provided for @playerOptionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Options for {name}'**
  String playerOptionsLabel(String name);

  /// No description provided for @reportMuteTitle.
  ///
  /// In en, this message translates to:
  /// **'Mute messages'**
  String get reportMuteTitle;

  /// No description provided for @reportMuteBody.
  ///
  /// In en, this message translates to:
  /// **'Only you stop seeing them. The game goes on as usual.'**
  String get reportMuteBody;

  /// No description provided for @reportSendTitle.
  ///
  /// In en, this message translates to:
  /// **'Send a report'**
  String get reportSendTitle;

  /// No description provided for @reportSendBody.
  ///
  /// In en, this message translates to:
  /// **'Reports are private. The player isn\'t told who sent it.'**
  String get reportSendBody;

  /// No description provided for @reportBlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get reportBlockTitle;

  /// No description provided for @reportBlockBody.
  ///
  /// In en, this message translates to:
  /// **'Messages stay hidden, and there are no friend requests or invites between you.'**
  String get reportBlockBody;

  /// No description provided for @reportClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get reportClose;

  /// No description provided for @reportBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get reportBack;

  /// No description provided for @reportReasonsTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s the problem?'**
  String get reportReasonsTitle;

  /// No description provided for @reportReasonAbuse.
  ///
  /// In en, this message translates to:
  /// **'Insults or hurtful words'**
  String get reportReasonAbuse;

  /// No description provided for @reportReasonHarassment.
  ///
  /// In en, this message translates to:
  /// **'Harassment or threats'**
  String get reportReasonHarassment;

  /// No description provided for @reportReasonName.
  ///
  /// In en, this message translates to:
  /// **'Inappropriate name'**
  String get reportReasonName;

  /// No description provided for @reportReasonSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam or ads'**
  String get reportReasonSpam;

  /// No description provided for @reportReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get reportReasonOther;

  /// No description provided for @reportSendButton.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get reportSendButton;

  /// No description provided for @reportSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Report sent'**
  String get reportSentTitle;

  /// No description provided for @reportSentBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ll review it. Blocking also hides the messages.'**
  String get reportSentBody;

  /// No description provided for @reportKeepOpen.
  ///
  /// In en, this message translates to:
  /// **'No, that\'s enough'**
  String get reportKeepOpen;

  /// No description provided for @reportMutedNotice.
  ///
  /// In en, this message translates to:
  /// **'Messages from {name} are muted'**
  String reportMutedNotice(String name);

  /// No description provided for @reportBlockedNotice.
  ///
  /// In en, this message translates to:
  /// **'Blocked: {name}'**
  String reportBlockedNotice(String name);

  /// No description provided for @seasonFrameRoyal.
  ///
  /// In en, this message translates to:
  /// **'Royal frame'**
  String get seasonFrameRoyal;

  /// No description provided for @seasonRoadTitle.
  ///
  /// In en, this message translates to:
  /// **'Month road'**
  String get seasonRoadTitle;

  /// No description provided for @seasonAlbumTitle.
  ///
  /// In en, this message translates to:
  /// **'Season album'**
  String get seasonAlbumTitle;

  /// No description provided for @seasonPharaohsName.
  ///
  /// In en, this message translates to:
  /// **'Pharaohs season'**
  String get seasonPharaohsName;

  /// No description provided for @seasonPharaohsShort.
  ///
  /// In en, this message translates to:
  /// **'Pharaohs'**
  String get seasonPharaohsShort;

  /// No description provided for @seasonItemMummy.
  ///
  /// In en, this message translates to:
  /// **'Cheeky Mummy'**
  String get seasonItemMummy;

  /// No description provided for @seasonItemHippo.
  ///
  /// In en, this message translates to:
  /// **'Blue Hippo'**
  String get seasonItemHippo;

  /// No description provided for @seasonItemCroc.
  ///
  /// In en, this message translates to:
  /// **'Nile Crocodile'**
  String get seasonItemCroc;

  /// No description provided for @seasonItemPyramid.
  ///
  /// In en, this message translates to:
  /// **'Pyramid Dance'**
  String get seasonItemPyramid;

  /// No description provided for @seasonItemCat.
  ///
  /// In en, this message translates to:
  /// **'Pharaoh Cat'**
  String get seasonItemCat;

  /// No description provided for @seasonStepsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 step left to the coin bag} other{{count} steps left to the coin bag}}'**
  String seasonStepsLeft(int count);

  /// No description provided for @seasonRoadDone.
  ///
  /// In en, this message translates to:
  /// **'You finished the road and got the bag'**
  String get seasonRoadDone;

  /// No description provided for @seasonRuleDaily.
  ///
  /// In en, this message translates to:
  /// **'Open the game every day'**
  String get seasonRuleDaily;

  /// No description provided for @seasonRuleDailyGain.
  ///
  /// In en, this message translates to:
  /// **'1 step and 3 coins'**
  String get seasonRuleDailyGain;

  /// No description provided for @seasonRuleWeekend.
  ///
  /// In en, this message translates to:
  /// **'Play online on the weekend'**
  String get seasonRuleWeekend;

  /// No description provided for @seasonRuleWeekendGain.
  ///
  /// In en, this message translates to:
  /// **'up to 2 extra steps'**
  String get seasonRuleWeekendGain;

  /// No description provided for @seasonRoadSummary.
  ///
  /// In en, this message translates to:
  /// **'You are on step {step} of 30. Prizes are on steps 7, 10, 14, 20, 21 and 30'**
  String seasonRoadSummary(int step);

  /// No description provided for @seasonRoadWhich.
  ///
  /// In en, this message translates to:
  /// **'The road that moves'**
  String get seasonRoadWhich;

  /// No description provided for @seasonRoadChangeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change the road. Try again.'**
  String get seasonRoadChangeFailed;

  /// No description provided for @seasonGainCoins.
  ///
  /// In en, this message translates to:
  /// **'You got {coins} coins'**
  String seasonGainCoins(int coins);

  /// No description provided for @seasonGainSteps.
  ///
  /// In en, this message translates to:
  /// **'You got {steps, plural, =1{1 step} other{{steps} steps}}'**
  String seasonGainSteps(int steps);

  /// No description provided for @seasonGainBoth.
  ///
  /// In en, this message translates to:
  /// **'You got {coins} coins and {steps, plural, =1{1 step} other{{steps} steps}}'**
  String seasonGainBoth(int coins, int steps);

  /// No description provided for @seasonUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Seasons are not available right now'**
  String get seasonUnavailable;

  /// No description provided for @seasonStartsOn.
  ///
  /// In en, this message translates to:
  /// **'Starts {day} {month, select, 1{January} 2{February} 3{March} 4{April} 5{May} 6{June} 7{July} 8{August} 9{September} 10{October} 11{November} 12{December} other{}}'**
  String seasonStartsOn(int day, String month);

  /// No description provided for @seasonNotStarted.
  ///
  /// In en, this message translates to:
  /// **'This season has not started yet'**
  String get seasonNotStarted;

  /// No description provided for @seasonNoRoad.
  ///
  /// In en, this message translates to:
  /// **'No road is open right now'**
  String get seasonNoRoad;

  /// No description provided for @seasonLegendaryHint.
  ///
  /// In en, this message translates to:
  /// **'Legendary. It opens when you finish the set and the month road'**
  String get seasonLegendaryHint;

  /// No description provided for @seasonOwned.
  ///
  /// In en, this message translates to:
  /// **'Yours'**
  String get seasonOwned;

  /// No description provided for @seasonRoyalNote.
  ///
  /// In en, this message translates to:
  /// **'A gift at step 20 of the month road'**
  String get seasonRoyalNote;

  /// No description provided for @seasonStep20.
  ///
  /// In en, this message translates to:
  /// **'Step 20 of the month road'**
  String get seasonStep20;

  /// No description provided for @seasonBuyAll.
  ///
  /// In en, this message translates to:
  /// **'Get the whole set'**
  String get seasonBuyAll;

  /// No description provided for @seasonSoon.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get seasonSoon;

  /// No description provided for @seasonLegendaryNote.
  ///
  /// In en, this message translates to:
  /// **'The Pharaoh Cat is not for sale. You earn it by playing'**
  String get seasonLegendaryNote;

  /// No description provided for @seasonItemForSale.
  ///
  /// In en, this message translates to:
  /// **'{name}, {price} coins'**
  String seasonItemForSale(String name, int price);

  /// No description provided for @seasonItemOwned.
  ///
  /// In en, this message translates to:
  /// **'{name}, yours'**
  String seasonItemOwned(String name);

  /// No description provided for @seasonBuyTitle.
  ///
  /// In en, this message translates to:
  /// **'Buy {name}?'**
  String seasonBuyTitle(String name);

  /// No description provided for @seasonBuyConfirm.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get seasonBuyConfirm;

  /// No description provided for @seasonBought.
  ///
  /// In en, this message translates to:
  /// **'{name} is yours now'**
  String seasonBought(String name);

  /// No description provided for @seasonWearNow.
  ///
  /// In en, this message translates to:
  /// **'Wear it now'**
  String get seasonWearNow;

  /// No description provided for @seasonWearFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change your picture. Try again.'**
  String get seasonWearFailed;

  /// No description provided for @seasonNeedMore.
  ///
  /// In en, this message translates to:
  /// **'You need {missing} more coins'**
  String seasonNeedMore(int missing);

  /// No description provided for @seasonPriceChanged.
  ///
  /// In en, this message translates to:
  /// **'The price changed. Check it and try again'**
  String get seasonPriceChanged;

  /// No description provided for @seasonAlreadyOwned.
  ///
  /// In en, this message translates to:
  /// **'You already have this'**
  String get seasonAlreadyOwned;

  /// No description provided for @seasonActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get seasonActionFailed;

  /// No description provided for @seasonAvatarSection.
  ///
  /// In en, this message translates to:
  /// **'Season characters'**
  String get seasonAvatarSection;

  /// No description provided for @seasonAlbumTagline.
  ///
  /// In en, this message translates to:
  /// **'Finish a season and get a legendary character'**
  String get seasonAlbumTagline;

  /// No description provided for @seasonComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get seasonComplete;

  /// No description provided for @seasonOwnedCount.
  ///
  /// In en, this message translates to:
  /// **'{owned} of {total}'**
  String seasonOwnedCount(int owned, int total);

  /// No description provided for @seasonAlbumCard.
  ///
  /// In en, this message translates to:
  /// **'{name}, {owned} of {total}'**
  String seasonAlbumCard(String name, int owned, int total);

  /// No description provided for @seasonAlbumCardComplete.
  ///
  /// In en, this message translates to:
  /// **'{name}, complete'**
  String seasonAlbumCardComplete(String name);

  /// No description provided for @seasonAlbumUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This album is not available'**
  String get seasonAlbumUnavailable;

  /// No description provided for @seasonCoinsBalance.
  ///
  /// In en, this message translates to:
  /// **'{coins} coins'**
  String seasonCoinsBalance(int coins);

  /// No description provided for @seasonMilestoneCoins.
  ///
  /// In en, this message translates to:
  /// **'You got {coins} coins'**
  String seasonMilestoneCoins(int coins);

  /// No description provided for @seasonMilestoneBody.
  ///
  /// In en, this message translates to:
  /// **'You reached step {step} of the month road'**
  String seasonMilestoneBody(int step);

  /// No description provided for @seasonMilestoneGold.
  ///
  /// In en, this message translates to:
  /// **'Your name is gold now'**
  String get seasonMilestoneGold;

  /// No description provided for @seasonMilestoneRoyal.
  ///
  /// In en, this message translates to:
  /// **'You got the Royal frame'**
  String get seasonMilestoneRoyal;

  /// No description provided for @seasonLegendaryEarned.
  ///
  /// In en, this message translates to:
  /// **'You got the Pharaoh Cat'**
  String get seasonLegendaryEarned;

  /// No description provided for @seasonLegendaryEarnedBody.
  ///
  /// In en, this message translates to:
  /// **'You finished the set and the month road'**
  String get seasonLegendaryEarnedBody;

  /// No description provided for @seasonNameSticker.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get seasonNameSticker;

  /// No description provided for @seasonBuyPays.
  ///
  /// In en, this message translates to:
  /// **'You pay'**
  String get seasonBuyPays;

  /// No description provided for @seasonBuyKeep.
  ///
  /// In en, this message translates to:
  /// **'You keep'**
  String get seasonBuyKeep;

  /// No description provided for @seasonWorn.
  ///
  /// In en, this message translates to:
  /// **'Wearing {name}'**
  String seasonWorn(String name);

  /// No description provided for @seasonSwitchOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get seasonSwitchOn;

  /// No description provided for @seasonSwitchOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get seasonSwitchOff;

  /// No description provided for @seasonNameColorTitle.
  ///
  /// In en, this message translates to:
  /// **'Your name colour'**
  String get seasonNameColorTitle;

  /// No description provided for @seasonNameColorNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get seasonNameColorNormal;

  /// No description provided for @seasonNameColorGold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get seasonNameColorGold;

  /// No description provided for @seasonStep10.
  ///
  /// In en, this message translates to:
  /// **'Step 10 of the month road'**
  String get seasonStep10;

  /// No description provided for @appIconTitle.
  ///
  /// In en, this message translates to:
  /// **'App icon'**
  String get appIconTitle;

  /// No description provided for @appIconFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get appIconFree;

  /// No description provided for @appIconPack.
  ///
  /// In en, this message translates to:
  /// **'Mystery Collection'**
  String get appIconPack;

  /// No description provided for @appIconSoon.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get appIconSoon;

  /// No description provided for @appIconUse.
  ///
  /// In en, this message translates to:
  /// **'Use it'**
  String get appIconUse;

  /// No description provided for @appIconInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get appIconInUse;

  /// No description provided for @appIconPackSoon.
  ///
  /// In en, this message translates to:
  /// **'The pack is coming soon'**
  String get appIconPackSoon;

  /// No description provided for @appIconNote.
  ///
  /// In en, this message translates to:
  /// **'The game will close to change its icon. Just open it again. If it is on your home screen, you may need to add it again.'**
  String get appIconNote;

  /// No description provided for @appIconFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t change the icon. Try again.'**
  String get appIconFailed;

  /// No description provided for @appIconChanged.
  ///
  /// In en, this message translates to:
  /// **'Icon changed. It may take a few seconds to show.'**
  String get appIconChanged;

  /// No description provided for @appIconClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get appIconClassic;

  /// No description provided for @appIconSunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get appIconSunset;

  /// No description provided for @appIconNight.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get appIconNight;

  /// No description provided for @appIconDoor.
  ///
  /// In en, this message translates to:
  /// **'Behind the Door'**
  String get appIconDoor;

  /// No description provided for @appIconFace.
  ///
  /// In en, this message translates to:
  /// **'Disguise'**
  String get appIconFace;

  /// No description provided for @appIconShadow.
  ///
  /// In en, this message translates to:
  /// **'Shadow'**
  String get appIconShadow;

  /// No description provided for @appIconLens.
  ///
  /// In en, this message translates to:
  /// **'The Lens'**
  String get appIconLens;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Time to update'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredBody.
  ///
  /// In en, this message translates to:
  /// **'Your version is too old to play with your friends. Update it and get back to the game.'**
  String get updateRequiredBody;

  /// No description provided for @updateRequiredAskFriend.
  ///
  /// In en, this message translates to:
  /// **'Ask the friend who sent you the game for the new version.'**
  String get updateRequiredAskFriend;

  /// No description provided for @updateRequiredUpdateNow.
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get updateRequiredUpdateNow;

  /// No description provided for @updateRequiredTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get updateRequiredTryAgain;

  /// No description provided for @updateRequiredStillOld.
  ///
  /// In en, this message translates to:
  /// **'This version is still too old.'**
  String get updateRequiredStillOld;

  /// No description provided for @updateRequiredNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check right now. Try again in a moment.'**
  String get updateRequiredNoAnswer;

  /// No description provided for @roomClosedNotice.
  ///
  /// In en, this message translates to:
  /// **'The room was closed. Returning to home.'**
  String get roomClosedNotice;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
