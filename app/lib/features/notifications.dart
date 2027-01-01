// Local notifications (feature: notifications): welcome/daily reminders + instant inbox triggers.
// Stub: template/stubs/notifications.dart.
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

final _plugin = FlutterLocalNotificationsPlugin();
bool _initialized = false;
const _details = NotificationDetails(
  android: AndroidNotificationDetails('app_messages', 'App messages', channelDescription: 'Messages from this app', importance: Importance.high, priority: Priority.high),
);

Future<bool> _ensureReady() async {
  try {
    if (!_initialized) {
      await _plugin.initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
      _initialized = true;
    }
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? true;
  } catch (_) {
    return false;
  }
}

Future<void> sendInstantNotification(String title, String body) async {
  try {
    if (!await _ensureReady()) return;
    await _plugin.show(
      id: DateTime.now().millisecondsSinceEpoch % 100000,
      title: title,
      body: body,
      notificationDetails: _details,
    );
  } catch (_) {}
}

Future<void> setupNotifications(Map<String, dynamic>? config) async {
  if (config == null) return;
  final welcome = (config['welcome'] as Map?) ?? const {};
  final daily = (config['daily'] as Map?) ?? const {};
  if (welcome['enabled'] != true && daily['enabled'] != true) {
    return;
  }
  try {
    if (!await _ensureReady()) return;
    final prefs = await SharedPreferences.getInstance();
    if (welcome['enabled'] == true && prefs.getBool('notify.welcomed') != true) {
      await _plugin.show(id: 1, title: '${welcome['title'] ?? ''}', body: '${welcome['body'] ?? ''}', notificationDetails: _details);
      await prefs.setBool('notify.welcomed', true);
    }
    await _plugin.cancel(id: 2);
    if (daily['enabled'] == true) {
      tzdata.initializeTimeZones();
      final now = DateTime.now();
      var next = DateTime(now.year, now.month, now.day, (daily['hour'] as num?)?.toInt() ?? 9, (daily['minute'] as num?)?.toInt() ?? 0);
      if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        id: 2,
        title: '${daily['title'] ?? ''}',
        body: '${daily['body'] ?? ''}',
        scheduledDate: tz.TZDateTime.from(next.toUtc(), tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  } catch (_) {
    // Notifications are a bonus: the app works without them.
  }
}
