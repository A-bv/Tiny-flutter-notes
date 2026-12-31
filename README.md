# Field Notes

**A Flutter app that helps you write notes anywhere, even with no connection.**

[![CI](https://github.com/A-bv/Tiny-flutter-notes/actions/workflows/ci.yaml/badge.svg)](https://github.com/A-bv/Tiny-flutter-notes/actions/workflows/ci.yaml)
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
  <img src=".github/screenshots/new-note.png" width="280" alt="The new-note screen, with Save at the top and a text field that fills the screen">
</p>

## Features

- **Write offline:** each note is saved on your device first.
- **Sync later:** your notes reach the server when the connection is back.
- **Stay informed:** a banner tells you when you are offline or a sync has failed.

By default the server is simulated, so the app runs with no setup. You can also connect [your own](docs/server-contract.md). The [design decisions](docs/decisions.md) explain the limits of the sync.

## Architecture

MVVM stands for **Model** (the data), **View** (what the user sees) and **ViewModel** (the logic behind a screen). The **Repository** is the one place that reads and saves the data. [Flutter's guide](https://docs.flutter.dev/app-architecture/guide) recommends this architecture.

<p align="center">
  <a href="docs/architecture-dark.png">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/architecture-dark.png">
      <img src="docs/architecture-light.png" width="100%" alt="MVVM architecture diagram: when the app starts, the App starts the Views and feeds the Connection monitor. Views send actions to their ViewModel, watch the Connection monitor, and watch the Repository for sync errors. The ViewModel reads and saves through the Repository. The Repository reads and writes the Local store, checks the Connection monitor and syncs through the Service. The Service calls the Web API over HTTPS.">
    </picture>
  </a>
  <br>
  <sub>Full size: <a href="docs/architecture-light.png">light</a> · <a href="docs/architecture-dark.png">dark</a></sub>
</p>

<details>
<summary><b>Built with</b></summary>

**Library:** imported code the app calls. **External:** a service outside the app.

<table>
  <tr><th>From</th><th>Kind</th><th>Part</th><th>Name</th><th>Used for</th></tr>
  <tr>
    <th rowspan="5">Community</th>
    <td rowspan="5"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/tags/library-dark.svg"><img src="docs/tags/library-light.svg" alt="Library"></picture></td>
    <td>App, Views, ViewModel</td>
    <td><a href="https://pub.dev/packages/flutter_riverpod">Riverpod</a></td>
    <td>Gives each part what it needs and updates the screens.</td>
  </tr>
  <tr>
    <td>App</td>
    <td><a href="https://pub.dev/packages/connectivity_plus">connectivity_plus</a></td>
    <td>Notices when the connection is lost or comes back.</td>
  </tr>
  <tr>
    <td>Repository</td>
    <td><a href="https://pub.dev/packages/uuid">uuid</a></td>
    <td>Gives each note a unique id.</td>
  </tr>
  <tr>
    <td>Local store</td>
    <td><a href="https://pub.dev/packages/drift">Drift</a></td>
    <td>Saves the notes in a database.</td>
  </tr>
  <tr>
    <td>Service</td>
    <td><a href="https://pub.dev/packages/dio">dio</a></td>
    <td>Sends the requests to the server.</td>
  </tr>
  <tr>
    <th>You</th>
    <td><picture><source media="(prefers-color-scheme: dark)" srcset="docs/tags/external-dark.svg"><img src="docs/tags/external-light.svg" alt="External"></picture></td>
    <td>Web API</td>
    <td><a href="docs/server-contract.md">A server of your own</a></td>
    <td>Keeps a copy of the notes. Simulated by default.</td>
  </tr>
</table>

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

**Grade: 2/3.** Every WCAG 2.1 AA criterion reviewed on December 28, 2026, with no known problem left.

**To reach 3/3:** listen to the app with VoiceOver.

## Build & run

Requires Flutter 3.44 or later.

```bash
git clone https://github.com/A-bv/Tiny-flutter-notes
cd Tiny-flutter-notes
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
