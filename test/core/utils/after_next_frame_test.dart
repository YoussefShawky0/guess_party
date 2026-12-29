import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/utils/after_next_frame.dart';

void main() {
  testWidgets('asks for a frame and runs after it', (tester) async {
    var ran = false;
    afterNextFrame(() => ran = true);

    expect(tester.binding.hasScheduledFrame, isTrue);
    expect(ran, isFalse);
    await tester.pump();
    expect(ran, isTrue);
  });
}
