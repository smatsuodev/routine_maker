import 'package:flutter/foundation.dart';

import '../models/routine.dart';
import '../models/daily_record.dart';
import '../models/custom_holiday.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/date_helper.dart';

/// アプリ全体の状態を管理するProvider
class AppProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  final NotificationService _notification = NotificationService();

  List<Routine> _allRoutines = [];
  List<Routine> _todaysRoutines = [];
  List<CustomHoliday> _customHolidays = [];
  DailyRecord? _todaysRecord;
  DayType _todaysDayType = DayType.weekday;
  bool _isLoading = true;

  // ゲッター
  List<Routine> get allRoutines => _allRoutines;
  List<Routine> get todaysRoutines => _todaysRoutines;
  List<Routine> get weekdayRoutines =>
      _allRoutines.where((r) => r.dayType == DayType.weekday).toList();
  List<Routine> get holidayRoutines =>
      _allRoutines.where((r) => r.dayType == DayType.holiday).toList();
  List<CustomHoliday> get customHolidays => _customHolidays;
  DailyRecord? get todaysRecord => _todaysRecord;
  DayType get todaysDayType => _todaysDayType;
  bool get isLoading => _isLoading;
  bool get isHoliday => _todaysDayType == DayType.holiday;

  /// 初期化
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    await _notification.initialize();
    await _notification.requestPermission();
    await loadData();

    _isLoading = false;
    notifyListeners();
  }

  /// データを読み込み
  Future<void> loadData() async {
    _allRoutines = await _db.getAllRoutines();
    _customHolidays = await _db.getAllCustomHolidays();
    _todaysDayType = await DateHelper.getTodaysDayType();
    _todaysRoutines = _allRoutines
        .where((r) => r.dayType == _todaysDayType && r.isActive)
        .toList();
    _todaysRoutines.sort((a, b) {
      final aMinutes = a.hour * 60 + a.minute;
      final bMinutes = b.hour * 60 + b.minute;
      return aMinutes.compareTo(bMinutes);
    });
    _todaysRecord = await _db.getDailyRecord(DateTime.now());

    // 通知を再スケジュール
    await _notification.rescheduleAllNotifications(_todaysRoutines);

    notifyListeners();
  }

  // ============ ルーティン操作 ============

  /// ルーティンを追加
  Future<void> addRoutine(Routine routine) async {
    final id = await _db.insertRoutine(routine);
    final newRoutine = routine.copyWith(id: id);

    _allRoutines.add(newRoutine);

    if (newRoutine.dayType == _todaysDayType && newRoutine.isActive) {
      _todaysRoutines.add(newRoutine);
      _todaysRoutines.sort((a, b) {
        final aMinutes = a.hour * 60 + a.minute;
        final bMinutes = b.hour * 60 + b.minute;
        return aMinutes.compareTo(bMinutes);
      });
      await _notification.scheduleRoutineNotification(newRoutine);
    }

    notifyListeners();
  }

  /// ルーティンを更新
  Future<void> updateRoutine(Routine routine) async {
    await _db.updateRoutine(routine);

    final index = _allRoutines.indexWhere((r) => r.id == routine.id);
    if (index != -1) {
      _allRoutines[index] = routine;
    }

    // 今日のルーティンリストを更新
    _todaysRoutines = _allRoutines
        .where((r) => r.dayType == _todaysDayType && r.isActive)
        .toList();
    _todaysRoutines.sort((a, b) {
      final aMinutes = a.hour * 60 + a.minute;
      final bMinutes = b.hour * 60 + b.minute;
      return aMinutes.compareTo(bMinutes);
    });

    // 通知を更新
    if (routine.id != null) {
      await _notification.cancelRoutineNotification(routine.id!);
      if (routine.isActive && routine.dayType == _todaysDayType) {
        await _notification.scheduleRoutineNotification(routine);
      }
    }

    notifyListeners();
  }

  /// ルーティンを削除
  Future<void> deleteRoutine(int id) async {
    await _db.deleteRoutine(id);
    await _notification.cancelRoutineNotification(id);

    _allRoutines.removeWhere((r) => r.id == id);
    _todaysRoutines.removeWhere((r) => r.id == id);

    notifyListeners();
  }

  // ============ 日次記録操作 ============

  /// 今日の記録を保存
  Future<void> saveTodaysRecord({
    required List<int> completedRoutineIds,
    String? diary,
  }) async {
    final record = DailyRecord(
      date: DateTime.now(),
      completedRoutineIds: completedRoutineIds,
      diary: diary,
    );

    await _db.saveDailyRecord(record);
    _todaysRecord = record;

    notifyListeners();
  }

  /// 指定日の記録を取得
  Future<DailyRecord?> getRecord(DateTime date) async {
    return await _db.getDailyRecord(date);
  }

  /// 期間内の記録を取得
  Future<List<DailyRecord>> getRecordsInRange(
    DateTime start,
    DateTime end,
  ) async {
    return await _db.getDailyRecordsInRange(start, end);
  }

  /// 最近の記録を取得
  Future<List<DailyRecord>> getRecentRecords(int limit) async {
    return await _db.getRecentRecords(limit);
  }

  // ============ カスタム休日操作 ============

  /// カスタム休日を追加
  Future<void> addCustomHoliday(DateTime date, {String? note}) async {
    final holiday = CustomHoliday(date: date, note: note);
    await _db.insertCustomHoliday(holiday);
    await loadData();
  }

  /// カスタム休日を削除
  Future<void> removeCustomHoliday(DateTime date) async {
    await _db.deleteCustomHolidayByDate(date);
    await loadData();
  }

  /// 日付がカスタム休日かどうか
  bool isCustomHoliday(DateTime date) {
    final dateOnly = DateTime(date.year, date.month, date.day);
    return _customHolidays.any((h) => DateHelper.isSameDay(h.date, dateOnly));
  }

  // ============ 統計 ============

  /// 達成率を計算
  double calculateCompletionRate(
    List<DailyRecord> records,
    List<Routine> routines,
  ) {
    if (records.isEmpty || routines.isEmpty) return 0.0;

    int totalCompleted = 0;
    int totalRoutines = 0;

    for (final record in records) {
      final dayRoutines = routines.where((r) {
        // その日に適用されるルーティンをカウント
        return r.isActive;
      }).toList();

      totalRoutines += dayRoutines.length;
      totalCompleted += record.completedRoutineIds.length;
    }

    if (totalRoutines == 0) return 0.0;
    return (totalCompleted / totalRoutines * 100).clamp(0.0, 100.0);
  }
}
