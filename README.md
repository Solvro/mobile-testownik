# mobile_testownik

A new Flutter project.

## Getting Started

### Code Generation

Generated files (`*.freezed.dart`, `*.g.dart`, `*.gen.dart`) are excluded from git and must be generated before running or testing the app:

```sh
flutter pub get
dart run build_runner build
```

For continuous regeneration during development:

```sh
dart run build_runner watch
```

### API configuration

The API base URL and a temporary developer token are passed with
`--dart-define`. The values are compiled into the app, so after changing them
rebuild and restart the app (hot reload and hot restart are not enough).

| Variable | Meaning | Default |
|---|---|---|
| `API_BASE_URL` | API address including `/api` | `http://localhost:8765/api` |
| `DEV_ACCESS_TOKEN` | temporary developer token, removed once login lands | none (no `Authorization` header is sent) |

```sh
# local API
flutter run

# local API with a developer token
flutter run --dart-define=DEV_ACCESS_TOKEN=<your_token>

# production API
flutter run --dart-define=API_BASE_URL=https://testownik.solvro.pl/api
```

On the Android emulator `localhost` points to the emulator itself, so use
`--dart-define=API_BASE_URL=http://10.0.2.2:8765/api` to reach the API on your
computer. Never commit a real token.


### Flutter Resources

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
