import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:mdeps_flutter/gro/domain/gro_models.dart';
import 'package:mdeps_flutter/gro/infrastructure/railway_risk_service.dart';
import 'package:mdeps_flutter/pto/domain/pto_models.dart';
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
        version: 2,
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
              ,remote_id INTEGER UNIQUE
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
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute('ALTER TABLE risks ADD COLUMN remote_id INTEGER');
            await db.execute(
              'CREATE UNIQUE INDEX IF NOT EXISTS idx_risks_remote_id ON risks(remote_id)',
            );
          }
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
  SqliteRiskRepository(
    this._database, {
    this.seed = true,
    this.remote,
    this.projectRepository,
  });

  final GroDatabase _database;
  final bool seed;
  final RailwayRiskService? remote;
  final ProjectRepository? projectRepository;
  Database? _db;
  List<Risk> _risks = const [];

  Future<void> initializeForUser(String userId) async {
    _db = await _database.openForUser(userId, seed: seed);
    await _reload();
    await syncFromRemote();
  }

  Future<void> syncFromRemote() async {
    final service = remote;
    final projects = projectRepository?.projects ?? const <Project>[];
    if (service == null || projects.isEmpty) return;
    try {
      for (final project in projects) {
        final records = await service.fetch(project.name, project.id);
        for (final item in records) {
          final existing = await _ready.query(
            'risks',
            where: 'remote_id = ?',
            whereArgs: [item.remoteId],
            limit: 1,
          );
          final row = {..._riskToRow(item.risk), 'remote_id': item.remoteId};
          if (existing.isEmpty) {
            await _ready.insert('risks', row);
          } else {
            await _ready.update(
              'risks',
              row,
              where: 'id = ?',
              whereArgs: [existing.first['id']],
            );
          }
        }
      }
      await _reload();
    } on Object {
      // Existing SQLite data is the offline fallback.
    }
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
    final segment = _projectName(risk.projectId);
    if (remote != null && segment != null) {
      try {
        final remoteId = await remote!.create(risk, segment);
        await _ready.update(
          'risks',
          {'remote_id': remoteId},
          where: 'id = ?',
          whereArgs: [id],
        );
      } on Object {
        // Keep the local risk while offline.
      }
    }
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
    final remoteId = await _remoteId(risk.id);
    final segment = _projectName(risk.projectId);
    if (remote != null && segment != null) {
      try {
        if (remoteId == null) {
          final created = await remote!.create(risk, segment);
          await _ready.update(
            'risks',
            {'remote_id': created},
            where: 'id = ?',
            whereArgs: [risk.id],
          );
        } else {
          await remote!.update(remoteId, risk, segment);
        }
      } on Object {
        // Keep the local update while offline.
      }
    }
    await _reload();
  }

  @override
  Future<void> deleteRisk(int riskId) async {
    final remoteId = await _remoteId(riskId);
    if (remoteId != null && remote != null) {
      try {
        await remote!.delete(remoteId);
      } on Object {
        // Local deletion remains usable offline.
      }
    }
    await _ready.delete('risks', where: 'id = ?', whereArgs: [riskId]);
    await _reload();
  }

  @override
  Future<void> deleteRisksForProject(int projectId) async {
    final rows = await _ready.query(
      'risks',
      columns: ['remote_id'],
      where: 'project_id = ?',
      whereArgs: [projectId],
    );
    for (final row in rows) {
      final remoteId = row['remote_id'] as int?;
      if (remoteId != null && remote != null) {
        try {
          await remote!.delete(remoteId);
        } on Object {
          // Continue removing the local project aggregate.
        }
      }
    }
    await _ready.delete(
      'risks',
      where: 'project_id = ?',
      whereArgs: [projectId],
    );
    await _reload();
  }

  String? _projectName(int projectId) => projectRepository?.projects
      .where((project) => project.id == projectId)
      .map((project) => project.name)
      .firstOrNull;

  Future<int?> _remoteId(int localId) async {
    final rows = await _ready.query(
      'risks',
      columns: ['remote_id'],
      where: 'id = ?',
      whereArgs: [localId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['remote_id'] as int?;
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
