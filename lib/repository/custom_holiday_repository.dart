import '../model/custom_holiday.dart';
import 'database_provider.dart';

/// カスタム休日のリポジトリ
class CustomHolidayRepository {
  final DatabaseProvider _dbProvider;

  CustomHolidayRepository({DatabaseProvider? dbProvider})
    : _dbProvider = dbProvider ?? DatabaseProvider.instance;

  /// すべてのカスタム休日を取得
  Future<List<CustomHoliday>> getAll() async {
    final db = await _dbProvider.database;
    final maps = await db.query('custom_holidays', orderBy: 'date');
    return maps.map((map) => CustomHoliday.fromMap(map)).toList();
  }

  /// 日付がカスタム休日かチェック
  Future<bool> isHoliday(DateTime date) async {
    final db = await _dbProvider.database;
    final dateStr = DateTime(date.year, date.month, date.day).toIso8601String();
    final maps = await db.query(
      'custom_holidays',
      where: 'date = ?',
      whereArgs: [dateStr],
    );
    return maps.isNotEmpty;
  }

  /// カスタム休日を追加
  Future<int> insert(CustomHoliday holiday) async {
    final db = await _dbProvider.database;
    return await db.insert('custom_holidays', holiday.toMap());
  }

  /// カスタム休日を削除
  Future<int> delete(int id) async {
    final db = await _dbProvider.database;
    return await db.delete('custom_holidays', where: 'id = ?', whereArgs: [id]);
  }

  /// 日付でカスタム休日を削除
  Future<int> deleteByDate(DateTime date) async {
    final db = await _dbProvider.database;
    final dateStr = DateTime(date.year, date.month, date.day).toIso8601String();
    return await db.delete(
      'custom_holidays',
      where: 'date = ?',
      whereArgs: [dateStr],
    );
  }
}
