import 'package:mdeps_flutter/core/infrastructure/railway_api_client.dart';
import 'package:mdeps_flutter/gro/domain/gro_models.dart';

class RemoteRiskRecord {
  const RemoteRiskRecord({required this.remoteId, required this.risk});

  final int remoteId;
  final Risk risk;
}

class RailwayRiskService {
  RailwayRiskService(this._api);

  final RailwayApiClient _api;

  Future<List<RemoteRiskRecord>> fetch(String segment, int projectId) async {
    final response = await _api.get('/risks', query: {'segment': segment});
    return RailwayApiClient.decodeList(response.body)
        .map((json) => _record(json, projectId))
        .whereType<RemoteRiskRecord>()
        .toList();
  }

  Future<int> create(Risk risk, String segment) async {
    final response = await _api.post(
      '/risks',
      body: _createBody(risk, segment),
    );
    final id = _int(RailwayApiClient.decodeObject(response.body)['id']);
    if (id == null) throw const RailwayApiException('Risk response has no id.');
    return id;
  }

  Future<void> update(int remoteId, Risk risk, String segment) =>
      _api.put('/risks/$remoteId', body: _updateBody(risk, segment));

  Future<void> delete(int remoteId) => _api.delete('/risks/$remoteId');
}

RemoteRiskRecord? _record(Map<String, dynamic> json, int projectId) {
  final id = _int(json['id']);
  final description = _text(json['description']);
  if (id == null || description == null) return null;
  return RemoteRiskRecord(
    remoteId: id,
    risk: Risk(
      id: 0,
      projectId: projectId,
      title: _text(json['riskId']) ?? description,
      description: description,
      severity: _severity(_text(json['severity'])),
      status: _status(_text(json['status'])),
    ),
  );
}

Map<String, Object?> _createBody(Risk risk, String segment) => {
  'riskId': risk.title,
  ..._updateBody(risk, segment),
  'likelihood': 'Medium',
  'impact': _severityWire(risk.severity),
  'auditTrail': '',
  'auditDate': DateTime.now().toIso8601String(),
  'flaggedBy': '',
  'daysOpen': 0,
};

Map<String, Object?> _updateBody(Risk risk, String segment) => {
  'description': risk.description,
  'severity': _severityWire(risk.severity),
  'likelihood': 'Medium',
  'impact': _severityWire(risk.severity),
  'status': 'Open',
  'hasActionPlan': risk.status == RiskStatus.mitigating,
  'segment': segment,
  'controlLog': '',
};

RiskSeverity _severity(String? value) => switch (value?.toLowerCase()) {
  'critical' => RiskSeverity.critical,
  'high' => RiskSeverity.high,
  'medium' || 'moderate' => RiskSeverity.medium,
  _ => RiskSeverity.low,
};

String _severityWire(RiskSeverity value) => switch (value) {
  RiskSeverity.low => 'Low',
  RiskSeverity.medium => 'Medium',
  RiskSeverity.high => 'High',
  RiskSeverity.critical => 'Critical',
};

RiskStatus _status(String? value) => switch (value?.toLowerCase()) {
  'resolved' || 'closed' => RiskStatus.resolved,
  'mitigating' || 'in progress' => RiskStatus.mitigating,
  _ => RiskStatus.identified,
};

String? _text(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

int? _int(Object? value) => value is int ? value : int.tryParse('$value');
