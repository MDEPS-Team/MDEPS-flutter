import 'package:mdeps_flutter/core/infrastructure/railway_api_client.dart';
import 'package:mdeps_flutter/pto/domain/pto_models.dart';

class RemoteProjectRecord {
  const RemoteProjectRecord({required this.remoteId, required this.project});

  final int remoteId;
  final Project project;
}

class RemoteTaskRecord {
  const RemoteTaskRecord({
    required this.remoteId,
    required this.projectName,
    required this.task,
  });

  final int remoteId;
  final String projectName;
  final Task task;
}

class RailwayPtoService {
  RailwayPtoService(this._api);

  final RailwayApiClient _api;

  Future<List<RemoteProjectRecord>> fetchProjects(int userId) async {
    final response = await _api.get('/projects', query: {'userId': userId});
    return RailwayApiClient.decodeList(response.body)
        .map(_projectRecord)
        .whereType<RemoteProjectRecord>()
        .toList();
  }

  Future<RemoteProjectRecord> createProject(Project project, int userId) async {
    final response = await _api.post(
      '/projects',
      body: _projectBody(project, userId),
    );
    return _projectRecord(RailwayApiClient.decodeObject(response.body)) ??
        (throw const RailwayApiException('Project response has no id.'));
  }

  Future<void> updateProject(int remoteId, Project project, int userId) =>
      _api.put('/projects/$remoteId', body: _projectBody(project, userId));

  Future<void> deleteProject(int remoteId) =>
      _api.delete('/projects/$remoteId');

  Future<List<RemoteTaskRecord>> fetchTasks({String? project}) async {
    final query = <String, Object?>{};
    if (project != null) query['project'] = project;
    final response = await _api.get('/collaboration-tasks', query: query);
    return RailwayApiClient.decodeList(response.body)
        .map(_taskRecord)
        .whereType<RemoteTaskRecord>()
        .toList();
  }

  Future<RemoteTaskRecord> createTask(Task task, String projectName) async {
    final response = await _api.post(
      '/collaboration-tasks',
      body: _taskBody(task, projectName),
    );
    return _taskRecord(RailwayApiClient.decodeObject(response.body)) ??
        (throw const RailwayApiException('Task response has no id.'));
  }

  Future<void> updateTask(int remoteId, Task task, String projectName) =>
      _api.put(
        '/collaboration-tasks/$remoteId',
        body: _taskBody(task, projectName),
      );

  Future<void> deleteTask(int remoteId) =>
      _api.delete('/collaboration-tasks/$remoteId');
}

RemoteProjectRecord? _projectRecord(Map<String, dynamic> json) {
  final id = _int(json['id']);
  final name = _text(json['name']);
  if (id == null || name == null) return null;
  return RemoteProjectRecord(
    remoteId: id,
    project: Project(
      id: 0,
      name: name,
      description: _text(json['description']) ?? '',
      status: _projectStatus(_text(json['status'])),
    ),
  );
}

Map<String, Object?> _projectBody(Project project, int userId) => {
  'name': project.name,
  'category': 'PMO',
  'description': project.description,
  'progress': 0,
  'status': _projectStatusWire(project.status),
  'userId': userId,
  'teamMembers': const <Object>[],
  'milestones': const <Object>[],
};

RemoteTaskRecord? _taskRecord(Map<String, dynamic> json) {
  final id = _int(json['id']);
  final project = _text(json['project']);
  final title = _text(json['title']);
  if (id == null || project == null || title == null) return null;
  final status = _taskStatus(_text(json['status']), json['completed'] == true);
  return RemoteTaskRecord(
    remoteId: id,
    projectName: project,
    task: Task(
      id: 0,
      projectId: 0,
      title: title,
      description: _text(json['description']),
      assignee: _text(json['assignee']),
      isCompleted: json['completed'] == true || status == TaskStatus.done,
      status: status,
      priority: _priority(_text(json['priority'])),
      dueDate: DateTime.tryParse(_text(json['dueDate']) ?? ''),
      storyPoints: (_int(json['storyPoints']) ?? 3).clamp(1, 100),
    ),
  );
}

Map<String, Object?> _taskBody(Task task, String projectName) => {
  'boardId': task.projectId,
  'project': projectName,
  'title': task.title,
  'description': task.description ?? '',
  'assignee': task.assignee ?? '',
  'assigneeAvatar': '',
  'assigneeColor': '',
  'status': _taskStatusWire(task.effectiveStatus),
  'priority': task.priority.name.toUpperCase(),
  'priorityColor': '',
  'completed': task.isCompleted,
  'comments': 0,
  'attachments': task.evidencePhotoPath == null ? 0 : 1,
  'dueDate': task.dueDate?.toIso8601String(),
  'progress': task.isCompleted ? 100 : 0,
  'department': '',
};

ProjectStatus _projectStatus(String? value) {
  final normalized = value?.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
  return switch (normalized) {
    'inprogress' || 'active' => ProjectStatus.inProgress,
    'atrisk' => ProjectStatus.atRisk,
    'completed' || 'done' => ProjectStatus.completed,
    _ => ProjectStatus.planning,
  };
}

String _projectStatusWire(ProjectStatus value) => switch (value) {
  ProjectStatus.planning => 'Planning',
  ProjectStatus.inProgress => 'In Progress',
  ProjectStatus.atRisk => 'At Risk',
  ProjectStatus.completed => 'Completed',
};

TaskStatus _taskStatus(String? value, bool completed) {
  if (completed) return TaskStatus.done;
  final normalized = value?.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
  return switch (normalized) {
    'inprogress' || 'doing' => TaskStatus.inProgress,
    'review' => TaskStatus.review,
    'done' || 'completed' => TaskStatus.done,
    _ => TaskStatus.todo,
  };
}

String _taskStatusWire(TaskStatus value) => switch (value) {
  TaskStatus.todo => 'To Do',
  TaskStatus.inProgress => 'In Progress',
  TaskStatus.review => 'Review',
  TaskStatus.done => 'Done',
};

TaskPriority _priority(String? value) {
  final normalized = value?.toLowerCase().trim();
  return TaskPriority.values.firstWhere(
    (priority) => priority.name == normalized,
    orElse: () => TaskPriority.p2,
  );
}

String? _text(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

int? _int(Object? value) => value is int ? value : int.tryParse('$value');
