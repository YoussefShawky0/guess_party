import 'package:equatable/equatable.dart';

class VoteState extends Equatable {
  final Map<String, String> votes;
  final int submittedCount;
  final int requiredCount;
  final bool allRequiredSubmitted;

  /// Null when the server does not send oter_ids.
  final Set<String>? voterIds;

  const VoteState({
    required this.votes,
    required this.submittedCount,
    required this.requiredCount,
    required this.allRequiredSubmitted,
    this.voterIds,
  });

  @override
  List<Object?> get props => [
    votes,
    submittedCount,
    requiredCount,
    allRequiredSubmitted,
    voterIds,
  ];
}
