package com.eyehelper.eye_helper;

import android.Manifest;
import android.os.Build;
import androidx.annotation.NonNull;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import java.util.List;
import java.util.Map;

public class MainActivity extends FlutterActivity {
    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), "eye_helper/notify")
                .setMethodCallHandler((call, result) -> {
                    switch (call.method) {
                        case "init":
                            if (Build.VERSION.SDK_INT >= 33) {
                                requestPermissions(new String[] {Manifest.permission.POST_NOTIFICATIONS}, 0);
                            }
                            result.success(null);
                            break;
                        case "show":
                            Number id = call.argument("id");
                            ReminderReceiver.show(this, id.intValue(), call.argument("title"), call.argument("body"));
                            result.success(null);
                            break;
                        case "schedule":
                            List<Map<String, Object>> rules = call.argument("rules");
                            ReminderReceiver.schedule(this, rules);
                            result.success(null);
                            break;
                        default:
                            result.notImplemented();
                    }
                });
    }
}
