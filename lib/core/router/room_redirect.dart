import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/room_query_service.dart';

Future<String?> redirectFinishedRoomHome(
  BuildContext context,
  GoRouterState state,
) async {
  final roomId = state.pathParameters['roomId']!;
  try {
    final status = await sl<RoomQueryService>().getRoomStatus(roomId);
    if (status == null || status == 'finished') {
      return AppRoutes.home;
    }
  } catch (_) {
    // If we can't check, let the game screen handle it
  }
  return null; // No redirect — proceed to game
}
