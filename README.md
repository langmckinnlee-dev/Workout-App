# LiftLog

A workout tracker that shows which muscles you've trained and how hard. Built
with Flutter and Firebase.

## Features

- Log exercises, sets, weight and reps, with left and right sides tracked
  separately for unilateral lifts
- Pick from preset exercises or create your own and choose the muscles worked
- Front and back body heatmap for today, the last 7 days or all time
- Calendar of past workouts
- Daily water tracking with a goal
- Google sign-in, with data synced through Firestore

## Running it

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install).

```
flutter pub get
flutter run
```

The app connects to the Firebase project `liftlog-lang-2026`. To use your own
project, run `flutterfire configure`.

## Checks

```
flutter analyze
flutter test
```

## Deploying the web app

```
flutter build web
firebase deploy --only hosting
```

## Where things are

| Folder         | Contents                                                |
| -------------- | ------------------------------------------------------- |
| `lib/data`     | Loads and saves the signed-in user's data               |
| `lib/models`   | Workouts, preset exercises and the muscle scoring       |
| `lib/screens`  | One file per page                                       |
| `lib/services` | Google sign-in                                          |
| `lib/widgets`  | Exercise card, exercise picker, body diagram and charts |

The settings that control the heatmap colours are near the top of
`lib/models/muscle.dart`.

The Dart package is still called `flutter_application_1`. That name is internal
and never shown to users.
