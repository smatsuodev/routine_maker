import '../model/routine.dart';
import '../model/day_type.dart';
import '../repository/routine_repository.dart';
import '../service/notification_service.dart';
import '../service/date_service.dart';

/// ルーティン関連のユースケース
class RoutineUsecase {
  final RoutineRepository _routineRepository;
  final NotificationService _notificationService;
  final DateService _dateService;

  RoutineUsecase({
    RoutineRepository? routineRepository,
    NotificationService? notificationService,
    DateService? dateService,
  }) : _routineRepository = routineRepository ?? RoutineRepository(),
       _notificationService = notificationService ?? NotificationService(),
       _dateService = dateService ?? DateService();

  /// すべてのルーティンを取得
  Future<List<Routine>> getAllRoutines() async {
    return _routineRepository.getAll();
  }

  /// 平日のルーティンを取得
  Future<List<Routine>> getWeekdayRoutines() async {
    final allRoutines = await _routineRepository.getAll();
    return allRoutines.where((r) => r.dayType == DayType.weekday).toList();
  }

  /// 休日のルーティンを取得
  Future<List<Routine>> getHolidayRoutines() async {
    final allRoutines = await _routineRepository.getAll();
    return allRoutines.where((r) => r.dayType == DayType.holiday).toList();
  }

  /// 今日のルーティンを取得（時間順にソート）
  Future<List<Routine>> getTodaysRoutines() async {
    final dayType = await _dateService.getTodaysDayType();
    final allRoutines = await _routineRepository.getAll();

    final todaysRoutines = allRoutines
        .where((r) => r.dayType == dayType && r.isActive)
        .toList();
    todaysRoutines.sort((a, b) => a.totalMinutes.compareTo(b.totalMinutes));

    return todaysRoutines;
  }

  /// 今日の曜日タイプを取得
  Future<DayType> getTodaysDayType() {
    return _dateService.getTodaysDayType();
  }

  /// ルーティンを追加
  Future<Routine> addRoutine(Routine routine) async {
    final id = await _routineRepository.insert(routine);
    final newRoutine = routine.copyWith(id: id);

    // 今日のルーティンなら通知をスケジュール
    final todaysDayType = await _dateService.getTodaysDayType();
    if (newRoutine.dayType == todaysDayType && newRoutine.isActive) {
      await _notificationService.scheduleRoutineNotification(newRoutine);
    }

    return newRoutine;
  }

  /// ルーティンを更新
  Future<void> updateRoutine(Routine routine) async {
    await _routineRepository.update(routine);

    // 通知を更新
    if (routine.id != null) {
      await _notificationService.cancelRoutineNotification(routine.id!);
      final todaysDayType = await _dateService.getTodaysDayType();
      if (routine.isActive && routine.dayType == todaysDayType) {
        await _notificationService.scheduleRoutineNotification(routine);
      }
    }
  }

  /// ルーティンを削除
  Future<void> deleteRoutine(int id) async {
    await _routineRepository.delete(id);
    await _notificationService.cancelRoutineNotification(id);
  }

  /// 今日のルーティンの通知を再スケジュール
  Future<void> rescheduleNotifications() async {
    final todaysRoutines = await getTodaysRoutines();
    await _notificationService.rescheduleAllNotifications(todaysRoutines);
  }
}
