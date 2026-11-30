import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:mdeps_flutter/pto/domain/pto_models.dart';
import 'package:mdeps_flutter/pto/infrastructure/railway_pto_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// User-scoped SQLite database equivalent to Android's `pto_database` v2.
class PtoDatabase {
  PtoDatabase({DatabaseFactory? factory, this.inMemory = false})
    : _factory = factory ?? databaseFactory;

  final DatabaseFactory _factory;
  final bool inMemory;
  Database? _database;
  String? _activeUserId;

  Future<Database> openForUser(
    String userId,
    String displayName, {
    bool seed = true,
  }) async {
    if (_database != null && _activeUserId == userId) return _database!;
    await close();
    _activeUserId = userId;
    final path = inMemory
        ? inMemoryDatabasePath
        : await _userDatabasePath(userId, 'pto_database.db');
    _database = await _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 3,
        singleInstance: !inMemory,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE projects (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              description TEXT NOT NULL,
              status TEXT NOT NULL
              ,remote_id INTEGER UNIQUE
            )
          ''');
          await db.execute('''
            CREATE TABLE tasks (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              project_id INTEGER NOT NULL,
              title TEXT NOT NULL,
              is_completed INTEGER NOT NULL,
              evidence_photo_uri TEXT,
              status TEXT NOT NULL DEFAULT 'TODO',
              priority TEXT NOT NULL DEFAULT 'P2',
              due_date INTEGER,
              assignee TEXT,
              story_points INTEGER NOT NULL DEFAULT 3,
              description TEXT,
              remote_id INTEGER UNIQUE,
              FOREIGN KEY(project_id) REFERENCES projects(id) ON DELETE CASCADE
            )
          ''');
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 3) {
            await db.execute(
              'ALTER TABLE projects ADD COLUMN remote_id INTEGER',
            );
            await db.execute('ALTER TABLE tasks ADD COLUMN remote_id INTEGER');
            await db.execute(
              'CREATE UNIQUE INDEX IF NOT EXISTS idx_projects_remote_id ON projects(remote_id)',
            );
            await db.execute(
              'CREATE UNIQUE INDEX IF NOT EXISTS idx_tasks_remote_id ON tasks(remote_id)',
            );
          }
        },
      ),
    );
    if (seed &&
        Sqflite.firstIntValue(
              await _database!.rawQuery('SELECT COUNT(*) FROM projects'),
            ) ==
            0) {
      await _seed(_database!, displayName);
    }
    return _database!;
  }

  Future<String> _userDatabasePath(String userId, String fileName) async {
    final root = await getDatabasesPath();
    final safeUser = userId.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final directory = Directory(p.join(root, 'mdeps', safeUser));
    await directory.create(recursive: true);
    return p.join(directory.path, fileName);
  }

  Future<void> _seed(Database db, String ownerName) async {
    final now = DateTime.now();
    DateTime inDays(int days) =>
        DateTime(now.year, now.month, now.day).add(Duration(days: days));
    final projects = <Map<String, Object>>[
      {
        'name': 'ERP Core Implementation',
        'description': 'Unified finance, procurement and HR modules on a single ERP core with real-time ledger reconciliation.\n[risk=moderate;soc2=on;domains=backend,api]',
        'status': ProjectStatus.inProgress.name,
      },
      {
        'name': 'Zero Trust Infrastructure',
        'description': 'Network segmentation, continuous identity verification and policy-as-code for every corporate workload.\n[risk=high;soc2=on;domains=api,backend,mobile]',
        'status': ProjectStatus.atRisk.name,
      },
      {
        'name': 'Cloud Migration Wave 2',
        'description': 'Lift-and-optimize of 42 legacy services to the multi-region landing zone with FinOps guardrails.\n[risk=low;soc2=on;domains=data]',
        'status': ProjectStatus.inProgress.name,
      },
      {
        'name': 'Zero Trust Data Lake & Audit Vault',
        'description': 'Unified distributed audit deployment with homomorphic encryption for banking transaction telemetry and GDPR / DORA data sovereignty.\n[risk=moderate;soc2=on;domains=backend,api]',
        'status': ProjectStatus.planning.name,
      },
      {
        'name': 'Customer Portal Revamp',
        'description': 'Self-service portal with SSO, accessibility AA and a redesigned billing journey.',
        'status': ProjectStatus.completed.name,
      },
    ];
    final ids = <int>[];
    for (final project in projects) {
      ids.add(await db.insert('projects', project));
    }

    Future<void> task(
      int project,
      String title, {
      TaskStatus status = TaskStatus.todo,
      TaskPriority priority = TaskPriority.p2,
      int? due,
      String? assignee,
      int points = 3,
    }) => db.insert('tasks', {
      'project_id': ids[project],
      'title': title,
      'is_completed': status == TaskStatus.done ? 1 : 0,
      'status': _taskStatusToDb(status),
      'priority': priority.name.toUpperCase(),
      'due_date': due == null ? null : inDays(due).millisecondsSinceEpoch,
      'assignee': assignee,
      'story_points': points,
    });

    await task(
      0,
      'provision:kickoff',
      status: TaskStatus.done,
      priority: TaskPriority.p1,
      due: -20,
      assignee: ownerName,
      points: 2,
    );
    await task(
      0,
      'provision:raci',
      status: TaskStatus.done,
      due: -14,
      assignee: 'M. Ramos',
      points: 2,
    );
    await task(
      0,
      'General ledger data migration',
      status: TaskStatus.inProgress,
      priority: TaskPriority.p0,
      due: 3,
      assignee: 'K. Leung',
      points: 8,
    );
    await task(
      0,
      'Procurement approval workflows',
      status: TaskStatus.review,
      priority: TaskPriority.p1,
      due: 6,
      assignee: 'T. Alvarez',
      points: 5,
    );
    await task(
      0,
      'Payroll integration test plan',
      due: 12,
      assignee: 'L. Pérez',
    );
    await task(
      0,
      'Finance UAT sign-off',
      priority: TaskPriority.p1,
      due: 21,
      assignee: ownerName,
    );
    await task(
      1,
      'provision:kickoff',
      status: TaskStatus.done,
      due: -30,
      assignee: 'K. Leung',
      points: 2,
    );
    await task(
      1,
      'Micro-segmentation of core VLANs',
      status: TaskStatus.inProgress,
      priority: TaskPriority.p0,
      due: -2,
      assignee: 'D. Novak',
      points: 8,
    );
    await task(
      1,
      'Network validation bottleneck review',
      priority: TaskPriority.p0,
      due: 2,
      assignee: 'T. Alvarez',
      points: 5,
    );
    await task(
      1,
      'Device posture policy rollout',
      status: TaskStatus.review,
      priority: TaskPriority.p1,
      due: 5,
      assignee: 'S. Kim',
      points: 5,
    );
    await task(
      2,
      'provision:kickoff',
      status: TaskStatus.done,
      due: -40,
      assignee: 'D. Novak',
      points: 2,
    );
    await task(
      2,
      'Landing zone hardening',
      status: TaskStatus.done,
      priority: TaskPriority.p1,
      due: -18,
      assignee: 'D. Novak',
      points: 5,
    );
    await task(
      2,
      'Migrate billing services',
      status: TaskStatus.done,
      priority: TaskPriority.p1,
      due: -7,
      assignee: 'K. Leung',
      points: 8,
    );
    await task(
      2,
      'Migrate reporting services',
      status: TaskStatus.inProgress,
      due: 4,
      assignee: 'S. Kim',
      points: 5,
    );
    await task(
      3,
      'provision:kickoff',
      priority: TaskPriority.p1,
      due: 5,
      assignee: ownerName,
      points: 2,
    );
    await task(3, 'provision:raci', due: 9, assignee: 'M. Ramos', points: 2);
    await task(
      4,
      'SSO & accessibility audit',
      status: TaskStatus.done,
      due: -60,
      assignee: 'L. Pérez',
    );
    await task(
      4,
      'Billing journey redesign',
      status: TaskStatus.done,
      due: -45,
      assignee: 'T. Alvarez',
      points: 5,
    );
    await task(
      4,
      'Go-live hypercare',
      status: TaskStatus.done,
      due: -30,
      assignee: ownerName,
    );
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
    _activeUserId = null;
  }
}

class SqliteProjectRepository extends ChangeNotifier
    implements ProjectRepository {
  SqliteProjectRepository(this._database, {this.seed = true, this.remote});

  final PtoDatabase _database;
  final bool seed;
  final RailwayPtoService? remote;
  Database? _db;
  int? _userId;
  List<Project> _projects = const [];
  List<Task> _tasks = const [];

  Future<void> initializeForUser(String userId, String displayName) async {
    _userId = int.tryParse(userId);
    _db = await _database.openForUser(userId, displayName, seed: seed);
    await _reload();
    await syncFromRemote();
  }

  Future<void> syncFromRemote() async {
    final service = remote;
    final userId = _userId;
    if (service == null || userId == null) return;
    try {
      final projects = await service.fetchProjects(userId);
      final tasks = await service.fetchTasks();
      await _ready.transaction((txn) async {
        for (final item in projects) {
          final byRemote = await txn.query(
            'projects',
            where: 'remote_id = ?',
            whereArgs: [item.remoteId],
            limit: 1,
          );
          final byName = byRemote.isEmpty
              ? await txn.query(
                  'projects',
                  where: 'LOWER(TRIM(name)) = ?',
                  whereArgs: [_normalized(item.project.name)],
                  limit: 1,
                )
              : const <Map<String, Object?>>[];
          final row = {
            ..._projectToRow(item.project),
            'remote_id': item.remoteId,
          };
          if (byRemote.isNotEmpty || byName.isNotEmpty) {
            final localId =
                (byRemote.isNotEmpty ? byRemote.first : byName.first)['id']!
                    as int;
            await txn.update(
              'projects',
              row,
              where: 'id = ?',
              whereArgs: [localId],
            );
          } else {
            await txn.insert('projects', row);
          }
        }
        final localProjects = await txn.query('projects');
        for (final item in tasks) {
          final project = localProjects
              .where(
                (row) =>
                    _normalized(row['name']! as String) ==
                    _normalized(item.projectName),
              )
              .firstOrNull;
          if (project == null) continue;
          final task = item.task.copyWithProjectId(project['id']! as int);
          final existing = await txn.query(
            'tasks',
            where: 'remote_id = ?',
            whereArgs: [item.remoteId],
            limit: 1,
          );
          final row = {..._taskToRow(task), 'remote_id': item.remoteId};
          if (existing.isEmpty) {
            await txn.insert('tasks', row);
          } else {
            await txn.update(
              'tasks',
              row,
              where: 'id = ?',
              whereArgs: [existing.first['id']],
            );
          }
        }
      });
      await _reload();
    } on Object {
      // Existing SQLite data is the offline fallback.
    }
  }

  @override
  List<Project> get projects => List.unmodifiable(_projects);

  @override
  List<Task> get tasks => List.unmodifiable(_tasks);

  @override
  List<Task> tasksOf(int projectId) =>
      _tasks.where((task) => task.projectId == projectId).toList();

  @override
  int get activeProjectCount => _projects
      .where((project) => project.status != ProjectStatus.completed)
      .length;

  @override
  int get pendingTaskCount => _tasks.where((task) => !task.isCompleted).length;

  Database get _ready =>
      _db ?? (throw StateError('Project database is not initialized.'));

  Future<void> _reload() async {
    _projects = (await _ready.query(
      'projects',
      orderBy: 'id ASC',
    )).map(_projectFromRow).toList();
    _tasks = (await _ready.query(
      'tasks',
      orderBy: 'id ASC',
    )).map(_taskFromRow).toList();
    notifyListeners();
  }

  @override
  Future<int> insertProject(Project project) async {
    final id = await _ready.insert('projects', _projectToRow(project));
    final service = remote;
    final userId = _userId;
    if (service != null && userId != null) {
      try {
        final created = await service.createProject(project, userId);
        await _ready.update(
          'projects',
          {'remote_id': created.remoteId},
          where: 'id = ?',
          whereArgs: [id],
        );
      } on Object {
        // Keep the local creation pending while offline.
      }
    }
    await _reload();
    return id;
  }

  @override
  Future<void> updateProject(Project project) async {
    await _ready.update(
      'projects',
      _projectToRow(project),
      where: 'id = ?',
      whereArgs: [project.id],
    );
    await _syncProject(project);
    await _reload();
  }

  @override
  Future<void> deleteProject(int projectId) async {
    final remoteId = await _remoteId('projects', projectId);
    if (remoteId != null && remote != null) {
      try {
        await remote!.deleteProject(remoteId);
      } on Object {
        // Local deletion remains authoritative for offline use.
      }
    }
    await _ready.delete('projects', where: 'id = ?', whereArgs: [projectId]);
    await _reload();
  }

  @override
  Future<int> insertTask(Task task) async {
    final id = await _ready.insert('tasks', _taskToRow(task));
    final projectName = await _projectName(task.projectId);
    if (remote != null && projectName != null) {
      try {
        final created = await remote!.createTask(task, projectName);
        await _ready.update(
          'tasks',
          {'remote_id': created.remoteId},
          where: 'id = ?',
          whereArgs: [id],
        );
      } on Object {
        // Keep the local task while offline.
      }
    }
    await _reload();
    return id;
  }

  @override
  Future<void> updateTask(Task task) async {
    await _ready.update(
      'tasks',
      _taskToRow(task),
      where: 'id = ?',
      whereArgs: [task.id],
    );
    await _syncTask(task);
    await _reload();
  }

  @override
  Future<void> deleteTask(int taskId) async {
    final remoteId = await _remoteId('tasks', taskId);
    if (remoteId != null && remote != null) {
      try {
        await remote!.deleteTask(remoteId);
      } on Object {
        // Keep navigation responsive while offline.
      }
    }
    await _ready.delete('tasks', where: 'id = ?', whereArgs: [taskId]);
    await _reload();
  }

  Future<void> _syncProject(Project project) async {
    final service = remote;
    final userId = _userId;
    if (service == null || userId == null) return;
    try {
      final remoteId = await _remoteId('projects', project.id);
      if (remoteId == null) {
        final created = await service.createProject(project, userId);
        await _ready.update(
          'projects',
          {'remote_id': created.remoteId},
          where: 'id = ?',
          whereArgs: [project.id],
        );
      } else {
        await service.updateProject(remoteId, project, userId);
      }
    } on Object {
      // Local cache remains usable.
    }
  }

  Future<void> _syncTask(Task task) async {
    final service = remote;
    final projectName = await _projectName(task.projectId);
    if (service == null || projectName == null) return;
    try {
      final remoteId = await _remoteId('tasks', task.id);
      if (remoteId == null) {
        final created = await service.createTask(task, projectName);
        await _ready.update(
          'tasks',
          {'remote_id': created.remoteId},
          where: 'id = ?',
          whereArgs: [task.id],
        );
      } else {
        await service.updateTask(remoteId, task, projectName);
      }
    } on Object {
      // Local cache remains usable.
    }
  }

  Future<int?> _remoteId(String table, int localId) async {
    final rows = await _ready.query(
      table,
      columns: ['remote_id'],
      where: 'id = ?',
      whereArgs: [localId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['remote_id'] as int?;
  }

  Future<String?> _projectName(int projectId) async {
    final rows = await _ready.query(
      'projects',
      columns: ['name'],
      where: 'id = ?',
      whereArgs: [projectId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['name'] as String?;
  }
}

String _normalized(String value) => value.trim().toLowerCase();

Map<String, Object?> _projectToRow(Project project) => {
  'name': project.name,
  'description': project.description,
  'status': project.status.name,
};

Project _projectFromRow(Map<String, Object?> row) => Project(
  id: row['id']! as int,
  name: row['name']! as String,
  description: row['description']! as String,
  status: ProjectStatus.values.byName(row['status']! as String),
);

Map<String, Object?> _taskToRow(Task task) => {
  'project_id': task.projectId,
  'title': task.title,
  'is_completed': task.isCompleted ? 1 : 0,
  'evidence_photo_uri': task.evidencePhotoPath,
  'status': _taskStatusToDb(task.effectiveStatus),
  'priority': task.priority.name.toUpperCase(),
  'due_date': task.dueDate?.millisecondsSinceEpoch,
  'assignee': task.assignee,
  'story_points': task.storyPoints,
  'description': task.description,
};

Task _taskFromRow(Map<String, Object?> row) => Task(
  id: row['id']! as int,
  projectId: row['project_id']! as int,
  title: row['title']! as String,
  isCompleted: (row['is_completed']! as int) == 1,
  evidencePhotoPath: row['evidence_photo_uri'] as String?,
  status: _taskStatusFromDb(row['status']! as String),
  priority: TaskPriority.values.byName(
    (row['priority']! as String).toLowerCase(),
  ),
  dueDate: row['due_date'] == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(row['due_date']! as int),
  assignee: row['assignee'] as String?,
  storyPoints: row['story_points']! as int,
  description: row['description'] as String?,
);

String _taskStatusToDb(TaskStatus status) => switch (status) {
  TaskStatus.todo => 'TODO',
  TaskStatus.inProgress => 'IN_PROGRESS',
  TaskStatus.review => 'REVIEW',
  TaskStatus.done => 'DONE',
};

TaskStatus _taskStatusFromDb(String value) => switch (value) {
  'IN_PROGRESS' => TaskStatus.inProgress,
  'REVIEW' => TaskStatus.review,
  'DONE' => TaskStatus.done,
  _ => TaskStatus.todo,
};
