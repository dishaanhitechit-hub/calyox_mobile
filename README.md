# Clayox Mobile

The Clayox ERP app for Android and iOS, made with Flutter. It talks to `clayox_backend`.
Design: `docs/ARCHITECTURE.md` in the backend folder, sections 2.3, 8, 14 and 16.

What it does today: sign in, forgot password, choose a company, dashboard, projects, and
profile (change password, signed-in devices, log out). Companies, users and roles are managed
in the web app.

## Start

Needs Flutter 3.44 or newer, and the backend running on port 5050.

```bash
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:5050
```

`API_URL` is the server address, without `/api`:

| Where the app runs | `API_URL` |
|---|---|
| Android emulator | `http://10.0.2.2:5050` (there, `localhost` is the emulator itself) |
| iOS simulator | `http://localhost:5050` |
| Real phone, same Wi-Fi | `http://<your computer's IP>:5050`, and the backend must listen on `0.0.0.0` |
| Released app | `https://...` |

Debug builds use the first two addresses by themselves if you leave `API_URL` out.

Plain `http` works only in development builds, and only for local addresses. With any other
address the app shows a setup message and sends nothing.

For iOS, Xcode also needs the iOS platform: Xcode > Settings > Components.

## Test

```bash
flutter analyze
flutter test
```

The tests use a fake server in `test/support/`, so no backend is needed.

## Release

```bash
flutter build appbundle --dart-define=API_URL=https://your-server
flutter build ipa --dart-define=API_URL=https://your-server
```

Before the first release: the Android release build is still signed with the debug key, and the
app icon is still Flutter's.

## How it is built

```text
lib/core/network         requests, errors, token refresh after a 401, paging
lib/core/authentication  who is signed in, and in which company
lib/core/permissions     the person's rights, used only to show or hide things
lib/core/storage         secure storage
lib/core/routing         pages, and who may open them
lib/core/widgets         shared parts of screens
lib/modules/<name>       data (API calls), providers (state), screens
```

Flow: screen → Riverpod provider → repository → Dio → API.

## Rules

- No business rules in the app. The server decides; the app shows its answer.
- Only the refresh token is stored, in secure storage. The access token stays in memory.
- Each refresh token works once. All refreshes go through `SessionTokens`, which runs one at a
  time and saves the new token before using it.
- Never add a log interceptor to Dio: it would print tokens and passwords.
- Providers with company data call `ref.requireScope()`, so they reload when the person or
  company changes.
- The network layer throws only `ApiException`. Its `message` is ready to show.
