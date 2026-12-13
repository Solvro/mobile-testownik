<!-- README template: Solvro/pm-testownik/docs/readme/template.md -->

<p align="center">
  <a href="https://testownik.solvro.pl">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Solvro/pm-testownik/main/docs/readme/logo-full-dark.svg">
      <img src="https://raw.githubusercontent.com/Solvro/pm-testownik/main/docs/readme/logo-full.svg" width="285" alt="Testownik">
    </picture>
  </a>
</p>

<h1 align="center">Mobile app</h1>

<p align="center">Take your Testownik quizzes anywhere.</p>

<p align="center">
  <a href="https://testownik.solvro.pl">Open Testownik</a> ·
  <a href="https://testownik.solvro.pl/api/">API documentation</a> ·
  <a href="https://github.com/Solvro/mobile-testownik/issues/new">Report a problem</a>
</p>

## <img src="https://raw.githubusercontent.com/Solvro/pm-testownik/main/docs/readme/terminal.svg" alt=""> Local setup

Install the [Flutter SDK](https://docs.flutter.dev/get-started/install) version specified in [pubspec.yaml](./pubspec.yaml), then start an emulator or connect a phone. Generate the `*.freezed.dart`, `*.g.dart` and `*.gen.dart` files before the first run and before running tests.

```bash
git clone https://github.com/Solvro/mobile-testownik.git
cd mobile-testownik
flutter pub get
dart run build_runner build
flutter run
```

The default API address is `http://localhost:8765/api`. If you use an Android emulator with a [local backend](https://github.com/Solvro/backend-testownik) on Django's default port, use your computer's address as seen from the emulator.

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
```

## <img src="https://raw.githubusercontent.com/Solvro/pm-testownik/main/docs/readme/book-open.svg" alt=""> API configuration

Flutter reads these settings at compile time. After changing a value, run `flutter run` again with the right flags.

| Variable           | Description                                                                                  |
| ------------------ | -------------------------------------------------------------------------------------------- |
| `API_BASE_URL`     | Server address ending in `/api`.                                                             |
| `DEV_ACCESS_TOKEN` | Optional development token. Without it, the app omits the `Authorization` header by default. |

You can copy [`.env.example.json`](./.env.example.json) to `.env.json` or decrypt the team configuration. Keep `.env.json` and the private age key out of Git.

```bash
flutter run --dart-define-from-file=.env.json
```

<details>
<summary>Team configuration with SOPS and age</summary>

The repository contains the encrypted files `.env.dev.enc.json` and `.env.prod.enc.json`. To read them, you need [SOPS](https://github.com/getsops/sops/releases), [age](https://github.com/FiloSottile/age/releases) and the team's private key.

| System  | Installation                                                                                 | Key location                                      |
| ------- | -------------------------------------------------------------------------------------------- | ------------------------------------------------- |
| macOS   | `brew install sops age`                                                                      | `~/Library/Application Support/sops/age/keys.txt` |
| Linux   | `sudo pacman -S sops age` on Arch Linux, or the release files linked above                   | `~/.config/sops/age/keys.txt`                     |
| Windows | `winget install --id SecretsOPerationS.SOPS -e` and `winget install --id FiloSottile.age -e` | `%AppData%\sops\age\keys.txt`                     |

If the key is stored elsewhere, set `SOPS_AGE_KEY_FILE`. On Unix systems, restrict access by running `chmod 600` on the key file.

To load the development configuration, run the command below. It overwrites your local `.env.json`.

```bash
sops --decrypt .env.dev.enc.json > .env.json
```

Edit the encrypted settings with `sops .env.dev.enc.json`. You can also create a new configuration from the example and encrypt it using the [SOPS rules](./.sops.yaml).

```bash
cp .env.example.json .env.new.enc.json
sops --encrypt --in-place .env.new.enc.json
sops .env.new.enc.json
```

</details>

## <img src="https://raw.githubusercontent.com/Solvro/pm-testownik/main/docs/readme/list-checks.svg" alt=""> Useful commands

| Task                            | Command                                  |
| ------------------------------- | ---------------------------------------- |
| Regenerate code on every change | `dart run build_runner watch`            |
| Analyze the code                | `flutter analyze --fatal-infos`          |
| Run the tests                   | `flutter test`                           |
| Check configuration encryption  | `./scripts/check_encrypted_env.sh --all` |

Tests that use ObjectBox need its native library. The [CI configuration](./.github/workflows/flutter_ci.yaml) shows how to install it on Linux.

If Git doesn't run the pre-commit checks, set `git config core.hooksPath .husky`. The [pre-commit](./.husky/pre-commit) script checks staged files, while CI checks the whole repository.

---

<p align="center">
  <a href="https://github.com/Solvro/web-testownik">Web</a> ·
  <strong>Mobile</strong> ·
  <a href="https://github.com/Solvro/backend-testownik">Backend</a> ·
  <a href="https://github.com/Solvro/emails-testownik">Emails</a> ·
  <a href="https://github.com/Solvro/pm-testownik">Project Management</a>
</p>

<p align="center">
  <a href="https://solvro.pwr.edu.pl/"><img src="https://raw.githubusercontent.com/Solvro/pm-testownik/main/docs/readme/powered-by-solvro.svg" alt="Powered by KN Solvro"></a><br>
  Wrocław University of Science and Technology · <a href="mailto:testownik@solvro.pl">testownik@solvro.pl</a>
</p>
