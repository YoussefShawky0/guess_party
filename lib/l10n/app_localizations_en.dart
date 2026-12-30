// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Guess Party';

  @override
  String get bootstrapErrorTitle => 'Guess Party could not start';

  @override
  String get settings => 'Settings';

  @override
  String get settingsGuestAccount => 'Guest account';

  @override
  String get howToPlay => 'How to Play';

  @override
  String get soundEffects => 'Sounds';

  @override
  String get vibration => 'Vibration';

  @override
  String get settingsSoundOn => 'On';

  @override
  String get settingsSoundOff => 'Off';

  @override
  String get settingsVibrationOn => 'On';

  @override
  String get settingsVibrationOff => 'Off';

  @override
  String get language => 'Language';

  @override
  String get systemDefaultLanguage => 'Like phone';

  @override
  String get theme => 'Theme';

  @override
  String get dark => 'Dark';

  @override
  String get light => 'Light';

  @override
  String get systemDefault => 'Like phone';

  @override
  String get deleteAccount => 'Delete Account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountMessage =>
      'This permanently removes your account and associated game data. This action cannot be undone.';

  @override
  String get deleteAccountFailed => 'Account deletion failed';

  @override
  String get appVersion => 'Version';

  @override
  String get developer => 'Developer';

  @override
  String get checkForUpdates => 'Check for Updates';

  @override
  String get privacyPolicy => 'Privacy';

  @override
  String get updateAvailable => 'Update Available';

  @override
  String get updateAvailableMessage =>
      'A new version of Guess Party is available. Would you like to update now?';

  @override
  String get later => 'Later';

  @override
  String get update => 'Update';

  @override
  String get updateNow => 'Update Now';

  @override
  String get ok => 'OK';

  @override
  String get gotIt => 'Got it!';

  @override
  String get cancel => 'Cancel';

  @override
  String get submit => 'Submit';

  @override
  String get retry => 'Retry';

  @override
  String get goBack => 'Go Back';

  @override
  String get goHome => 'Go Home';

  @override
  String get leave => 'Leave';

  @override
  String get exit => 'Exit';

  @override
  String get skip => 'Skip';

  @override
  String get game => 'Game';

  @override
  String get sharedDeviceGame => 'Shared-Device Game';

  @override
  String get preparing => 'Preparing...';

  @override
  String get createRoom => 'Create Room';

  @override
  String get modeOnlineLabel => 'Online';

  @override
  String get modeSharedLabel => 'Shared device';

  @override
  String get modeOnlineHint => 'Everyone on their own phone. 4 to 10 players.';

  @override
  String get modeSharedHint => 'One phone goes around. Needs internet.';

  @override
  String get createCategoryQuestion => 'What will you play?';

  @override
  String createAllCategories(int count) {
    return 'All categories ($count)';
  }

  @override
  String get createPreviousCategory => 'Previous category';

  @override
  String get createNextCategory => 'Next category';

  @override
  String get createRoundsTile => 'Rounds';

  @override
  String get createHintTile => 'Hint time';

  @override
  String get createPlayersTile => 'Players';

  @override
  String createUpTo(int count) {
    return 'Up to $count';
  }

  @override
  String get createSurpriseUs => 'Surprise us';

  @override
  String get createCategoriesEmpty => 'No categories are available right now.';

  @override
  String get createBlockedCategories => 'Categories are not loaded yet';

  @override
  String get createBlockedSetup => 'Getting your settings ready';

  @override
  String get stepperIncrease => 'Increase';

  @override
  String get stepperDecrease => 'Decrease';

  @override
  String get hintTimeTitle => 'Hint time per round';

  @override
  String hintTimeChip(int count) {
    return '$count min';
  }

  @override
  String hintTimeFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get createNextWhoPlays => 'Next: who is playing?';

  @override
  String get whoPlaysTitle => 'Who is playing?';

  @override
  String get rosterPlayersHeading => 'Players';

  @override
  String get rosterAddPlayer => 'Add player';

  @override
  String rosterRemovePlayer(int number) {
    return 'Remove player $number';
  }

  @override
  String rosterClearPlayer(int number) {
    return 'Clear the name of player $number';
  }

  @override
  String rosterNameHint(int number) {
    return 'Player $number name';
  }

  @override
  String get rosterStartGame => 'Start game';

  @override
  String rosterMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more player names needed',
      one: '1 more player name needed',
    );
    return '$_temp0';
  }

  @override
  String get rosterFixNames => 'Fix the marked names';

  @override
  String get rosterNameTooShort => 'This name is too short';

  @override
  String get rosterNameTooLong => 'This name is too long';

  @override
  String get rosterNameDuplicate => 'Another player already has this name';

  @override
  String get sameGroupTitle => 'Same group as last time?';

  @override
  String get sameGroupForget => 'Forget';

  @override
  String get sameGroupForgetSemantics => 'Forget the saved group';

  @override
  String get joinRoom => 'Join Room';

  @override
  String get userNotAuthenticated => 'User not authenticated';

  @override
  String get somethingWentWrong => 'Something went wrong';

  @override
  String get hostClosedRoom => 'Host has closed the room. Returning to home.';

  @override
  String get roomCode => 'Room Code';

  @override
  String get players => 'Players';

  @override
  String get host => 'Host';

  @override
  String get online => 'Online';

  @override
  String get offline => 'Offline';

  @override
  String get startGame => 'Start Game';

  @override
  String get startGameHint =>
      'Start the game when enough players are connected';

  @override
  String get maxPlayers => 'Maximum players';

  @override
  String get rounds => 'Rounds';

  @override
  String get login => 'Log In';

  @override
  String get signUp => 'Sign Up';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get username => 'Username';

  @override
  String get displayName => 'Display name';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get resetPassword => 'Reset password';

  @override
  String get sendLink => 'Send link';

  @override
  String get chooseNewPassword => 'Choose a new password';

  @override
  String get updatePassword => 'Update password';

  @override
  String get returnToLogin => 'Return to login';

  @override
  String get secureYourAccount => 'Secure your account';

  @override
  String get chat => 'Chat';

  @override
  String get sendMessage => 'Send message';

  @override
  String get loadOlderMessages => 'Load older messages';

  @override
  String roundNumber(int current, int total) {
    return 'Round $current of $total';
  }

  @override
  String get votingPhase => 'Voting';

  @override
  String get resultsPhase => 'Results';

  @override
  String get submitHint => 'Submit Hint';

  @override
  String get confirmVote => 'Confirm Vote';

  @override
  String get skipHints => 'Skip hints?';

  @override
  String get skipVoting => 'Skip voting?';

  @override
  String skipPhaseConfirmation(String phase) {
    return 'Are you sure you want to skip to $phase?';
  }

  @override
  String timeRemaining(int seconds) {
    return '$seconds seconds remaining';
  }

  @override
  String get reconnecting => 'Reconnecting...';

  @override
  String get imposter => 'Imposter';

  @override
  String get leaderboard => 'Leaderboard';

  @override
  String get gameOver => 'Game Over';

  @override
  String get playAgain => 'Play Again';

  @override
  String get winner => 'Winner';

  @override
  String scorePoints(int score) {
    return '$score points';
  }

  @override
  String connectedPlayersRequired(int count) {
    return 'Not enough connected players. Minimum $count required to skip or advance.';
  }

  @override
  String get couldNotStartSafely => 'Could not start safely. Please try again.';

  @override
  String get checkingForUpdates => 'Checking for updates...';

  @override
  String get pleaseWait => 'Please wait a moment.';

  @override
  String get upToDate => 'Up to Date!';

  @override
  String latestVersionMessage(String version) {
    return 'You are running the latest version of Guess Party ($version).';
  }

  @override
  String get playStoreUpdateMessage =>
      'A newer version of Guess Party is available on the Play Store.';

  @override
  String get updateCheckFailed => 'Update Check Failed';

  @override
  String get updateCheckFailedMessage =>
      'We could not check for updates right now. Please try again later.';

  @override
  String get howPlayWordTitle => 'Everyone gets the same word';

  @override
  String get howPlayWordBody => 'Except the imposter, who doesn’t know it.';

  @override
  String get howPlayWordExample => 'Pizza';

  @override
  String get howPlayHintTitle => 'Everyone gives a hint';

  @override
  String get howPlayHintBody =>
      'Hint without giving the word away. The imposter bluffs.';

  @override
  String get howPlayVoteTitle => 'Vote';

  @override
  String get howPlayVoteBody => 'Who among you doesn’t know the word?';

  @override
  String get howPlayRevealTitle => 'Reveal the imposter';

  @override
  String howPlayRevealBody(int votePoints, int escapePoints) {
    return 'A correct vote gets $votePoints points. If the imposter escapes, they get $escapePoints.';
  }

  @override
  String get howPlayOnline => 'Online';

  @override
  String get howPlayOnlineBody => 'Everyone on their own phone';

  @override
  String get howPlayShared => 'Shared device';

  @override
  String get howPlaySharedBody => 'Pass one phone around';

  @override
  String get howPlayAction => 'Let’s play';

  @override
  String get logout => 'Log out';

  @override
  String errorWithMessage(String message) {
    return 'Error: $message';
  }

  @override
  String get createAccount => 'Create Account';

  @override
  String get legacyAccount => 'Legacy Account';

  @override
  String get welcomeBack => 'Welcome Back';

  @override
  String get legacyAccountHelp =>
      'Use this only for an existing username account. After signing in, link a real email from Home.';

  @override
  String get legacyUsername => 'Legacy username';

  @override
  String get legacyLogin => 'Legacy login';

  @override
  String get alreadyHaveAccount => 'Already have an account? Log in';

  @override
  String get createVerifiedAccount => 'Create a verified-email account';

  @override
  String get backToEmailLogin => 'Back to email login';

  @override
  String get useLegacyAccount => 'Use a legacy username account';

  @override
  String get sessionEnded => 'Your session ended. Please sign in again.';

  @override
  String get authLinkFailed =>
      'That link didn\'t work. Ask for a new one and try again.';

  @override
  String get authStageTitle => 'Who\'s the imposter?';

  @override
  String authStageSubtitle(int min, int max) {
    return 'The crew\'s game. $min to $max players';
  }

  @override
  String get authNameHeading => 'What\'s your name?';

  @override
  String get authNameCaption => 'Your friends will see this name';

  @override
  String get authPlay => 'Let\'s play';

  @override
  String get authHaveAccount => 'I have an account';

  @override
  String get enterNewPassword =>
      'Enter a new password for your verified account.';

  @override
  String get newPassword => 'New password';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get recoveryLinkExpired =>
      'This password recovery link is no longer valid.';

  @override
  String get gameMode => 'Game Mode';

  @override
  String get noInternet =>
      'No internet connection. Check your network and try again.';

  @override
  String get categoriesLoadFailed =>
      'Failed to load categories. Please try again.';

  @override
  String get joinCodePageTitle => 'Join a room';

  @override
  String get joinCodeQuestion => 'What’s the code?';

  @override
  String get joinCodeHelp => 'Ask the host for the 6 digits';

  @override
  String get joinCodePaste => 'Paste the code';

  @override
  String get joinCodeAction => 'Join the room';

  @override
  String joinCodeRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count digits left',
      one: '1 digit left',
    );
    return '$_temp0';
  }

  @override
  String get joinCodeInvites => 'Invites from friends';

  @override
  String get joinCodeInvite => 'Room invite';

  @override
  String get roomNotFound => 'Room not found';

  @override
  String get roomNotFoundHelp =>
      'Room not found. Check the code and try again.';

  @override
  String get waitingStageTitle => 'The room';

  @override
  String get waitingStageSendCode => 'Send the code to your friends';

  @override
  String get waitingStageShare => 'Share the code';

  @override
  String get waitingStageInvite => 'Invite a friend';

  @override
  String waitingStageJoined(int count) {
    return '$count joined';
  }

  @override
  String get waitingStageDetailSeparator => ', ';

  @override
  String get waitingStageOneNeeded => 'One more needed';

  @override
  String get waitingStageSeatNeeded => 'Needed';

  @override
  String get waitingStageStart => 'Start the game';

  @override
  String waitingStageStartNeeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more players needed to start',
      one: 'One more player needed to start',
    );
    return '$_temp0';
  }

  @override
  String get waitingStageStarting => 'Starting…';

  @override
  String get waitingStageGuest => 'Waiting for the host';

  @override
  String get waitingStageCupChange => 'Change';

  @override
  String get copyCode => 'Copy Code';

  @override
  String shareRoomMessage(String code) {
    return 'Join my Guess Party room!\n\nRoom Code: $code\n\nEnter this code in the app to join the game!';
  }

  @override
  String get numberOfRounds => 'Number of Rounds';

  @override
  String roundCount(int count) {
    return '$count rounds';
  }

  @override
  String playerCount(int count) {
    return '$count players';
  }

  @override
  String get categoryPlaces => 'Places';

  @override
  String get categoryAnimals => 'Animals';

  @override
  String get categoryFootballPlayers => 'Football Players';

  @override
  String get categoryIslamicFigures => 'Islamic Figures';

  @override
  String get categoryDailyProducts => 'Daily Products';

  @override
  String get categoryFoods => 'Foods';

  @override
  String get categoryProfessions => 'Professions';

  @override
  String get categorySports => 'Sports';

  @override
  String get categoryTransport => 'Transport';

  @override
  String get categoryFruitsVegetables => 'Fruits & Vegetables';

  @override
  String get categoryCountries => 'Countries';

  @override
  String get categoryClothes => 'Clothes';

  @override
  String get leaveGameTitle => 'Leave Game?';

  @override
  String get leaveGameMessage =>
      'Are you sure you want to leave? This will affect the current game.';

  @override
  String get stay => 'Stay';

  @override
  String get syncingPlayer => 'Syncing your player. Try again.';

  @override
  String get backOnlineSynced => 'Back online. Game synced.';

  @override
  String get loadingGame => 'Loading game...';

  @override
  String get waitingForPlayers => 'Waiting for players...';

  @override
  String get syncingRole => 'Syncing your role...';

  @override
  String get skipHintsConfirmation =>
      'Are you sure you want to skip to voting?';

  @override
  String get skipVotingConfirmation =>
      'Are you sure you want to skip to results?';

  @override
  String get character => 'Character';

  @override
  String get youAreImposter => 'You are the Imposter';

  @override
  String get waitingForHostLeaderboard =>
      'Waiting for the host to show the leaderboard...';

  @override
  String get waitingForHostNextRound =>
      'Waiting for the host to start the next round...';

  @override
  String get backToHome => 'Back to Home';

  @override
  String get exitRoleReveal => 'Exit Role Reveal?';

  @override
  String get exitRoleRevealMessage =>
      'Are you sure you want to exit? The game will be cancelled.';

  @override
  String get loadingSharedSession => 'Loading shared-device session...';

  @override
  String playerProgress(int current, int total) {
    return 'Player $current of $total';
  }

  @override
  String get passPhoneTo => 'Pass the phone to';

  @override
  String get protectRole => 'Make sure others cannot see!';

  @override
  String get scratchToReveal => 'Scratch to see your role';

  @override
  String get youAreThe => 'You are the';

  @override
  String get imposterUpper => 'IMPOSTER!';

  @override
  String get innocentUpper => 'INNOCENT!';

  @override
  String get blendIn => 'Blend in! Do not get caught!';

  @override
  String get nextPlayer => 'Next Player';

  @override
  String get startGameExclamation => 'Start Game!';

  @override
  String get revealMyRole => 'Reveal My Role';

  @override
  String get cannotVoteForSelf => 'Cannot vote for self';

  @override
  String get cannotVoteSelf => 'You cannot vote for yourself';

  @override
  String get finalizingResults => 'Finalizing Results...';

  @override
  String get noMessages => 'No messages yet';

  @override
  String get loadingMessages => 'Loading...';

  @override
  String get typeMessage => 'Type a message...';

  @override
  String get pageNotFound => 'Page Not Found';

  @override
  String get gameDataUnavailable => 'Game data unavailable.';

  @override
  String get reconnectingToGame => 'Reconnecting to game...';

  @override
  String get syncingPlayerInfoHelp => 'Syncing player info... Please wait.';

  @override
  String get allVotesWaitingHost => 'All votes in! Waiting for host...';

  @override
  String voteCountPlural(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count votes',
      one: '1 vote',
    );
    return '$_temp0';
  }

  @override
  String get creatingRound => 'Creating Round...';

  @override
  String get viewFinalLeaderboard => 'View Final Leaderboard';

  @override
  String get errUnknown => 'Something went wrong. Please try again.';

  @override
  String get errNetwork => 'Connection lost. Reconnecting...';

  @override
  String get errUnauthorized => 'You do not have permission to do that.';

  @override
  String get errDuplicateAction => 'You already did that.';

  @override
  String get errInvalidInput =>
      'That does not look right. Check your input and try again.';

  @override
  String get errAuthRequired => 'Please sign in to continue.';

  @override
  String get errHostRequired => 'Only the host can do that.';

  @override
  String get errRoomMemberRequired => 'You need to be in this room to do that.';

  @override
  String get errRoomParticipantRequired => 'You are not a player in this room.';

  @override
  String get errRoundParticipantRequired =>
      'You are not taking part in this round.';

  @override
  String get errRoundNotFound => 'This round is no longer available.';

  @override
  String get errPlayerNotFound => 'We could not find that player.';

  @override
  String get errRoomFull => 'This room is full.';

  @override
  String get errRoomAlreadyStarted => 'This room has already started.';

  @override
  String get errRoomNotActive => 'This room is no longer active.';

  @override
  String get errNotEnoughPlayers => 'Not enough players to continue.';

  @override
  String get errOnlineRoomRequired => 'This is only available in online rooms.';

  @override
  String get errInvalidRoomSettings => 'Those room settings are not valid.';

  @override
  String get errInvalidStaleSeconds =>
      'Could not update player status. Please try again.';

  @override
  String get errChatRateLimited =>
      'Slow down a little before sending another message.';

  @override
  String get errInvalidChatContent => 'Message must be 500 characters or less.';

  @override
  String get errPlayerColumnUpdateForbidden =>
      'That player change is not allowed.';

  @override
  String get errWrongPhase => 'That action is not available in this phase.';

  @override
  String get errVotesIncomplete => 'Waiting for every player to vote.';

  @override
  String get errUsernameTaken => 'That name is already taken. Try another one.';

  @override
  String get errInvalidUsername => 'That name is not valid. Try another one.';

  @override
  String get errInvalidCredentials => 'Invalid sign-in details';

  @override
  String get errEmailNotConfirmed =>
      'Email confirmation required. Check your inbox.';

  @override
  String get errWeakPassword =>
      'Password is too weak. Use at least 8 characters.';

  @override
  String get errEmailAlreadyRegistered =>
      'An account already uses this email. Try signing in instead.';

  @override
  String get errRateLimited => 'Too many attempts. Try again later.';

  @override
  String get errInvalidEmail => 'Invalid email address';

  @override
  String get errAccountAlreadyUpgraded =>
      'This account already uses a real email.';

  @override
  String get errChatLoadFailed => 'Unable to load chat. Please try again.';

  @override
  String get errChatLoadOlderFailed => 'Unable to load older messages.';

  @override
  String get errChatSendFailed => 'Unable to send message. Please try again.';

  @override
  String get errContentNotAllowed => 'Please change the wording and try again.';

  @override
  String get errChatMuteFailed => 'Unable to update mute setting.';

  @override
  String get errChatConnectionInterrupted => 'Chat connection interrupted.';

  @override
  String get errReportFailed => 'Unable to submit report.';

  @override
  String get errEmailVerificationRequired =>
      'Check your email to verify your account, then sign in.';

  @override
  String get errPasswordResetRequested =>
      'If an account exists for that email, a password reset link has been sent.';

  @override
  String get errAccountUpgradeComplete => 'Your account upgrade is complete.';

  @override
  String get errAccountSuspended =>
      'Online access is temporarily restricted, but Shared-Device Mode still works.';

  @override
  String get errReportRateLimited =>
      'Lots of reports were sent in a short time. Please try again a little later.';

  @override
  String get errReportTargetUnavailable =>
      'This player or message can\'t be reported right now.';

  @override
  String get errFeatureUnavailable => 'This isn\'t available yet.';

  @override
  String playerLeftGame(String name) {
    return '$name has left the game';
  }

  @override
  String playersLeftGame(String names) {
    return '$names have left the game';
  }

  @override
  String playerIsNowHost(String name) {
    return '$name is now the host';
  }

  @override
  String get countdownGo => 'GO!';

  @override
  String rematchInviteTitle(String host) {
    return '$host wants to play again';
  }

  @override
  String get rematchInviteBody => 'Join a new game with the same group.';

  @override
  String get rematchJoin => 'Join';

  @override
  String get rematchDecline => 'No thanks';

  @override
  String get invitedPlayers => 'Invited players';

  @override
  String get inviteStatusAccepted => 'Joined';

  @override
  String get inviteStatusPending => 'Waiting…';

  @override
  String get inviteStatusDeclined => 'Declined';

  @override
  String get errRoomNotFinished => 'This game hasn\'t finished yet.';

  @override
  String get errInviteNotFound => 'This invite is no longer available.';

  @override
  String get errFriendCodeNotFound =>
      'No player has this code. Check it and try again.';

  @override
  String get errCannotAddSelf => 'That is your own code.';

  @override
  String get errFriendLimitReached =>
      'The friends or requests limit is reached.';

  @override
  String get errFriendRequestNotFound =>
      'This friend request is no longer available.';

  @override
  String get errNotFriends => 'You can only invite your friends.';

  @override
  String get errUnblockFirst => 'You blocked this player. Unblock them first.';

  @override
  String get errInviteExpired => 'This invite has expired.';

  @override
  String get statsTitle => 'My Stats';

  @override
  String get statsWins => 'Wins';

  @override
  String get statsEscapes => 'Escapes';

  @override
  String get statsCorrectVotes => 'Imposter spotted';

  @override
  String statsGamesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count games',
      one: '1 game',
    );
    return '$_temp0';
  }

  @override
  String statsRoundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rounds',
      one: '1 round',
    );
    return '$_temp0';
  }

  @override
  String statsPlayedLine(String games, String rounds) {
    return 'Played $games and $rounds';
  }

  @override
  String badgeUnlockedCount(int unlocked, int total) {
    return '$unlocked of $total';
  }

  @override
  String badgeProgress(int current, int target) {
    return '$current of $target';
  }

  @override
  String get badgeYours => 'Yours';

  @override
  String get badgeLockedSemantics => 'Locked';

  @override
  String get badgeUnlockedSemantics => 'Unlocked';

  @override
  String get statsSecureAction => 'Go';

  @override
  String get badgesTitle => 'Badges';

  @override
  String get statsGuestCardTitle => 'So you never lose these numbers';

  @override
  String get newBadgeUnlocked => 'New badge unlocked!';

  @override
  String get badgeFirstGameName => 'First Game';

  @override
  String get badgeFirstGameDescription => 'Play your first game';

  @override
  String get badgeRegularName => 'Regular';

  @override
  String get badgeRegularDescription => 'Play 10 games';

  @override
  String get badgeVeteranName => 'Veteran';

  @override
  String get badgeVeteranDescription => 'Play 50 games';

  @override
  String get badgeChampionName => 'Champion';

  @override
  String get badgeChampionDescription => 'Win 10 games';

  @override
  String get badgeMasterOfDisguiseName => 'Master of Disguise';

  @override
  String get badgeMasterOfDisguiseDescription =>
      'Escape as the imposter 5 times';

  @override
  String get badgeDetectiveName => 'Detective';

  @override
  String get badgeDetectiveDescription =>
      'Vote for the imposter correctly 20 times';

  @override
  String get homeTitle => 'Who\'s the Imposter?';

  @override
  String badgeCountSemantics(int unlocked, int total) {
    return '$unlocked of $total badges';
  }

  @override
  String get dismiss => 'Dismiss';

  @override
  String get guestLogoutWarning =>
      'You\'re playing as a guest. If you log out, you can\'t get this account or its stats back.';

  @override
  String get secureAccount => 'Secure account';

  @override
  String get logoutAnyway => 'Log out anyway';

  @override
  String get syncingYourPlayer => 'Syncing your player...';

  @override
  String get chooseAvatar => 'Choose your avatar';

  @override
  String get changeAvatar => 'Change avatar';

  @override
  String avatarOption(int index) {
    return 'Avatar $index';
  }

  @override
  String get avatarSaveFailed => 'Couldn\'t save your avatar. Try again.';

  @override
  String friendsEntryRequestsTooltip(int count) {
    return 'Friends, $count waiting for you';
  }

  @override
  String get friendsMyCodeTitle => 'Your friend code';

  @override
  String get friendCodeCopy => 'Copy friend code';

  @override
  String get friendCodeCopied => 'Code copied';

  @override
  String get friendCodeShare => 'Share your code';

  @override
  String friendCodeShareMessage(String code) {
    return 'Add me on Guess Party! My friend code is $code.';
  }

  @override
  String get friendsAddByCodeTitle => 'Add a friend';

  @override
  String get friendCodeFieldLabel => 'Friend code';

  @override
  String get friendAddButton => 'Add';

  @override
  String get friendRequestSentNotice => 'Request sent';

  @override
  String get friendRequestAcceptedNotice => 'You are now friends';

  @override
  String get friendsIncomingTitle => 'Friend requests';

  @override
  String get friendAccept => 'Accept';

  @override
  String get friendDecline => 'Decline';

  @override
  String friendsListCount(int count) {
    return 'Your friends ($count)';
  }

  @override
  String get friendHistoryRecord => 'Your record';

  @override
  String get friendsSentTitle => 'Sent requests';

  @override
  String get friendCancelRequest => 'Cancel';

  @override
  String get friendsBlockedTitle => 'Blocked people';

  @override
  String get friendUnblock => 'Unblock';

  @override
  String friendMenuTooltip(String name) {
    return 'Options for $name';
  }

  @override
  String get friendRemove => 'Remove friend';

  @override
  String get friendBlock => 'Block';

  @override
  String friendRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get friendRemoveBody =>
      'You will no longer be friends. You can add each other again later.';

  @override
  String get friendRemoveConfirm => 'Remove';

  @override
  String friendBlockTitle(String name) {
    return 'Block $name?';
  }

  @override
  String get friendBlockBody =>
      'They will be removed from your friends, and you won\'t get their requests or invites.';

  @override
  String get friendBlockConfirm => 'Block';

  @override
  String get friendsEmptyTitle => 'No friends yet';

  @override
  String get friendsEmptyBody =>
      'Share your friend code, or add people after a game.';

  @override
  String get friendsGuestNudge =>
      'If you remove the app, your friends are lost unless you secure your account.';

  @override
  String get friendInviteJoin => 'Join';

  @override
  String get friendInviteNotNow => 'Not now';

  @override
  String friendAddToFriends(String name) {
    return 'Add $name as a friend';
  }

  @override
  String friendAcceptRequestFrom(String name) {
    return 'Accept friend request from $name';
  }

  @override
  String get friendRequestSentLabel => 'Friend request sent';

  @override
  String get friendAlreadyFriends => 'You are friends';

  @override
  String get inviteFriendsTitle => 'Invite friends';

  @override
  String get inviteFriendsEmpty =>
      'You have no friends yet. Share your friend code from the Friends screen, or add people after a game.';

  @override
  String get inviteFriendsAllHere =>
      'All your friends are already in this room.';

  @override
  String get inviteFriendAction => 'Invite';

  @override
  String get inviteFriendInvited => 'Invited';

  @override
  String get friendHistoryTitle => 'History together';

  @override
  String get friendHistoryYou => 'You';

  @override
  String friendHistoryOpenLabel(String name) {
    return 'Open your history with $name';
  }

  @override
  String get friendHistoryHigherScoreTitle => 'Who scored higher more often';

  @override
  String friendHistoryTiedGames(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tied games',
      one: '1 tied game',
    );
    return '$_temp0';
  }

  @override
  String get friendHistoryFirstGameTitle => 'Your first game together';

  @override
  String get friendHistoryLatestGameTitle => 'Your latest game together';

  @override
  String friendHistoryIdentified(String name, int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'You spotted $name as the imposter $count of $total times',
      one: 'You spotted $name as the imposter $count of $total time',
    );
    return '$_temp0';
  }

  @override
  String get friendHistoryGamesTogether => 'Games together';

  @override
  String get friendHistoryRoundsTogether => 'Rounds together';

  @override
  String get friendHistoryRecentTitle => 'Recent games';

  @override
  String friendHistoryRounds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rounds',
      one: '1 round',
    );
    return '$_temp0';
  }

  @override
  String get friendHistoryDifferentRounds => 'Different rounds played';

  @override
  String get friendHistoryPlayAgain => 'Play together again';

  @override
  String get friendHistoryEmptyTitle =>
      'You haven\'t finished an online round together yet';

  @override
  String get friendHistoryCreateRoom => 'Create a room';

  @override
  String get friendHistoryUnavailable => 'This history isn\'t available';

  @override
  String get challengesTitle => 'Weekly challenges';

  @override
  String get challengesRule =>
      'Online rounds you vote in count. A game counts after 3 of them.';

  @override
  String challengesTimeLeftDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String challengesTimeLeftHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours left',
      one: '1 hour left',
    );
    return '$_temp0';
  }

  @override
  String get challengesTimeLeftLessThanHour => 'Less than an hour left';

  @override
  String challengePlayRounds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Play $count rounds',
      one: 'Play 1 round',
    );
    return '$_temp0';
  }

  @override
  String challengePlayGames(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Play $count games',
      one: 'Play 1 game',
    );
    return '$_temp0';
  }

  @override
  String challengePlayCategories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Play $count different categories',
      one: 'Play 1 category',
    );
    return '$_temp0';
  }

  @override
  String challengeSpotImpostor(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Spot the imposter $count times',
      one: 'Spot the imposter 1 time',
    );
    return '$_temp0';
  }

  @override
  String challengeScorePoints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Score $count points',
      one: 'Score 1 point',
    );
    return '$_temp0';
  }

  @override
  String challengeGamesWithFriend(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Play $count games with a friend',
      one: 'Play 1 game with a friend',
    );
    return '$_temp0';
  }

  @override
  String challengeDifferentPlayers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Play with $count different players',
      one: 'Play with 1 different player',
    );
    return '$_temp0';
  }

  @override
  String challengeDifferentFriends(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Play with $count different friends',
      one: 'Play with 1 different friend',
    );
    return '$_temp0';
  }

  @override
  String challengeProgressOf(int progress, int target) {
    return '$progress of $target';
  }

  @override
  String get challengeDone => 'Done';

  @override
  String challengesStreakWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks in a row',
      one: '1 week in a row',
    );
    return '$_temp0';
  }

  @override
  String get challengesKeepStreakHint =>
      'Finish 2 of the 3 every week to grow your streak';

  @override
  String get challengesStreakSafe => 'Your streak is safe this week';

  @override
  String get challengesPerfectWeek => 'Perfect week! You finished all 3';

  @override
  String get challengesNewOnSaturday => 'New challenges on Saturday';

  @override
  String challengesCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count challenges complete!',
      one: 'Challenge complete!',
    );
    return '$_temp0';
  }

  @override
  String get errInvalidCupName => 'A cup name needs 2 to 24 characters.';

  @override
  String get errCupLimitReached =>
      'You are in 5 running cups already. Leave one or wait for one to end.';

  @override
  String get errCupFull => 'This cup already has 12 members.';

  @override
  String get errCupNotFound =>
      'We could not find this cup. The code may be wrong, the cup may have ended, or you may have left it.';

  @override
  String get errCupRoomLocked =>
      'Only the host can choose the cup, and only while the room is waiting.';

  @override
  String get cupsTitle => 'Cups';

  @override
  String get cupsCreateButton => 'Create a cup';

  @override
  String get cupsJoinButton => 'Join with a code';

  @override
  String get cupsFinishedTitle => 'Finished cups';

  @override
  String get cupFinished => 'Finished';

  @override
  String cupMembersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String cupGamesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count games',
      one: '1 game',
      zero: 'No games yet',
    );
    return '$_temp0';
  }

  @override
  String cupPlace(int place) {
    return 'Place $place';
  }

  @override
  String cupPoints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points',
      one: '1 point',
    );
    return '$_temp0';
  }

  @override
  String get cupChampion => 'Champion';

  @override
  String cupChampionsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Champions',
      one: 'Champion',
    );
    return '$_temp0';
  }

  @override
  String get cupMetadataComma => ',';

  @override
  String get cupPodiumNeedsMembers =>
      'The podium appears when the cup has at least 3 members.';

  @override
  String get cupPodiumWaiting =>
      'The podium appears when 3 players have a place and points are on the board.';

  @override
  String get cupNoChampion =>
      'No champion this time: a cup needs at least 2 games and a player with points.';

  @override
  String get cupCreateTitle => 'Create a cup';

  @override
  String get cupNameLabel => 'Cup name';

  @override
  String get cupNameHelp => '2 to 24 characters. The cup runs for 14 days.';

  @override
  String get cupCreateAction => 'Create';

  @override
  String get cupJoinTitle => 'Join with a code';

  @override
  String get cupJoinHelp => 'Ask the person who made the cup for its code.';

  @override
  String get cupCodeFieldLabel => 'Cup code';

  @override
  String get cupJoinAction => 'Join';

  @override
  String get cupStandingsTitle => 'Standings';

  @override
  String get cupYou => 'You';

  @override
  String get cupLeftTag => 'Left';

  @override
  String get cupFormerPlayer => 'Former player';

  @override
  String get cupCodeTitle => 'Cup code';

  @override
  String get cupCodeHelp => 'Share it so others can join until the cup ends.';

  @override
  String get cupCodeCopy => 'Copy cup code';

  @override
  String get cupCodeShare => 'Share cup code';

  @override
  String get cupShareStandings => 'Share standings';

  @override
  String cupShareHeader(String name) {
    return '$name standings';
  }

  @override
  String cupShareLine(int place, String name, String points) {
    return 'Place $place: $name, $points';
  }

  @override
  String cupShareFooter(String code) {
    return 'Join with the code $code on Guess Party.';
  }

  @override
  String cupShareCode(String name, String code) {
    return 'Join my cup on Guess Party: $name. The code is $code.';
  }

  @override
  String get cupHowTitle => 'How it works';

  @override
  String get cupHowEnds =>
      'A cup lasts 14 days. You can join with its code until it ends.';

  @override
  String get cupHowGames =>
      'A game counts when it ends before the cup does and at least 3 cup members play at least 3 full rounds in it. A full round has at least 3 votes. Join the cup before the game starts, or that game will not count for you.';

  @override
  String get cupHowPoints =>
      'Cup members are ranked by their final score in the game. Place 1 gets 3 cup points, place 2 gets 2, place 3 gets 1, and everyone else gets 0. Equal scores share the higher place: two players tied for place 1 get 3 each, and the next player is in place 3. A final score of 0 gets 0 points.';

  @override
  String get cupHowBest =>
      'Your best 5 cup games count, so missing an evening does not decide the cup. Players with the same total share the place. There is no tie-breaker.';

  @override
  String get cupHowChampion =>
      'Everyone in place 1 with more than 0 points is champion, if the cup has at least 2 cup games. Otherwise there is no champion.';

  @override
  String get cupLeaveButton => 'Leave this cup';

  @override
  String cupLeaveTitle(String name) {
    return 'Leave $name?';
  }

  @override
  String get cupLeaveBody =>
      'Results that are already recorded stay and still count. You can join again with the code while the cup runs.';

  @override
  String get cupLeftNotice => 'You left the cup';

  @override
  String get cupPlayFor => 'Play for a cup';

  @override
  String get cupNeedMembers =>
      'At least 3 cup members must be in the room for the game to count.';

  @override
  String get cupNotMember =>
      'You are not in this cup, so this game will not count for you. Join it with its code.';

  @override
  String get cupPickerTitle => 'Play for a cup';

  @override
  String get cupPickerHelp =>
      'Pick one of your running cups. You can change it until the game starts.';

  @override
  String get cupPickerNone => 'No cup';

  @override
  String cupGameOverPoints(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: 'You got $points cup points',
      one: 'You got 1 cup point',
      zero: 'No cup points this time',
    );
    return '$_temp0';
  }

  @override
  String cupGameOverNow(int place) {
    return 'Now in place $place';
  }

  @override
  String get cupGameOverNotCounted => 'This game did not count for the cup';

  @override
  String get cupGameOverWhy =>
      'A game counts when at least 3 cup members play at least 3 full rounds before the cup ends. Tap to see the rules.';

  @override
  String get storeTitle => 'Store';

  @override
  String get adPrivacyChoices => 'Ad privacy choices';

  @override
  String get usageDataTitle => 'Help improve the game';

  @override
  String get usageDataSubtitle =>
      'Send usage and crash reports. No chat or words.';

  @override
  String get storePassTitle => 'Full pack';

  @override
  String storeSaving(int percent) {
    return 'Save $percent% over buying them alone';
  }

  @override
  String get storeRemoveAdsTitle => 'Remove ads';

  @override
  String get storeRemoveAdsBody => 'No ad after a game';

  @override
  String get storeDisguisesTitle => 'Disguises pack';

  @override
  String get storeDisguisesBody =>
      '12 avatars of the game\'s character in disguise.';

  @override
  String get storeAnimalsTitle => 'Animal world';

  @override
  String get storeAnimalsBody => '12 animal avatars.';

  @override
  String storePassLine(int count) {
    return 'No ads after a game + $count avatars. Pay once';
  }

  @override
  String storePackLine(int count) {
    return '$count avatars';
  }

  @override
  String get storeAdsOptional => 'Ads you choose to watch stay optional';

  @override
  String get settingsSecureShort => 'Secure';

  @override
  String get statsSecureTitle => 'Secure your account';

  @override
  String get storeOwned => 'Owned';

  @override
  String get storePending => 'Pending';

  @override
  String get storePendingBody =>
      'Your payment is still going through. This unlocks by itself when it clears.';

  @override
  String get storeRestore => 'Restore purchases';

  @override
  String get storeRestoreFound => 'Your purchases are back';

  @override
  String get storeRestoreNothing => 'No purchases found on this Google account';

  @override
  String get storeRestoreUnreachable =>
      'Couldn\'t reach the store. Try again later.';

  @override
  String get storePurchased => 'Thank you! It\'s yours now.';

  @override
  String get storePurchasePending =>
      'Payment is pending. It unlocks when it clears.';

  @override
  String get storePurchaseFailed => 'The purchase didn\'t go through.';

  @override
  String get storeTestBanner => 'Test store: no real money';

  @override
  String get storeResetTest => 'Reset test purchases';

  @override
  String get storeUnavailable => 'The store isn\'t available right now.';

  @override
  String get storeTryAgain => 'Try again';

  @override
  String get storeAllOwned => 'You have everything. Thank you!';

  @override
  String get avatarSectionFree => 'Free';

  @override
  String get avatarSectionDisguises => 'Disguises';

  @override
  String get avatarSectionAnimals => 'Animals';

  @override
  String avatarLocked(int index) {
    return 'Avatar $index, locked. Shows how to get it';
  }

  @override
  String avatarTrialOption(int index) {
    return 'Avatar $index, on a 24-hour trial';
  }

  @override
  String get avatarTrialBadge => '24h';

  @override
  String lockedAvatarPreview(int index, String pack) {
    return 'Avatar $index from the $pack';
  }

  @override
  String lockedAvatarBuyHint(String pack) {
    return 'Buys the $pack';
  }

  @override
  String get lockedAvatarSeeStore => 'See the store';

  @override
  String get lockedAvatarWatchAd =>
      'Watch one ad to use this avatar for 24 hours';

  @override
  String get lockedAvatarAdUnavailable =>
      'No ad is available right now. Try again later.';

  @override
  String get lockedAvatarClose => 'Close';

  @override
  String get avatarTrialOver => 'Your 24 hours with this avatar are over.';

  @override
  String get avatarTrialOverAction => 'See the pack';

  @override
  String get removeAdsLine => 'Remove ads';

  @override
  String get removeAdsLineHide => 'Hide';

  @override
  String get secureHeroTitle => 'Keep your account';

  @override
  String get secureHeroBody =>
      'Link your email so you never lose it with your phone.';

  @override
  String get secureKeepsStats => 'Your stats and badges';

  @override
  String get secureKeepsFriends => 'Your friends and cups';

  @override
  String get secureKeepsAccess => 'Log in from any phone';

  @override
  String get secureStepEmail => 'Email';

  @override
  String get secureStepPassword => 'Password';

  @override
  String secureStepProgress(int step) {
    return 'Step $step of 2';
  }

  @override
  String get secureNameLabel => 'Your name in the game';

  @override
  String get secureEmailLabel => 'Your email';

  @override
  String get secureSendLink => 'Send the link';

  @override
  String get secureCheckInboxTitle => 'Check your email';

  @override
  String get secureCheckInboxBody => 'We sent a confirmation link to:';

  @override
  String get secureCheckInboxNext =>
      'Open the link on this phone, then come back here and choose a password.';

  @override
  String get secureChangeEmail => 'Change email or send again';

  @override
  String get secureChoosePasswordTitle => 'Just the password left';

  @override
  String get secureChoosePasswordBody =>
      'Your email is confirmed. Choose a password to sign in on any phone:';

  @override
  String get securePasswordLabel => 'Password';

  @override
  String get securePasswordHint => 'At least 8 characters';

  @override
  String get secureShowPassword => 'Show password';

  @override
  String get secureHidePassword => 'Hide password';

  @override
  String get secureFinish => 'Secure account';

  @override
  String get secureDoneTitle => 'Your account is safe';

  @override
  String get secureDoneBody => 'You can log in from any phone with this email:';

  @override
  String get secureDoneButton => 'Done';

  @override
  String get secureErrorNameEmpty => 'Enter your name';

  @override
  String get secureErrorNameLength => 'Use 2 to 20 characters';

  @override
  String get secureErrorNameInvalid =>
      'That name can\'t be used. Use letters, numbers and _ only.';

  @override
  String get secureErrorEmailEmpty => 'Enter your email';

  @override
  String get secureErrorEmailInvalid =>
      'That email doesn\'t look right. Check it again.';

  @override
  String get secureErrorPasswordEmpty => 'Enter a password';

  @override
  String get secureErrorPasswordLength => 'Use 8 to 50 characters';

  @override
  String gameOverWinner(String name) {
    return '$name wins!';
  }

  @override
  String get gameOverTie => 'It\'s a tie for first!';

  @override
  String get gameOverNoWinner => 'Nobody scored this time';

  @override
  String get gameOverYou => 'You';

  @override
  String gameOverPlaceSemantics(String name, int place, String points) {
    return '$name, place $place, $points';
  }

  @override
  String roundOf(int number, int total) {
    return 'Round $number of $total';
  }

  @override
  String get roundTalkTitle => 'Talk it out';

  @override
  String get roundTalkHelp =>
      'The Imposter is sitting with you. Listen closely.';

  @override
  String get roundFinishTalking => 'We\'re done, let\'s vote';

  @override
  String roundYourTurn(String name) {
    return 'Your turn, $name';
  }

  @override
  String get roundVotePrivate => 'Nobody else looks at the screen';

  @override
  String roundVotedCount(int count, int total) {
    return '$count of $total voted';
  }

  @override
  String roundConfirmVote(String name) {
    return 'It\'s $name!';
  }

  @override
  String roundConfirmVoteSemantics(String name) {
    return 'Confirm your vote: $name is the imposter';
  }

  @override
  String get roundAllVoted => 'Everyone voted!';

  @override
  String get roundAllVotedHelp => 'Ready to find out who?';

  @override
  String get roundShowResult => 'Show the result';

  @override
  String get roundSkipVoting => 'Finish with these votes';

  @override
  String roundResultTitle(int number) {
    return 'Round $number result';
  }

  @override
  String get roundImposterEscaped => 'The imposter escaped!';

  @override
  String get roundImposterCaught => 'You caught the imposter!';

  @override
  String get roundImposterDeleted => 'The imposter deleted their account.';

  @override
  String get roundNeedsMorePlayers =>
      'You need at least 4 players online to start the next round.';

  @override
  String get roundEndGame => 'End game';

  @override
  String get roundWaitingToJoin => 'You’ll join in the next round.';

  @override
  String roundImposterVotes(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count votes out of $total',
      one: '1 vote out of $total',
      zero: 'No votes out of $total',
    );
    return '$_temp0';
  }

  @override
  String roundWordWas(String word) {
    return 'The word was: $word';
  }

  @override
  String get roundRanking => 'Ranking';

  @override
  String roundAfterRounds(int number, int total) {
    return 'After round $number of $total';
  }

  @override
  String roundGainSemantics(int points) {
    return 'Won $points points this round';
  }

  @override
  String get roundNext => 'Next round';

  @override
  String get roundYourWord => 'Your word (tap to hide)';

  @override
  String get roundYourRole => 'Your role (tap to hide)';

  @override
  String get roundCardHidden => 'Hidden';

  @override
  String get roundTapToShow => 'Tap to see your role';

  @override
  String chatAsking(String name) {
    return 'Asking $name';
  }

  @override
  String chatYouAsked(String name) {
    return 'You asked $name';
  }

  @override
  String chatAsksYou(String name) {
    return '$name asks you';
  }

  @override
  String chatAsksPlayer(String sender, String recipient) {
    return '$sender asks $recipient';
  }

  @override
  String chatWaitingForAnswer(String name) {
    return '$name is waiting for your answer';
  }

  @override
  String chatWriteAnswer(String name) {
    return 'Write your answer to $name';
  }

  @override
  String get chatWriteQuestion => 'Write your question';

  @override
  String get chatQuestionMark => '?';

  @override
  String get chatDismissPrompt => 'Close question prompt';

  @override
  String get chatQuestionWaiting => 'Question waiting';

  @override
  String get errInvalidChatTarget =>
      'That player or question is no longer available.';

  @override
  String get talkYourWord => 'Your word';

  @override
  String get talkYourRole => 'Your role';

  @override
  String get chatFormerPlayer => 'a former player';

  @override
  String get roundWriteHint => 'Write your hint';

  @override
  String get roundVoteNow => 'Vote now';

  @override
  String get profileTabTitle => 'Me';

  @override
  String get profileChange => 'Change';

  @override
  String get profileFriendCode => 'Friend code';

  @override
  String get profileGames => 'Games';

  @override
  String get profileWins => 'Wins';

  @override
  String get profileSecureTitle => 'Save your progress';

  @override
  String get profileSecureBody => 'Your points and friends on any phone';

  @override
  String get arenaTitle => 'Arena';

  @override
  String get cupsHookTitle => 'Who will grab the cup?';

  @override
  String get cupsHookBody => 'Play for two weeks. Your best 5 games count.';

  @override
  String get cupYourPlace => 'Your place';

  @override
  String get tabPlay => 'Play';

  @override
  String get tabCrew => 'Crew';

  @override
  String get homeOpenRoom => 'Open a room';

  @override
  String get homeEnterCode => 'Enter a code';

  @override
  String homeInviteTitle(String name) {
    return 'New round with $name!';
  }

  @override
  String get homeInviteBody => 'Catch or get caught?';

  @override
  String get homeInviteEnter => 'Enter';

  @override
  String get lampTurnOff => 'Turn the lamp off';

  @override
  String get lampTurnOn => 'Turn the lamp on';

  @override
  String homeCupLastDay(String name) {
    return 'Last day of $name!';
  }

  @override
  String homeCupSoon(String name) {
    return '$name ends soon!';
  }

  @override
  String get homeCupFirst => 'You are first! Hold your place';

  @override
  String homeCupPlace(int place) {
    String _temp0 = intl.Intl.pluralLogic(
      place,
      locale: localeName,
      other: 'You are in place $place',
      two: 'You are in 2nd place',
    );
    return '$_temp0';
  }

  @override
  String homeChallengeGoal(String timeLeft) {
    return 'Finish the challenge, $timeLeft';
  }

  @override
  String challengeLeftRounds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rounds to go!',
      one: 'One round to go!',
    );
    return '$_temp0';
  }

  @override
  String challengeLeftGames(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count games to go!',
      one: 'One game to go!',
    );
    return '$_temp0';
  }

  @override
  String challengeLeftCategories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories to go!',
      one: 'One category to go!',
    );
    return '$_temp0';
  }

  @override
  String challengeLeftImpostors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imposters to go!',
      one: 'One imposter to go!',
    );
    return '$_temp0';
  }

  @override
  String challengeLeftPoints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points to go!',
      one: 'One point to go!',
    );
    return '$_temp0';
  }

  @override
  String challengeLeftPlayers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count players to go!',
      one: 'One player to go!',
    );
    return '$_temp0';
  }

  @override
  String challengeLeftFriends(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count friends to go!',
      one: 'One friend to go!',
    );
    return '$_temp0';
  }

  @override
  String homeChallengeSpotOne(String timeLeft) {
    return 'Spot them to finish, $timeLeft';
  }

  @override
  String get errTooManyAttempts =>
      'Too many wrong codes. Wait a little, then try again.';

  @override
  String get endGameShowScores => 'End the game and show the scores';

  @override
  String get phaseStepWord => 'Word';

  @override
  String get phaseStepTalk => 'Talk';

  @override
  String get phaseStepVote => 'Vote';

  @override
  String get phaseStepResult => 'Result';

  @override
  String phaseStepLabel(int step, int total, String name) {
    return 'Step $step of $total: $name';
  }

  @override
  String get voteTapSuspect => 'Tap the one you suspect';

  @override
  String get voteConfirmOrChange => 'Confirm, or tap someone else';

  @override
  String get voteSentTitle => 'Your vote is in';

  @override
  String get voteSentHelp => 'Nothing left for you to do';

  @override
  String voteWaitingFor(int count) {
    return 'Waiting for $count';
  }

  @override
  String get voteFaceVoted => 'Voted';

  @override
  String get voteFaceThinking => 'Thinking';

  @override
  String get voteSuspectPicked => 'Picked';

  @override
  String get profileBadges => 'Badges';

  @override
  String get statsOnlineOnlyNote =>
      'Wins, escapes and spotted imposters count from Online games only';

  @override
  String get profileWinsOnlineNote => 'Wins count from Online games only';

  @override
  String get badgeOnlineOnlyNote => 'Counts Online games only';

  @override
  String get rulesTitle => 'Crew rules';

  @override
  String get rulesSubtitle => 'Just 4 things so everyone has fun';

  @override
  String get rulesPointJokes => 'Keep the jokes free of insults';

  @override
  String get rulesPointHarass => 'Don\'t harass or threaten anyone';

  @override
  String get rulesPointDetails => 'Don\'t share your details or anyone else\'s';

  @override
  String get rulesPointSuspend => 'Breaking the rules can suspend your account';

  @override
  String get rulesReadFull => 'Read the full rules';

  @override
  String get rulesUsageSubtitle =>
      'Optional: usage and crash reports, no chat or words';

  @override
  String get rulesAgree => 'I agree to the rules';

  @override
  String get rulesDecline => 'I don\'t agree';

  @override
  String get rulesDeclineTitle => 'Without agreeing, we can\'t play';

  @override
  String get rulesDeclineBodyAccount =>
      'The rules protect everyone in the room, and your account stays as it is.';

  @override
  String get rulesDeclineBodyGuest => 'The rules protect everyone in the room.';

  @override
  String get rulesBackToRules => 'Back to the rules';

  @override
  String get rulesSignOut => 'Sign out';

  @override
  String get rulesDeleteMyAccount => 'Delete my account';

  @override
  String get rulesFullTitle => 'Playing rules';

  @override
  String get rulesBack => 'Back';

  @override
  String get rulesBannedTitle => 'What you can\'t write';

  @override
  String get rulesBannedBody =>
      'Insults, harassment, threats, sexual talk, racism or mocking someone\'s religion, looks or disability, and spam links and ads.';

  @override
  String get rulesScopeTitle => 'What these rules cover';

  @override
  String get rulesScopeBody =>
      'Your name, chat, hints, cup names, and player names on a shared phone.';

  @override
  String get rulesPrivacyTitle => 'Your privacy and other people\'s';

  @override
  String get rulesPrivacyBody =>
      'Don\'t write a phone number, address or password, and don\'t pretend to be someone else.';

  @override
  String get rulesBotheredTitle => 'If someone bothers you';

  @override
  String get rulesBotheredBody =>
      'Tap the dots next to their name or message to report, mute or block them.';

  @override
  String get rulesBreakersTitle => 'If someone breaks the rules';

  @override
  String get rulesBreakersBody =>
      'We review reports. We may delete the text or suspend the account.';

  @override
  String get rulesAgeTitle => 'Age';

  @override
  String get rulesAgeBody => 'The game is for ages 13 and up.';

  @override
  String get rulesContactTitle => 'Contact us';

  @override
  String get rulesContactBody =>
      'Have a question, or think your account was suspended by mistake? Write to us at:';

  @override
  String get emailCopied => 'Email copied';

  @override
  String get framesTitle => 'Your frame';

  @override
  String get framesEarnSection => 'Earn it by playing';

  @override
  String get framesOnlineOnly => 'Online only';

  @override
  String get framesPackSection => 'Crowns';

  @override
  String get framesFlameSection => 'Flame picture';

  @override
  String get framesSoon => 'Soon';

  @override
  String get framesInUse => 'In use';

  @override
  String get framesLocked => 'Locked';

  @override
  String get framePlain => 'Plain';

  @override
  String get frameLaurel => 'Golden laurel';

  @override
  String get frameMoon => 'Night moon';

  @override
  String get frameCrown => 'King\'s crown';

  @override
  String get frameIce => 'Ice crown';

  @override
  String get frameFlowers => 'Flower crown';

  @override
  String framesGamesProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total games',
      one: '1 game',
    );
    return '$done of $_temp0';
  }

  @override
  String framesWeeksProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total weeks',
      one: '1 week',
    );
    return '$done of $_temp0';
  }

  @override
  String framesDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String framesDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String get framesFlameLockedTitle => 'Play two weeks in a row';

  @override
  String framesFlameLockedHint(String days) {
    return 'Two challenges each week unlock it for $days';
  }

  @override
  String get framesFlameInUse => 'In use';

  @override
  String get framesFlameUse => 'Use it';

  @override
  String get framesFlameStop => 'Stop using';

  @override
  String get framesUnavailable =>
      'Frames are locked for now. Try again in a bit.';

  @override
  String get framesSaveFailed => 'Couldn\'t save your choice. Try again.';

  @override
  String framesEarnedTitle(String name) {
    return 'You earned $name';
  }

  @override
  String get framesEarnedLaurel =>
      'You played 30 games with the crew. The frame is yours for good.';

  @override
  String get framesEarnedMoon =>
      'You finished two challenges a week for 4 weeks in a row. The frame is yours for good.';

  @override
  String get framesFlameEarnedTitle => 'You unlocked the flame picture';

  @override
  String framesFlameEarned(String days) {
    return 'It stays with you for $days, and you can use it whenever you like.';
  }

  @override
  String get framesUseIt => 'Use it';

  @override
  String playerOptionsLabel(String name) {
    return 'Options for $name';
  }

  @override
  String get reportMuteTitle => 'Mute messages';

  @override
  String get reportMuteBody =>
      'Only you stop seeing them. The game goes on as usual.';

  @override
  String get reportSendTitle => 'Send a report';

  @override
  String get reportSendBody =>
      'Reports are private. The player isn\'t told who sent it.';

  @override
  String get reportBlockTitle => 'Block';

  @override
  String get reportBlockBody =>
      'Messages stay hidden, and there are no friend requests or invites between you.';

  @override
  String get reportClose => 'Close';

  @override
  String get reportBack => 'Back';

  @override
  String get reportReasonsTitle => 'What\'s the problem?';

  @override
  String get reportReasonAbuse => 'Insults or hurtful words';

  @override
  String get reportReasonHarassment => 'Harassment or threats';

  @override
  String get reportReasonName => 'Inappropriate name';

  @override
  String get reportReasonSpam => 'Spam or ads';

  @override
  String get reportReasonOther => 'Something else';

  @override
  String get reportSendButton => 'Send report';

  @override
  String get reportSentTitle => 'Report sent';

  @override
  String get reportSentBody =>
      'We\'ll review it. Blocking also hides the messages.';

  @override
  String get reportKeepOpen => 'No, that\'s enough';

  @override
  String reportMutedNotice(String name) {
    return 'Messages from $name are muted';
  }

  @override
  String reportBlockedNotice(String name) {
    return 'Blocked: $name';
  }

  @override
  String get seasonFrameRoyal => 'Royal frame';

  @override
  String get seasonRoadTitle => 'Month road';

  @override
  String get seasonAlbumTitle => 'Season album';

  @override
  String get seasonPharaohsName => 'Pharaohs season';

  @override
  String get seasonPharaohsShort => 'Pharaohs';

  @override
  String get seasonItemMummy => 'Cheeky Mummy';

  @override
  String get seasonItemHippo => 'Blue Hippo';

  @override
  String get seasonItemCroc => 'Nile Crocodile';

  @override
  String get seasonItemPyramid => 'Pyramid Dance';

  @override
  String get seasonItemCat => 'Pharaoh Cat';

  @override
  String seasonStepsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count steps left to the coin bag',
      one: '1 step left to the coin bag',
    );
    return '$_temp0';
  }

  @override
  String get seasonRoadDone => 'You finished the road and got the bag';

  @override
  String get seasonRuleDaily => 'Open the game every day';

  @override
  String get seasonRuleDailyGain => '1 step and 3 coins';

  @override
  String get seasonRuleWeekend => 'Play online on the weekend';

  @override
  String get seasonRuleWeekendGain => 'up to 2 extra steps';

  @override
  String seasonRoadSummary(int step) {
    return 'You are on step $step of 30. Prizes are on steps 7, 10, 14, 20, 21 and 30';
  }

  @override
  String get seasonRoadWhich => 'The road that moves';

  @override
  String get seasonRoadChangeFailed => 'Could not change the road. Try again.';

  @override
  String seasonGainCoins(int coins) {
    return 'You got $coins coins';
  }

  @override
  String seasonGainSteps(int steps) {
    String _temp0 = intl.Intl.pluralLogic(
      steps,
      locale: localeName,
      other: '$steps steps',
      one: '1 step',
    );
    return 'You got $_temp0';
  }

  @override
  String seasonGainBoth(int coins, int steps) {
    String _temp0 = intl.Intl.pluralLogic(
      steps,
      locale: localeName,
      other: '$steps steps',
      one: '1 step',
    );
    return 'You got $coins coins and $_temp0';
  }

  @override
  String get seasonUnavailable => 'Seasons are not available right now';

  @override
  String seasonStartsOn(int day, String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      '1': 'January',
      '2': 'February',
      '3': 'March',
      '4': 'April',
      '5': 'May',
      '6': 'June',
      '7': 'July',
      '8': 'August',
      '9': 'September',
      '10': 'October',
      '11': 'November',
      '12': 'December',
      'other': '',
    });
    return 'Starts $day $_temp0';
  }

  @override
  String get seasonNotStarted => 'This season has not started yet';

  @override
  String get seasonNoRoad => 'No road is open right now';

  @override
  String get seasonLegendaryHint =>
      'Legendary. It opens when you finish the set and the month road';

  @override
  String get seasonOwned => 'Yours';

  @override
  String get seasonRoyalNote => 'A gift at step 20 of the month road';

  @override
  String get seasonStep20 => 'Step 20 of the month road';

  @override
  String get seasonBuyAll => 'Get the whole set';

  @override
  String get seasonSoon => 'Soon';

  @override
  String get seasonLegendaryNote =>
      'The Pharaoh Cat is not for sale. You earn it by playing';

  @override
  String seasonItemForSale(String name, int price) {
    return '$name, $price coins';
  }

  @override
  String seasonItemOwned(String name) {
    return '$name, yours';
  }

  @override
  String seasonBuyTitle(String name) {
    return 'Buy $name?';
  }

  @override
  String get seasonBuyConfirm => 'Buy';

  @override
  String seasonBought(String name) {
    return '$name is yours now';
  }

  @override
  String get seasonWearNow => 'Wear it now';

  @override
  String get seasonWearFailed => 'Could not change your picture. Try again.';

  @override
  String seasonNeedMore(int missing) {
    return 'You need $missing more coins';
  }

  @override
  String get seasonPriceChanged => 'The price changed. Check it and try again';

  @override
  String get seasonAlreadyOwned => 'You already have this';

  @override
  String get seasonActionFailed => 'Something went wrong. Try again.';

  @override
  String get seasonAvatarSection => 'Season characters';

  @override
  String get seasonAlbumTagline =>
      'Finish a season and get a legendary character';

  @override
  String get seasonComplete => 'Complete';

  @override
  String seasonOwnedCount(int owned, int total) {
    return '$owned of $total';
  }

  @override
  String seasonAlbumCard(String name, int owned, int total) {
    return '$name, $owned of $total';
  }

  @override
  String seasonAlbumCardComplete(String name) {
    return '$name, complete';
  }

  @override
  String get seasonAlbumUnavailable => 'This album is not available';

  @override
  String seasonCoinsBalance(int coins) {
    return '$coins coins';
  }

  @override
  String seasonMilestoneCoins(int coins) {
    return 'You got $coins coins';
  }

  @override
  String seasonMilestoneBody(int step) {
    return 'You reached step $step of the month road';
  }

  @override
  String get seasonMilestoneGold => 'Your name is gold now';

  @override
  String get seasonMilestoneRoyal => 'You got the Royal frame';

  @override
  String get seasonLegendaryEarned => 'You got the Pharaoh Cat';

  @override
  String get seasonLegendaryEarnedBody =>
      'You finished the set and the month road';

  @override
  String get seasonNameSticker => 'Name';

  @override
  String get seasonBuyPays => 'You pay';

  @override
  String get seasonBuyKeep => 'You keep';

  @override
  String seasonWorn(String name) {
    return 'Wearing $name';
  }

  @override
  String get seasonSwitchOn => 'On';

  @override
  String get seasonSwitchOff => 'Off';

  @override
  String get seasonNameColorTitle => 'Your name colour';

  @override
  String get seasonNameColorNormal => 'Normal';

  @override
  String get seasonNameColorGold => 'Gold';

  @override
  String get seasonStep10 => 'Step 10 of the month road';

  @override
  String get appIconTitle => 'App icon';

  @override
  String get appIconFree => 'Free';

  @override
  String get appIconPack => 'Mystery Collection';

  @override
  String get appIconSoon => 'Soon';

  @override
  String get appIconUse => 'Use it';

  @override
  String get appIconInUse => 'In use';

  @override
  String get appIconPackSoon => 'The pack is coming soon';

  @override
  String get appIconNote =>
      'The game will close to change its icon. Just open it again. If it is on your home screen, you may need to add it again.';

  @override
  String get appIconFailed => 'Couldn\'t change the icon. Try again.';

  @override
  String get appIconChanged =>
      'Icon changed. It may take a few seconds to show.';

  @override
  String get appIconClassic => 'Classic';

  @override
  String get appIconSunset => 'Sunset';

  @override
  String get appIconNight => 'Midnight';

  @override
  String get appIconDoor => 'Behind the Door';

  @override
  String get appIconFace => 'Disguise';

  @override
  String get appIconShadow => 'Shadow';

  @override
  String get appIconLens => 'The Lens';

  @override
  String get updateRequiredTitle => 'Time to update';

  @override
  String get updateRequiredBody =>
      'Your version is too old to play with your friends. Update it and get back to the game.';

  @override
  String get updateRequiredAskFriend =>
      'Ask the friend who sent you the game for the new version.';

  @override
  String get updateRequiredUpdateNow => 'Update now';

  @override
  String get updateRequiredTryAgain => 'Try again';

  @override
  String get updateRequiredStillOld => 'This version is still too old.';

  @override
  String get updateRequiredNoAnswer =>
      'Couldn\'t check right now. Try again in a moment.';

  @override
  String get roomClosedNotice => 'The room was closed. Returning to home.';
}
