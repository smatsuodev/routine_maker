import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';

/// データベース接続を管理するクラス
class DatabaseProvider {
  static DatabaseProvider? _instance;
  static Database? _database;

  DatabaseProvider._();

  static DatabaseProvider get instance {
    _instance ??= DatabaseProvider._();
    return _instance!;
  }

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
}
