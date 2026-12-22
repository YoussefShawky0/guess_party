import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/l10n/app_localizations.dart';

Map<String, String> _arb(String locale) {
  final json =
      jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
          as Map<String, dynamic>;
  return {
    for (final entry in json.entries)
      if (!entry.key.startsWith('@') && entry.value is String)
        entry.key: entry.value as String,
  };
}

bool _isCupKey(String key) =>
    key.startsWith('cup') ||
    key.startsWith('errCup') ||
    key == 'errInvalidCupName';

/// The names inside `{...}` that are values (not plural keywords).
Set<String> _placeholders(String message) {
  final names = <String>{};
  // `{count, plural, ...}` names the value before the comma.
  for (final match in RegExp(r'\{(\w+),\s*plural').allMatches(message)) {
    names.add(match.group(1)!);
  }
  // The words inside plural branches (`=1{Champion}`) are text, not values.
  const known = {'count', 'place', 'name', 'points', 'code', 'player'};
  for (final match in RegExp(r'\{(\w+)\}').allMatches(message)) {
    if (known.contains(match.group(1))) names.add(match.group(1)!);
  }
  return names;
}

void main() {
  final en = _arb('en');
  final ar = _arb('ar');
  final enCup = {
    for (final e in en.entries)
      if (_isCupKey(e.key)) e.key: e.value,
  };
  final arCup = {
    for (final e in ar.entries)
      if (_isCupKey(e.key)) e.key: e.value,
  };

  test('there are cup strings in both languages', () {
    expect(enCup.length, greaterThan(40));
    expect(arCup.keys.toSet(), enCup.keys.toSet());
  });

  test('both languages use the same placeholders', () {
    for (final key in enCup.keys) {
      expect(
        _placeholders(arCup[key]!),
        _placeholders(enCup[key]!),
        reason: key,
      );
    }
  });

  test('no Arabic string is just the English one', () {
    for (final key in enCup.keys) {
      expect(arCup[key], isNot(enCup[key]), reason: key);
    }
  });

  test(
    'no string joins two numbers with a sign bidirectional text can swap',
    () {
      final joined = RegExp(r'\d\s*[-/–—:·|+]\s*\d');
      for (final strings in [enCup, arCup]) {
        for (final entry in strings.entries) {
          expect(entry.value, isNot(matches(joined)), reason: entry.key);
          // No "+3": the sign flips next to Arabic.
          expect(
            entry.value,
            isNot(contains(RegExp(r'\+\s*[\d{]'))),
            reason: entry.key,
          );
        }
      }
    },
  );

  test('places are words, not ordinals', () {
    for (final entry in enCup.entries) {
      expect(
        entry.value,
        isNot(matches(RegExp(r'\b\d+(st|nd|rd|th)\b'))),
        reason: entry.key,
      );
    }
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(l10n.cupPlace(2), 'Place 2');
    expect(lookupAppLocalizations(const Locale('ar')).cupPlace(2), 'المركز 2');
  });

  group('plurals', () {
    final l10nEn = lookupAppLocalizations(const Locale('en'));
    final l10nAr = lookupAppLocalizations(const Locale('ar'));

    test('English', () {
      expect(l10nEn.cupMembersCount(1), '1 member');
      expect(l10nEn.cupMembersCount(12), '12 members');
      expect(l10nEn.cupGamesCount(0), 'No games yet');
      expect(l10nEn.cupGamesCount(1), '1 game');
      expect(l10nEn.cupGamesCount(5), '5 games');
      expect(l10nEn.cupPoints(0), '0 points');
      expect(l10nEn.cupPoints(1), '1 point');
      expect(l10nEn.cupPoints(7), '7 points');
      expect(l10nEn.cupChampionsTitle(1), 'Champion');
      expect(l10nEn.cupChampionsTitle(2), 'Champions');
      expect(l10nEn.cupGameOverPoints(0), 'No cup points this time');
      expect(l10nEn.cupGameOverPoints(1), 'You got 1 cup point');
      expect(l10nEn.cupGameOverPoints(3), 'You got 3 cup points');
    });

    test('Arabic uses the right form for each count', () {
      expect(l10nAr.cupMembersCount(1), 'عضو واحد');
      expect(l10nAr.cupMembersCount(2), 'عضوين');
      expect(l10nAr.cupMembersCount(3), '3 أعضاء');
      expect(l10nAr.cupMembersCount(10), '10 أعضاء');
      expect(l10nAr.cupMembersCount(11), '11 عضو');
      expect(l10nAr.cupMembersCount(12), '12 عضو');

      expect(l10nAr.cupGamesCount(0), 'لسه مفيش جيمات');
      expect(l10nAr.cupGamesCount(1), 'جيم واحد');
      expect(l10nAr.cupGamesCount(2), 'جيمين');
      expect(l10nAr.cupGamesCount(3), '3 جيمات');
      expect(l10nAr.cupGamesCount(11), '11 جيم');

      expect(l10nAr.cupPoints(0), '0 نقطة');
      expect(l10nAr.cupPoints(1), 'نقطة واحدة');
      expect(l10nAr.cupPoints(2), 'نقطتين');
      expect(l10nAr.cupPoints(3), '3 نقط');
      expect(l10nAr.cupPoints(11), '11 نقطة');

      expect(l10nAr.cupChampionsTitle(1), 'البطل');
      expect(l10nAr.cupChampionsTitle(2), 'البطلين');
      expect(l10nAr.cupChampionsTitle(3), 'الأبطال');

      expect(l10nAr.cupGameOverPoints(0), 'مفيش نقط للكاس المرة دي');
      expect(l10nAr.cupGameOverPoints(1), 'خدت نقطة واحدة للكاس');
      expect(l10nAr.cupGameOverPoints(2), 'خدت نقطتين للكاس');
      expect(l10nAr.cupGameOverPoints(3), 'خدت 3 نقط للكاس');
    });
  });

  test('the shared message is built from words and isolated names', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final ar = lookupAppLocalizations(const Locale('ar'));

    expect(
      l10n.cupShareLine(2, '\u2068Omar\u2069', l10n.cupPoints(7)),
      'Place 2: \u2068Omar\u2069, 7 points',
    );
    expect(
      ar.cupShareLine(2, '\u2068عمر\u2069', ar.cupPoints(7)),
      'المركز 2: \u2068عمر\u2069، 7 نقط',
    );
    expect(
      l10n.cupShareHeader('\u2068Friday\u2069'),
      '\u2068Friday\u2069 cup standings',
    );
  });

  test('the rules are the same set of numbers in both languages', () {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      final l10n = lookupAppLocalizations(locale);
      String digits(String s) =>
          RegExp(r'\d+').allMatches(s).map((m) => m.group(0)).join(',');
      // Rule 4: 3 rounds, 3 votes, 3 members, 3 rounds again.
      expect(digits(l10n.cupHowGames), '3,3,3,3', reason: '$locale');
      // Rule 5: places 1-3 and 3, 2, 1, 0 points; tie at 1 gets 3, next is 3;
      // a score of 0 gets 0.
      // Arabic says "zero" as a word.
      expect(
        digits(l10n.cupHowPoints),
        locale.languageCode == 'en'
            ? '1,3,2,2,3,1,0,1,3,3,0,0'
            : '1,3,2,2,3,1,1,3,3',
        reason: '$locale',
      );
      // Rule 6: the best 5.
      expect(digits(l10n.cupHowBest), '5', reason: '$locale');
    }
  });
}
