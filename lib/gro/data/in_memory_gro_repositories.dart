import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:mdeps_flutter/gro/domain/gro_models.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// User-scoped SQLite database equivalent to Android's `gro_database` v1.
class GroDatabase {
  GroDatabase({DatabaseFactory? factory, this.inMemory = false})
    : _factory = factory ?? databaseFactory;

  final DatabaseFactory _factory;
  final bool inMemory;
  Database? _database;
  String? _activeUserId;

  Future<Database> openForUser(String userId, {bool seed = true}) async {
    if (_database != null && _activeUserId == userId) return _database!;
    await close();
    _activeUserId = userId;
    final path = inMemory
        ? inMemoryDatabasePath
        : await _userDatabasePath(userId, 'gro_database.db');
    _database = await _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: !inMemory,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE risks (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              project_id INTEGER NOT NULL,
              title TEXT NOT NULL,
              description TEXT NOT NULL,
              severity TEXT NOT NULL,
              status TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE milestones (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              project_id INTEGER NOT NULL,
              title TEXT NOT NULL,
              target_date INTEGER NOT NULL,
              is_reached INTEGER NOT NULL
            )
          ''');
        },
      ),
    );
    if (seed &&
        Sqflite.firstIntValue(
              await _database!.rawQuery('SELECT COUNT(*) FROM risks'),
            ) ==
            0) {
      await _seed(_database!);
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

  Future<void> _seed(Database db) async {
    Future<void> risk(
      int projectId,
      String title,
      String description,
      RiskSeverity severity, [
      RiskStatus status = RiskStatus.identified,
    ]) => db.insert('risks', {
      'project_id': projectId,
      'title': title,
      'description': description,
      'severity': severity.name,
      'status': status.name,
    });
    await risk(
      2,
      GroSeedContentKeys.riskServerOutage,
      GroSeedContentKeys.riskServerOutage,
      RiskSeverity.critical,
    );
    await risk(
      2,
      'Network validation bottleneck',
      'Firewall rule validations are queued behind a single senior architect.',
      RiskSeverity.high,
    );
    await risk(
      2,
      'Vendor SLA for HSM appliances',
      'Hardware security module delivery may slip two weeks.',
      RiskSeverity.medium,
      RiskStatus.mitigating,
    );
    await risk(
      1,
      'Ledger cut-over window',
      'Month-end close overlaps the planned data migration window.',
      RiskSeverity.high,
    );
    await risk(
      1,
      'Key-user availability',
      'Finance key users are shared with the audit team.',
      RiskSeverity.low,
    );
    await risk(
      3,
      'Egress cost overrun',
      'Cross-region replication exceeds the FinOps forecast.',
      RiskSeverity.medium,
    );
    await risk(
      4,
      'Regulatory interpretation (DORA)',
      'Legal review of data residency clauses still pending.',
      RiskSeverity.medium,
    );

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    Future<void> milestone(
      int projectId,
      String title,
      int days,
      bool reached,
    ) => db.insert('milestones', {
      'project_id': projectId,
      'title': title,
      'target_date': today.add(Duration(days: days)).millisecondsSinceEpoch,
      'is_reached': reached ? 1 : 0,
    });
    await milestone(1, GroSeedContentKeys.milestoneArchReview, -12, true);
    await milestone(1, 'Finance UAT gate', 10, false);
    await milestone(1, GroSeedContentKeys.milestoneSteering, 35, false);
    await milestone(2, GroSeedContentKeys.milestoneArchReview, -3, false);
    await milestone(2, 'Segmentation go-live', 18, false);
    await milestone(2, GroSeedContentKeys.milestoneSteering, 40, false);
    await milestone(3, GroSeedContentKeys.milestoneArchReview, -25, true);
    await milestone(3, 'Wave 2 cut-over', 6, false);
    await milestone(4, GroSeedContentKeys.milestoneArchReview, 21, false);
    await milestone(4, GroSeedContentKeys.milestoneSteering, 105, false);
    await milestone(5, 'Go-live', -30, true);
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
    _activeUserId = null;
  }
}

class SqliteRiskRepository extends ChangeNotifier implements RiskRepository {
  SqliteRiskRepository(this._database, {this.seed = true});

  final GroDatabase _database;
  final bool seed;
  Database? _db;
  List<Risk> _risks = const [];

  Future<void> initializeForUser(String userId) async {
    _db = await _database.openForUser(userId, seed: seed);
    await _reload();
  }

  Database get _ready =>
      _db ?? (throw StateError('Risk database is not initialized.'));

  Future<void> _reload() async {
    _risks = (await _ready.query(
      'risks',
      orderBy: 'id ASC',
    )).map(_riskFromRow).toList();
    notifyListeners();
  }

  @override
  List<Risk> get risks => List.unmodifiable(_risks);

  @override
  List<Risk> risksOf(int projectId) =>
      _risks.where((risk) => risk.projectId == projectId).toList();

  @override
  Future<int> insertRisk(Risk risk) async {
    final id = await _ready.insert('risks', _riskToRow(risk));
    await _reload();
    return id;
  }

  @override
  Future<void> updateRisk(Risk risk) async {
    await _ready.update(
      'risks',
      _riskToRow(risk),
      where: 'id = ?',
      whereArgs: [risk.id],
    );
    await _reload();
  }

  @override
  Future<void> deleteRisk(int riskId) async {
    await _ready.delete('risks', where: 'id = ?', whereArgs: [riskId]);
    await _reload();
  }

  @override
  Future<void> deleteRisksForProject(int projectId) async {
    await _ready.delete(
      'risks',
      where: 'project_id = ?',
      whereArgs: [projectId],
    );
    await _reload();
  }
}

class SqliteMilestoneRepository extends ChangeNotifier
    implements MilestoneRepository {
  SqliteMilestoneRepository(this._database, {this.seed = true});

  final GroDatabase _database;
  final bool seed;
  Database? _db;
  List<Milestone> _milestones = const [];

  Future<void> initializeForUser(String userId) async {
    _db = await _database.openForUser(userId, seed: seed);
    await _reload();
  }

  Database get _ready =>
      _db ?? (throw StateError('Milestone database is not initialized.'));

  Future<void> _reload() async {
    _milestones = (await _ready.query(
      'milestones',
      orderBy: 'id ASC',
    )).map(_milestoneFromRow).toList();
    notifyListeners();
  }

  @override
  List<Milestone> get milestones => List.unmodifiable(_milestones);

  @override
  List<Milestone> milestonesOf(int projectId) => _milestones
      .where((milestone) => milestone.projectId == projectId)
      .toList();

  @override
  Future<int> insertMilestone(Milestone milestone) async {
    final id = await _ready.insert('milestones', _milestoneToRow(milestone));
    await _reload();
    return id;
  }

  @override
  Future<void> updateMilestone(Milestone milestone) async {
    await _ready.update(
      'milestones',
      _milestoneToRow(milestone),
      where: 'id = ?',
      whereArgs: [milestone.id],
    );
    await _reload();
  }

  @override
  Future<void> deleteMilestone(int milestoneId) async {
    await _ready.delete(
      'milestones',
      where: 'id = ?',
      whereArgs: [milestoneId],
    );
    await _reload();
  }

  @override
  Future<void> deleteMilestonesForProject(int projectId) async {
    await _ready.delete(
      'milestones',
      where: 'project_id = ?',
      whereArgs: [projectId],
    );
    await _reload();
  }
}

Map<String, Object?> _riskToRow(Risk risk) => {
  'project_id': risk.projectId,
  'title': risk.title,
  'description': risk.description,
  'severity': risk.severity.name,
  'status': risk.status.name,
};

Risk _riskFromRow(Map<String, Object?> row) => Risk(
  id: row['id']! as int,
  projectId: row['project_id']! as int,
  title: row['title']! as String,
  description: row['description']! as String,
  severity: RiskSeverity.values.byName(row['severity']! as String),
  status: RiskStatus.values.byName(row['status']! as String),
);

Map<String, Object?> _milestoneToRow(Milestone milestone) => {
  'project_id': milestone.projectId,
  'title': milestone.title,
  'target_date': milestone.targetDate.millisecondsSinceEpoch,
  'is_reached': milestone.isReached ? 1 : 0,
};

Milestone _milestoneFromRow(Map<String, Object?> row) => Milestone(
  id: row['id']! as int,
  projectId: row['project_id']! as int,
  title: row['title']! as String,
  targetDate: DateTime.fromMillisecondsSinceEpoch(row['target_date']! as int),
  isReached: (row['is_reached']! as int) == 1,
);
