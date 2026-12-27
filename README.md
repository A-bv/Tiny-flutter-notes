# Field Notes

**A Flutter app that helps you write notes anywhere, even with no connection.**

[![CI](https://github.com/A-bv/tiny-flutter-notes/actions/workflows/ci.yaml/badge.svg)](https://github.com/A-bv/tiny-flutter-notes/actions/workflows/ci.yaml)
![Flutter 3.44](https://img.shields.io/badge/Flutter-3.44-02569B?logo=flutter&logoColor=white)
![iOS | Android](https://img.shields.io/badge/platform-iOS%20%7C%20Android-8A8A8A)
![Coverage at least 85%](https://img.shields.io/badge/coverage-%E2%89%A585%25-2ea043)
[![style: very good analysis](https://img.shields.io/badge/style-very__good__analysis-B22C89)](https://pub.dev/packages/very_good_analysis)
[![License: MIT](https://img.shields.io/badge/License-MIT-lightgrey)](LICENSE)

A side project to explore cross-platform development: one codebase runs on iPhone and Android.

![Field Notes](.github/field-notes-og.png)

<p align="center">
  <img src=".github/screenshots/notes-list.png" width="280" alt="Notes list, each note synced from the server">
  &nbsp;&nbsp;&nbsp;
  <img src=".github/screenshots/new-note.png" width="280" alt="The new-note screen">
</p>

## Features

- **Write offline:** each note is saved on your device first.
- **Sync later:** your notes reach the server when the connection is back.
- **Stay informed:** a banner tells you when you are offline or a sync has failed.

By default the server is simulated, so the app runs with no setup. You can also connect [your own](docs/server-contract.md). The [design decisions](docs/decisions.md) explain the limits of the sync.

## Architecture

The app follows MVVM with a Repository, the architecture [Flutter's guide](https://docs.flutter.dev/app-architecture/guide) recommends. Each of its four parts has its own responsibility:

- **Model:** the data the app works with.
- **View:** what the user sees.
- **ViewModel:** the logic behind a screen.
- **Repository:** the one place that reads and saves the data.

<p align="center">
  <a href="docs/architecture-dark.png">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/architecture-dark.png">
      <img src="docs/architecture-light.png" width="100%" alt="Architecture diagram: when the app starts, the App starts the Views and feeds the Connection monitor. Views send actions to their ViewModel and watch the Connection monitor and the Repository. The ViewModel reads and saves through the Repository. The Repository reads and writes the Local store, checks the Connection monitor and syncs through the Service. The Service calls the Web API over HTTPS.">
    </picture>
  </a>
  <br>
  <sub>Full size: <a href="docs/architecture-light.png">light</a> · <a href="docs/architecture-dark.png">dark</a></sub>
</p>

<details>
<summary><b>Built with</b></summary>

| Part | Name | Used for | From |
| --- | --- | --- | --- |
| App, ViewModel | [Riverpod](https://pub.dev/packages/flutter_riverpod) | dependency injection and screen updates | Community |
| Repository | [uuid](https://pub.dev/packages/uuid) | a unique id for each note | Community |
| Local store | [Drift](https://pub.dev/packages/drift) | the database | Community |
| Connection monitor | [connectivity_plus](https://pub.dev/packages/connectivity_plus) | noticing a lost connection | Community |
| Service | [dio](https://pub.dev/packages/dio) | the calls to the server | Community |
| Web API | [a server of your own](docs/server-contract.md), simulated by default | the synced notes | You |

</details>

<details>
<summary><b>Architecture alternatives</b></summary>

- **Views without ViewModels:** fewer files, but the logic can't be tested without the screen.
- **BLoC:** another common choice in Flutter, with more code to write for each screen.
- **Server first:** simpler, but no note could be saved without a connection.
- **Clean Architecture:** an extra layer between the ViewModels and the Repository, which would mostly pass calls along.

</details>

<details>
<summary><b>Example workflow: writing a note with no connection</b></summary>

1. The user writes a note and taps "Save". The **View** tells its **ViewModel**.
2. The **ViewModel** asks the **Repository** to save the note.
3. The **Repository** saves it in the **Local store**. The list shows it as "Pending sync".
4. The connection comes back. The **Connection monitor** tells the **Repository**.
5. The **Repository** sends the note through the **Service**, which calls the **Web API**.
6. The **Repository** marks the note as sent. The list shows it as "Synced".

</details>

## Technical choices

### Offline first

The app saves on the device first, and talks to the server later.

- **How:** the screens show what is in the **Local store**. When there is a connection, the **Repository** sends the changes to the server and fetches what is missing.
- **Why:** the user can keep working without a connection.

### Screens

- **Riverpod:** a screen redraws when the data in its **ViewModel** changes.
- **Drift:** the database tells the app when its data changes, e.g. the list updates by itself when a note is synced.

### Dependency injection

An object receives what it needs, instead of creating it.

- **How:** Riverpod creates the shared parts. It gives the services to the **Repository**, and the **Repository** to the **ViewModels**.
- **Why:** the screens share the same data. Tests can replace a real service with a fake one.

## Tests

- **Unit tests:** the rules, the database, the sync and the logic behind each screen.
- **Widget tests:** what each screen shows, and what a screen reader announces.
- **Golden tests:** a note compared with a recorded picture.
- **End-to-end test:** writing a note and seeing it in the list, in the running app.
- **CI:** GitHub Actions runs them all, and requires tests to cover at least 85% of the code.

Most of the app was written test-first. The [build log](docs/build-log.md) shows each step.

## Accessibility

**Grade: 1/3.** Some checks done, no full WCAG 2.1 AA review.

**To reach 2/3:** check contrast, large text, keyboard use and the other criteria on screen.

## Build & run

Requires Flutter 3.44 or later.

```bash
git clone https://github.com/A-bv/tiny-flutter-notes
cd tiny-flutter-notes
flutter pub get
flutter run
```

To run the tests:

```bash
flutter test
```

The end-to-end test needs a device or an emulator:

```bash
flutter test integration_test
```

To connect your own server:

```bash
flutter run --dart-define=API_URL=https://your-server
```

To build the app yourself, step by step, follow the [build guide](docs/BUILD_GUIDE.md).

## Author

Built and maintained by [A-bv](https://github.com/A-bv) · [LinkedIn](https://www.linkedin.com/in/bba4).

## License

MIT. See [LICENSE](LICENSE).
