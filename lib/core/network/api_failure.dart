sealed class ApiFailure implements Exception {
  const ApiFailure({this.serverMessage});

  final String? serverMessage;

  String get displayMessage =>
      serverMessage ??
      switch (this) {
        OfflineFailure() => "Brak połączenia z internetem",
        TimeoutFailure() => "Przekroczono czas oczekiwania",
        ServerUnavailableFailure() => "Serwer jest niedostępny",
        MaintenanceFailure() => "Przerwa techniczna",
        ThrottledFailure() => "Zbyt wiele prób",
        UnauthorizedFailure() => "Sesja wygasła",
        ForbiddenFailure() => "Brak dostępu",
        NotFoundFailure() => "Nie znaleziono zasobu",
        ConflictFailure() => "Konflikt danych",
        ValidationFailure() => "Nieprawidłowe dane",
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
