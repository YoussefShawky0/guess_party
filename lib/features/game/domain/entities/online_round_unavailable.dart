import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';

class OnlineRoundUnavailable extends Failure {
  const OnlineRoundUnavailable({
    required this.players,
    required this.finished,
    required this.roundNumber,
  }) : super('Online round unavailable');

  final List<Player> players;
  final bool finished;
  final int roundNumber;

  @override
  List<Object> get props => [...super.props, players, finished, roundNumber];
}
