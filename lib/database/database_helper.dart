import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/project.dart';
import '../models/person.dart';
import '../models/project_member.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('project_connecter.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 3,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE projects (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        client TEXT,
        start_date TEXT,
        is_active INTEGER DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE people (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        contact_id TEXT,
        name TEXT NOT NULL,
        phone TEXT,
        company TEXT,
        position TEXT,
        department TEXT,
        email TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE project_members (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        project_id INTEGER,
        person_id INTEGER,
        role TEXT,
        field TEXT,
        FOREIGN KEY (project_id) REFERENCES projects (id),
        FOREIGN KEY (person_id) REFERENCES people (id)
      )
    ''');
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE project_members ADD COLUMN field TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE people ADD COLUMN department TEXT');
      await db.execute('ALTER TABLE people ADD COLUMN email TEXT');
    }
  }

  // --- Project CRUD ---
  Future<int> createProject(Project project) async {
    final db = await instance.database;
    return await db.insert('projects', project.toMap());
  }

  Future<Project> readProject(int id) async {
    final db = await instance.database;
    final maps = await db.query(
      'projects',
      columns: ['id', 'title', 'client', 'start_date', 'is_active'],
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Project.fromMap(maps.first);
    } else {
      throw Exception('ID $id not found');
    }
  }

  Future<List<Project>> readAllProjects() async {
    final db = await instance.database;
    final result = await db.query('projects');
    return result.map((json) => Project.fromMap(json)).toList();
  }

  Future<List<Project>> searchProjects(String query) async {
    final db = await instance.database;
    final result = await db.query(
      'projects',
      where: 'title LIKE ? OR client LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'title ASC',
    );
    return result.map((json) => Project.fromMap(json)).toList();
  }

  Future<int> updateProject(Project project) async {
    final db = await instance.database;
    return db.update(
      'projects',
      project.toMap(),
      where: 'id = ?',
      whereArgs: [project.id],
    );
  }

  Future<int> deleteProject(int id) async {
    final db = await instance.database;
    // Delete associated members first
    await db.delete('project_members', where: 'project_id = ?', whereArgs: [id]);
    return await db.delete('projects', where: 'id = ?', whereArgs: [id]);
  }

  // --- Person CRUD ---
  Future<int> createPerson(Person person) async {
    final db = await instance.database;
    // Check if person already exists via contact_id
    if (person.contactId != null) {
      final existing = await db.query('people', where: 'contact_id = ?', whereArgs: [person.contactId]);
      if (existing.isNotEmpty) {
        return existing.first['id'] as int;
      }
    }
    return await db.insert('people', person.toMap());
  }

  Future<List<Person>> readAllPeople() async {
    final db = await instance.database;
    final result = await db.query('people', groupBy: 'name', orderBy: 'name ASC');
    return result.map((json) => Person.fromMap(json)).toList();
  }

  Future<List<Person>> searchPeopleByName(String query) async {
    final db = await instance.database;
    final result = await db.query(
      'people',
      where: 'name LIKE ?',
      whereArgs: ['%$query%'],
      groupBy: 'name',
      orderBy: 'name ASC',
    );
    return result.map((json) => Person.fromMap(json)).toList();
  }

  Future<List<Map<String, dynamic>>> getPersonProjects(String name) async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT proj.id, proj.title, proj.client, proj.start_date, pm.role, pm.field 
      FROM projects proj
      JOIN project_members pm ON proj.id = pm.project_id
      JOIN people p ON pm.person_id = p.id
      WHERE p.name = ?
      ORDER BY proj.start_date DESC
    ''', [name]);
  }

  // --- Project Member CRUD ---
  Future<int> addProjectMember(ProjectMember member) async {
    final db = await instance.database;
    return await db.insert('project_members', member.toMap());
  }

  Future<List<Map<String, dynamic>>> getProjectMembersWithDetails(int projectId) async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT pm.id as member_id, pm.role, pm.field, 
             p.id as person_id, p.name, p.phone, p.company, p.position, p.department, p.email 
      FROM project_members pm
      JOIN people p ON pm.person_id = p.id
      WHERE pm.project_id = ?
    ''', [projectId]);
  }

  Future<int> removeProjectMember(int memberId) async {
    final db = await instance.database;
    return await db.delete('project_members', where: 'id = ?', whereArgs: [memberId]);
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
