import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/app_icon_service.dart';

void main() {
  const source = 'android/app/src/main';
  final manifest = File('$source/AndroidManifest.xml').readAsStringSync();

  test('each launcher icon has a permanent alias and a mipmap resource', () {
    final aliases = _elements(manifest, 'activity-alias').toList();
    final resources = Directory('$source/res')
        .listSync(recursive: true)
        .whereType<File>()
        .where(
          (file) => file.parent.uri.pathSegments.reversed
              .skip(1)
              .first
              .startsWith('mipmap-'),
        )
        .map((file) => file.uri.pathSegments.last.split('.').first)
        .toSet();

    expect(aliases, hasLength(LauncherIcon.values.length));
    for (final icon in LauncherIcon.values) {
      final name =
          '.icon.${icon.name[0].toUpperCase()}${icon.name.substring(1)}';
      final classic = icon == LauncherIcon.classic;
      final resource = classic ? 'ic_launcher' : 'ic_icon_${icon.name}';
      final alias = aliases.singleWhere(
        (entry) => _attribute(entry, 'name') == name,
      );

      expect(_attribute(alias, 'targetActivity'), '.MainActivity');
      expect(_attribute(alias, 'exported'), 'true');
      expect(_attribute(alias, 'enabled'), '$classic');
      expect(_attribute(alias, 'label'), '@string/app_name');
      expect(_attribute(alias, 'icon'), '@mipmap/$resource');
      expect(_attribute(alias, 'roundIcon'), '@mipmap/$resource');
      expect(_launcherFilters(alias).single, isNot(contains('<data')));
      expect(resources, contains(resource));
    }
  });

  test(
    'MainActivity provides tool discovery and OAuth without a launcher entry',
    () {
      final activities = _elements(manifest, 'activity').toList();
      final main = activities.singleWhere(
        (activity) => _attribute(activity, 'name') == '.MainActivity',
      );

      expect(_attribute(main, 'enabled'), anyOf(isNull, 'true'));
      expect(_attribute(main, 'exported'), 'true');
      expect(_attribute(main, 'launchMode'), 'singleTop');
      expect(_attribute(main, 'taskAffinity'), '');
      expect(
        _launcherFilters(main).single,
        contains('<data android:scheme="guess-party-flutter-tool"'),
      );
      expect(activities.expand(_launcherFilters), hasLength(1));

      final oauth = _elements(
        main,
        'intent-filter',
      ).singleWhere((filter) => filter.contains('android.intent.action.VIEW'));
      expect(oauth, contains('android.intent.category.DEFAULT'));
      expect(oauth, contains('android.intent.category.BROWSABLE'));
      expect(oauth, contains('android:scheme="io.supabase.guessparty"'));
      expect(oauth, contains('android:host="login-callback"'));
    },
  );
}

Iterable<String> _elements(String xml, String tag) => RegExp(
  '<$tag(?=\\s|>)[^>]*>.*?</$tag>',
  dotAll: true,
).allMatches(xml).map((match) => match.group(0)!);

String? _attribute(String element, String name) => RegExp(
  'android:$name="([^"]*)"',
).firstMatch(element.substring(0, element.indexOf('>')))?.group(1);

Iterable<String> _launcherFilters(String component) =>
    _elements(component, 'intent-filter').where(
      (filter) =>
          filter.contains('android.intent.action.MAIN') &&
          filter.contains('android.intent.category.LAUNCHER'),
    );
