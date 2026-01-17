import '../model/daily_record.dart';
import '../repository/daily_record_repository.dart';

/// 日次記録（振り返り）関連のユースケース
class ReflectionUsecase {
  final DailyRecordRepository _recordRepository;

  ReflectionUsecase({DailyRecordRepository? recordRepository})
    : _recordRepository = recordRepository ?? DailyRecordRepository();

  /// 今日の記録を取得
  Future<DailyRecord?> getTodaysRecord() async {
    return _recordRepository.getByDate(DateTime.now());
  }

  /// 指定日の記録を取得
  Future<DailyRecord?> getRecord(DateTime date) async {
    return _recordRepository.getByDate(date);
  }

  /// 今日の記録を保存
  Future<void> saveTodaysRecord({
    required List<int> completedRoutineIds,
    String? diary,
  }) async {
    final record = DailyRecord(
      date: DateTime.now(),
      completedRoutineIds: completedRoutineIds,
      diary: diary,
      createdAt: DateTime.now(),
    );
    await _recordRepository.save(record);
  }

  /// 期間内の記録を取得
  Future<List<DailyRecord>> getRecordsInRange(
    DateTime start,
    DateTime end,
  ) async {
    return _recordRepository.getInRange(start, end);
  }

  /// 最近の記録を取得
  Future<List<DailyRecord>> getRecentRecords(int limit) async {
    return _recordRepository.getRecent(limit);
  }
}
