import "../../l10n/app_localizations.dart";

sealed class ApiFailure implements Exception {
  const ApiFailure({this.serverMessage});

  final String? serverMessage;

  String localizedMessage(AppLocalizations l10n) =>
      serverMessage ??
      switch (this) {
        OfflineFailure() => l10n.apiFailureOffline,
        TimeoutFailure() => l10n.apiFailureTimeout,
        ServerUnavailableFailure() => l10n.apiFailureServerUnavailable,
        MaintenanceFailure() => l10n.apiFailureMaintenance,
        ThrottledFailure() => l10n.apiFailureThrottled,
        UnauthorizedFailure() => l10n.apiFailureUnauthorized,
        ForbiddenFailure() => l10n.apiFailureForbidden,
        NotFoundFailure() => l10n.apiFailureNotFound,
        ConflictFailure() => l10n.apiFailureConflict,
        ValidationFailure() => l10n.apiFailureValidation,
      };
}

final class OfflineFailure extends ApiFailure {
  const OfflineFailure({super.serverMessage});
}

final class TimeoutFailure extends ApiFailure {
  const TimeoutFailure({super.serverMessage});
}

final class ServerUnavailableFailure extends ApiFailure {
  const ServerUnavailableFailure({super.serverMessage});
}

final class MaintenanceFailure extends ApiFailure {
  const MaintenanceFailure({super.serverMessage});
}

final class ThrottledFailure extends ApiFailure {
  const ThrottledFailure({super.serverMessage});
}

final class UnauthorizedFailure extends ApiFailure {
  const UnauthorizedFailure({super.serverMessage});
}

final class ForbiddenFailure extends ApiFailure {
  const ForbiddenFailure({super.serverMessage});
}

final class NotFoundFailure extends ApiFailure {
  const NotFoundFailure({super.serverMessage});
}

final class ConflictFailure extends ApiFailure {
  const ConflictFailure({super.serverMessage});
}

final class ValidationFailure extends ApiFailure {
  const ValidationFailure({super.serverMessage});
}
