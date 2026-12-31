# LiftLog

A workout tracker that shows which muscles you've trained and how hard. Built
with Flutter and Firebase.

## Features

- Log exercises, sets, weight and reps, with left and right sides tracked
  separately for unilateral lifts
- New sets are filled in with last time's numbers, and saved sets can be edited
- Save workouts as routines, or repeat the last one of each kind with one tap.
  New users get a few to start with
- Set and rest timers, with an alert when you've rested long enough
- A plate calculator with warm-up sets for barbell lifts
- A note for each exercise that comes back the next time
- A progress chart for every exercise, a list of all your bests, and a
  celebration for new ones
- Pick from preset exercises or create your own and choose the muscles worked
- Front and back body heatmap of 20 muscles for today, the last 7 days, the last
  30 days or all time, plus an estimate of how rested each muscle is
- Tap a muscle for its weekly sets, the exercises that worked it and tips
- A summary when you finish a workout, which you can copy to share
- 13 trophies that go from gray to a purple Legend as you earn their 165 badges, for
  things like streaks, heavy lifts, cardio and lifting as much as a school bus.
  Earn all of one trophy's badges again and it gets a crown, numbered I, II, III
- A suggestion for today: push, pull or legs, whichever has rested longest
- Calendar of past workouts
- Swipe left or right to go between the tabs
- A weekly workout goal, and how many weeks in a row you reached it
- Daily water tracking with a goal
- A chart of your body weight, which friends can't see
- Cardio by time and distance
- Isometric holds by time instead of reps, with or without weight. How long you
  held decides how hard your muscles worked
- Friends, added by code, who can see each other's last 30 days of workouts
- Weekly one-on-one challenges: the challenged friend spins a wheel that picks
  the goal, and the best score that reaches it wins the week. Giving up hands
  the week to the other, and the running score stays while they are friends
- Google sign-in, with data synced through Firestore
- Copy your data or delete your account in Settings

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

Who can see what is decided by `firestore.rules`. Friends and challenges don't
work until those are published:

```
firebase deploy --only firestore:rules
```

## Privacy policy and terms

The text is in `lib/legal/legal_text.dart`, with the contact email in
`kContactEmail`. `kOperatorName` is optional and blank for now. After any
change, update the web pages (`/privacy.html` and `/terms.html`) with:

```
dart run tool/legal_pages.dart
```

If the app starts to store something new or uses another service, change the
policy too, and raise `kLegalVersion` so everyone is asked to agree again.

## Where things are

| Folder         | Contents                                                |
| -------------- | ------------------------------------------------------- |
| `lib/data`     | Loads and saves the signed-in user's data               |
| `lib/legal`    | Privacy policy and terms                                |
| `lib/models`   | Workouts, preset exercises and the muscle scoring       |
| `lib/screens`  | One file per page                                       |
| `lib/services` | Google sign-in and deleting an account                  |
| `lib/widgets`  | Exercise card, exercise picker, body diagram and charts |

The settings that control the heatmap colours are near the top of
`lib/models/muscle.dart`. The body drawing is based on
[react-native-body-highlighter](https://www.npmjs.com/package/react-native-body-highlighter)
(MIT license, included in `lib/widgets/body_art.dart`).

The Dart package is still called `flutter_application_1`. That name is internal
and never shown to users.
