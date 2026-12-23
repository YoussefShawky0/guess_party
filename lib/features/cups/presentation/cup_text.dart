import 'package:guess_party/features/cups/domain/entities/cup_detail.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

/// Hands [text] to the system share sheet. Screens take it as a parameter so
/// tests can watch what would be shared.
typedef ShareText = void Function(String text);

void shareText(String text) =>
    SharePlus.instance.share(ShareParams(text: text));

/// [text] inside a sentence of the other script, kept as one unit: a name in
/// Arabic, Latin or both cannot reorder the words around it.
String isolate(String text) => '\u2068$text\u2069';

/// For codes: always read left-to-right, also inside Arabic.
String isolateLtr(String text) => '\u2066$text\u2069';

/// The name of a member, or the anonymous line for a deleted account.
String memberName(AppLocalizations l10n, CupMember member) =>
    member.displayName ?? l10n.cupFormerPlayer;

/// The standings as plain text, for a message to the group. One line per
/// member who has a place; `place 2: Omar, 7 points`, never `2 - 7`.
String standingsMessage(
  AppLocalizations l10n,
  CupDetail cup, {
  required String formattedCode,
}) {
  final lines = [
    l10n.cupShareHeader(isolate(cup.name)),
    for (final member in cup.members)
      if (member.place != null)
        l10n.cupShareLine(
          member.place!,
          isolate(memberName(l10n, member)),
          l10n.cupPoints(member.points),
        ),
    // A finished cup cannot be joined any more.
    if (!cup.isFinished) l10n.cupShareFooter(isolateLtr(formattedCode)),
  ];
  return lines.join('\n');
}
