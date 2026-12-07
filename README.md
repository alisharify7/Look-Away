# Look Away

Reminds you during work to rest your eyes (20-20-20 rule), stretch and drink water.
Runs on Windows, Linux, macOS and Android from one Flutter codebase with the same UI.

Default reminders: 20-20-20 eye break every 20 min, water every 30 min, stretch every 45 min.
Add, edit, disable or delete reminders in the app; they are saved between launches.

## Run

```sh
flutter pub get
flutter run -d macos      # or windows, linux, or an Android device id
```

Build release: `flutter build apk` / `flutter build windows` / `flutter build linux` / `flutter build macos`.
Each desktop build must be made on that OS. Linux needs `libnotify` / a notification daemon (standard on GNOME/KDE).

## How reminders fire

- Desktop: an in-app timer. Keep the app open (minimised is fine).
- Android: the OS repeats the notifications, so they keep coming when the app is closed.
  Android may delay them by a few minutes to save battery.

## Build the macOS app without Xcode

Every push runs `.github/workflows/macos.yml` on a GitHub macOS runner, which has Xcode.
Download the `LookAway-macos` artifact from the run, unzip it, then clear the quarantine flag
(the app is not signed) and open it:

```sh
xattr -dr com.apple.quarantine "Look Away.app"
open "Look Away.app"
```

## License

Look Away is free software, licensed under the GNU General Public License v3.0. See [LICENSE](LICENSE).
