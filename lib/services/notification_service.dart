import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

import '../models/routine.dart';

/// 通知サービス（シングルトン）
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  /// 初期化
  Future<void> initialize() async {
    if (_initialized) return;

    // タイムゾーン初期化
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Tokyo'));

    // Android設定
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // iOS設定
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    // macOS設定
    const macSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
      macOS: macSettings,
    );

    await _notifications.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    _initialized = true;
  }

  /// 通知タップ時のコールバック
  void _onNotificationTapped(NotificationResponse response) {
    // 必要に応じて画面遷移などを実装
  }

  /// 通知権限をリクエスト
  Future<bool> requestPermission() async {
    // Android 13+
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      final granted = await androidPlugin.requestNotificationsPermission();
      return granted ?? false;
    }

    // iOS
    final iosPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (iosPlugin != null) {
      final granted = await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    // macOS
    final macPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >();
    if (macPlugin != null) {
      final granted = await macPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    return true;
  }

  /// ルーティン通知をスケジュール
  Future<void> scheduleRoutineNotification(Routine routine) async {
    if (!routine.isActive || routine.notifyMinutesBefore <= 0) return;

    // 通知時間を計算（ルーティン時間 - 通知分前）
    final now = DateTime.now();
    var notifyTime = DateTime(
      now.year,
      now.month,
      now.day,
      routine.hour,
      routine.minute,
    ).subtract(Duration(minutes: routine.notifyMinutesBefore));

    // 過去の時間なら翌日にスケジュール
    if (notifyTime.isBefore(now)) {
      notifyTime = notifyTime.add(const Duration(days: 1));
    }

    final scheduledDate = tz.TZDateTime.from(notifyTime, tz.local);

    await _notifications.zonedSchedule(
      routine.id ?? routine.hashCode,
      'ルーティンのお知らせ',
      '${routine.notifyMinutesBefore}分後に「${routine.title}」の時間です',
      scheduledDate,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'routine_channel',
          'ルーティン通知',
          channelDescription: 'ルーティンの時間が近づいたらお知らせします',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
        macOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time, // 毎日同じ時間に繰り返し
    );
  }

  /// ルーティンの通知をキャンセル
  Future<void> cancelRoutineNotification(int routineId) async {
    await _notifications.cancel(routineId);
  }

  /// すべての通知をキャンセル
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  /// すべてのルーティン通知を再スケジュール
  Future<void> rescheduleAllNotifications(List<Routine> routines) async {
    await cancelAllNotifications();
    for (final routine in routines) {
      await scheduleRoutineNotification(routine);
    }
  }

  /// 即座に通知を表示（テスト用）
  Future<void> showTestNotification() async {
    await _notifications.show(
      0,
      'Metro',
      'テスト通知です',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'test_channel',
          'テスト通知',
          channelDescription: 'テスト用の通知チャンネル',
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
      ),
    );
  }
}
