import 'package:get_it/get_it.dart';
import 'package:guess_party/core/data/supabase_server_clock.dart';
import 'package:guess_party/core/localization/locale_cubit.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/room_query_service.dart';
import 'package:guess_party/core/services/server_clock.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/core/utils/time_sync_service.dart';
import 'package:guess_party/features/chat/data/repositories/supabase_chat_repository.dart';
import 'package:guess_party/features/chat/domain/repositories/chat_repository.dart';
import 'package:guess_party/features/report/data/repositories/supabase_report_repository.dart';
import 'package:guess_party/features/report/domain/repositories/report_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> registerThemeAndLocale(GetIt sl) async {
  final themeCubit = ThemeCubit();
  await themeCubit.loadSavedTheme();
  sl.registerSingleton<ThemeCubit>(themeCubit);

  final localeCubit = LocaleCubit();
  await localeCubit.loadSavedLocale();
  sl.registerSingleton<LocaleCubit>(localeCubit);
}

void registerSupabaseServices(GetIt sl) {
  final supabase = Supabase.instance.client;
  sl.registerLazySingleton<SupabaseClient>(() => supabase);
  sl.registerLazySingleton<AuthSessionService>(
    () => SupabaseAuthSessionService(sl()),
  );
  sl.registerLazySingleton<RoomQueryService>(
    () => SupabaseRoomQueryService(sl()),
  );
  sl.registerLazySingleton<ServerClock>(() => SupabaseServerClock(sl()));
  sl.registerLazySingleton(() => TimeSyncService(sl()));
  sl.registerLazySingleton<ChatRepository>(() => SupabaseChatRepository(sl()));
  sl.registerLazySingleton<ReportRepository>(
    () => SupabaseReportRepository(sl()),
  );
}
