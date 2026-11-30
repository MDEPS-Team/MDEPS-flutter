import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:mdeps_flutter/core/app_settings.dart';
import 'package:mdeps_flutter/core/application/derived_controller.dart';
import 'package:mdeps_flutter/gro/application/gro_controllers.dart';
import 'package:mdeps_flutter/gro/domain/gro_models.dart';
import 'package:mdeps_flutter/iam/domain/iam_models.dart';
import 'package:mdeps_flutter/pm/domain/profile_models.dart';
import 'package:mdeps_flutter/pm/infrastructure/railway_profile_service.dart';
import 'package:mdeps_flutter/pto/domain/pto_models.dart';

@immutable
class ProfilePortfolioMetrics {
  const ProfilePortfolioMetrics({
    this.projectCount = 0,
    this.projectsOnTrack = 0,
    this.slaAdherencePercent = 0,
    this.slaDeltaPercent = 0,
    this.teamMemberCount = 0,
    this.podCount = 1,
  });

  final int projectCount;
  final int projectsOnTrack;
  final double slaAdherencePercent;
  final double slaDeltaPercent;
  final int teamMemberCount;
  final int podCount;
}

@immutable
class ProfileState {
  const ProfileState({
    required this.user,
    required this.metrics,
    required this.auditRecordCount,
    required this.passwordDaysAgo,
    required this.sessionActive,
  });

  final User? user;
  final ProfilePortfolioMetrics metrics;
  final int auditRecordCount;
  final int passwordDaysAgo;
  final bool sessionActive;
}

/// Profile management (mirrors `ProfileViewModel`): portfolio-derived KPIs plus
/// editable operational preferences that are saved explicitly.
class ProfileController extends DerivedController<ProfileState> {
  ProfileController({
    required this.authRepository,
    required this.profileRepository,
    required this.projectRepository,
    required this.riskRepository,
    required this.milestoneRepository,
    required this.governancePreferences,
    required this.appSettings,
    this.remoteProfileService,
    this.remoteSettingsService,
  }) : _operational = profileRepository.operationalPrefs,
       super([
         authRepository,
         profileRepository,
         projectRepository,
         riskRepository,
         milestoneRepository,
         governancePreferences,
       ]);

  final AuthRepository authRepository;
  final ProfileRepository profileRepository;
  final ProjectRepository projectRepository;
  final RiskRepository riskRepository;
  final MilestoneRepository milestoneRepository;
  final GovernancePreferencesStore governancePreferences;
  final AppSettings appSettings;
  final RailwayProfileService? remoteProfileService;
  final RailwayUserSettingsService? remoteSettingsService;

  /// Local edits of the preferences (persisted on [saveProfile]).
  ProfileOperationalPrefs _operational;
  String _draftEmail = '';
  bool isSaving = false;

  ProfileOperationalPrefs get operational => _operational;

  String get draftEmail => _draftEmail.trim().isEmpty
      ? (authRepository.currentUser?.email ?? '')
      : _draftEmail;

  @override
  ProfileState build() {
    final projects = projectRepository.projects;
    final tasks = projectRepository.tasks;
    final risks = riskRepository.risks;
    final milestones = milestoneRepository.milestones;
    final days = DateTime.now()
        .difference(profileRepository.operationalPrefs.passwordLastUpdatedAt)
        .inDays;
    return ProfileState(
      user: authRepository.currentUser,
      metrics: _metrics(
        projects,
        tasks,
        risks,
        milestones,
        governancePreferences.policies,
      ),
      auditRecordCount:
          projects.length + tasks.length + risks.length + milestones.length,
      passwordDaysAgo: days < 0 ? 0 : days,
      sessionActive: authRepository.token != null,
    );
  }

  ProfilePortfolioMetrics _metrics(
    List<Project> projects,
    List<Task> tasks,
    List<Risk> risks,
    List<Milestone> milestones,
    GovernancePolicies policies,
  ) {
    final highRiskIds = risks
        .where((r) => r.isActive && r.isHighOrCritical)
        .map((r) => r.projectId)
        .toSet();
    final onTrack = projects
        .where(
          (p) =>
              p.status == ProjectStatus.inProgress &&
              !highRiskIds.contains(p.id),
        )
        .length;
    final atRisk = projects
        .where((p) => p.status == ProjectStatus.atRisk)
        .length;
    final items = mapPortfolio(projects, tasks);
    final globalProgress = items.isEmpty
        ? 0.0
        : items.map((i) => i.progress).reduce((a, b) => a + b) / items.length;
    final now = DateTime.now();
    final criticalRisks = risks
        .where((r) => r.isActive && r.isHighOrCritical)
        .length;
    final overdueGates = policies.gateReviewsEnabled
        ? milestones
              .where((m) => !m.isReached && m.targetDate.isBefore(now))
              .length
        : 0;
    var compliance = 72 + globalProgress * 28;
    compliance -= criticalRisks * 2.2;
    compliance -= atRisk * 3.5;
    compliance -= overdueGates * 4;
    compliance += policies.soc2Enabled ? 6 : -10;
    if (policies.budgetGuardrailsEnabled && atRisk == 0) {
      compliance += 2;
    }
    final clamped = compliance.clamp(88.0, 100.0);
    final sla = (clamped + globalProgress * 0.15).clamp(90.0, 99.9);
    int count(ProjectStatus s) => projects.where((p) => p.status == s).length;
    final team =
        (count(ProjectStatus.inProgress) * 8 +
                count(ProjectStatus.planning) * 6 +
                atRisk * 4 +
                count(ProjectStatus.completed) * 2)
            .clamp(4, 128);
    return ProfilePortfolioMetrics(
      projectCount: projects.length,
      projectsOnTrack: onTrack,
      slaAdherencePercent: sla,
      slaDeltaPercent: sla - 98.2,
      teamMemberCount: team,
      podCount: (projects.length ~/ 4).clamp(1, 8),
    );
  }

  Future<void> loadRemote() async {
    _operational = profileRepository.operationalPrefs;
    notifyListeners();
    final user = authRepository.currentUser;
    if (user == null) return;
    try {
      final remoteUser = await remoteProfileService?.fetchProfile(user);
      if (remoteUser != null) await authRepository.saveUserProfile(remoteUser);
    } on Object {
      // The persisted identity remains the offline source of truth.
    }
    final userId = int.tryParse(user.id);
    if (userId == null) return;
    try {
      final remote = await remoteSettingsService?.fetch(userId);
      if (remote != null) {
        _operational = remote.prefs;
        await profileRepository.saveOperationalPrefs(_operational);
        appSettings.setLocale(Locale(remote.language));
        notifyListeners();
      }
    } on Object {
      // SharedPreferences remains available when Railway cannot be reached.
    }
  }

  void setTimezone(String key) {
    _edit(_operational.copyWith(timezoneKey: key));
    unawaited(_persistAndSync());
  }

  void setMethodology(ProfileMethodology m) {
    _edit(_operational.copyWith(methodology: m));
    unawaited(_persistAndSync());
  }

  void setDigest(ProfileDigestFrequency d) {
    _edit(_operational.copyWith(digest: d));
    unawaited(_persistAndSync());
  }

  /// The theme applies (and persists) immediately, like in the Compose app.
  Future<void> setDarkStudio(bool enabled) async {
    _edit(_operational.copyWith(darkStudioTheme: enabled));
    await _persistAndSync();
  }

  void setLanguage(String language) {
    appSettings.setLocale(Locale(language));
    unawaited(_persistAndSync());
  }

  void setDraftEmail(String email) {
    _draftEmail = email;
    notifyListeners();
  }

  Future<void> saveProfile() async {
    isSaving = true;
    notifyListeners();
    try {
      await _persistAndSync();
      final email = _draftEmail.trim();
      if (email.isNotEmpty && email != authRepository.currentUser?.email) {
        await authRepository.updateUserEmail(email);
      }
      final user = authRepository.currentUser;
      if (user != null && remoteProfileService != null) {
        try {
          final updated = await remoteProfileService!.updateProfile(user);
          await authRepository.saveUserProfile(updated);
        } on Object {
          // Local edits stay persisted and can be retried on the next load.
        }
      }
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<void> saveAvatar(String reference) =>
      authRepository.saveProfileAvatar(reference);

  String vantageTenantId() {
    final digits = (authRepository.currentUser?.id ?? '').replaceAll(
      RegExp(r'\D'),
      '',
    );
    final tail = digits.length > 4
        ? digits.substring(digits.length - 4)
        : digits;
    return '#VNT-${tail.isEmpty ? '9482' : tail}';
  }

  void _edit(ProfileOperationalPrefs prefs) {
    _operational = prefs;
    notifyListeners();
  }

  Future<void> _persistAndSync() async {
    await profileRepository.saveOperationalPrefs(_operational);
    final userId = int.tryParse(authRepository.currentUser?.id ?? '');
    if (userId == null || remoteSettingsService == null) return;
    try {
      await remoteSettingsService!.update(
        userId: userId,
        prefs: _operational,
        language: appSettings.locale.languageCode,
      );
    } on Object {
      // The locally persisted setting is the offline fallback.
    }
  }
}
