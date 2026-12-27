import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/chat/domain/entities/chat_message.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:guess_party/features/game/presentation/views/game_over_view.dart';
import 'package:guess_party/features/report/presentation/player_reporting.dart';
import 'package:guess_party/features/report/presentation/widgets/player_actions_sheet.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/presentation/views/widgets/waiting_room_body.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/widgets/chat_message_bubble.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../../../helpers/online_round_helpers.dart';
import '../../../helpers/report_fakes.dart';
import '../../friends/views/friends_view_fakes.dart';

/// No spaces: it cannot wrap, so it must be cut or scaled.
const _longName = 'WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW';
const _longArabic = 'عبدالرحمنعبدالرحمنعبدالرحمنعبدالرحمنعبدالرحمن';

final _sizes = const [Size(320, 568), Size(390, 844)];
const _scales = [1.0, 1.3, 2.0];
const _locales = [Locale('en'), Locale('ar')];

Widget _app(
  Widget home, {
  required Locale locale,
  required ThemeData theme,
  required double scale,
}) => RepositoryProvider<GameFeedback>.value(
  value: SilentGameFeedback(),
  child: MaterialApp(
    theme: theme,
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: home,
  ),
);

Player _player(int n, String name) => Player(
  id: 'row-$n',
  roomId: 'room-1',
  userId: 'u$n',
  username: name,
  score: 0,
  isHost: n == 1,
);

void _expectTarget(WidgetTester tester, Finder finder) {
  final size = tester.getSize(finder);
  expect(size.width, greaterThanOrEqualTo(48));
  expect(size.height, greaterThanOrEqualTo(48));
}

void main() {
  setUpAll(loadGameFonts);

  for (final size in _sizes) {
    for (final scale in _scales) {
      for (final locale in _locales) {
        for (final theme in [AppTheme.darkTheme, AppTheme.lightTheme]) {
          final dark = theme.brightness == Brightness.dark;
          final where =
              '${size.width.toInt()}x${size.height.toInt()} '
              'scale $scale ${locale.languageCode} ${dark ? 'dark' : 'light'}';
          final name = locale.languageCode == 'ar' ? _longArabic : _longName;
          final l10n = lookupAppLocalizations(locale);

          Future<void> setSize(WidgetTester tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);
          }

          testWidgets('the sheet, all three steps, $where', (tester) async {
            await setSize(tester);
            await tester.pumpWidget(
              _app(
                Scaffold(
                  body: Builder(
                    builder: (context) => TextButton(
                      key: const Key('open'),
                      onPressed: () => unawaited(
                        showPlayerActionsSheet(
                          context,
                          target: (playerId: 'p1', name: name, avatarId: 'a02'),
                          repository: FakeReportRepository(),
                          onMute: () async => null,
                          onBlocked: () {},
                        ),
                      ),
                      child: const Text('open'),
                    ),
                  ),
                ),
                locale: locale,
                theme: theme,
                scale: scale,
              ),
            );
            await tester.tap(find.byKey(const Key('open')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // The last row and the close button must be reachable.
            await tester.ensureVisible(find.text(l10n.reportClose));
            await tester.ensureVisible(find.text(l10n.reportSendTitle));
            await tester.pump();
            await tester.tap(find.text(l10n.reportSendTitle));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // A new step opens at its top, whatever was scrolled before.
            final scroll = tester.state<ScrollableState>(
              find
                  .descendant(
                    of: find.byType(BottomSheet),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            );
            expect(scroll.position.pixels, 0);

            await tester.ensureVisible(find.text(l10n.reportReasonSpam));
            await tester.pump();
            await tester.tap(find.text(l10n.reportReasonSpam));
            await tester.pump();
            await tester.ensureVisible(find.byKey(const Key('report-send')));
            await tester.tap(find.byKey(const Key('report-send')));
            await tester.pumpAndSettle();
            expect(find.text(l10n.reportSentTitle), findsOneWidget);
            expect(tester.takeException(), isNull);
            await tester.ensureVisible(find.byKey(const Key('report-block')));
            await tester.pump();
            expect(tester.takeException(), isNull);
          });

          testWidgets('waiting room seats with a ⋮, $where', (tester) async {
            await setSize(tester);
            final reporting = PlayerReporting(
              reports: FakeReportRepository(),
              chat: FakeChatRepository(),
            );
            await tester.pumpWidget(
              _app(
                Scaffold(
                  body: WaitingRoomBody(
                    header: const SizedBox(height: 48),
                    room: const Room(
                      id: 'room-1',
                      roomCode: 'ABC123',
                      hostId: 'u1',
                      maxRounds: 3,
                      maxPlayers: 10,
                      roundDuration: 60,
                      status: 'waiting',
                      category: 'animals',
                      currentRound: 0,
                      usedCharacterIds: [],
                      gameMode: 'online',
                    ),
                    players: [for (var i = 1; i <= 10; i++) _player(i, name)],
                    isHost: false,
                    onStartGame: () {},
                    myUserId: 'u1',
                    onPlayerOptions: (player) => unawaited(
                      reporting.open(
                        tester.element(find.byType(WaitingRoomBody)),
                        roomId: 'room-1',
                        player: player,
                      ),
                    ),
                  ),
                ),
                locale: locale,
                theme: theme,
                scale: scale,
              ),
            );
            await tester.pump();
            expect(tester.takeException(), isNull);

            expect(find.byKey(const Key('seat-options-row-1')), findsNothing);
            for (var i = 2; i <= 10; i++) {
              final options = find.byKey(Key('seat-options-row-$i'));
              await tester.ensureVisible(options);
              await tester.pump();
              _expectTarget(tester, options);
              expect(options.hitTestable(), findsOneWidget, reason: 'row-$i');
            }
            expect(tester.takeException(), isNull);
          });

          testWidgets('game over with friend and ⋮ side by side, $where', (
            tester,
          ) async {
            await setSize(tester);
            final friends = FakeRoomFriendsCubit(
              relations: {
                for (var i = 2; i <= 7; i++) 'row-$i': FriendRelation.none,
              },
            );
            await tester.pumpWidget(
              _app(
                GameOverView(
                  players: [for (var i = 1; i <= 7; i++) _player(i, name)],
                  playerScores: {
                    for (var i = 1; i <= 7; i++) 'row-$i': 80 - i * 10,
                  },
                  roomId: 'room-1',
                  gameMode: GameConstants.gameModeOnline,
                  currentUserId: 'u1',
                  reporting: PlayerReporting(
                    reports: FakeReportRepository(),
                    chat: FakeChatRepository(),
                  ),
                  createRoomFriendsCubit: () => friends,
                ),
                locale: locale,
                theme: theme,
                scale: scale,
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            expect(tester.takeException(), isNull);

            for (var i = 2; i <= 7; i++) {
              final options = find.byKey(Key('game-over-options-row-$i'));
              await tester.ensureVisible(options);
              await tester.pump();
              _expectTarget(tester, options);
              expect(options.hitTestable(), findsOneWidget, reason: 'row-$i');
              expect(tester.takeException(), isNull);
            }
          });

          testWidgets('a chat row with a ⋮ and a long name, $where', (
            tester,
          ) async {
            await setSize(tester);
            final message = ChatMessage(
              id: 'm1',
              roomId: 'room-1',
              roundId: 'round-1',
              playerId: 'row-2',
              username: name,
              content: '$name $name',
              createdAt: DateTime.utc(2026),
            );
            await tester.pumpWidget(
              _app(
                Scaffold(
                  // The real list scrolls: only the width is under test.
                  body: SingleChildScrollView(
                    padding: const EdgeInsets.all(8),
                    child: ChatMessageBubble(
                      message: message,
                      sender: _player(2, name),
                      isCurrentUser: false,
                      onLongPress: () {},
                      onOptions: () {},
                    ),
                  ),
                ),
                locale: locale,
                theme: theme,
                scale: scale,
              ),
            );
            await tester.pump();

            expect(tester.takeException(), isNull);
            _expectTarget(tester, find.byKey(const Key('chat-options-m1')));
          });
        }
      }
    }
  }
}
