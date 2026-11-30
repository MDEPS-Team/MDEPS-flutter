import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:mdeps_flutter/ass/application/analytics_controller.dart';
import 'package:mdeps_flutter/ass/infrastructure/railway_analytics_service.dart';
import 'package:mdeps_flutter/core/app_settings.dart';
import 'package:mdeps_flutter/core/infrastructure/railway_api_client.dart';
import 'package:mdeps_flutter/gro/application/gro_controllers.dart';
import 'package:mdeps_flutter/gro/data/in_memory_gro_repositories.dart';
import 'package:mdeps_flutter/gro/domain/public_holiday.dart';
import 'package:mdeps_flutter/gro/infrastructure/public_holiday_external_service.dart';
import 'package:mdeps_flutter/gro/infrastructure/railway_risk_service.dart';
import 'package:mdeps_flutter/iam/application/iam_controllers.dart';
import 'package:mdeps_flutter/iam/data/in_memory_auth_repository.dart';
import 'package:mdeps_flutter/iam/data/local_auth_biometric_authenticator.dart';
import 'package:mdeps_flutter/pm/application/profile_controller.dart';
import 'package:mdeps_flutter/pm/data/in_memory_profile_repository.dart';
import 'package:mdeps_flutter/pm/infrastructure/railway_profile_service.dart';
import 'package:mdeps_flutter/pto/application/pto_controllers.dart';
import 'package:mdeps_flutter/pto/data/in_memory_project_repository.dart';
import 'package:mdeps_flutter/pto/infrastructure/railway_pto_service.dart';

/// Composition root: owns repositories and long-lived controllers of every
/// bounded context and exposes them to the widget tree.
class AppServices {
  AppServices({
    bool seedDemoData = true,
    bool localDatabaseInMemory = false,
    RemoteAuthRepository? authRepository,
    PublicHolidayCatalog? publicHolidayCatalog,
  }) {
    railwayApi = RailwayApiClient();
    this.authRepository =
        authRepository ?? RemoteAuthRepository(apiClient: railwayApi);
    this.publicHolidayCatalog =
        publicHolidayCatalog ?? PublicHolidayExternalService();
    final ptoRemote = RailwayPtoService(railwayApi);
    final riskRemote = RailwayRiskService(railwayApi);
    ptoDatabase = PtoDatabase(inMemory: localDatabaseInMemory);
    groDatabase = GroDatabase(inMemory: localDatabaseInMemory);
    projectRepository = SqliteProjectRepository(
      ptoDatabase,
      seed: seedDemoData,
      remote: ptoRemote,
    );
    riskRepository = SqliteRiskRepository(
      groDatabase,
      seed: seedDemoData,
      remote: riskRemote,
      projectRepository: projectRepository,
    );
    milestoneRepository = SqliteMilestoneRepository(
      groDatabase,
      seed: seedDemoData,
    );
    iam = IamController(this.authRepository, LocalAuthBiometricAuthenticator());
    pto = PtoController(
      projectRepository: projectRepository,
      riskRepository: riskRepository,
      milestoneRepository: milestoneRepository,
    );
    kanban = KanbanController(projectRepository);
    gro = GroController(
      riskRepository: riskRepository,
      milestoneRepository: milestoneRepository,
      projectRepository: projectRepository,
      publicHolidayCatalog: this.publicHolidayCatalog,
    );
    governanceHub = GovernanceHubController(
      preferences: governancePreferences,
      projectRepository: projectRepository,
      riskRepository: riskRepository,
      milestoneRepository: milestoneRepository,
    );
    analytics = AnalyticsController(
      projectRepository: projectRepository,
      riskRepository: riskRepository,
      milestoneRepository: milestoneRepository,
      remoteService: RailwayAnalyticsService(railwayApi),
    );
    profile = ProfileController(
      authRepository: this.authRepository,
      profileRepository: profileRepository,
      projectRepository: projectRepository,
      riskRepository: riskRepository,
      milestoneRepository: milestoneRepository,
      governancePreferences: governancePreferences,
      appSettings: settings,
      remoteProfileService: RailwayProfileService(railwayApi),
      remoteSettingsService: RailwayUserSettingsService(railwayApi),
    );
    // "Dark Studio" lives in PM preferences but themes the whole app.
    profileRepository.addListener(_syncTheme);
  }

  void _syncTheme() => settings.setDarkStudio(
    profileRepository.operationalPrefs.darkStudioTheme,
  );

  final settings = AppSettings();

  // IAM
  late final RailwayApiClient railwayApi;
  late final RemoteAuthRepository authRepository;
  late final IamController iam;

  // PTO
  late final PtoDatabase ptoDatabase;
  late final SqliteProjectRepository projectRepository;
  late final PtoController pto;
  late final KanbanController kanban;

  // GRO
  late final GroDatabase groDatabase;
  late final PublicHolidayCatalog publicHolidayCatalog;
  late final SqliteRiskRepository riskRepository;
  late final SqliteMilestoneRepository milestoneRepository;
  final governancePreferences = GovernancePreferencesStore();
  late final GroController gro;
  late final GovernanceHubController governanceHub;

  // ASS
  late final AnalyticsController analytics;

  // PM
  final profileRepository = InMemoryProfileRepository();
  late final ProfileController profile;
  String? _activeLocalUserId;
  Future<void>? _localDataActivation;

  Future<void> activateLocalDataForCurrentUser() async {
    final user = authRepository.currentUser;
    if (user == null) return;
    if (_activeLocalUserId == user.id && _localDataActivation != null) {
      return _localDataActivation;
    }
    _activeLocalUserId = user.id;
    _localDataActivation = _activateLocalData(user.id, user.name);
    return _localDataActivation;
  }

  Future<void> _activateLocalData(String userId, String userName) async {
    await settings.initialize();
    await profileRepository.initialize();
    await projectRepository.initializeForUser(userId, userName);
    await riskRepository.initializeForUser(userId);
    await milestoneRepository.initializeForUser(userId);
    await profile.loadRemote();
    final numericUserId = int.tryParse(userId);
    if (numericUserId != null) {
      await analytics.loadLiveSummary(numericUserId);
    }
  }

  void dispose() {
    profileRepository.removeListener(_syncTheme);
    profile.dispose();
    profileRepository.dispose();
    analytics.dispose();
    governanceHub.dispose();
    gro.dispose();
    kanban.dispose();
    pto.dispose();
    iam.dispose();
    governancePreferences.dispose();
    milestoneRepository.dispose();
    riskRepository.dispose();
    projectRepository.dispose();
    unawaited(ptoDatabase.close());
    unawaited(groDatabase.close());
    if (publicHolidayCatalog is PublicHolidayExternalService) {
      (publicHolidayCatalog as PublicHolidayExternalService).dispose();
    }
    authRepository.dispose();
    railwayApi.dispose();
    settings.dispose();
  }
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in context');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => services != oldWidget.services;
}
