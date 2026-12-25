/// How the height of the talk screen is shared out.
///
/// The gap between table and title gives way first. When even the smallest
/// gap does not leave room for the crew, the crew row goes. After that the
/// scene scrolls: the button never moves.
class TalkBudget {
  const TalkBudget({required this.gap, required this.showCrew});

  final double gap;
  final bool showCrew;
}

/// [viewport] is the height above the button. [fixed] is everything that
/// always shows (header, scene, title, help). [crew] is the crew row with its
/// spacing, [tail] the spacing under the help line when there is no crew.
TalkBudget talkBudget({
  required double viewport,
  required double fixed,
  required double crew,
  required double tail,
  required double minGap,
}) {
  final withCrew = viewport - fixed - crew;
  if (withCrew >= minGap) return TalkBudget(gap: withCrew, showCrew: true);
  final without = viewport - fixed - tail;
  return TalkBudget(gap: without >= minGap ? without : minGap, showCrew: false);
}
