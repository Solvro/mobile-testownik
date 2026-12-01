// ignore_for_file: do_not_use_environment

abstract final class ApiConfig {
  static const baseUrl = String.fromEnvironment("API_BASE_URL", defaultValue: "http://localhost:8765/api");

  static const devAccessToken = String.fromEnvironment("DEV_ACCESS_TOKEN");
}
