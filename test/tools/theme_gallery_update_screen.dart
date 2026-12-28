import 'package:flutter/widgets.dart';
import 'package:guess_party/core/router/update_required_view.dart';

import 'theme_gallery_support.dart';

/// The page of an app that is too old to play, on both kinds of build.
void addUpdateScreen() {
  for (final store in [true, false]) {
    galleryShot('update-${store ? 'store' : 'apk'}', (tester, light) async {
      galleryView(tester, size: const Size(390, 760));
      await tester.pumpWidget(
        galleryApp(
          light,
          UpdateRequiredView(
            storeUpdate: store,
            onUpdate: () async {},
            onRetry: () async => true,
          ),
        ),
      );
      await tester.pump();
    });
  }
}
