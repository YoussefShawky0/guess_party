import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/shared/design/shimmer.dart';

const _label = 'Loading choices';

Widget _app({
  bool reduceMotion = false,
  bool tickerEnabled = true,
  Widget? child,
}) {
  final content = Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: TickerMode(
        enabled: tickerEnabled,
        child: Center(
          child: SizedBox(
            width: 160,
            child: Shimmer(
              label: _label,
              child:
                  child ??
                  const Row(
                    spacing: 8,
                    children: [
                      Expanded(child: ShimmerBlock(height: 48, radius: 8)),
                      Expanded(child: ShimmerBlock(height: 48, radius: 8)),
                    ],
                  ),
            ),
          ),
        ),
      ),
    ),
  );
  return Theme(data: AppTheme.lightTheme, child: content);
}

void main() {
  testWidgets('reduced motion shows plain blocks and schedules no ticks', (
    tester,
  ) async {
    await tester.pumpWidget(_app(reduceMotion: true));
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.layers.whereType<ShaderMaskLayer>(), isEmpty);
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.getSize(find.byType(Shimmer)), const Size(160, 48));
    expect(tester.takeException(), isNull);
  });

  testWidgets('one mask moves without rebuilding its blanks', (tester) async {
    var builds = 0;
    await tester.pumpWidget(
      _app(
        child: Builder(
          builder: (_) {
            builds++;
            return const ShimmerBlock(height: 48);
          },
        ),
      ),
    );
    final first = tester.layers.whereType<ShaderMaskLayer>().single.shader;
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.hasRunningAnimations, isTrue);
    expect(
      tester.layers.whereType<ShaderMaskLayer>().single.shader,
      isNot(first),
    );
    expect(builds, 1);
  });

  testWidgets('turning ticker mode off stops painting new frames', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(_app(tickerEnabled: false));
    await tester.pump();
    final frozen = tester.layers.whereType<ShaderMaskLayer>().single.shader;
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.hasRunningAnimations, isFalse);
    expect(
      tester.layers.whereType<ShaderMaskLayer>().single.shader,
      same(frozen),
    );
  });

  testWidgets('only the live loading label is exposed', (tester) async {
    await tester.pumpWidget(
      _app(
        child: Semantics(
          label: 'Hidden placeholder',
          child: const ShimmerBlock(height: 48),
        ),
      ),
    );

    final loading = find.bySemanticsLabel(_label);
    expect(loading, findsOneWidget);
    expect(tester.getSemantics(loading).flagsCollection.isLiveRegion, isTrue);
    expect(find.bySemanticsLabel('Hidden placeholder'), findsNothing);
  }, semanticsEnabled: true);
}
