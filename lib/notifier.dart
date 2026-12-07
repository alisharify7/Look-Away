import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'rules.dart';

// Android: MainActivity.kt + ReminderReceiver.kt. macOS: MainFlutterWindow.swift.
const _channel = MethodChannel('eye_helper/notify');

// Windows PowerShell 5.1 toast; title/body come in via env vars so no quoting/injection issues.
const _winToast = r'''
$ErrorActionPreference = 'Stop'
[void][Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
$x = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent([Windows.UI.Notifications.ToastTemplateType]::ToastText02)
$t = $x.GetElementsByTagName('text')
[void]$t.Item(0).AppendChild($x.CreateTextNode($env:EH_TITLE))
[void]$t.Item(1).AppendChild($x.CreateTextNode($env:EH_BODY))
[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe').Show([Windows.UI.Notifications.ToastNotification]::new($x))
''';

String _title(Rule r) => '${r.emoji} ${r.title}';

Future<void> initNotifications() async {
  if (!Platform.isAndroid && !Platform.isMacOS) return;
  try {
    await _channel.invokeMethod('init'); // asks for notification permission
  } catch (e) {
    debugPrint('notification init failed: $e');
  }
}

Future<void> notify(Rule r) async {
  try {
    if (Platform.isLinux) {
      await Process.run('notify-send', ['-a', 'Look Away', _title(r), r.message]);
    } else if (Platform.isWindows) {
      await Process.run('powershell', ['-NoProfile', '-Command', _winToast],
          environment: {'EH_TITLE': _title(r), 'EH_BODY': r.message});
    } else {
      await _channel.invokeMethod(
          'show', {'id': r.id, 'title': _title(r), 'body': r.message});
    }
  } catch (e) {
    debugPrint('notification failed: $e'); // never let a missing notifier stop the timer
  }
}

/// Android kills in-app timers in the background, so there the OS repeats
/// the notifications. Desktop apps keep running, so they use the in-app timer.
Future<void> scheduleAndroid(List<Rule> rules) async {
  if (!Platform.isAndroid) return;
  await _channel.invokeMethod('schedule', {
    'rules': [
      for (final r in rules.where((r) => r.enabled))
        {'id': r.id, 'minutes': r.minutes, 'title': _title(r), 'body': r.message},
    ],
  });
}
