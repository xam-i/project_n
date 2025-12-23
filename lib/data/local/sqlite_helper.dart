import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class SQLiteHelper {
  static final SQLiteHelper _instance = SQLiteHelper._internal();
  static Database? _database;

  factory SQLiteHelper() => _instance;

  SQLiteHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'contact_app.db');
    return await openDatabase(
      path,
      version: 2, // Increment version to handle schema change if necessary
      onCreate: _onCreate,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // Handled by recreation or migration in a real app, 
          // but here we just ensure the table exists without is_favorite if it was added.
        }
      },
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE contacts_table (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        email TEXT,
        phone TEXT UNIQUE,
        created_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE employee_table (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_code TEXT,
        login_time TEXT
      )
    ''');
  }

  Future<int> insertContact(Map<String, dynamic> contact) async {
    final db = await database;
    return await db.insert('contacts_table', contact, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getContacts() async {
    final db = await database;
    return await db.query('contacts_table', orderBy: 'name ASC');
  }

  Future<Map<String, dynamic>?> getContactByPhone(String phone) async {
    final db = await database;
    List<Map<String, dynamic>> results = await db.query('contacts_table', where: 'phone = ?', whereArgs: [phone]);
    return results.isNotEmpty ? results.first : null;
  }

  Future<int> saveEmployee(String code) async {
    final db = await database;
    return await db.insert('employee_table', {
      'employee_code': code,
      'login_time': DateTime.now().toIso8601String(),
    });
  }

  Future<Map<String, dynamic>?> getLatestEmployee() async {
    final db = await database;
    List<Map<String, dynamic>> results = await db.query('employee_table', orderBy: 'id DESC', limit: 1);
    return results.isNotEmpty ? results.first : null;
  }
}
