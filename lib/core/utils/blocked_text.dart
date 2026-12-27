abstract final class BlockedText {
  static const terms = <String>{
    'fuck',
    'fucker',
    'fucking',
    'motherfucker',
    'shit',
    'asshole',
    'cunt',
    'nigger',
    'raghead',
    'wetback',
    'send nudes',
    'bitch',
    'bitches',
    'whore',
    'slut',
    'sluts',
    'pussy',
    'faggot',
    'faggots',
    'nigga',
    'niggers',
    'dickhead',
    'cocksucker',
    'blowjob',
    'wanker',
    'كسمك',
    'كسم',
    'شرموطة',
    'متناك',
    'متناكة',
    'منيوك',
    'منيوكة',
    'قحبة',
    'كس امك',
    'كس اختك',
    'ابن القحبة',
    'شرموط',
    'شرموطه',
    'شراميط',
    'قحبه',
    'قحاب',
    'متناكه',
    'متناكين',
    'منيوكه',
    'خولات',
    'عرص',
    'معرص',
    'زبي',
    'طيز',
    'طيزك',
    'انيكك',
    'هنيكك',
    'بنيكك',
    'اتناك',
    'ينيكك',
    'نيكك',
    'مخنث',
    'ديوث',
    'كسمين امك',
    'كس امكم',
    'كس ام',
    'كسختك',
    'kosomak',
    'kosomk',
    'kosomen',
    'sharmoota',
    'sharmouta',
    'sharmota',
    'khawal',
    '5awal',
    'metnak',
    'mtnak',
    'm3ars',
  };

  static final _ignored = RegExp(
    r'[\u00ad\u0300-\u036f\u0610-\u061a\u061c\u0640\u064b-\u065f'
    r'\u0670\u06d6-\u06dc\u06df-\u06e4\u06e7\u06e8\u06ea-\u06ed'
    r'\u0898-\u089f\u08ca-\u08e1\u08e3-\u08ff\u180e\u1ab0-\u1aff'
    r'\u1dc0-\u1dff\u200b-\u200f\u202a-\u202e\u2060-\u206f'
    r'\u20d0-\u20ff\ufe00-\ufe0f\ufe20-\ufe2f\ufeff]',
    unicode: true,
  );
  static final _repeatedLetter = RegExp(r'(\p{L})\1{2,}', unicode: true);
  static final _token = RegExp(r'[\p{L}\p{Nd}]+', unicode: true);
  static final _singleLetter = RegExp(
    r'^(?![\uac00-\ud7a3])\p{L}$',
    unicode: true,
  );
  static final _arabicPrefix = RegExp(r'^[وف]?([بك]?ال|لل|[بكل])?$');
  static final _arabicStart = RegExp(r'^[ء-ي]');

  // Canonically accented letters that can fold into a Latin or Arabic term.
  static const _letterGroups = <String, String>{
    'a': 'àáâãäåāăąǎǟǡǻȁȃȧḁạảấầẩẫậắằẳẵặ',
    'b': 'ḃḅḇ',
    'c': 'çćĉċčḉ',
    'd': 'ďḋḍḏḑḓ',
    'e': 'èéêëēĕėęěȅȇȩḕḗḙḛḝẹẻẽếềểễệ',
    'f': 'ḟ',
    'g': 'ĝğġģǧǵḡ',
    'h': 'ĥȟḣḥḧḩḫẖ',
    'i': 'ìíîïĩīĭįǐȉȋḭḯỉịİ',
    'j': 'ĵǰ',
    'k': 'ķǩḱḳḵ',
    'l': 'ĺļľḷḹḻḽ',
    'm': 'ḿṁṃ',
    'n': 'ñńņňǹṅṇṉṋ',
    'o': 'òóôõöōŏőơǒǫǭȍȏȫȭȯȱṍṏṑṓọỏốồổỗộớờởỡợ',
    'p': 'ṕṗ',
    'r': 'ŕŗřȑȓṙṛṝṟ',
    's': 'śŝşšșṡṣṥṧṩ',
    't': 'ţťțṫṭṯṱẗ',
    'u': 'ùúûüũūŭůűųưǔǖǘǚǜȕȗṳṵṷṹṻụủứừửữự',
    'v': 'ṽṿ',
    'w': 'ŵẁẃẅẇẉẘ',
    'x': 'ẋẍ',
    'y': 'ýÿŷȳẏẙỳỵỷỹ',
    'z': 'źżžẑẓẕ',
    'ا': 'آأإٱ',
    'و': 'ؤ',
    'ي': 'ىیئ',
  };
  static final _baseLetters = <int, int>{
    for (final entry in _letterGroups.entries)
      for (final rune in entry.value.runes) rune: entry.key.codeUnitAt(0),
  };

  static bool contains(String text) {
    final tokens = _token
        .allMatches(_normalize(text))
        .map((match) => match[0]!)
        .toList();
    final spacedLetters = StringBuffer();
    for (var i = 0; i < tokens.length; i++) {
      final token = tokens[i];
      if (_matchesTerm(token) ||
          (i + 1 < tokens.length && _matchesTerm('$token ${tokens[i + 1]}'))) {
        return true;
      }

      if (_singleLetter.hasMatch(token)) {
        spacedLetters.write(token);
      } else {
        if (spacedLetters.length > 1 &&
            _matchesTerm(_normalize(spacedLetters.toString()))) {
          return true;
        }
        spacedLetters.clear();
      }
    }
    return spacedLetters.length > 1 &&
        _matchesTerm(_normalize(spacedLetters.toString()));
  }

  static String _normalize(String input) {
    final text = String.fromCharCodes(
      input.runes.take(500),
    ).toLowerCase().replaceAll(_ignored, '');
    final folded = String.fromCharCodes(
      text.runes.map((rune) => _baseLetters[rune] ?? rune),
    );
    return folded.replaceAllMapped(_repeatedLetter, (match) => match[1]!);
  }

  static bool _matchesTerm(String candidate) {
    if (terms.contains(candidate)) return true;

    for (var length = 1; length <= 4 && length < candidate.length; length++) {
      if (!_arabicPrefix.hasMatch(candidate.substring(0, length))) continue;
      final remainder = candidate.substring(length);
      if (_arabicStart.hasMatch(remainder) && terms.contains(remainder)) {
        return true;
      }
    }
    return false;
  }
}
