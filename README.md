<p align="center"><img src="docs/logo.svg" width="128" alt="Look Away logo"></p>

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

## Download

Website (Persian): https://alisharify7.github.io/Look-Away/

| Platform | File |
|----------|------|
| Windows | [LookAway-windows.zip](https://github.com/alisharify7/Look-Away/releases/latest/download/LookAway-windows.zip) |
| macOS | [LookAway-macos.zip](https://github.com/alisharify7/Look-Away/releases/latest/download/LookAway-macos.zip) |
| Linux | [LookAway-linux-x64.tar.gz](https://github.com/alisharify7/Look-Away/releases/latest/download/LookAway-linux-x64.tar.gz) |
| Android | [LookAway-android.apk](https://github.com/alisharify7/Look-Away/releases/latest/download/LookAway-android.apk) |

The macOS app is not signed. After unzipping, clear the quarantine flag once:

```sh
xattr -dr com.apple.quarantine "Look Away.app"
```

## Releases

`.github/workflows/build.yml` builds all four platforms on GitHub runners on every push to `main`.
Pushing a version tag also publishes a GitHub release with the files above:

```sh
git tag v1.0.0 && git push origin v1.0.0
```

The website lives in `docs/` and is served by GitHub Pages (Settings → Pages → branch `main`, folder `/docs`).

## License

Look Away is free software, licensed under the GNU General Public License v3.0. See [LICENSE](LICENSE).
