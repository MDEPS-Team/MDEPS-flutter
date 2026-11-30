import 'package:mdeps_flutter/core/infrastructure/railway_api_client.dart';

class LiveSummary {
  const LiveSummary({
    required this.totalProjects,
    required this.healthyProjects,
    required this.atRiskProjects,
    required this.averageProgress,
    required this.totalTasks,
    required this.completedTasks,
    required this.pendingTasks,
    required this.totalRisks,
    required this.openRisks,
    required this.highSeverityRisks,
  });

  final int totalProjects;
  final int healthyProjects;
  final int atRiskProjects;
  final int averageProgress;
  final int totalTasks;
  final int completedTasks;
  final int pendingTasks;
  final int totalRisks;
  final int openRisks;
  final int highSeverityRisks;
}

class RailwayAnalyticsService {
  RailwayAnalyticsService(this._api);

  final RailwayApiClient _api;

  Future<LiveSummary> fetch(int userId) async {
    final response = await _api.get(
      '/analytics/live-summary',
      query: {'userId': userId},
    );
    final json = RailwayApiClient.decodeObject(response.body);
    int value(String key) =>
        json[key] is int ? json[key] as int : int.tryParse('${json[key]}') ?? 0;
    return LiveSummary(
      totalProjects: value('totalProjects'),
      healthyProjects: value('healthyProjects'),
      atRiskProjects: value('atRiskProjects'),
      averageProgress: value('averageProgress'),
      totalTasks: value('totalTasks'),
      completedTasks: value('completedTasks'),
      pendingTasks: value('pendingTasks'),
      totalRisks: value('totalRisks'),
      openRisks: value('openRisks'),
      highSeverityRisks: value('highSeverityRisks'),
    );
  }
}
