# CUims for Mobile (Unofficial)

An attendance and timetable helper for students. It is an independent project and is not affiliated with or endorsed by Chandigarh University.

## Features

- Track attendance for each subject
- See how many classes you can miss, or must attend, to stay on your target
- Weekly timetable
- A shortcut that opens the official student portal in the browser. The app never sees or asks for a student login

## Screenshots

<img src="docs/screenshots/attendance.png" width="220" alt="Attendance"> <img src="docs/screenshots/timetable.png" width="220" alt="Timetable"> <img src="docs/screenshots/portal.png" width="220" alt="Portal shortcut">

## Built with

Flutter 3.47, Dart 3. Android 7.0 (API 24) or newer, targeting Android 16 (API 36).

## Run it

```sh
flutter pub get
flutter run
```

Run the checks with `flutter analyze` and `flutter test`.

## Release build

Create `android/key.properties` (it is git-ignored) with `storeFile`, `storePassword`, `keyAlias` and `keyPassword` for your upload key, then run:

```sh
flutter build appbundle --release
```

## Older version

The earlier version showed the student portal inside the app. It is in the git history and was replaced so that logins happen only in the browser.

## Privacy

See [PRIVACY.md](PRIVACY.md).

## Author

Made by Vaibhav Hariramani. [Portfolio](https://vaibhavhariramani.github.io/) · [LinkedIn](https://www.linkedin.com/in/vaibhav-hariramani-087488186/) · [GitHub](https://github.com/vaibhavhariramani)
