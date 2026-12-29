import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/presentation/round/round_countdown.dart';
import 'package:guess_party/l10n/app_localizations.dart';

void main() {
  late _ClockCubit cubit;
  late int timeUps;
  late List<int> seconds;

  setUp(() {
    cubit = _ClockCubit();
    timeUps = 0;
    seconds = [];
  });

  Future<void> pump(WidgetTester tester, DateTime end) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BlocProvider<GameCubit>.value(
        value: cubit,
        child: RoundCountdown(
          phaseEndTime: end,
          onTimeUp: () => timeUps++,
          onSecond: seconds.add,
          builder: (_, remaining) => Text('$remaining'),
        ),
      ),
    ),
  );

  Future<void> pass(WidgetTester tester, Duration time) async {
    cubit.serverNow = cubit.serverNow.add(time);
    await tester.pump(time);
    await tester.pump();
  }

  testWidgets('never ends before the real end time', (tester) async {
    await pump(tester, cubit.serverNow.add(const Duration(milliseconds: 1500)));
    expect(find.text('2'), findsOneWidget);

    await pass(tester, const Duration(milliseconds: 500));
    expect(find.text('1'), findsOneWidget);
    await pass(tester, const Duration(milliseconds: 900));
    expect(timeUps, 0);

    await pass(tester, const Duration(milliseconds: 100));
    expect(timeUps, 1);
    expect(seconds, [2, 1, 0]);

    await pass(tester, const Duration(seconds: 5));
    expect(timeUps, 1);
  });

  testWidgets('an already finished phase reports once, after the build', (
    tester,
  ) async {
    await pump(tester, cubit.serverNow.subtract(const Duration(seconds: 3)));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(timeUps, 1);
  });

  testWidgets('a clock mounted while inactive waits for resume', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    await pump(tester, cubit.serverNow.subtract(const Duration(seconds: 3)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(timeUps, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(timeUps, 1);
  });

  testWidgets('a new end time starts the clock again', (tester) async {
    await pump(tester, cubit.serverNow.add(const Duration(seconds: 1)));
    await pass(tester, const Duration(seconds: 1));
    await pump(tester, cubit.serverNow.add(const Duration(seconds: 1)));
    await pass(tester, const Duration(seconds: 1));
    expect(timeUps, 2);
  });

  testWidgets('a moved phone clock is checked before the time is up', (
    tester,
  ) async {
    final real = cubit.serverNow;
    await pump(tester, real.add(const Duration(seconds: 30)));
    // The phone's clock jumps ahead; the first question to the server fails.
    cubit
      ..isClockSettled = false
      ..onSettle = () {};
    await pass(tester, const Duration(minutes: 5));
    expect(timeUps, 0);

    cubit.onSettle = () => cubit
      ..isClockSettled = true
      ..serverNow = real.add(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(timeUps, 0);
    expect(find.text('20'), findsOneWidget);

    for (var i = 0; i < 20; i++) {
      await pass(tester, const Duration(seconds: 1));
    }
    expect(timeUps, 1);
  });
}

class _ClockCubit extends Cubit<GameState> implements GameCubit {
  _ClockCubit() : super(GameInitial());

  @override
  DateTime serverNow = DateTime.utc(2026, 12, 24, 12);

  @override
  bool isClockSettled = true;

  VoidCallback? onSettle;

  @override
  Future<void> settleClock() async => onSettle?.call();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
