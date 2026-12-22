import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Room _room(String mode) => Room(
  id: 'r1',
  hostId: 'u1',
  category: 'movies',
  maxRounds: 3,
  currentRound: 3,
  roomCode: '123456',
  status: 'finished',
  usedCharacterIds: const [],
  maxPlayers: 6,
  roundDuration: 60,
  gameMode: mode,
);

void main() {
  group('error codes', () {
    final codes = {
      'INVALID_CUP_NAME': AppErrorCode.invalidCupName,
      'CUP_LIMIT_REACHED': AppErrorCode.cupLimitReached,
      'CUP_FULL': AppErrorCode.cupFull,
      'CUP_NOT_FOUND': AppErrorCode.cupNotFound,
      'CUP_ROOM_LOCKED': AppErrorCode.cupRoomLocked,
    };
    for (final entry in codes.entries) {
      test('${entry.key} is read from the database error', () {
        expect(
          appErrorCodeFrom(
            PostgrestException(message: entry.key, code: 'P0001'),
          ),
          entry.value,
        );
        expect(
          appErrorCodeFrom(Exception('rpc failed: ${entry.key}')),
          entry.value,
        );
      });

      for (final locale in const [Locale('en'), Locale('ar')]) {
        test('${entry.key} has friendly text in ${locale.languageCode}', () {
          final l10n = lookupAppLocalizations(locale);
          final text = localizedErrorMessage(l10n, entry.value);
          expect(text.trim(), isNotEmpty);
          expect(text, isNot(contains('CUP_')));
          expect(text, isNot(contains('P0001')));
        });
      }
    }

    test('an unknown cup code stays unknown, not a cup error', () {
      expect(
        appErrorCodeFrom(PostgrestException(message: 'CUP_SOMETHING_NEW')),
        AppErrorCode.unknown,
      );
    });

    test('AUTH_REQUIRED is still read', () {
      expect(
        appErrorCodeFrom(
          PostgrestException(message: 'AUTH_REQUIRED', code: '28000'),
        ),
        AppErrorCode.authRequired,
      );
    });
  });

  group('analytics events', () {
    const events = <AnalyticsEvent>[
      CupCreatedEvent(),
      CupJoinedEvent(),
      CupRoomChosenEvent(),
      CupViewedEvent(),
    ];

    test('have the documented names', () {
      expect(events.map((e) => e.name), [
        'cup_created',
        'cup_joined',
        'cup_room_chosen',
        'cup_viewed',
      ]);
    });

    test('carry no ids, names or codes', () {
      for (final event in events) {
        expect(event.params, isEmpty, reason: event.name);
      }
    });
  });

  group('routes', () {
    test('the cup list and one cup', () {
      expect(AppRoutes.cups, '/cups');
      expect(AppRoutes.cupTemplate, '/cups/:cupId');
      expect(AppRoutes.cup('abc-123'), '/cups/abc-123');
    });

    test('an id is encoded, so it cannot change the path', () {
      expect(AppRoutes.cup('a/b'), '/cups/a%2Fb');
    });
  });

  group('RematchSeed', () {
    final players = [
      const Player(
        id: 'p1',
        roomId: 'r1',
        userId: 'u1',
        username: 'Sam',
        score: 0,
        isHost: true,
      ),
    ];

    test('keeps the cup of an online room', () {
      final seed = RematchSeed.fromFinishedRoom(
        _room('online'),
        players,
        cupId: 'cup-1',
      );
      expect(seed.cupId, 'cup-1');
    });

    test('has no cup by default', () {
      expect(
        RematchSeed.fromFinishedRoom(_room('online'), players).cupId,
        isNull,
      );
    });

    test('never carries a cup to a Shared-Device room', () {
      final seed = RematchSeed.fromFinishedRoom(
        _room('local'),
        players,
        cupId: 'cup-1',
      );
      expect(seed.cupId, isNull);
    });

    test('the cup is part of its identity', () {
      final withCup = RematchSeed.fromFinishedRoom(
        _room('online'),
        players,
        cupId: 'cup-1',
      );
      final without = RematchSeed.fromFinishedRoom(_room('online'), players);
      expect(withCup, isNot(without));
      expect(
        withCup,
        RematchSeed.fromFinishedRoom(_room('online'), players, cupId: 'cup-1'),
      );
    });
  });
}
