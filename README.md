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

The API base URL and a temporary developer token are passed at build time with
`--dart-define-from-file` (recommended, using a local `.env.json` decrypted via
SOPS below) or individual `--dart-define` flags. Values are compiled into the
app, so after changing them rebuild and restart the app (hot reload and hot
restart are not enough).

| Variable | Meaning | Default |
|---|---|---|
| `API_BASE_URL` | API address including `/api` | `http://localhost:8765/api` |
| `DEV_ACCESS_TOKEN` | temporary developer token, removed once login lands | none (no `Authorization` header is sent) |

```sh
# local API (uses defaults)
flutter run

# using decrypted .env.json (see SOPS section below)
flutter run --dart-define-from-file=.env.json

# decrypted .env.json with a local developer token override
flutter run --dart-define-from-file=.env.json --dart-define=DEV_ACCESS_TOKEN=<your_token>

# overriding API_BASE_URL directly without a file
flutter run --dart-define=API_BASE_URL=<api_endpoint>
```

On the Android emulator `localhost` points to the emulator itself, so use
`--dart-define=API_BASE_URL=http://10.0.2.2:8765/api` to reach the API on your
computer. Never commit `.env.json` or a real token.

### Encrypted Environment Files (SOPS + `age`)

Shared build-time environment files (`.env.dev.enc.json`, `.env.prod.enc.json`) are committed **encrypted** with [SOPS](https://github.com/getsops/sops) and [`age`](https://github.com/FiloSottile/age). Plaintext `.env.json` files are gitignored and never committed.

#### 1. Install `sops` and `age`

**macOS (Homebrew):**

```sh
brew install sops age
```

**Linux:**

```sh
# Arch Linux
sudo pacman -S sops age

# Debian / Ubuntu (install age via apt, and sops from GitHub Releases or Homebrew)
sudo apt install age
```

**Windows (Winget):**

```powershell
winget install --id SecretsOPerationS.SOPS -e
winget install --id FiloSottile.age -e
```

**Windows (Scoop):**

```powershell
scoop bucket add extras
scoop install sops age
```

Pre-built binaries and `.deb`/`.rpm` packages are also available directly from [getsops/sops Releases](https://github.com/getsops/sops/releases) and [FiloSottile/age Releases](https://github.com/FiloSottile/age/releases).

#### 2. Configure your `age` private key

SOPS looks for `keys.txt` in your OS user config directory by default (unless `SOPS_AGE_KEY_FILE` is set):

- **macOS:** `~/Library/Application Support/sops/age/keys.txt`
- **Linux:** `~/.config/sops/age/keys.txt`
- **Windows:** `%AppData%\sops\age\keys.txt`

Create the directory first (`age-keygen` does not create parent folders), then paste the team `AGE-SECRET-KEY-...` private key:

```sh
# macOS
mkdir -p "$HOME/Library/Application Support/sops/age"
# Paste AGE-SECRET-KEY-... into "$HOME/Library/Application Support/sops/age/keys.txt"
chmod 600 "$HOME/Library/Application Support/sops/age/keys.txt"

# Linux
mkdir -p ~/.config/sops/age
# Paste AGE-SECRET-KEY-... into ~/.config/sops/age/keys.txt
chmod 600 ~/.config/sops/age/keys.txt
```

Alternatively, store the file anywhere (e.g. `~/.config/sops/age/keys.txt`) and export `SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt` in your shell profile.

#### 3. Daily usage

Decrypt an environment file locally and run Flutter with it:

```sh
sops --decrypt .env.dev.enc.json > .env.json
flutter run --dart-define-from-file=.env.json
```

Create a new encrypted environment file (starts from `.env.example.json`):

```sh
cp .env.example.json .env.dev.enc.json
# Edit values, then encrypt in place:
sops --encrypt --in-place .env.dev.enc.json
```

Edit an existing encrypted environment file (decrypts to a temporary file in `$EDITOR` and re-encrypts automatically on save):

```sh
sops .env.dev.enc.json
```

#### 4. Pre-commit & CI protection

Before every commit, `.husky/pre-commit` runs `scripts/check_encrypted_env.sh --staged` (and CI runs `--all` on every PR) to block plaintext `.env` files, `age` private keys, and unencrypted values in `*.enc.json`.

If git hooks aren't active in your clone yet, enable them with:

```sh
git config core.hooksPath .husky
```

### Flutter Resources

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
