enum OAuthError {
  cancelled,
  invalidState,
  noEmail,
  userBanned,
  notStudent,
  invalidToken,
  authorizationFailed,
  usosUnavailable,
  networkError;

  String messagePl() {
    return switch (this) {
      OAuthError.noEmail => "Nie udało się pobrać adresu e-mail z konta USOS.",
      OAuthError.userBanned => "Twoje konto zostało zablokowane. Skontaktuj się z administratorem.",
      OAuthError.notStudent => "Logowanie jest dostępne wyłącznie dla studentów.",
      OAuthError.invalidToken => "Sesja logowania jest nieprawidłowa lub wygasła. Spróbuj ponownie.",
      OAuthError.authorizationFailed => "Autoryzacja nie powiodła się. Spróbuj zalogować się ponownie.",
      OAuthError.usosUnavailable => "USOS jest tymczasowo niedostępny. Spróbuj ponownie za chwilę.",
      OAuthError.cancelled => "Logowanie zostało anulowane.",
      OAuthError.invalidState => "Wystąpił błąd weryfikacji sesji logowania. Spróbuj ponownie.",
      OAuthError.networkError => "Brak połączenia z serwerem. Sprawdź internet i spróbuj ponownie.",
    };
  }

  String messageEn() {
    return switch (this) {
      OAuthError.noEmail => "Could not retrieve an email address from your USOS account.",
      OAuthError.userBanned => "Your account has been suspended. Please contact an administrator.",
      OAuthError.notStudent => "Login is available to students only.",
      OAuthError.invalidToken => "The login session is invalid or has expired. Please try again.",
      OAuthError.authorizationFailed => "Authorization failed. Please try signing in again.",
      OAuthError.usosUnavailable => "USOS is temporarily unavailable. Please try again in a moment.",
      OAuthError.cancelled => "Login was cancelled.",
      OAuthError.invalidState => "Could not verify the login session. Please try again.",
      OAuthError.networkError => "Unable to reach the server. Check your connection and try again.",
    };
  }

  String messageForLocale(String languageCode) => languageCode == "pl" ? messagePl() : messageEn();
}
