# HOMEBASE

HOMEBASE is a calm, offline-first household organizer built with Flutter and
Dart. Keep everyday home tasks together, assign them to rooms, and see what
still needs attention from a simple dashboard.

## Features

- **Home dashboard:** A welcome message, task-based audit summary, and a short
  list of upcoming household to-dos.
- **Welcome splash:** A short, animated HOMEBASE intro that leads into the
  dashboard.
- **Onboarding:** A first-launch introduction with profiles for My Home, Aging
  Parent, or Client.
- **Task list:** Add tasks, assign them to a room, mark them complete, and
  filter between all, to-do, and completed items.
- **Spaces:** Browse a simple overview of the kitchen, living room, bedroom,
  and bathroom.
- **Local-first:** Task changes are saved on the device with SharedPreferences.
  No account, network access, or backend is required.
- **Material 3:** Responsive mobile navigation with a clean orange-and-white
  palette.

## Run the app

Install the Flutter SDK, then run:

```shell
cd Source-Code
flutter pub get
flutter run
```

Build an Android release APK with:

```shell
cd Source-Code
flutter build apk --release
```

## Verify

```shell
cd Source-Code
flutter analyze
flutter test
```
