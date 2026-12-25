import 'package:flutter/material.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_now/now_frame.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

/// A cup that ends within two days and where I already have a place.
class CupNow extends StatelessWidget {
  const CupNow({super.key, required this.cup, required this.onOpen});

  final CupSummary cup;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = cup.endsIn < const Duration(hours: 24)
        ? l10n.homeCupLastDay(cup.name)
        : l10n.homeCupSoon(cup.name);
    final place = cup.place ?? 0;
    final body = place == 1 ? l10n.homeCupFirst : l10n.homeCupPlace(place);

    return NowFrame(
      key: const Key('home-now-cup'),
      leading: const FeatureIcon(GameFeature.cup, size: NowFrame.leadingSize),
      title: title,
      body: body,
      semanticLabel: '$title. $body',
      onTap: () => onOpen(cup.id),
    );
  }
}
