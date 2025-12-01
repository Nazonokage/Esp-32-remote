import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:power_remote/models/log_model.dart';

class DatabaseService {
  static const String dbName = 'power_remote.db';
  static const int dbVersion = 1;

  static const String tableLogs = '''
    CREATE TABLE logs (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      action TEXT NOT NULL,
      duration INTEGER,
      timestamp INTEGER NOT NULL,
      status TEXT NOT NULL
    )
  ''';

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final path = join(await getDatabasesPath(), dbName);
    return await openDatabase(path, version: dbVersion, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute(tableLogs);
  }

  Future<void> insertLog(LogEntry log) async {
    final db = await database;
    await db.insert('logs', log.toMap());
  }

  Future<List<LogEntry>> getLogs() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'logs',
      orderBy: 'timestamp DESC',
    );
    return List.generate(maps.length, (i) {
      return LogEntry.fromMap(maps[i]);
    });
  }

  Future<void> deleteLog(int id) async {
    final db = await database;
    await db.delete('logs', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearLogs() async {
    final db = await database;
    await db.delete('logs');
  }
}
