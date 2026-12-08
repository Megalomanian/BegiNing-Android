import 'dart:math' as math;

import '../models/portal_models.dart';

class StudyAbroadOptions {
  const StudyAbroadOptions({
    this.bestAttempt = true,
    this.excludeGeneral = false,
    this.excludePublic = false,
    this.lastTwoYears = false,
  });

  final bool bestAttempt;
  final bool excludeGeneral;
  final bool excludePublic;
  final bool lastTwoYears;

  StudyAbroadOptions copyWith({
    bool? bestAttempt,
    bool? excludeGeneral,
    bool? excludePublic,
    bool? lastTwoYears,
  }) {
    return StudyAbroadOptions(
      bestAttempt: bestAttempt ?? this.bestAttempt,
      excludeGeneral: excludeGeneral ?? this.excludeGeneral,
      excludePublic: excludePublic ?? this.excludePublic,
      lastTwoYears: lastTwoYears ?? this.lastTwoYears,
    );
  }
}

class AbroadScaleChoice {
  const AbroadScaleChoice({
    required this.key,
    required this.value,
    required this.labelZh,
    required this.labelEn,
  });

  final String key;
  final double value;
  final String labelZh;
  final String labelEn;
}

class StudyAbroadResult {
  const StudyAbroadResult({
    required this.items,
    required this.count,
    required this.totalCredits,
    this.weightedAvg,
    this.arithAvg,
    this.wes4,
    this.improved4,
    this.pku4,
    this.std4,
    this.nxu4,
    this.best4,
    this.best100,
  });

  final List<GradeItem> items;
  final int count;
  final double totalCredits;
  final double? weightedAvg;
  final double? arithAvg;
  final double? wes4;
  final double? improved4;
  final double? pku4;
  final double? std4;
  final double? nxu4;
  final AbroadScaleChoice? best4;
  final AbroadScaleChoice? best100;
}

class StudyAbroadEngine {
  StudyAbroadEngine._();

  static final RegExp _reGenCat = RegExp(r'通识教育选修|公共选修|公选|通选|任意选修|任选');
  static final RegExp _reGenCode = RegExp(r'^88[123]\d{4}(\d{3})?$');
  static final RegExp _rePubCat = RegExp(r'体育|军事|思政');
  static final RegExp _rePubName = RegExp(
    r'体育|太极|篮球|足球|排球|网球|羽毛球|乒乓|武术|健美|游泳|军事|军训|马克思主义|毛泽东|习近平|思想道德|近现代史纲要|形势与政策|心理健康|职业生涯|就业指导|劳动教育|国家安全',
  );
  static final RegExp _reAcademicYear = RegExp(r'^(\d{4}-\d{4})');

  static bool isGenElective(GradeItem item) {
    if (_reGenCat.hasMatch(item.category)) return true;
    final code = item.courseCode.trim();
    final seq = item.courseSeq.trim();
    return _reGenCode.hasMatch(code) || _reGenCode.hasMatch(seq);
  }

  static bool isPublicNonMajor(GradeItem item) {
    if (_rePubCat.hasMatch(item.category)) return true;
    return _rePubName.hasMatch(item.courseName);
  }

  static double wesPoints(double score) {
    if (score >= 85) return 4.0;
    if (score >= 75) return 3.0;
    if (score >= 60) return 2.0;
    return 0.0;
  }

  static double improvedPoints(double score) {
    if (score >= 85) return 4.0;
    if (score >= 70) return 3.0;
    if (score >= 60) return 2.0;
    return 0.0;
  }

  static double pkuPoints(double score) {
    if (score < 60) return 0.0;
    final raw = 4.0 - (3.0 * math.pow(100.0 - score, 2)) / 1600.0;
    return raw.clamp(0.0, 4.0);
  }

  static double standardPoints(double score) {
    if (score >= 90) return 4.0;
    if (score >= 80) return 3.0;
    if (score >= 70) return 2.0;
    if (score >= 60) return 1.0;
    return 0.0;
  }

  static StudyAbroadResult compute(
    List<GradeItem> allItems,
    double? officialGpa,
    StudyAbroadOptions opts,
  ) {
    var filtered = allItems
        .where((i) => i.numericScore != null && i.credits > 0)
        .toList();

    if (opts.excludeGeneral) {
      filtered = filtered.where((i) => !isGenElective(i)).toList();
    }
    if (opts.excludePublic) {
      filtered = filtered.where((i) => !isPublicNonMajor(i)).toList();
    }
    if (opts.lastTwoYears) {
      final years =
          filtered
              .map((i) => _reAcademicYear.firstMatch(i.semester)?.group(1))
              .whereType<String>()
              .toSet()
              .toList()
            ..sort();
      if (years.length >= 3) {
        final keep = years.sublist(years.length - 2).toSet();
        filtered = filtered.where((i) {
          final m = _reAcademicYear.firstMatch(i.semester)?.group(1);
          return m != null && keep.contains(m);
        }).toList();
      } else {
        final sems =
            filtered
                .map((i) => i.semester)
                .where((s) => s.isNotEmpty)
                .toSet()
                .toList()
              ..sort();
        if (sems.length >= 3) {
          final keepCount = (sems.length / 2).ceil();
          final keepS = sems.sublist(sems.length - keepCount).toSet();
          filtered = filtered.where((i) => keepS.contains(i.semester)).toList();
        }
      }
    }

    if (opts.bestAttempt) {
      final bestByCode = <String, GradeItem>{};
      final noCode = <GradeItem>[];
      for (final it in filtered) {
        final code = it.courseCode.trim();
        if (code.isEmpty) {
          noCode.add(it);
          continue;
        }
        final prev = bestByCode[code];
        if (prev == null || (it.numericScore ?? 0) > (prev.numericScore ?? 0)) {
          bestByCode[code] = it;
        }
      }
      filtered = [...bestByCode.values, ...noCode];
    }

    var wNum = 0.0;
    var wDen = 0.0;
    var aSum = 0.0;
    var wesNum = 0.0;
    var impNum = 0.0;
    var pkuNum = 0.0;
    var stdNum = 0.0;
    var nxuNum = 0.0;
    var nxuDen = 0.0;

    for (final it in filtered) {
      final s = it.numericScore ?? 0.0;
      final c = it.credits;
      wNum += s * c;
      wDen += c;
      aSum += s;
      wesNum += wesPoints(s) * c;
      impNum += improvedPoints(s) * c;
      pkuNum += pkuPoints(s) * c;
      stdNum += standardPoints(s) * c;
      if (it.gpa != null) {
        nxuNum += it.gpa! * c;
        nxuDen += c;
      }
    }

    final count = filtered.length;
    final weightedAvg = wDen > 0 ? wNum / wDen : null;
    final arithAvg = count > 0 ? aSum / count : null;
    final wes4 = wDen > 0 ? wesNum / wDen : null;
    final improved4 = wDen > 0 ? impNum / wDen : null;
    final pku4 = wDen > 0 ? pkuNum / wDen : null;
    final std4 = wDen > 0 ? stdNum / wDen : null;
    final nxu4 = nxuDen > 0 ? nxuNum / nxuDen : officialGpa;

    final fourScales = <AbroadScaleChoice>[
      if (wes4 != null)
        AbroadScaleChoice(
          key: 'wes',
          value: wes4,
          labelZh: 'WES 4.0',
          labelEn: 'WES 4.0',
        ),
      if (improved4 != null)
        AbroadScaleChoice(
          key: 'improved',
          value: improved4,
          labelZh: '改进 4.0',
          labelEn: 'Improved 4.0',
        ),
      if (pku4 != null)
        AbroadScaleChoice(
          key: 'pku',
          value: pku4,
          labelZh: '北大 4.0',
          labelEn: 'PKU 4.0',
        ),
      if (std4 != null)
        AbroadScaleChoice(
          key: 'std',
          value: std4,
          labelZh: '标准 4.0',
          labelEn: 'Standard 4.0',
        ),
      if (nxu4 != null)
        AbroadScaleChoice(
          key: 'nxu',
          value: nxu4,
          labelZh: '原校内绩点',
          labelEn: 'NXU GPA',
        ),
    ];

    AbroadScaleChoice? best4;
    for (final choice in fourScales) {
      if (best4 == null || choice.value > best4.value) {
        best4 = choice;
      }
    }

    AbroadScaleChoice? best100;
    if (weightedAvg != null && arithAvg != null) {
      best100 = arithAvg >= weightedAvg
          ? AbroadScaleChoice(
              key: 'arith',
              value: arithAvg,
              labelZh: '算术均分',
              labelEn: 'Arith Mean',
            )
          : AbroadScaleChoice(
              key: 'weighted',
              value: weightedAvg,
              labelZh: '加权均分',
              labelEn: 'Weighted Mean',
            );
    } else if (weightedAvg != null) {
      best100 = AbroadScaleChoice(
        key: 'weighted',
        value: weightedAvg,
        labelZh: '加权均分',
        labelEn: 'Weighted Mean',
      );
    } else if (arithAvg != null) {
      best100 = AbroadScaleChoice(
        key: 'arith',
        value: arithAvg,
        labelZh: '算术均分',
        labelEn: 'Arith Mean',
      );
    }

    return StudyAbroadResult(
      items: filtered,
      count: count,
      totalCredits: (wDen * 100).round() / 100,
      weightedAvg: weightedAvg,
      arithAvg: arithAvg,
      wes4: wes4,
      improved4: improved4,
      pku4: pku4,
      std4: std4,
      nxu4: nxu4,
      best4: best4,
      best100: best100,
    );
  }

  static ({AbroadScaleChoice? top4, AbroadScaleChoice? top100}) bestOverview(
    GradesData grades,
  ) {
    const presets = [
      StudyAbroadOptions(bestAttempt: true),
      StudyAbroadOptions(bestAttempt: true, excludeGeneral: true),
      StudyAbroadOptions(
        bestAttempt: true,
        excludeGeneral: true,
        excludePublic: true,
      ),
      StudyAbroadOptions(bestAttempt: true, lastTwoYears: true),
    ];
    AbroadScaleChoice? top4;
    AbroadScaleChoice? top100;
    for (final opts in presets) {
      final res = compute(grades.items, grades.summary.weightedGpa, opts);
      if (res.best4 != null &&
          (top4 == null || res.best4!.value > top4.value)) {
        top4 = res.best4;
      }
      if (res.best100 != null &&
          (top100 == null || res.best100!.value > top100.value)) {
        top100 = res.best100;
      }
    }
    return (top4: top4, top100: top100);
  }

  static String toCsv(List<GradeItem> items) {
    String cell(Object? v) => '"${(v ?? '').toString().replaceAll('"', '""')}"';
    final header = [
      'Semester',
      'CourseCode',
      'CourseName',
      'Category',
      'Credits',
      'Score',
      'NumericScore',
      'NXU_GPA',
      'WES_4',
      'PKU_4',
    ].join(',');
    final rows = items
        .map((it) {
          final s = it.numericScore ?? 0.0;
          return [
            cell(it.semester),
            cell(it.courseCode),
            cell(it.courseName),
            cell(it.category),
            it.credits,
            cell(it.score),
            s,
            it.gpa?.toString() ?? '',
            wesPoints(s).toStringAsFixed(1),
            pkuPoints(s).toStringAsFixed(3),
          ].join(',');
        })
        .join('\n');
    return '\ufeff$header\n$rows';
  }
}
