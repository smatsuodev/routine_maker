import '../model/daily_record.dart';
import 'database_provider.dart';

/// 日次記録のリポジトリ
class DailyRecordRepository {
  final DatabaseProvider _dbProvider;

  DailyRecordRepository({DatabaseProvider? dbProvider})
    : _dbProvider = dbProvider ?? DatabaseProvider.instance;

  /// 日付で記録を取得
  Future<DailyRecord?> getByDate(DateTime date) async {
    final db = await _dbProvider.database;
    final dateStr = DateTime(date.year, date.month, date.day).toIso8601String();
    final maps = await db.query(
      'daily_records',
      where: 'date = ?',
      whereArgs: [dateStr],
    );
    if (maps.isEmpty) return null;
    return DailyRecord.fromMap(maps.first);
  }

  /// 期間内の記録を取得
  Future<List<DailyRecord>> getInRange(DateTime start, DateTime end) async {
    final db = await _dbProvider.database;
    final startStr = DateTime(
      start.year,
      start.month,
      start.day,
    ).toIso8601String();
    final endStr = DateTime(end.year, end.month, end.day).toIso8601String();

    final maps = await db.query(
      'daily_records',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startStr, endStr],
      orderBy: 'date DESC',
    );
    return maps.map((map) => DailyRecord.fromMap(map)).toList();
  }

  /// 記録を保存（upsert）
  Future<int> save(DailyRecord record) async {
    final db = await _dbProvider.database;
    final existing = await getByDate(record.date);

    if (existing != null) {
      return await db.update(
        'daily_records',
        record.copyWith(id: existing.id).toMap(),
        where: 'id = ?',
        whereArgs: [existing.id],
      );
    } else {
      return await db.insert('daily_records', record.toMap());
    }
  }

  /// 最近N件の記録を取得
  Future<List<DailyRecord>> getRecent(int limit) async {
    final db = await _dbProvider.database;
    final maps = await db.query(
      'daily_records',
      orderBy: 'date DESC',
      limit: limit,
    );
    return maps.map((map) => DailyRecord.fromMap(map)).toList();
  }
}
