import '../model/routine.dart';
import '../model/day_type.dart';
import 'database_provider.dart';

/// ルーティンのリポジトリ
class RoutineRepository {
  final DatabaseProvider _dbProvider;

  RoutineRepository({DatabaseProvider? dbProvider})
    : _dbProvider = dbProvider ?? DatabaseProvider.instance;

  /// すべてのルーティンを取得
  Future<List<Routine>> getAll() async {
    final db = await _dbProvider.database;
    final maps = await db.query('routines', orderBy: 'hour, minute');
    return maps.map((map) => Routine.fromMap(map)).toList();
  }

  /// アクティブなルーティンを取得
  Future<List<Routine>> getActive() async {
    final db = await _dbProvider.database;
    final maps = await db.query(
      'routines',
      where: 'isActive = ?',
      whereArgs: [1],
      orderBy: 'hour, minute',
    );
    return maps.map((map) => Routine.fromMap(map)).toList();
  }

  /// 日タイプ（平日/休日）でルーティンを取得
  Future<List<Routine>> getByDayType(DayType dayType) async {
    final db = await _dbProvider.database;
    final maps = await db.query(
      'routines',
      where: 'dayType = ? AND isActive = ?',
      whereArgs: [dayType.index, 1],
      orderBy: 'hour, minute',
    );
    return maps.map((map) => Routine.fromMap(map)).toList();
  }

  /// IDでルーティンを取得
  Future<Routine?> getById(int id) async {
    final db = await _dbProvider.database;
    final maps = await db.query('routines', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Routine.fromMap(maps.first);
  }

  /// ルーティンを追加
  Future<int> insert(Routine routine) async {
    final db = await _dbProvider.database;
    return await db.insert('routines', routine.toMap());
  }

  /// ルーティンを更新
  Future<int> update(Routine routine) async {
    final db = await _dbProvider.database;
    return await db.update(
      'routines',
      routine.toMap(),
      where: 'id = ?',
      whereArgs: [routine.id],
    );
  }

  /// ルーティンを削除
  Future<int> delete(int id) async {
    final db = await _dbProvider.database;
    return await db.delete('routines', where: 'id = ?', whereArgs: [id]);
  }
}
