import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';

import '../models/routine.dart';
import '../models/daily_record.dart';
import '../models/custom_holiday.dart';

/// データベースサービス（シングルトン）
class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final directory = await getApplicationDocumentsDirectory();
    final path = '${directory.path}/metro.db';

    return await openDatabase(path, version: 1, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    // ルーティンテーブル
    await db.execute('''
      CREATE TABLE routines(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        hour INTEGER NOT NULL,
        minute INTEGER NOT NULL,
        dayType INTEGER NOT NULL,
        isActive INTEGER NOT NULL DEFAULT 1,
        notifyMinutesBefore INTEGER NOT NULL DEFAULT 5,
        createdAt TEXT NOT NULL
      )
    ''');

    // 日次記録テーブル
    await db.execute('''
      CREATE TABLE daily_records(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        completedRoutineIds TEXT NOT NULL,
        diary TEXT,
        createdAt TEXT NOT NULL
      )
    ''');

    // カスタム休日テーブル
    await db.execute('''
      CREATE TABLE custom_holidays(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        note TEXT
      )
    ''');
  }

  // ============ ルーティン関連 ============

  /// すべてのルーティンを取得
  Future<List<Routine>> getAllRoutines() async {
    final db = await database;
    final maps = await db.query('routines', orderBy: 'hour, minute');
    return maps.map((map) => Routine.fromMap(map)).toList();
  }

  /// アクティブなルーティンを取得
  Future<List<Routine>> getActiveRoutines() async {
    final db = await database;
    final maps = await db.query(
      'routines',
      where: 'isActive = ?',
      whereArgs: [1],
      orderBy: 'hour, minute',
    );
    return maps.map((map) => Routine.fromMap(map)).toList();
  }

  /// 日タイプ（平日/休日）でルーティンを取得
  Future<List<Routine>> getRoutinesByDayType(DayType dayType) async {
    final db = await database;
    final maps = await db.query(
      'routines',
      where: 'dayType = ? AND isActive = ?',
      whereArgs: [dayType.index, 1],
      orderBy: 'hour, minute',
    );
    return maps.map((map) => Routine.fromMap(map)).toList();
  }

  /// ルーティンを追加
  Future<int> insertRoutine(Routine routine) async {
    final db = await database;
    return await db.insert('routines', routine.toMap());
  }

  /// ルーティンを更新
  Future<int> updateRoutine(Routine routine) async {
    final db = await database;
    return await db.update(
      'routines',
      routine.toMap(),
      where: 'id = ?',
      whereArgs: [routine.id],
    );
  }

  /// ルーティンを削除
  Future<int> deleteRoutine(int id) async {
    final db = await database;
    return await db.delete('routines', where: 'id = ?', whereArgs: [id]);
  }

  // ============ 日次記録関連 ============

  /// 日付で記録を取得
  Future<DailyRecord?> getDailyRecord(DateTime date) async {
    final db = await database;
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
  Future<List<DailyRecord>> getDailyRecordsInRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await database;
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
  Future<int> saveDailyRecord(DailyRecord record) async {
    final db = await database;
    final existing = await getDailyRecord(record.date);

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
  Future<List<DailyRecord>> getRecentRecords(int limit) async {
    final db = await database;
    final maps = await db.query(
      'daily_records',
      orderBy: 'date DESC',
      limit: limit,
    );
    return maps.map((map) => DailyRecord.fromMap(map)).toList();
  }

  // ============ カスタム休日関連 ============

  /// すべてのカスタム休日を取得
  Future<List<CustomHoliday>> getAllCustomHolidays() async {
    final db = await database;
    final maps = await db.query('custom_holidays', orderBy: 'date');
    return maps.map((map) => CustomHoliday.fromMap(map)).toList();
  }

  /// 日付がカスタム休日かチェック
  Future<bool> isCustomHoliday(DateTime date) async {
    final db = await database;
    final dateStr = DateTime(date.year, date.month, date.day).toIso8601String();
    final maps = await db.query(
      'custom_holidays',
      where: 'date = ?',
      whereArgs: [dateStr],
    );
    return maps.isNotEmpty;
  }

  /// カスタム休日を追加
  Future<int> insertCustomHoliday(CustomHoliday holiday) async {
    final db = await database;
    return await db.insert('custom_holidays', holiday.toMap());
  }

  /// カスタム休日を削除
  Future<int> deleteCustomHoliday(int id) async {
    final db = await database;
    return await db.delete('custom_holidays', where: 'id = ?', whereArgs: [id]);
  }

  /// 日付でカスタム休日を削除
  Future<int> deleteCustomHolidayByDate(DateTime date) async {
    final db = await database;
    final dateStr = DateTime(date.year, date.month, date.day).toIso8601String();
    return await db.delete(
      'custom_holidays',
      where: 'date = ?',
      whereArgs: [dateStr],
    );
  }
}
