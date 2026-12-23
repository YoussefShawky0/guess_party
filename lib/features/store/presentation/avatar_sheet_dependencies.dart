import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';

/// The app-lifetime trial service, or the disabled one when none is
/// registered (tests, other platforms). Screens whose constructors are built
/// by the router take an optional override and fall back to this.
AvatarTrialService resolveAvatarTrialService() =>
    sl.isRegistered<AvatarTrialService>()
    ? sl<AvatarTrialService>()
    : const DisabledAvatarTrialService();

AnalyticsService resolveAnalyticsService() =>
    sl.isRegistered<AnalyticsService>()
    ? sl<AnalyticsService>()
    : const NoopAnalyticsService();
