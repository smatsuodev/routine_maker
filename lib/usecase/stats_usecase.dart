import '../model/daily_record.dart';
import '../model/routine.dart';
import '../repository/daily_record_repository.dart';
import '../service/date_service.dart';

/// 統計関連のユースケース
class StatsUsecase {
  final DailyRecordRepository _recordRepository;

  StatsUsecase({DailyRecordRepository? recordRepository})
    : _recordRepository = recordRepository ?? DailyRecordRepository();

  /// 期間内の記録を取得
  Future<List<DailyRecord>> getRecordsInRange(
    DateTime start,
    DateTime end,
  ) async {
    return _recordRepository.getInRange(start, end);
  }

  /// 達成率を計算
  double calculateCompletionRate(
    List<DailyRecord> records,
    List<Routine> routines,
  ) {
    if (records.isEmpty || routines.isEmpty) return 0.0;

    int totalCompleted = 0;
    int totalRoutines = 0;

    for (final record in records) {
      final dayRoutines = routines.where((r) => r.isActive).toList();
      totalRoutines += dayRoutines.length;
      totalCompleted += record.completedRoutineIds.length;
    }

    if (totalRoutines == 0) return 0.0;
    return (totalCompleted / totalRoutines * 100).clamp(0.0, 100.0);
  }

  /// 連続達成日数を計算
  int calculateStreak(List<DailyRecord> records) {
    if (records.isEmpty) return 0;

    // 日付でソート（新しい順）
    final sortedRecords = List<DailyRecord>.from(records)
      ..sort((a, b) => b.date.compareTo(a.date));

    int streak = 0;
    DateTime? expectedDate = DateTime.now();

    for (final record in sortedRecords) {
      if (expectedDate != null &&
          DateService.isSameDay(record.date, expectedDate)) {
        if (record.completedRoutineIds.isNotEmpty) {
          streak++;
          expectedDate = expectedDate.subtract(const Duration(days: 1));
        } else {
          break;
        }
      } else if (expectedDate != null && record.date.isBefore(expectedDate)) {
        break;
      }
    }

    return streak;
  }

  /// グラフ用のデータを生成
  List<ChartData> buildChartData(
    List<DailyRecord> records,
    List<Routine> routines,
    int periodDays,
  ) {
    final now = DateTime.now();
    final chartData = <ChartData>[];

    for (int i = periodDays - 1; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dateOnly = DateTime(date.year, date.month, date.day);

      final record = records.where((r) {
        final recordDate = DateTime(r.date.year, r.date.month, r.date.day);
        return recordDate == dateOnly;
      }).firstOrNull;

      double rate = 0.0;
      if (record != null) {
        final activeRoutines = routines.where((r) => r.isActive).length;
        if (activeRoutines > 0) {
          rate = (record.completedRoutineIds.length / activeRoutines * 100)
              .clamp(0.0, 100.0);
        }
      }

      chartData.add(ChartData(date: date, completionRate: rate));
    }

    return chartData;
  }
}

/// グラフ表示用のデータクラス
class ChartData {
  final DateTime date;
  final double completionRate;

  const ChartData({required this.date, required this.completionRate});
}
