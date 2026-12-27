import 'dart:async';
import 'dart:math';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/services/room_query_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/domain/local_roster.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/views/create_room_view.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_strip.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_table_scene.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/l10n/app_localizations.dart';

/// Twelve categories in the order the server lists them.
const serverCategories = <String, String>{
  'places': 'Places',
  'animals': 'Animals',
  'football_players': 'Football Players',
  'islamic_figures': 'Islamic Figures',
  'daily_products': 'Daily Products',
  'foods': 'Foods',
  'professions': 'Professions',
  'sports': 'Sports',
  'transport': 'Transport',
  'fruits_vegetables': 'Fruits & Vegetables',
  'countries': 'Countries',
  'clothes': 'Clothes',
};

class FakeQuery implements RoomQueryService {
  FakeQuery([this.loader]);

  /// Null: [serverCategories].
  Future<Map<String, String>> Function()? loader;
  int loads = 0;

  @override
  Future<String?> getRoomStatus(String roomId) async => null;

  @override
  Future<List<RoomCategory>> getActiveCategories() async {
    loads++;
    final names = await (loader?.call() ?? Future.value(serverCategories));
    return [
      for (final MapEntry(:key, :value) in names.entries)
        RoomCategory(key: key, name: value, icon: key),
    ];
  }
}

class _FakeRepo implements RoomRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Stands in for the cubit: records what the form sends and answers from a
/// script (the next outcome in [outcomes], else a new room).
class ScriptedCubit extends RoomCubit {
  ScriptedCubit() : super(repository: _FakeRepo());

  final created = <Map<String, Object?>>[];
  final rematches = <Map<String, Object?>>[];
  final startedSessions = <String>[];

  /// Taken one per create call; empty means success.
  final outcomes = <RoomState>[];

  /// While set, the room stays in "creating" until it completes.
  Completer<void>? hold;

  /// While set, the request is pending but the form is not locked yet: the
  /// player can still change the selection before the answer comes.
  Completer<void>? preHold;

  @override
  Future<void> startGameSession(String roomId) async {
    startedSessions.add(roomId);
  }

  Future<void> _answer({
    required String category,
    required int rounds,
    required int players,
    required int duration,
    required String mode,
  }) async {
    final pre = preHold;
    if (pre != null) await pre.future;
    emit(RoomLoading());
    final gate = hold;
    if (gate != null) await gate.future;
    final next = outcomes.isEmpty ? null : outcomes.removeAt(0);
    emit(
      next ??
          RoomWithPlayerCreated(
            room: Room(
              id: 'new-room',
              hostId: 'u1',
              category: category,
              maxRounds: rounds,
              currentRound: 0,
              roomCode: '654321',
              status: 'waiting',
              usedCharacterIds: const [],
              maxPlayers: players,
              roundDuration: duration,
              gameMode: mode,
            ),
            player: const Player(
              id: 'p1',
              roomId: 'new-room',
              userId: 'u1',
              username: 'Sam',
              score: 0,
              isHost: true,
            ),
          ),
    );
  }

  @override
  Future<void> createNewRoom({
    required String category,
    required int maxRounds,
    required String username,
    required int maxPlayers,
    required int roundDuration,
    required String gameMode,
    List<String>? localPlayerNames,
    List<String?>? localPlayerAvatarIds,
  }) async {
    created.add({
      'category': category,
      'rounds': maxRounds,
      'username': username,
      'players': maxPlayers,
      'duration': roundDuration,
      'mode': gameMode,
      'names': localPlayerNames,
      'avatars': localPlayerAvatarIds,
    });
    await _answer(
      category: category,
      rounds: maxRounds,
      players: maxPlayers,
      duration: roundDuration,
      mode: gameMode,
    );
  }

  @override
  Future<void> createRematch({
    required RematchSeed seed,
    required String category,
    required int maxRounds,
    required int maxPlayers,
    required int roundDuration,
    required String username,
    List<String>? localPlayerNames,
    List<String?>? localPlayerAvatarIds,
  }) async {
    rematches.add({
      'previous': seed.previousRoomId,
      'username': username,
      'category': category,
      'rounds': maxRounds,
      'players': maxPlayers,
      'duration': roundDuration,
      'names': localPlayerNames,
      'avatars': localPlayerAvatarIds,
    });
    await _answer(
      category: category,
      rounds: maxRounds,
      players: maxPlayers,
      duration: roundDuration,
      mode: seed.gameMode,
    );
  }
}

const networkError = RoomError(AppErrorCode.network);

/// Remembers what the form asks of it; can be slow or broken on demand.
class FakeSetupStore implements RoomSetupStore {
  FakeSetupStore([this.saved = const SavedRoomSetup()]);

  SavedRoomSetup saved;
  Completer<SavedRoomSetup>? slow;
  bool failLoad = false;
  bool failSave = false;
  final loads = <String>[];
  final saves = <Map<String, Object?>>[];
  final forgets = <String>[];

  @override
  Future<SavedRoomSetup> load(String userId) {
    loads.add(userId);
    if (failLoad) return Future.error(StateError('load'));
    return slow?.future ?? Future.value(saved);
  }

  @override
  Future<void> saveCreated(
    String userId, {
    required String mode,
    required RoomSettings settings,
    required String playedCategory,
    LocalGroup? group,
  }) async {
    saves.add({
      'user': userId,
      'mode': mode,
      'settings': settings,
      'played': playedCategory,
      'group': group,
    });
    if (failSave) throw StateError('save');
  }

  @override
  Future<void> forgetGroup(String userId) async {
    forgets.add(userId);
  }
}

/// A "Surprise us" that answers from a list and notes what it was asked.
class FakeSurprise {
  FakeSurprise([List<String>? picks])
    : picks = picks ?? ['places', 'animals', 'foods', 'sports'];

  final List<String> picks;
  final exceptions = <String?>[];
  final pools = <List<String>>[];
  int get calls => exceptions.length;

  String call(Iterable<String> active, {String? except}) {
    exceptions.add(except);
    pools.add(active.toList());
    return picks[(calls - 1) % picks.length];
  }
}

/// Simple rules owned by the tests: 2-12 characters, no repeats, four needed.
LocalRosterCheck fakeRosterCheck(List<String> names) {
  final issues = <LocalNameIssue?>[];
  final seen = <String>{};
  var good = 0;
  for (final name in names) {
    if (name.isEmpty) {
      issues.add(null);
      continue;
    }
    LocalNameIssue? issue;
    if (name.length < 2) {
      issue = LocalNameIssue.tooShort;
    } else if (name.length > 12) {
      issue = LocalNameIssue.tooLong;
    } else if (!seen.add(name.toLowerCase())) {
      issue = LocalNameIssue.duplicate;
    }
    if (issue == null) good++;
    issues.add(issue);
  }
  return LocalRosterCheck(issues: issues, missingPlayers: max(0, 4 - good));
}

class CreateRoomRig {
  CreateRoomRig({
    required this.cubit,
    required this.query,
    required this.surprise,
    required this.store,
    required this.router,
    required this.waitingExtras,
  });

  final ScriptedCubit cubit;
  final FakeQuery query;
  final FakeSurprise surprise;
  final FakeSetupStore store;
  final GoRouter router;
  final List<Object?> waitingExtras;
}

/// The real form on a routed app with the real theme and texts.
Future<CreateRoomRig> pumpCreateRoom(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  ThemeData? theme,
  double textScale = 1,
  Size size = const Size(800, 3000),
  double keyboard = 0,
  FakeQuery? query,
  FakeSetupStore? store,
  FakeSurprise? surprise,
  ScriptedCubit? cubit,
  RematchSeed? rematch,
  String username = 'Sam',
  String? userId,
  StoreService? storeService,
  SeasonCubit? season,
  List<RouteBase> extraRoutes = const [],
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  addTearDown(tester.view.reset);

  final theCubit = cubit ?? ScriptedCubit();
  addTearDown(theCubit.close);
  final theQuery = query ?? FakeQuery();
  final theStore = store ?? FakeSetupStore();
  final theSurprise = surprise ?? FakeSurprise();
  final extras = <Object?>[];

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => BlocProvider<RoomCubit>.value(
          value: theCubit,
          child: CreateRoomView(
            username: username,
            roomQueryService: theQuery,
            rematch: rematch,
            userId: userId,
            setupStore: theStore,
            checkRoster: fakeRosterCheck,
            pickSurprise: theSurprise.call,
            storeService: storeService ?? const DisabledStoreService(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.roomWaitingTemplate,
        builder: (_, state) {
          extras.add(state.extra);
          return const Scaffold(body: Center(child: Text('waiting')));
        },
      ),
      GoRoute(
        path: AppRoutes.roomCountdownTemplate,
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('countdown'))),
      ),
      ...extraRoutes,
    ],
  );
  addTearDown(router.dispose);

  final Widget app = RepositoryProvider<GameFeedback>.value(
    value: SilentGameFeedback(),
    child: MaterialApp.router(
      routerConfig: router,
      theme: theme ?? AppTheme.darkTheme,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ),
  );
  await tester.pumpWidget(
    season == null ? app : BlocProvider.value(value: season, child: app),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return CreateRoomRig(
    cubit: theCubit,
    query: theQuery,
    surprise: theSurprise,
    store: theStore,
    router: router,
    waitingExtras: extras,
  );
}

Finder primaryButton() => find.byKey(const Key('setup-primary-button'));

/// The arrow of the page header in step two. The key sits on the header, so
/// the arrow is looked up inside it.
Finder rosterBackButton() => find.descendant(
  of: find.byKey(const Key('roster-back')),
  matching: find.byType(IconButton),
);

/// A tile of the strip. Only exists once the real strip is joined in.
Finder tile(String key) => find.byKey(Key('category-tile-$key'));

/// A tile of the "All categories" sheet.
Finder sheetTile(String key) => find.descendant(
  of: find.byKey(const Key('all-categories-grid')),
  matching: tile(key),
);

/// What the page hands to the strip and to the scene. The tests read these
/// and call their callbacks, so they hold with the shells and the real thing.
CategoryStrip theStrip(WidgetTester tester) =>
    tester.widget<CategoryStrip>(find.byType(CategoryStrip));

CategoryTableScene theScene(WidgetTester tester) =>
    tester.widget<CategoryTableScene>(find.byType(CategoryTableScene));

/// The keys offered, "Surprise us" (null) first.
List<String?> offered(WidgetTester tester) => [
  for (final choice in theStrip(tester).choices) choice.key,
];

/// Picks like a tap on the strip does.
Future<void> choose(WidgetTester tester, String? key) async {
  theStrip(tester).onSelected(key);
  await tester.pump();
}

/// Opens "All categories" like its button on the scene does.
Future<void> openAllCategories(WidgetTester tester) async {
  theScene(tester).onShowAll();
  await tester.pumpAndSettle();
}

String? chosen(WidgetTester tester) => theStrip(tester).selected;

/// The big number of a setup tile.
String tileValue(WidgetTester tester, String id) => tester
    .widget<Text>(
      find
          .descendant(of: find.byKey(Key(id)), matching: find.byType(Text))
          .last,
    )
    .data!;

/// Switches the page to Shared-Device; small screens must scroll to it.
Future<void> tapSharedMode(WidgetTester tester) async {
  final mode = find.byKey(const Key('mode-local'));
  await tester.ensureVisible(mode);
  await tester.pump();
  await tester.tap(mode);
}

/// Opens the sheet behind a setup tile.
Future<void> openTile(WidgetTester tester, String id) async {
  await tester.ensureVisible(find.byKey(Key(id)));
  await tester.pump();
  await tester.tap(find.byKey(Key(id)));
  await tester.pumpAndSettle();
}

Future<void> closeSheet(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('setup-sheet-ok')));
  await tester.pump();
  await tester.tap(find.byKey(const Key('setup-sheet-ok')));
  await tester.pumpAndSettle();
}

Future<void> tapPrimary(WidgetTester tester) async {
  await tester.tap(primaryButton());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

/// Types [names] into the first rows of the roster (blank strings skip).
Future<void> typeNames(WidgetTester tester, List<String> names) async {
  for (var i = 0; i < names.length; i++) {
    if (names[i].isEmpty) continue;
    await tester.enterText(find.byKey(Key('roster-field-$i')), names[i]);
  }
  await tester.pump();
}

/// Online in step 1, then Shared and on to step 2.
Future<void> goToRoster(WidgetTester tester) async {
  await tapSharedMode(tester);
  await tester.pump();
  await tapPrimary(tester);
  await tester.pumpAndSettle();
}

bool isSelected(WidgetTester tester, Finder finder) {
  return tester.getSemantics(finder).flagsCollection.isSelected ==
      Tristate.isTrue;
}

/// A test with semantics on; the handle must be gone before the test ends.
void testSemantics(
  String description,
  Future<void> Function(WidgetTester tester) body,
) {
  testWidgets(description, (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await body(tester);
    } finally {
      handle.dispose();
    }
  });
}
