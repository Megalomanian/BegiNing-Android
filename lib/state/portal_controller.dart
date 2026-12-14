import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../core/config.dart';
import '../core/i18n.dart';
import '../models/portal_models.dart';
import '../services/api_client.dart';
import '../services/study_abroad.dart';
import '../services/token_store.dart';

enum AuthBootState { loading, loggedOut, authenticated }

enum UpdateCheckStatus { updateAvailable, upToDate, unsupported, error }

class AppUpdateCheckResult {
  const AppUpdateCheckResult({
    required this.status,
    this.update,
    this.errorMessage,
  });

  final UpdateCheckStatus status;
  final AppUpdateInfo? update;
  final String? errorMessage;
}

class PortalController extends ChangeNotifier {
  PortalController({
    PortalStorage? storage,
    PortalApiClient? apiClient,
    String? appVersion,
    int? appBuildNumber,
  }) : _storage = storage ?? PortalStorage(),
       _api = apiClient ?? PortalApiClient(baseUrl: AppConfig.defaultServerUrl),
       currentAppVersion = appVersion ?? AppConfig.appVersion,
       currentAppBuild = appBuildNumber ?? AppConfig.appBuildNumber;

  final PortalStorage _storage;
  final PortalApiClient _api;
  final String currentAppVersion;
  final int currentAppBuild;

  AuthBootState bootState = AuthBootState.loading;
  String serverUrl = AppConfig.defaultServerUrl;
  String lang = 'zh';
  String themePref = 'system';
  String lastStudentId = '';

  String? _portalAuth;
  DashboardData? dashboard;
  PromoAnnouncement? pendingAutoAnnouncement;
  AppUpdateInfo? availableUpdate;
  AppUpdateInfo? pendingAutoUpdate;
  bool checkingUpdate = false;

  // Login & CAPTCHA state
  String challengeId = '';
  Uint8List? captchaBytes;
  bool loadingCaptcha = false;
  bool fastAttachAvailable = false;
  bool forceManualCaptcha = false;
  int _precheckSeq = 0;

  // Sync progress state
  bool syncing = false;
  bool syncDoneBanner = false;
  int syncPercent = 0;
  String syncMessage = '';
  Timer? _syncDoneTimer;

  // Navigation & View state
  int tabIndex = 0;
  String selectedSemester = '';
  int selectedWeek = 1;
  int selectedDay = DateTime.now().weekday;
  bool dayViewMode = false;

  String gradeSubtab = 'official'; // official | baoyan | abroad | electives
  String gradeSemFilter = 'all';
  String gradeQuery = '';
  StudyAbroadOptions abroadOpts = const StudyAbroadOptions();
  String electiveTrackOverride = '';
  int electiveTargetMemo = 0;
  String catalogFilter = 'auto';
  String catalogQuery = '';

  String t(String key, [Map<String, Object?> vars = const {}]) =>
      AppI18n.tr(lang, key, vars);

  ThemeMode get themeMode {
    if (themePref == 'dark') return ThemeMode.dark;
    if (themePref == 'light') return ThemeMode.light;
    return ThemeMode.system;
  }

  bool get isBA24Eligible {
    final d = dashboard;
    if (d == null) return false;
    if (d.ba24Audit != null && d.ba24Audit!.eligible) return true;
    final yr = d.profile.gradeYear;
    final maj = d.profile.major.replaceAll(RegExp(r'\s+'), '');
    if (yr.contains('2024') && maj == '工商管理') return true;
    final cls = d.profile.adminClass.replaceAll(RegExp(r'\s+'), '');
    return (yr.isEmpty || yr.contains('2024')) &&
        (maj.isEmpty || maj == '工商管理') &&
        cls.contains('工商管理') &&
        (cls.startsWith('24') || cls.contains('2024'));
  }

  Future<void> init() async {
    serverUrl = await _storage.readServerUrl();
    _api.updateBaseUrl(serverUrl);
    lang = await _storage.readLang();
    themePref = await _storage.readThemePref();
    lastStudentId = await _storage.readLastStudentId();
    _portalAuth = await _storage.readPortalAuth();

    final cached = await _storage.readCachedDashboard();
    if (cached != null && _portalAuth != null && _portalAuth!.isNotEmpty) {
      await _applyDashboard(
        DashboardData.fromJson(cached),
        persistCache: false,
      );
      bootState = AuthBootState.authenticated;
      notifyListeners();
    }

    if (_portalAuth == null || _portalAuth!.isEmpty) {
      bootState = AuthBootState.loggedOut;
      notifyListeners();
      unawaited(prepareLogin(lastStudentId));
      unawaited(checkForUpdates(manual: false));
      return;
    }

    try {
      final fresh = await _api.fetchDashboard(_portalAuth!);
      await _applyDashboard(fresh, persistCache: true);
      bootState = AuthBootState.authenticated;
      notifyListeners();
      if (fresh.appUpdate == null) {
        unawaited(checkForUpdates(manual: false));
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _clearAuthOnly();
        bootState = AuthBootState.loggedOut;
        notifyListeners();
        unawaited(prepareLogin(lastStudentId));
      } else if (dashboard == null) {
        bootState = AuthBootState.loggedOut;
        notifyListeners();
        unawaited(prepareLogin(lastStudentId));
      }
    } on Object {
      if (dashboard == null) {
        bootState = AuthBootState.loggedOut;
        notifyListeners();
        unawaited(prepareLogin(lastStudentId));
      }
    }
  }

  Future<void> _applyDashboard(
    DashboardData data, {
    required bool persistCache,
  }) async {
    if (data.portalToken != null && data.portalToken!.isNotEmpty) {
      _portalAuth = data.portalToken;
      await _storage.writePortalAuth(data.portalToken!);
    }
    var adjusted = data;
    if (selectedSemester.isNotEmpty &&
        data.timetablesBySem.containsKey(selectedSemester)) {
      adjusted = DashboardData(
        rawJson: data.rawJson,
        portalToken: data.portalToken,
        session: data.session,
        profile: data.profile,
        semesters: data.semesters,
        currentSemesterId: data.currentSemesterId,
        timetable: data.timetablesBySem[selectedSemester]!,
        timetablesBySem: data.timetablesBySem,
        exams: data.exams,
        grades: data.grades,
        ranking: data.ranking,
        electiveAudit: data.electiveAudit,
        electiveCatalog: data.electiveCatalog,
        ba24Audit: data.ba24Audit,
        academicWarning: data.academicWarning,
        announcement: data.announcement,
        appUpdate: data.appUpdate,
      );
    }
    dashboard = adjusted;

    if (persistCache) {
      await _storage.writeCachedDashboard(data.rawJson);
      final ann = adjusted.announcement;
      if (ann != null && ann.isRenderable) {
        final alreadySeen =
            ann.showOnce &&
            ann.id.isNotEmpty &&
            await _storage.hasSeenPromo(ann.id);
        pendingAutoAnnouncement = alreadySeen ? null : ann;
      } else {
        pendingAutoAnnouncement = null;
      }
      if (adjusted.appUpdate != null) {
        await _evaluateUpdateCandidate(
          adjusted.appUpdate!,
          allowAutoPopup: true,
        );
      }
    }
    if (selectedSemester.isEmpty) {
      selectedSemester = adjusted.currentSemesterId.isNotEmpty
          ? adjusted.currentSemesterId
          : (adjusted.semesters.isNotEmpty ? adjusted.semesters.first.id : '');
    }
    if (adjusted.timetable.currentWeek != null &&
        adjusted.timetable.currentWeek! > 0) {
      selectedWeek = adjusted.timetable.currentWeek!;
    }
    final sid = adjusted.session.studentId;
    if (sid.isNotEmpty) {
      electiveTrackOverride = await _storage.readElectiveTrack(sid);
      electiveTargetMemo = await _storage.readElectiveMemo(sid);
    }
  }

  Future<void> _clearAuthOnly() async {
    _portalAuth = null;
    dashboard = null;
    await _storage.deletePortalAuth();
    await _storage.clearCachedDashboard();
  }

  Future<void> prepareLogin(String studentId) async {
    await checkFastAttach(studentId, ensureCaptchaFallback: true);
  }

  Future<void> checkFastAttach(
    String rawSid, {
    bool ensureCaptchaFallback = false,
  }) async {
    final sid = rawSid.trim();
    final seq = ++_precheckSeq;
    if (sid.length < 5) {
      fastAttachAvailable = false;
      notifyListeners();
      if (ensureCaptchaFallback || captchaBytes == null) {
        await refreshCaptcha();
      }
      return;
    }
    try {
      final canAttach = await _api.precheckFastAttach(sid);
      if (seq != _precheckSeq) return;
      fastAttachAvailable = canAttach;
    } on Object {
      if (seq != _precheckSeq) return;
      fastAttachAvailable = false;
    }
    notifyListeners();
    if ((!fastAttachAvailable || forceManualCaptcha) &&
        (ensureCaptchaFallback || captchaBytes == null)) {
      await refreshCaptcha();
    }
  }

  void enableManualCaptcha() {
    forceManualCaptcha = true;
    notifyListeners();
    unawaited(refreshCaptcha());
  }

  Future<void> refreshCaptcha() async {
    loadingCaptcha = true;
    notifyListeners();
    try {
      final cap = await _api.fetchCaptcha();
      challengeId = cap.challengeId;
      captchaBytes = cap.imageBytes;
    } finally {
      loadingCaptcha = false;
      notifyListeners();
    }
  }

  Future<void> signIn({
    required String studentId,
    required String password,
    required String captcha,
  }) async {
    final usingFast = fastAttachAvailable && !forceManualCaptcha;
    syncing = true;
    syncPercent = 8;
    syncMessage = t('sync.verifying');
    notifyListeners();

    try {
      final loginRes = await _api.login(
        challengeId: usingFast ? '' : challengeId,
        username: studentId,
        password: password,
        captcha: usingFast ? '' : captcha,
        existingAuth: _portalAuth,
      );
      _portalAuth = loginRes.portalAuth;
      await _storage.writePortalAuth(loginRes.portalAuth);
      await _storage.writeLastStudentId(loginRes.studentId);
      lastStudentId = loginRes.studentId;
      forceManualCaptcha = false;
      selectedSemester = '';
      tabIndex = 0;

      if (loginRes.attachedShared) {
        syncPercent = 70;
        syncMessage = t('sync.loadingSnap');
        notifyListeners();
        final dash = await _api.fetchDashboard(_portalAuth!);
        await _applyDashboard(dash, persistCache: true);
        if (dash.semesters.isEmpty) {
          await _runSyncInternal(force: true);
        }
      } else {
        syncPercent = 16;
        syncMessage = t('sync.verified');
        notifyListeners();
        await _runSyncInternal(force: true);
      }

      bootState = AuthBootState.authenticated;
    } finally {
      syncing = false;
      syncPercent = 0;
      syncMessage = '';
      notifyListeners();
    }
  }

  Future<void> reconnectUpstream({
    required String password,
    required String captcha,
  }) async {
    final sid = dashboard?.session.studentId ?? lastStudentId;
    syncing = true;
    syncPercent = 10;
    syncMessage = t('sync.verifying');
    notifyListeners();

    try {
      final res = await _api.login(
        challengeId: challengeId,
        username: sid,
        password: password,
        captcha: captcha,
        existingAuth: _portalAuth,
      );
      _portalAuth = res.portalAuth;
      await _storage.writePortalAuth(res.portalAuth);
      syncPercent = 18;
      syncMessage = t('sync.verified');
      notifyListeners();
      await _runSyncInternal(force: true);
    } finally {
      syncing = false;
      syncPercent = 0;
      syncMessage = '';
      notifyListeners();
    }
  }

  Future<void> triggerSync({bool force = true}) async {
    if (_portalAuth == null || _portalAuth!.isEmpty) return;
    _syncDoneTimer?.cancel();
    syncDoneBanner = false;
    syncing = true;
    syncPercent = 6;
    syncMessage = t('sync.starting');
    notifyListeners();

    var succeeded = false;
    try {
      await _runSyncInternal(force: force);
      succeeded = true;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _clearAuthOnly();
        bootState = AuthBootState.loggedOut;
      }
      rethrow;
    } finally {
      syncing = false;
      if (succeeded) {
        syncDoneBanner = true;
        syncPercent = 100;
        syncMessage = '✓ ${t('sync.done')}';
        _syncDoneTimer = Timer(const Duration(milliseconds: 900), () {
          syncDoneBanner = false;
          syncPercent = 0;
          syncMessage = '';
          notifyListeners();
        });
      } else {
        syncDoneBanner = false;
        syncPercent = 0;
        syncMessage = '';
      }
      notifyListeners();
    }
  }

  Future<void> _runSyncInternal({required bool force}) async {
    final auth = _portalAuth;
    if (auth == null || auth.isEmpty) return;
    DashboardData? finalDash;

    try {
      await for (final evt in _api.syncStream(portalAuth: auth, force: force)) {
        if (evt.type == 'progress') {
          if (evt.percent > syncPercent) syncPercent = evt.percent;
          syncMessage = lang == 'en'
              ? (evt.en.isNotEmpty ? evt.en : evt.zh)
              : (evt.zh.isNotEmpty ? evt.zh : evt.en);
          notifyListeners();
        } else if (evt.type == 'done' && evt.dashboardRaw != null) {
          finalDash = DashboardData.fromJson(evt.dashboardRaw!);
        }
      }
    } on ApiException {
      rethrow;
    } on Object {
      finalDash = await _api.syncFallback(auth, force: force);
    }

    final dash = finalDash ?? await _api.fetchDashboard(auth);
    await _applyDashboard(dash, persistCache: true);
  }

  Future<void> selectSemester(String semesterId) async {
    final d = dashboard;
    if (d == null || semesterId.isEmpty) return;
    selectedSemester = semesterId;
    if (d.timetablesBySem.containsKey(semesterId)) {
      final tt = d.timetablesBySem[semesterId]!;
      dashboard = DashboardData(
        rawJson: d.rawJson,
        portalToken: d.portalToken,
        session: d.session,
        profile: d.profile,
        semesters: d.semesters,
        currentSemesterId: d.currentSemesterId,
        timetable: tt,
        timetablesBySem: d.timetablesBySem,
        exams: d.exams,
        grades: d.grades,
        ranking: d.ranking,
        electiveAudit: d.electiveAudit,
        electiveCatalog: d.electiveCatalog,
        ba24Audit: d.ba24Audit,
        academicWarning: d.academicWarning,
        announcement: d.announcement,
        appUpdate: d.appUpdate,
      );
      selectedWeek = tt.currentWeek ?? 1;
      notifyListeners();
      return;
    }

    final auth = _portalAuth;
    if (auth == null || auth.isEmpty) return;
    syncing = true;
    syncPercent = 35;
    syncMessage = t('sync.fetchingSem');
    notifyListeners();

    try {
      final tt = await _api.fetchSemesterTimetable(
        portalAuth: auth,
        semesterId: semesterId,
      );
      final updatedMap = Map<String, TimetableData>.from(d.timetablesBySem)
        ..[semesterId] = tt;
      dashboard = DashboardData(
        rawJson: d.rawJson,
        portalToken: d.portalToken,
        session: d.session,
        profile: d.profile,
        semesters: d.semesters,
        currentSemesterId: d.currentSemesterId,
        timetable: tt,
        timetablesBySem: updatedMap,
        exams: d.exams,
        grades: d.grades,
        ranking: d.ranking,
        electiveAudit: d.electiveAudit,
        electiveCatalog: d.electiveCatalog,
        ba24Audit: d.ba24Audit,
        academicWarning: d.academicWarning,
        announcement: d.announcement,
        appUpdate: d.appUpdate,
      );
      selectedWeek = tt.currentWeek ?? 1;
    } finally {
      syncing = false;
      syncPercent = 0;
      syncMessage = '';
      notifyListeners();
    }
  }

  Future<List<GradeDetailItem>> loadGradeDetail(String gradeId) {
    final auth = _portalAuth;
    if (auth == null || auth.isEmpty) {
      return Future.error(
        const ApiException(message: 'UNAUTHORIZED', statusCode: 401),
      );
    }
    return _api.fetchGradeDetail(portalAuth: auth, gradeId: gradeId);
  }

  Future<void> signOut() async {
    final auth = _portalAuth;
    if (auth != null && auth.isNotEmpty) {
      await _api.logout(auth);
    }
    await _clearAuthOnly();
    tabIndex = 0;
    gradeSubtab = 'official';
    forceManualCaptcha = false;
    bootState = AuthBootState.loggedOut;
    notifyListeners();
    await prepareLogin(lastStudentId);
  }

  Future<void> toggleLang() async {
    lang = lang == 'zh' ? 'en' : 'zh';
    await _storage.writeLang(lang);
    notifyListeners();
  }

  Future<void> cycleTheme() async {
    const order = ['system', 'light', 'dark'];
    final nextIdx = (order.indexOf(themePref) + 1) % order.length;
    themePref = order[nextIdx];
    await _storage.writeThemePref(themePref);
    notifyListeners();
  }

  Future<void> setThemePref(String pref) async {
    themePref = pref;
    await _storage.writeThemePref(pref);
    notifyListeners();
  }

  Future<void> updateServerUrl(String url) async {
    final normalized = AppConfig.normalizeServerUrl(url);
    serverUrl = normalized;
    _api.updateBaseUrl(normalized);
    availableUpdate = null;
    pendingAutoUpdate = null;
    await _storage.writeServerUrl(normalized);
    notifyListeners();
  }

  Future<bool> testServerHealth(String url) async {
    final testClient = PortalApiClient(baseUrl: url);
    try {
      return await testClient.checkHealth();
    } finally {
      testClient.dispose();
    }
  }

  void setTab(int idx) {
    tabIndex = idx;
    notifyListeners();
  }

  void openGradesSubtab(String subtab) {
    gradeSubtab = subtab;
    tabIndex = 3;
    notifyListeners();
  }

  void setWeek(int week) {
    final total = dashboard?.timetable.totalWeeks ?? 18;
    final clamped = week.clamp(0, total);
    if (clamped == selectedWeek) return;
    selectedWeek = clamped;
    notifyListeners();
  }

  void setDayView(bool isDay) {
    dayViewMode = isDay;
    notifyListeners();
  }

  void setSelectedDay(int day) {
    selectedDay = day.clamp(1, 7);
    notifyListeners();
  }

  void setGradeSemFilter(String sem) {
    gradeSemFilter = sem;
    notifyListeners();
  }

  void setGradeQuery(String q) {
    gradeQuery = q;
    notifyListeners();
  }

  void toggleAbroadOption({
    bool? bestAttempt,
    bool? excludeGeneral,
    bool? excludePublic,
    bool? lastTwoYears,
  }) {
    abroadOpts = abroadOpts.copyWith(
      bestAttempt: bestAttempt,
      excludeGeneral: excludeGeneral,
      excludePublic: excludePublic,
      lastTwoYears: lastTwoYears,
    );
    notifyListeners();
  }

  Future<void> setElectiveTrack(String track) async {
    electiveTrackOverride = track;
    final sid = dashboard?.session.studentId ?? '';
    await _storage.writeElectiveTrack(sid, track);
    notifyListeners();
  }

  Future<void> setElectiveMemo(int memo) async {
    electiveTargetMemo = memo;
    final sid = dashboard?.session.studentId ?? '';
    await _storage.writeElectiveMemo(sid, memo);
    notifyListeners();
  }

  void setCatalogFilter(String filter) {
    catalogFilter = filter;
    notifyListeners();
  }

  void setCatalogQuery(String query) {
    catalogQuery = query;
    notifyListeners();
  }

  Future<void> acknowledgePromo(PromoAnnouncement ann) async {
    pendingAutoAnnouncement = null;
    if (ann.showOnce && ann.id.isNotEmpty) {
      await _storage.markPromoSeen(ann.id);
    }
    notifyListeners();
  }

  Future<void> _evaluateUpdateCandidate(
    AppUpdateInfo info, {
    required bool allowAutoPopup,
  }) async {
    final hasUpdate = info.hasUpdateFor(
      currentBuild: currentAppBuild,
      currentVersion: currentAppVersion,
    );
    if (!hasUpdate) {
      availableUpdate = null;
      pendingAutoUpdate = null;
      return;
    }
    availableUpdate = info;
    if (!allowAutoPopup) return;

    final forced = info.isForceRequiredFor(
      currentBuild: currentAppBuild,
      currentVersion: currentAppVersion,
    );
    if (forced) {
      pendingAutoUpdate = info;
      return;
    }
    final ignored = await _storage.readIgnoredUpdateVersion();
    if (ignored != info.versionKey) {
      pendingAutoUpdate = info;
    }
  }

  Future<AppUpdateCheckResult> checkForUpdates({bool manual = true}) async {
    if (checkingUpdate) {
      final current = availableUpdate;
      return current != null
          ? AppUpdateCheckResult(
              status: UpdateCheckStatus.updateAvailable,
              update: current,
            )
          : const AppUpdateCheckResult(status: UpdateCheckStatus.upToDate);
    }
    checkingUpdate = true;
    notifyListeners();

    try {
      final fetched = await _api.fetchAppUpdate(
        currentVersion: currentAppVersion,
        currentBuild: currentAppBuild,
      );
      final candidate = fetched ?? dashboard?.appUpdate;
      if (candidate == null) {
        return const AppUpdateCheckResult(
          status: UpdateCheckStatus.unsupported,
        );
      }
      await _evaluateUpdateCandidate(candidate, allowAutoPopup: !manual);
      if (availableUpdate != null) {
        return AppUpdateCheckResult(
          status: UpdateCheckStatus.updateAvailable,
          update: availableUpdate,
        );
      }
      return const AppUpdateCheckResult(status: UpdateCheckStatus.upToDate);
    } on ApiException catch (e) {
      return AppUpdateCheckResult(
        status: UpdateCheckStatus.error,
        errorMessage: e.message,
      );
    } on Object catch (e) {
      return AppUpdateCheckResult(
        status: UpdateCheckStatus.error,
        errorMessage: e.toString(),
      );
    } finally {
      checkingUpdate = false;
      notifyListeners();
    }
  }

  void dismissPendingUpdate() {
    if (pendingAutoUpdate == null) return;
    pendingAutoUpdate = null;
    notifyListeners();
  }

  Future<void> ignoreUpdateVersion(AppUpdateInfo info) async {
    pendingAutoUpdate = null;
    if (info.versionKey.isNotEmpty) {
      await _storage.writeIgnoredUpdateVersion(info.versionKey);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _syncDoneTimer?.cancel();
    _api.dispose();
    super.dispose();
  }
}
