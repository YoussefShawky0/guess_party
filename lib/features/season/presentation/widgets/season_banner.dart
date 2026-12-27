import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/features/season/presentation/season_art.dart';
import 'package:guess_party/features/season/presentation/widgets/coin_amount.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/features/season/presentation/season_palette.dart';

/// The season at the top of the Store: the sunset scene, the name of the
/// season and the coins of the player. Opens the season page. Nothing is
/// drawn until the server has answered for seasons, or when no season is
/// running or coming.
class SeasonBanner extends StatelessWidget {
  const SeasonBanner({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final season = context.read<SeasonCubit?>();
    if (season == null) return const SizedBox.shrink();
    return BlocBuilder<SeasonCubit, SeasonState>(
      bloc: season,
      builder: (context, state) {
        final snapshot = state.snapshot;
        final headline = snapshot?.headline;
        if (snapshot == null ||
            headline == null ||
            headline.status == SeasonStatus.past) {
          return const SizedBox.shrink();
        }
        return _Banner(
          name: SeasonArt.name(context.l10n, headline.id),
          coins: snapshot.coins,
          onOpen: onOpen,
        );
      },
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.name,
    required this.coins,
    required this.onOpen,
  });

  final String name;
  final int coins;
  final VoidCallback onOpen;

  static const _plum = Color(0xFF4A1A56);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final radius = BorderRadius.circular(24);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Semantics(
        button: true,
        label: '$name, ${l10n.seasonCoinsBalance(coins)}',
        excludeSemantics: true,
        onTap: onOpen,
        child: Material(
          key: const Key('season-banner'),
          color: _plum,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpen,
            child: SizedBox(
              height: 118,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    SeasonArt.pharaohsScene,
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                  ),
                  PositionedDirectional(
                    start: 16,
                    bottom: 12,
                    end: 16,
                    child: Text(
                      name,
                      style: seasonText(
                        context,
                        size: 24,
                        weight: 800,
                        color: Colors.white,
                      ).copyWith(height: 1.15),
                    ),
                  ),
                  PositionedDirectional(
                    end: 12,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 3, 6, 3),
                      decoration: BoxDecoration(
                        color: _plum,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: CoinAmount(
                        coins,
                        color: Colors.white,
                        coin: 22,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
