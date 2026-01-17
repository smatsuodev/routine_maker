import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../model/routine.dart';
import '../../model/day_type.dart';
import '../../model/daily_record.dart';
import '../../model/custom_holiday.dart';
import 'dependency_providers.dart';

// ============ App State ============

/// アプリの初期化状態
final appInitializedProvider = FutureProvider<bool>((ref) async {
  final notificationService = ref.watch(notificationServiceProvider);
  await notificationService.initialize();
  await notificationService.requestPermission();
  return true;
});

// ============ Routine Providers ============

/// すべてのルーティン
final allRoutinesProvider = FutureProvider<List<Routine>>((ref) async {
  final usecase = ref.watch(routineUsecaseProvider);
  return usecase.getAllRoutines();
});

/// 今日のルーティン
final todaysRoutinesProvider = FutureProvider<List<Routine>>((ref) async {
  final usecase = ref.watch(routineUsecaseProvider);
  return usecase.getTodaysRoutines();
});

/// 今日の曜日タイプ（平日/休日）
final todaysDayTypeProvider = FutureProvider<DayType>((ref) async {
  final usecase = ref.watch(routineUsecaseProvider);
  return usecase.getTodaysDayType();
});

/// 平日のルーティン
final weekdayRoutinesProvider = FutureProvider<List<Routine>>((ref) async {
  final usecase = ref.watch(routineUsecaseProvider);
  return usecase.getWeekdayRoutines();
});

/// 休日のルーティン
final holidayRoutinesProvider = FutureProvider<List<Routine>>((ref) async {
  final usecase = ref.watch(routineUsecaseProvider);
  return usecase.getHolidayRoutines();
});

// ============ Daily Record Providers ============

/// 今日の記録
final todaysRecordProvider = FutureProvider<DailyRecord?>((ref) async {
  final usecase = ref.watch(reflectionUsecaseProvider);
  return usecase.getTodaysRecord();
});

// ============ Custom Holiday Providers ============

/// すべてのカスタム休日
final customHolidaysProvider = FutureProvider<List<CustomHoliday>>((ref) async {
  final usecase = ref.watch(customHolidayUsecaseProvider);
  return usecase.getAllHolidays();
});

// ============ App Notifier ============

/// アプリ状態を管理するNotifier
class AppNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {
    // 初期化完了を待つ
    await ref.watch(appInitializedProvider.future);
  }

  /// ルーティンを追加
  Future<void> addRoutine(Routine routine) async {
    final usecase = ref.read(routineUsecaseProvider);
    await usecase.addRoutine(routine);
    _invalidateRoutines();
  }

  /// ルーティンを更新
  Future<void> updateRoutine(Routine routine) async {
    final usecase = ref.read(routineUsecaseProvider);
    await usecase.updateRoutine(routine);
    _invalidateRoutines();
  }

  /// ルーティンを削除
  Future<void> deleteRoutine(int id) async {
    final usecase = ref.read(routineUsecaseProvider);
    await usecase.deleteRoutine(id);
    _invalidateRoutines();
  }

  /// 今日の記録を保存
  Future<void> saveTodaysRecord({
    required List<int> completedRoutineIds,
    String? diary,
  }) async {
    final usecase = ref.read(reflectionUsecaseProvider);
    await usecase.saveTodaysRecord(
      completedRoutineIds: completedRoutineIds,
      diary: diary,
    );
    ref.invalidate(todaysRecordProvider);
  }

  /// カスタム休日を追加
  Future<void> addCustomHoliday(DateTime date, {String? note}) async {
    final usecase = ref.read(customHolidayUsecaseProvider);
    await usecase.addHoliday(date, note: note);
    _invalidateAll();
  }

  /// カスタム休日を削除
  Future<void> removeCustomHoliday(DateTime date) async {
    final usecase = ref.read(customHolidayUsecaseProvider);
    await usecase.removeHoliday(date);
    _invalidateAll();
  }

  /// すべてのデータを再読み込み
  Future<void> refresh() async {
    _invalidateAll();
  }

  void _invalidateRoutines() {
    ref.invalidate(allRoutinesProvider);
    ref.invalidate(todaysRoutinesProvider);
    ref.invalidate(weekdayRoutinesProvider);
    ref.invalidate(holidayRoutinesProvider);
  }

  void _invalidateAll() {
    _invalidateRoutines();
    ref.invalidate(todaysRecordProvider);
    ref.invalidate(todaysDayTypeProvider);
    ref.invalidate(customHolidaysProvider);
  }
}

final appNotifierProvider = AsyncNotifierProvider<AppNotifier, void>(() {
  return AppNotifier();
});
