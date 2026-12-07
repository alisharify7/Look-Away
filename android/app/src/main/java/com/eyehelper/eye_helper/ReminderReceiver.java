package com.eyehelper.eye_helper;

import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/** Shows a reminder when its repeating alarm fires, even if the app is closed. */
public class ReminderReceiver extends BroadcastReceiver {
    private static final String CHANNEL = "reminders";

    @Override
    public void onReceive(Context ctx, Intent intent) {
        show(ctx, intent.getIntExtra("id", 0), intent.getStringExtra("title"), intent.getStringExtra("body"));
    }

    static void show(Context ctx, int id, String title, String body) {
        NotificationManager nm = ctx.getSystemService(NotificationManager.class);
        nm.createNotificationChannel(
                new NotificationChannel(CHANNEL, "Reminders", NotificationManager.IMPORTANCE_HIGH));
        PendingIntent open = PendingIntent.getActivity(
                ctx, 0, new Intent(ctx, MainActivity.class), PendingIntent.FLAG_IMMUTABLE);
        nm.notify(id, new Notification.Builder(ctx, CHANNEL)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setContentIntent(open)
                .setAutoCancel(true)
                .build());
    }

    // shortcut: alarms are cleared on reboot and come back when the app is next opened; add a BOOT_COMPLETED receiver if that matters.
    static void schedule(Context ctx, List<Map<String, Object>> rules) {
        AlarmManager am = ctx.getSystemService(AlarmManager.class);
        SharedPreferences prefs = ctx.getSharedPreferences("alarms", Context.MODE_PRIVATE);
        for (String old : prefs.getStringSet("ids", new HashSet<>())) {
            am.cancel(pending(ctx, Integer.parseInt(old), null));
        }
        Set<String> ids = new HashSet<>();
        for (Map<String, Object> r : rules) {
            int id = ((Number) r.get("id")).intValue();
            long ms = ((Number) r.get("minutes")).longValue() * 60_000;
            // inexact repeating: battery friendly, may drift a few minutes under Doze
            am.setRepeating(AlarmManager.RTC_WAKEUP, System.currentTimeMillis() + ms, ms, pending(ctx, id, r));
            ids.add(String.valueOf(id));
        }
        prefs.edit().putStringSet("ids", ids).apply();
    }

    private static PendingIntent pending(Context ctx, int id, Map<String, Object> r) {
        Intent i = new Intent(ctx, ReminderReceiver.class);
        if (r != null) {
            i.putExtra("id", id).putExtra("title", (String) r.get("title")).putExtra("body", (String) r.get("body"));
        }
        return PendingIntent.getBroadcast(
                ctx, id, i, PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
    }
}
