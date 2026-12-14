Map<String, Object?> _asMap(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map<Object?, Object?>) {
    return value.map((k, v) => MapEntry(k.toString(), v));
  }
  return const {};
}

List<Object?> _asList(Object? value) {
  if (value is List<Object?>) return value;
  return const [];
}

String _asString(Object? value, [String fallback = '']) {
  if (value == null) return fallback;
  return value.toString();
}

int _asInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

int? _asNullableInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double _asDouble(Object? value, [double fallback = 0.0]) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

double? _asNullableDouble(Object? value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

bool _asBool(Object? value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is String) {
    if (value == 'true') return true;
    if (value == 'false') return false;
  }
  return fallback;
}

bool? _asNullableBool(Object? value) {
  if (value == null) return null;
  if (value is bool) return value;
  if (value is String) {
    if (value == 'true') return true;
    if (value == 'false') return false;
  }
  return null;
}

class SyncProgressEvent {
  const SyncProgressEvent({
    required this.type,
    required this.running,
    required this.percent,
    required this.zh,
    required this.en,
    this.code,
    this.detail,
    this.dashboardRaw,
  });

  final String type;
  final bool running;
  final int percent;
  final String zh;
  final String en;
  final int? code;
  final String? detail;
  final Map<String, Object?>? dashboardRaw;

  factory SyncProgressEvent.fromJson(Map<String, Object?> json) {
    final dashObj = json['dashboard'];
    return SyncProgressEvent(
      type: _asString(json['type'], 'progress'),
      running: _asBool(json['running'], true),
      percent: _asInt(json['percent']),
      zh: _asString(json['zh']),
      en: _asString(json['en']),
      code: _asNullableInt(json['code']),
      detail: json['detail'] == null ? null : _asString(json['detail']),
      dashboardRaw: dashObj is Map ? _asMap(dashObj) : null,
    );
  }
}

class SessionInfo {
  const SessionInfo({
    required this.studentId,
    required this.studentName,
    required this.upstreamAlive,
    required this.activeDevices,
    this.lastKeepaliveAt,
    this.lastSyncAt,
    this.expiresAt,
  });

  final String studentId;
  final String studentName;
  final bool upstreamAlive;
  final int activeDevices;
  final double? lastKeepaliveAt;
  final double? lastSyncAt;
  final double? expiresAt;

  factory SessionInfo.fromJson(Map<String, Object?> json) {
    return SessionInfo(
      studentId: _asString(json['student_id']),
      studentName: _asString(json['student_name']),
      upstreamAlive: _asBool(json['upstream_alive']),
      activeDevices: _asInt(json['active_devices'], 1),
      lastKeepaliveAt: _asNullableDouble(json['last_keepalive_at']),
      lastSyncAt: _asNullableDouble(json['last_sync_at']),
      expiresAt: _asNullableDouble(json['expires_at']),
    );
  }
}

class StudentProfile {
  const StudentProfile({
    required this.studentId,
    required this.name,
    required this.college,
    required this.major,
    required this.direction,
    required this.adminClass,
    required this.campus,
    required this.gradeYear,
    required this.educationLevel,
  });

  final String studentId;
  final String name;
  final String college;
  final String major;
  final String direction;
  final String adminClass;
  final String campus;
  final String gradeYear;
  final String educationLevel;

  factory StudentProfile.fromJson(Map<String, Object?> json) {
    return StudentProfile(
      studentId: _asString(json['student_id']),
      name: _asString(json['name']),
      college: _asString(json['college']),
      major: _asString(json['major']),
      direction: _asString(json['direction']),
      adminClass: _asString(json['admin_class']),
      campus: _asString(json['campus']),
      gradeYear: _asString(json['grade_year']),
      educationLevel: _asString(json['education_level']),
    );
  }
}

class SemesterItem {
  const SemesterItem({
    required this.id,
    required this.label,
    required this.labelEn,
  });

  final String id;
  final String label;
  final String labelEn;

  factory SemesterItem.fromJson(Map<String, Object?> json) {
    return SemesterItem(
      id: _asString(json['id']),
      label: _asString(json['label']),
      labelEn: _asString(json['label_en']),
    );
  }
}

class CourseItem {
  const CourseItem({
    required this.courseName,
    required this.courseCode,
    required this.teacher,
    required this.room,
    required this.day,
    required this.periods,
    required this.startPeriod,
    required this.endPeriod,
    required this.timeRange,
    required this.weeks,
    required this.weeksText,
  });

  final String courseName;
  final String courseCode;
  final String teacher;
  final String room;
  final int day;
  final List<int> periods;
  final int startPeriod;
  final int endPeriod;
  final String timeRange;
  final List<int> weeks;
  final String weeksText;

  factory CourseItem.fromJson(Map<String, Object?> json) {
    return CourseItem(
      courseName: _asString(json['course_name']),
      courseCode: _asString(json['course_code']),
      teacher: _asString(json['teacher']),
      room: _asString(json['room']),
      day: _asInt(json['day']),
      periods: _asList(json['periods']).map(_asInt).toList(),
      startPeriod: _asInt(json['start_period']),
      endPeriod: _asInt(json['end_period']),
      timeRange: _asString(json['time_range']),
      weeks: _asList(json['weeks']).map(_asInt).toList(),
      weeksText: _asString(json['weeks_text']),
    );
  }
}

class TimetableData {
  const TimetableData({
    required this.semesterId,
    required this.week1Monday,
    required this.currentWeek,
    required this.totalWeeks,
    required this.courses,
  });

  final String semesterId;
  final String week1Monday;
  final int? currentWeek;
  final int totalWeeks;
  final List<CourseItem> courses;

  factory TimetableData.fromJson(Map<String, Object?> json) {
    return TimetableData(
      semesterId: _asString(json['semester_id']),
      week1Monday: _asString(json['week1_monday']),
      currentWeek: _asNullableInt(json['current_week']),
      totalWeeks: _asInt(json['total_weeks'], 18),
      courses: _asList(json['courses'])
          .map((e) => CourseItem.fromJson(_asMap(e)))
          .toList(),
    );
  }
}

class ExamItem {
  const ExamItem({
    required this.courseCode,
    required this.courseName,
    required this.examType,
    required this.date,
    required this.time,
    required this.room,
    required this.seat,
    required this.status,
    required this.daysLeft,
    required this.upcoming,
  });

  final String courseCode;
  final String courseName;
  final String examType;
  final String date;
  final String time;
  final String room;
  final String seat;
  final String status;
  final int? daysLeft;
  final bool upcoming;

  factory ExamItem.fromJson(Map<String, Object?> json) {
    return ExamItem(
      courseCode: _asString(json['course_code']),
      courseName: _asString(json['course_name']),
      examType: _asString(json['exam_type']),
      date: _asString(json['date']),
      time: _asString(json['time']),
      room: _asString(json['room']),
      seat: _asString(json['seat']),
      status: _asString(json['status']),
      daysLeft: _asNullableInt(json['days_left']),
      upcoming: _asBool(json['upcoming'], true),
    );
  }
}

class ExternalRegistration {
  const ExternalRegistration({
    required this.subject,
    required this.fee,
    required this.signupTime,
    required this.examTime,
    required this.room,
  });

  final String subject;
  final String fee;
  final String signupTime;
  final String examTime;
  final String room;

  factory ExternalRegistration.fromJson(Map<String, Object?> json) {
    return ExternalRegistration(
      subject: _asString(json['subject']),
      fee: _asString(json['fee']),
      signupTime: _asString(json['signup_time']),
      examTime: _asString(json['exam_time']),
      room: _asString(json['room']),
    );
  }
}

class CetScore {
  const CetScore({
    required this.subject,
    required this.score,
    required this.level,
    required this.semester,
  });

  final String subject;
  final String score;
  final String level;
  final String semester;

  factory CetScore.fromJson(Map<String, Object?> json) {
    return CetScore(
      subject: _asString(json['subject']),
      score: _asString(json['score']),
      level: _asString(json['level']),
      semester: _asString(json['semester']),
    );
  }
}

class ExamsData {
  const ExamsData({
    required this.items,
    required this.externalRegistrations,
    required this.cetScores,
  });

  final List<ExamItem> items;
  final List<ExternalRegistration> externalRegistrations;
  final List<CetScore> cetScores;

  factory ExamsData.fromJson(Map<String, Object?> json) {
    return ExamsData(
      items: _asList(json['items'])
          .map((e) => ExamItem.fromJson(_asMap(e)))
          .toList(),
      externalRegistrations: _asList(json['external_registrations'])
          .map((e) => ExternalRegistration.fromJson(_asMap(e)))
          .toList(),
      cetScores: _asList(json['cet_scores'])
          .map((e) => CetScore.fromJson(_asMap(e)))
          .toList(),
    );
  }
}

class GradeSummary {
  const GradeSummary({
    required this.totalCourses,
    required this.passedCourses,
    required this.totalCredits,
    this.weightedGpa,
    this.calculatedGpa,
    this.weightedAvg,
    this.arithmeticAvg,
  });

  final int totalCourses;
  final int passedCourses;
  final double totalCredits;
  final double? weightedGpa;
  final double? calculatedGpa;
  final double? weightedAvg;
  final double? arithmeticAvg;

  factory GradeSummary.fromJson(Map<String, Object?> json) {
    return GradeSummary(
      totalCourses: _asInt(json['total_courses']),
      passedCourses: _asInt(json['passed_courses']),
      totalCredits: _asDouble(json['total_credits']),
      weightedGpa: _asNullableDouble(json['weighted_gpa']),
      calculatedGpa: _asNullableDouble(json['calculated_gpa']),
      weightedAvg: _asNullableDouble(json['weighted_avg']),
      arithmeticAvg: _asNullableDouble(json['arithmetic_avg']),
    );
  }
}

class SemesterTrendItem {
  const SemesterTrendItem({
    required this.semester,
    required this.courses,
    required this.credits,
    this.gpa,
    this.avgScore,
  });

  final String semester;
  final int courses;
  final double credits;
  final double? gpa;
  final double? avgScore;

  factory SemesterTrendItem.fromJson(Map<String, Object?> json) {
    return SemesterTrendItem(
      semester: _asString(json['semester']),
      courses: _asInt(json['courses']),
      credits: _asDouble(json['credits']),
      gpa: _asNullableDouble(json['gpa']),
      avgScore: _asNullableDouble(json['avg_score']),
    );
  }
}

class GradeItem {
  const GradeItem({
    required this.gradeId,
    required this.semester,
    required this.courseCode,
    required this.courseSeq,
    required this.courseName,
    required this.category,
    required this.credits,
    required this.score,
    this.numericScore,
    this.gpa,
    required this.passed,
  });

  final String gradeId;
  final String semester;
  final String courseCode;
  final String courseSeq;
  final String courseName;
  final String category;
  final double credits;
  final String score;
  final double? numericScore;
  final double? gpa;
  final bool passed;

  factory GradeItem.fromJson(Map<String, Object?> json) {
    return GradeItem(
      gradeId: _asString(json['grade_id']),
      semester: _asString(json['semester']),
      courseCode: _asString(json['course_code']),
      courseSeq: _asString(json['course_seq']),
      courseName: _asString(json['course_name']),
      category: _asString(json['category']),
      credits: _asDouble(json['credits']),
      score: _asString(json['score']),
      numericScore: _asNullableDouble(json['numeric_score']),
      gpa: _asNullableDouble(json['gpa']),
      passed: _asBool(json['passed']),
    );
  }
}

class GradeDetailItem {
  const GradeDetailItem({
    required this.kind,
    required this.mode,
    required this.score,
    required this.passed,
    required this.status,
  });

  final String kind;
  final String mode;
  final String score;
  final String passed;
  final String status;

  factory GradeDetailItem.fromJson(Map<String, Object?> json) {
    return GradeDetailItem(
      kind: _asString(json['kind']),
      mode: _asString(json['mode']),
      score: _asString(json['score']),
      passed: _asString(json['passed']),
      status: _asString(json['status']),
    );
  }
}

class GradesData {
  const GradesData({
    required this.summary,
    required this.semesterTrend,
    required this.cetScores,
    required this.items,
  });

  final GradeSummary summary;
  final List<SemesterTrendItem> semesterTrend;
  final List<CetScore> cetScores;
  final List<GradeItem> items;

  factory GradesData.fromJson(Map<String, Object?> json) {
    return GradesData(
      summary: GradeSummary.fromJson(_asMap(json['summary'])),
      semesterTrend: _asList(json['semester_trend'])
          .map((e) => SemesterTrendItem.fromJson(_asMap(e)))
          .toList(),
      cetScores: _asList(json['cet_scores'])
          .map((e) => CetScore.fromJson(_asMap(e)))
          .toList(),
      items: _asList(json['items'])
          .map((e) => GradeItem.fromJson(_asMap(e)))
          .toList(),
    );
  }
}

class ExcludedElectiveItem {
  const ExcludedElectiveItem({
    required this.courseName,
    required this.category,
    required this.credits,
    required this.score,
    required this.semester,
  });

  final String courseName;
  final String category;
  final double credits;
  final String score;
  final String semester;

  factory ExcludedElectiveItem.fromJson(Map<String, Object?> json) {
    return ExcludedElectiveItem(
      courseName: _asString(json['course_name']),
      category: _asString(json['category']),
      credits: _asDouble(json['credits']),
      score: _asString(json['score']),
      semester: _asString(json['semester']),
    );
  }
}

class EligibilityInfo {
  const EligibilityInfo({
    this.gpa28Ok,
    required this.noFailedCompulsory,
    required this.failedCompulsoryCount,
    this.cet4Score,
    this.cet4425Ok,
    this.cet6Score,
  });

  final bool? gpa28Ok;
  final bool noFailedCompulsory;
  final int failedCompulsoryCount;
  final double? cet4Score;
  final bool? cet4425Ok;
  final double? cet6Score;

  factory EligibilityInfo.fromJson(Map<String, Object?> json) {
    return EligibilityInfo(
      gpa28Ok: _asNullableBool(json['gpa_28_ok']),
      noFailedCompulsory: _asBool(json['no_failed_compulsory'], true),
      failedCompulsoryCount: _asInt(json['failed_compulsory_count']),
      cet4Score: _asNullableDouble(json['cet4_score']),
      cet4425Ok: _asNullableBool(json['cet4_425_ok']),
      cet6Score: _asNullableDouble(json['cet6_score']),
    );
  }
}

class RankingData {
  const RankingData({
    required this.available,
    required this.reason,
    required this.cohortLabelZh,
    required this.cohortLabelEn,
    required this.coreWeightedAvg,
    required this.baoyanScore92,
    this.coreGpa,
    required this.coreCredits,
    required this.coreCoursesCount,
    required this.excludedElectives,
    required this.eligibility,
    required this.position,
    required this.recordedTotal,
    this.officialTotal,
    required this.percentileTop,
    this.officialPercentileTop,
    required this.inTop30Pct,
  });

  final bool available;
  final String reason;
  final String cohortLabelZh;
  final String cohortLabelEn;
  final double coreWeightedAvg;
  final double baoyanScore92;
  final double? coreGpa;
  final double coreCredits;
  final int coreCoursesCount;
  final List<ExcludedElectiveItem> excludedElectives;
  final EligibilityInfo eligibility;
  final int position;
  final int recordedTotal;
  final int? officialTotal;
  final double percentileTop;
  final double? officialPercentileTop;
  final bool inTop30Pct;

  factory RankingData.fromJson(Map<String, Object?> json) {
    final cohort = _asMap(json['cohort']);
    final metrics = _asMap(json['my_metrics']);
    final rank = _asMap(json['rank']);
    return RankingData(
      available: _asBool(json['available']),
      reason: _asString(json['reason']),
      cohortLabelZh: _asString(cohort['label_zh'], '—'),
      cohortLabelEn: _asString(cohort['label_en'], '—'),
      coreWeightedAvg: _asDouble(metrics['core_weighted_avg']),
      baoyanScore92: _asDouble(metrics['baoyan_score_92']),
      coreGpa: _asNullableDouble(metrics['core_gpa']),
      coreCredits: _asDouble(metrics['core_credits']),
      coreCoursesCount: _asInt(metrics['core_courses_count']),
      excludedElectives: _asList(metrics['excluded_electives'])
          .map((e) => ExcludedElectiveItem.fromJson(_asMap(e)))
          .toList(),
      eligibility: EligibilityInfo.fromJson(_asMap(metrics['eligibility'])),
      position: _asInt(rank['position']),
      recordedTotal: _asInt(rank['recorded_total']),
      officialTotal: _asNullableInt(rank['official_total']),
      percentileTop: _asDouble(rank['percentile_top']),
      officialPercentileTop: _asNullableDouble(rank['official_percentile_top']),
      inTop30Pct: _asBool(rank['in_top_30_pct']),
    );
  }
}

class ElectiveCourseRecord {
  const ElectiveCourseRecord({
    required this.courseCode,
    required this.baseCode,
    required this.courseSeq,
    required this.courseName,
    required this.semester,
    required this.credits,
    required this.score,
    required this.passed,
    required this.module,
  });

  final String courseCode;
  final String baseCode;
  final String courseSeq;
  final String courseName;
  final String semester;
  final double credits;
  final String score;
  final bool passed;
  final String module;

  factory ElectiveCourseRecord.fromJson(Map<String, Object?> json) {
    return ElectiveCourseRecord(
      courseCode: _asString(json['course_code']),
      baseCode: _asString(json['base_code']),
      courseSeq: _asString(json['course_seq']),
      courseName: _asString(json['course_name']),
      semester: _asString(json['semester']),
      credits: _asDouble(json['credits']),
      score: _asString(json['score']),
      passed: _asBool(json['passed']),
      module: _asString(json['module']),
    );
  }
}

class ElectiveAudit {
  const ElectiveAudit({
    required this.detectedTrack,
    required this.earnedTotalCredits,
    required this.naturalCredits,
    required this.humanitiesCredits,
    required this.artsCredits,
    required this.earnedCourses,
    required this.failedCourses,
    required this.duplicateCourses,
    required this.inProgressCourses,
  });

  final String detectedTrack;
  final double earnedTotalCredits;
  final double naturalCredits;
  final double humanitiesCredits;
  final double artsCredits;
  final List<ElectiveCourseRecord> earnedCourses;
  final List<ElectiveCourseRecord> failedCourses;
  final List<ElectiveCourseRecord> duplicateCourses;
  final List<ElectiveCourseRecord> inProgressCourses;

  factory ElectiveAudit.fromJson(Map<String, Object?> json) {
    return ElectiveAudit(
      detectedTrack: _asString(json['detected_track'], 'stem'),
      earnedTotalCredits: _asDouble(json['earned_total_credits']),
      naturalCredits: _asDouble(json['natural_credits']),
      humanitiesCredits: _asDouble(json['humanities_credits']),
      artsCredits: _asDouble(json['arts_credits']),
      earnedCourses: _asList(json['earned_courses'])
          .map((e) => ElectiveCourseRecord.fromJson(_asMap(e)))
          .toList(),
      failedCourses: _asList(json['failed_courses'])
          .map((e) => ElectiveCourseRecord.fromJson(_asMap(e)))
          .toList(),
      duplicateCourses: _asList(json['duplicate_courses'])
          .map((e) => ElectiveCourseRecord.fromJson(_asMap(e)))
          .toList(),
      inProgressCourses: _asList(json['in_progress_courses'])
          .map((e) => ElectiveCourseRecord.fromJson(_asMap(e)))
          .toList(),
    );
  }
}

class ElectiveCatalogItem {
  const ElectiveCatalogItem({
    required this.courseSeq,
    required this.baseCode,
    required this.courseName,
    required this.category,
    required this.teacher,
    required this.schedule,
    required this.weeks,
    required this.requirement,
  });

  final String courseSeq;
  final String baseCode;
  final String courseName;
  final String category;
  final String teacher;
  final String schedule;
  final int weeks;
  final String requirement;

  factory ElectiveCatalogItem.fromJson(Map<String, Object?> json) {
    return ElectiveCatalogItem(
      courseSeq: _asString(json['course_seq']),
      baseCode: _asString(json['base_code']),
      courseName: _asString(json['course_name']),
      category: _asString(json['category']),
      teacher: _asString(json['teacher']),
      schedule: _asString(json['schedule']),
      weeks: _asInt(json['weeks']),
      requirement: _asString(json['requirement']),
    );
  }
}

class BA24CourseRecord {
  const BA24CourseRecord({
    required this.courseCode,
    required this.courseSeq,
    required this.courseName,
    required this.semester,
    required this.credits,
    required this.score,
    required this.note,
  });

  final String courseCode;
  final String courseSeq;
  final String courseName;
  final String semester;
  final double credits;
  final String score;
  final String note;

  factory BA24CourseRecord.fromJson(Map<String, Object?> json) {
    return BA24CourseRecord(
      courseCode: _asString(json['course_code']),
      courseSeq: _asString(json['course_seq']),
      courseName: _asString(json['course_name']),
      semester: _asString(json['semester']),
      credits: _asDouble(json['credits']),
      score: _asString(json['score']),
      note: _asString(json['note']),
    );
  }
}

class BA24ModuleSummary {
  const BA24ModuleSummary({
    required this.targetCredits,
    required this.earnedCredits,
    required this.inProgressCredits,
    required this.projectedCredits,
    required this.earnedShortfall,
    required this.projectedShortfall,
    required this.earnedMissingCourses,
    required this.projectedMissingCourses,
    required this.earnedMet,
    required this.projectedMet,
    required this.oddCreditTrap,
    required this.earnedCourses,
    required this.inProgressCourses,
    required this.failedCourses,
    required this.duplicateCourses,
  });

  final double targetCredits;
  final double earnedCredits;
  final double inProgressCredits;
  final double projectedCredits;
  final double earnedShortfall;
  final double projectedShortfall;
  final int earnedMissingCourses;
  final int projectedMissingCourses;
  final bool earnedMet;
  final bool projectedMet;
  final bool oddCreditTrap;
  final List<BA24CourseRecord> earnedCourses;
  final List<BA24CourseRecord> inProgressCourses;
  final List<BA24CourseRecord> failedCourses;
  final List<BA24CourseRecord> duplicateCourses;

  factory BA24ModuleSummary.fromJson(Map<String, Object?> json) {
    return BA24ModuleSummary(
      targetCredits: _asDouble(json['target_credits']),
      earnedCredits: _asDouble(json['earned_credits']),
      inProgressCredits: _asDouble(json['in_progress_credits']),
      projectedCredits: _asDouble(json['projected_credits']),
      earnedShortfall: _asDouble(json['earned_shortfall']),
      projectedShortfall: _asDouble(json['projected_shortfall']),
      earnedMissingCourses: _asInt(json['earned_missing_courses']),
      projectedMissingCourses: _asInt(json['projected_missing_courses']),
      earnedMet: _asBool(json['earned_met']),
      projectedMet: _asBool(json['projected_met']),
      oddCreditTrap: _asBool(json['odd_credit_trap']),
      earnedCourses: _asList(json['earned_courses'])
          .map((e) => BA24CourseRecord.fromJson(_asMap(e)))
          .toList(),
      inProgressCourses: _asList(json['in_progress_courses'])
          .map((e) => BA24CourseRecord.fromJson(_asMap(e)))
          .toList(),
      failedCourses: _asList(json['failed_courses'])
          .map((e) => BA24CourseRecord.fromJson(_asMap(e)))
          .toList(),
      duplicateCourses: _asList(json['duplicate_courses'])
          .map((e) => BA24CourseRecord.fromJson(_asMap(e)))
          .toList(),
    );
  }
}

class BA24PracticeItem {
  const BA24PracticeItem({
    required this.name,
    required this.credits,
    required this.recognized,
  });

  final String name;
  final double credits;
  final bool recognized;

  factory BA24PracticeItem.fromJson(Map<String, Object?> json) {
    return BA24PracticeItem(
      name: _asString(json['name']),
      credits: _asDouble(json['credits']),
      recognized: _asBool(json['recognized']),
    );
  }
}

class BA24KnownOffering {
  const BA24KnownOffering({
    required this.module,
    required this.courseName,
    required this.credits,
    required this.status,
  });

  final String module;
  final String courseName;
  final double credits;
  final String status;

  factory BA24KnownOffering.fromJson(Map<String, Object?> json) {
    return BA24KnownOffering(
      module: _asString(json['module']),
      courseName: _asString(json['course_name']),
      credits: _asDouble(json['credits']),
      status: _asString(json['status'], 'unselected'),
    );
  }
}

class BA24Audit {
  const BA24Audit({
    required this.eligible,
    required this.majorElective,
    required this.personalized,
    required this.practiceItems,
    required this.excludedItems,
    required this.knownOfferings,
    required this.hasInProgressSync,
  });

  final bool eligible;
  final BA24ModuleSummary majorElective;
  final BA24ModuleSummary personalized;
  final List<BA24PracticeItem> practiceItems;
  final List<BA24CourseRecord> excludedItems;
  final List<BA24KnownOffering> knownOfferings;
  final bool hasInProgressSync;

  factory BA24Audit.fromJson(Map<String, Object?> json) {
    return BA24Audit(
      eligible: _asBool(json['eligible']),
      majorElective: BA24ModuleSummary.fromJson(_asMap(json['major_elective'])),
      personalized: BA24ModuleSummary.fromJson(_asMap(json['personalized'])),
      practiceItems: _asList(json['practice_items'])
          .map((e) => BA24PracticeItem.fromJson(_asMap(e)))
          .toList(),
      excludedItems: _asList(json['excluded_items'])
          .map((e) => BA24CourseRecord.fromJson(_asMap(e)))
          .toList(),
      knownOfferings: _asList(json['known_offerings'])
          .map((e) => BA24KnownOffering.fromJson(_asMap(e)))
          .toList(),
      hasInProgressSync: _asBool(json['has_in_progress_sync']),
    );
  }
}

class PromoAnnouncement {
  const PromoAnnouncement({
    required this.enabled,
    required this.id,
    required this.badgeZh,
    required this.badgeEn,
    required this.titleZh,
    required this.titleEn,
    required this.bodyZh,
    required this.bodyEn,
    required this.imageUrl,
    required this.ctaLabelZh,
    required this.ctaLabelEn,
    required this.ctaUrl,
    required this.dismissLabelZh,
    required this.dismissLabelEn,
    required this.showOnLogin,
    required this.showOnce,
  });

  final bool enabled;
  final String id;
  final String badgeZh;
  final String badgeEn;
  final String titleZh;
  final String titleEn;
  final String bodyZh;
  final String bodyEn;
  final String imageUrl;
  final String ctaLabelZh;
  final String ctaLabelEn;
  final String ctaUrl;
  final String dismissLabelZh;
  final String dismissLabelEn;
  final bool showOnLogin;
  final bool showOnce;

  bool get isRenderable =>
      enabled && (titleZh.trim().isNotEmpty || bodyZh.trim().isNotEmpty);

  factory PromoAnnouncement.fromJson(Map<String, Object?> json) {
    return PromoAnnouncement(
      enabled: _asBool(json['enabled']),
      id: _asString(json['id']),
      badgeZh: _asString(json['badge_zh']),
      badgeEn: _asString(json['badge_en']),
      titleZh: _asString(json['title_zh']),
      titleEn: _asString(json['title_en']),
      bodyZh: _asString(json['body_zh']),
      bodyEn: _asString(json['body_en']),
      imageUrl: _asString(json['image_url']),
      ctaLabelZh: _asString(json['cta_label_zh']),
      ctaLabelEn: _asString(json['cta_label_en']),
      ctaUrl: _asString(json['cta_url']),
      dismissLabelZh: _asString(json['dismiss_label_zh']),
      dismissLabelEn: _asString(json['dismiss_label_en']),
      showOnLogin: _asBool(json['show_on_login']),
      showOnce: _asBool(json['show_once'], true),
    );
  }
}

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.latestVersion,
    required this.latestBuild,
    required this.minSupportedBuild,
    required this.forceUpdate,
    required this.downloadUrl,
    required this.fallbackUrl,
    required this.changelogZh,
    required this.changelogEn,
    required this.publishedAt,
    required this.sha256,
  });

  final String latestVersion;
  final int latestBuild;
  final int minSupportedBuild;
  final bool forceUpdate;
  final String downloadUrl;
  final String fallbackUrl;
  final String changelogZh;
  final String changelogEn;
  final String publishedAt;
  final String sha256;

  bool get isValid => latestBuild > 0 || latestVersion.trim().isNotEmpty;

  String get versionKey {
    final ver = latestVersion.trim();
    if (latestBuild > 0) {
      return ver.isNotEmpty ? '$ver+$latestBuild' : '+$latestBuild';
    }
    return ver;
  }

  String get displayVersion {
    final ver = latestVersion.trim();
    if (ver.isEmpty) return 'Build $latestBuild';
    return ver.startsWith('v') || ver.startsWith('V') ? ver : 'v$ver';
  }

  bool hasUpdateFor({
    required int currentBuild,
    required String currentVersion,
  }) {
    if (latestBuild > 0) {
      return latestBuild > currentBuild;
    }
    if (latestVersion.trim().isNotEmpty) {
      return compareSemver(latestVersion, currentVersion) > 0;
    }
    return false;
  }

  bool isForceRequiredFor({
    required int currentBuild,
    required String currentVersion,
  }) {
    if (!hasUpdateFor(
      currentBuild: currentBuild,
      currentVersion: currentVersion,
    )) {
      return false;
    }
    return forceUpdate ||
        (minSupportedBuild > 0 && currentBuild < minSupportedBuild);
  }

  static int compareSemver(String rawA, String rawB) {
    List<int> parse(String raw) {
      var cleaned = raw.trim();
      if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
        cleaned = cleaned.substring(1);
      }
      final core = cleaned.split(RegExp(r'[-+]')).first;
      return core.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    }

    final a = parse(rawA);
    final b = parse(rawB);
    final len = a.length > b.length ? a.length : b.length;
    for (var i = 0; i < len; i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (av != bv) return av.compareTo(bv);
    }
    return 0;
  }

  factory AppUpdateInfo.fromJson(Map<String, Object?> json) {
    final verRaw = _asString(json['latest_version']);
    final fallbackVer = _asString(json['version']);
    final build = _asInt(
      json['latest_build'] ?? json['build_number'] ?? json['version_code'],
    );
    final dl = _asString(json['download_url']);
    final apkDl = _asString(json['apk_url']);
    final fb = _asString(json['fallback_url']);
    final relFb = _asString(json['releases_url']);
    final zh = _asString(json['changelog_zh']);
    final notesZh = _asString(json['notes_zh']);
    final commonNotes = _asString(json['changelog']);
    final en = _asString(json['changelog_en']);
    final notesEn = _asString(json['notes_en']);

    return AppUpdateInfo(
      latestVersion: verRaw.isNotEmpty ? verRaw : fallbackVer,
      latestBuild: build,
      minSupportedBuild: _asInt(json['min_supported_build']),
      forceUpdate: _asBool(json['force'] ?? json['force_update']),
      downloadUrl: dl.isNotEmpty ? dl : apkDl,
      fallbackUrl: fb.isNotEmpty ? fb : relFb,
      changelogZh: zh.isNotEmpty
          ? zh
          : (notesZh.isNotEmpty ? notesZh : commonNotes),
      changelogEn: en.isNotEmpty ? en : notesEn,
      publishedAt: _asString(json['published_at']),
      sha256: _asString(json['sha256']),
    );
  }
}

class AcademicAlertItem {
  const AcademicAlertItem({
    required this.code,
    required this.severity,
    required this.category,
    required this.titleZh,
    required this.titleEn,
    required this.summaryZh,
    required this.summaryEn,
    required this.ruleRefZh,
    required this.ruleRefEn,
  });

  final String code;
  final String severity; // 'critical' | 'urgent'
  final String category; // 'redline' | 'todo'
  final String titleZh;
  final String titleEn;
  final String summaryZh;
  final String summaryEn;
  final String ruleRefZh;
  final String ruleRefEn;

  String title(String lang) =>
      lang == 'en' && titleEn.isNotEmpty ? titleEn : titleZh;

  String summary(String lang) =>
      lang == 'en' && summaryEn.isNotEmpty ? summaryEn : summaryZh;

  String ruleRef(String lang) =>
      lang == 'en' && ruleRefEn.isNotEmpty ? ruleRefEn : ruleRefZh;

  factory AcademicAlertItem.fromJson(Map<String, Object?> json) {
    return AcademicAlertItem(
      code: _asString(json['code']),
      severity: _asString(json['severity'], 'urgent'),
      category: _asString(json['category'], 'todo'),
      titleZh: _asString(json['title_zh']),
      titleEn: _asString(json['title_en']),
      summaryZh: _asString(json['summary_zh']),
      summaryEn: _asString(json['summary_en']),
      ruleRefZh: _asString(json['rule_ref_zh']),
      ruleRefEn: _asString(json['rule_ref_en']),
    );
  }
}

class YearCreditRisk {
  const YearCreditRisk({
    required this.schoolYear,
    required this.attemptedCredits,
    required this.earnedCredits,
    required this.failedCredits,
    required this.failedRatio,
    required this.failedPercent,
    required this.earnedPercent,
    required this.failedCourseCount,
    required this.totalCourseCount,
    required this.level,
    required this.isCurrentYear,
    required this.isLatestGradedYear,
    required this.allClearedLater,
    required this.activeRisk,
  });

  final String schoolYear;
  final double attemptedCredits;
  final double earnedCredits;
  final double failedCredits;
  final double failedRatio;
  final double failedPercent;
  final double earnedPercent;
  final int failedCourseCount;
  final int totalCourseCount;
  final String level; // 'none' | 'warning_1_3' | 'demotion_1_2'
  final bool isCurrentYear;
  final bool isLatestGradedYear;
  final bool allClearedLater;
  final bool activeRisk;

  factory YearCreditRisk.fromJson(Map<String, Object?> json) {
    return YearCreditRisk(
      schoolYear: _asString(json['school_year']),
      attemptedCredits: _asDouble(json['attempted_credits']),
      earnedCredits: _asDouble(json['earned_credits']),
      failedCredits: _asDouble(json['failed_credits']),
      failedRatio: _asDouble(json['failed_ratio']),
      failedPercent: _asDouble(json['failed_percent']),
      earnedPercent: _asDouble(json['earned_percent']),
      failedCourseCount: _asInt(json['failed_course_count']),
      totalCourseCount: _asInt(json['total_course_count']),
      level: _asString(json['level'], 'none'),
      isCurrentYear: _asBool(json['is_current_year']),
      isLatestGradedYear: _asBool(json['is_latest_graded_year']),
      allClearedLater: _asBool(json['all_cleared_later']),
      activeRisk: _asBool(json['active_risk']),
    );
  }
}

class DegreeGpaCheck {
  const DegreeGpaCheck({
    this.currentGpa,
    required this.gpaSource,
    required this.gpaCredits,
    required this.threshold,
    required this.belowThreshold,
    this.safetyMargin,
    required this.isForeignLangMajor,
    this.cet4Score,
    required this.cet4Passed,
    required this.cet4Exempt,
    required this.redlineTriggered,
    required this.recoveryNextCredits,
    this.recoveryNeededGpa,
    required this.recoveryNeedsRetake,
  });

  final double? currentGpa;
  final String gpaSource;
  final double gpaCredits;
  final double threshold;
  final bool belowThreshold;
  final double? safetyMargin;
  final bool isForeignLangMajor;
  final double? cet4Score;
  final bool cet4Passed;
  final bool cet4Exempt;
  final bool redlineTriggered;
  final double recoveryNextCredits;
  final double? recoveryNeededGpa;
  final bool recoveryNeedsRetake;

  factory DegreeGpaCheck.fromJson(Map<String, Object?> json) {
    return DegreeGpaCheck(
      currentGpa: _asNullableDouble(json['current_gpa']),
      gpaSource: _asString(json['gpa_source'], 'none'),
      gpaCredits: _asDouble(json['gpa_credits']),
      threshold: _asDouble(json['threshold'], 2.0),
      belowThreshold: _asBool(json['below_threshold']),
      safetyMargin: _asNullableDouble(json['safety_margin']),
      isForeignLangMajor: _asBool(json['is_foreign_lang_major']),
      cet4Score: _asNullableDouble(json['cet4_score']),
      cet4Passed: _asBool(json['cet4_passed']),
      cet4Exempt: _asBool(json['cet4_exempt']),
      redlineTriggered: _asBool(json['redline_triggered']),
      recoveryNextCredits: _asDouble(json['recovery_next_credits']),
      recoveryNeededGpa: _asNullableDouble(json['recovery_needed_gpa']),
      recoveryNeedsRetake: _asBool(json['recovery_needs_retake']),
    );
  }
}

class UnclearedFailedCourse {
  const UnclearedFailedCourse({
    required this.courseCode,
    required this.baseCode,
    required this.courseName,
    required this.category,
    required this.credits,
    required this.latestSemester,
    required this.latestScore,
    required this.failCount,
    required this.isCompulsory,
    required this.retakePolicy,
  });

  final String courseCode;
  final String baseCode;
  final String courseName;
  final String category;
  final double credits;
  final String latestSemester;
  final String latestScore;
  final int failCount;
  final bool isCompulsory;
  final String retakePolicy;

  factory UnclearedFailedCourse.fromJson(Map<String, Object?> json) {
    return UnclearedFailedCourse(
      courseCode: _asString(json['course_code']),
      baseCode: _asString(json['base_code']),
      courseName: _asString(json['course_name']),
      category: _asString(json['category']),
      credits: _asDouble(json['credits']),
      latestSemester: _asString(json['latest_semester']),
      latestScore: _asString(json['latest_score']),
      failCount: _asInt(json['fail_count']),
      isCompulsory: _asBool(json['is_compulsory']),
      retakePolicy: _asString(json['retake_policy'], 'retake_or_reselect'),
    );
  }
}

class AcademicWarningReport {
  const AcademicWarningReport({
    required this.status,
    required this.hasAlert,
    required this.redlineCount,
    required this.todoCount,
    required this.gradedCourseCount,
    required this.alerts,
    required this.yearlyRisks,
    required this.degreeGpa,
    required this.upcomingMakeups,
    required this.unclearedFailures,
    required this.unclearedCount,
    required this.unclearedCredits,
    required this.unclearedCompulsoryCount,
    required this.unclearedCompulsoryCredits,
    required this.clearedHistoryCount,
    required this.retakeLimitPerTerm,
    required this.retakeLimitExceeded,
    required this.fingerprint,
  });

  final String status; // 'insufficient_data' | 'ok' | 'urgent' | 'critical'
  final bool hasAlert;
  final int redlineCount;
  final int todoCount;
  final int gradedCourseCount;
  final List<AcademicAlertItem> alerts;
  final List<YearCreditRisk> yearlyRisks;
  final DegreeGpaCheck degreeGpa;
  final List<ExamItem> upcomingMakeups;
  final List<UnclearedFailedCourse> unclearedFailures;
  final int unclearedCount;
  final double unclearedCredits;
  final int unclearedCompulsoryCount;
  final double unclearedCompulsoryCredits;
  final int clearedHistoryCount;
  final int retakeLimitPerTerm;
  final bool retakeLimitExceeded;
  final String fingerprint;

  bool get isDisplayable => status.isNotEmpty && status != 'insufficient_data';

  factory AcademicWarningReport.fromJson(Map<String, Object?> json) {
    return AcademicWarningReport(
      status: _asString(json['status'], 'insufficient_data'),
      hasAlert: _asBool(json['has_alert']),
      redlineCount: _asInt(json['redline_count']),
      todoCount: _asInt(json['todo_count']),
      gradedCourseCount: _asInt(json['graded_course_count']),
      alerts: _asList(json['alerts'])
          .map((e) => AcademicAlertItem.fromJson(_asMap(e)))
          .toList(),
      yearlyRisks: _asList(json['yearly_risks'])
          .map((e) => YearCreditRisk.fromJson(_asMap(e)))
          .toList(),
      degreeGpa: DegreeGpaCheck.fromJson(_asMap(json['degree_gpa'])),
      upcomingMakeups: _asList(json['upcoming_makeups'])
          .map((e) => ExamItem.fromJson(_asMap(e)))
          .toList(),
      unclearedFailures: _asList(json['uncleared_failures'])
          .map((e) => UnclearedFailedCourse.fromJson(_asMap(e)))
          .toList(),
      unclearedCount: _asInt(json['uncleared_count']),
      unclearedCredits: _asDouble(json['uncleared_credits']),
      unclearedCompulsoryCount: _asInt(json['uncleared_compulsory_count']),
      unclearedCompulsoryCredits: _asDouble(
        json['uncleared_compulsory_credits'],
      ),
      clearedHistoryCount: _asInt(json['cleared_history_count']),
      retakeLimitPerTerm: _asInt(json['retake_limit_per_term'], 4),
      retakeLimitExceeded: _asBool(json['retake_limit_exceeded']),
      fingerprint: _asString(json['fingerprint']),
    );
  }
}

class DashboardData {
  const DashboardData({
    required this.rawJson,
    this.portalToken,
    required this.session,
    required this.profile,
    required this.semesters,
    required this.currentSemesterId,
    required this.timetable,
    required this.timetablesBySem,
    required this.exams,
    required this.grades,
    required this.ranking,
    required this.electiveAudit,
    required this.electiveCatalog,
    this.ba24Audit,
    this.academicWarning,
    this.announcement,
    this.appUpdate,
  });

  final Map<String, Object?> rawJson;
  final String? portalToken;
  final SessionInfo session;
  final StudentProfile profile;
  final List<SemesterItem> semesters;
  final String currentSemesterId;
  final TimetableData timetable;
  final Map<String, TimetableData> timetablesBySem;
  final ExamsData exams;
  final GradesData grades;
  final RankingData ranking;
  final ElectiveAudit electiveAudit;
  final List<ElectiveCatalogItem> electiveCatalog;
  final BA24Audit? ba24Audit;
  final AcademicWarningReport? academicWarning;
  final PromoAnnouncement? announcement;
  final AppUpdateInfo? appUpdate;

  factory DashboardData.fromJson(Map<String, Object?> json) {
    final ttBySemRaw = _asMap(json['timetables_by_sem']);
    final ttBySem = <String, TimetableData>{};
    for (final entry in ttBySemRaw.entries) {
      ttBySem[entry.key] = TimetableData.fromJson(_asMap(entry.value));
    }

    final ba24Raw = json['ba24_audit'];
    final ba24 = ba24Raw is Map ? BA24Audit.fromJson(_asMap(ba24Raw)) : null;

    final warnRaw = json['academic_warning'];
    final warn = warnRaw is Map
        ? AcademicWarningReport.fromJson(_asMap(warnRaw))
        : null;

    final annRaw = json['announcement'];
    final annParsed = annRaw is Map
        ? PromoAnnouncement.fromJson(_asMap(annRaw))
        : null;
    final ann = (annParsed != null && annParsed.isRenderable)
        ? annParsed
        : null;

    final updRaw = json['app_update'];
    final updParsed = updRaw is Map
        ? AppUpdateInfo.fromJson(_asMap(updRaw))
        : null;
    final upd = (updParsed != null && updParsed.isValid) ? updParsed : null;

    return DashboardData(
      rawJson: json,
      portalToken: json['portal_token'] == null
          ? null
          : _asString(json['portal_token']),
      session: SessionInfo.fromJson(_asMap(json['session'])),
      profile: StudentProfile.fromJson(_asMap(json['profile'])),
      semesters: _asList(json['semesters'])
          .map((e) => SemesterItem.fromJson(_asMap(e)))
          .toList(),
      currentSemesterId: _asString(json['current_semester_id']),
      timetable: TimetableData.fromJson(_asMap(json['timetable'])),
      timetablesBySem: ttBySem,
      exams: ExamsData.fromJson(_asMap(json['exams'])),
      grades: GradesData.fromJson(_asMap(json['grades'])),
      ranking: RankingData.fromJson(_asMap(json['ranking'])),
      electiveAudit: ElectiveAudit.fromJson(_asMap(json['elective_audit'])),
      electiveCatalog: _asList(json['elective_catalog'])
          .map((e) => ElectiveCatalogItem.fromJson(_asMap(e)))
          .toList(),
      ba24Audit: ba24,
      academicWarning: warn,
      announcement: ann,
      appUpdate: upd,
    );
  }
}
