import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../models/portal_models.dart';
import '../../services/api_client.dart';
import '../../state/portal_controller.dart';
import '../../widgets/account_sheet.dart';
import '../../widgets/common_ui.dart';
import '../../widgets/trend_chart.dart';
import '../../widgets/warning_sheet.dart';

class OverviewTab extends StatelessWidget {
  const OverviewTab({super.key, required this.ctrl});

  final PortalController ctrl;

  String _greeting(DateTime now) {
    final mins = now.hour * 60 + now.minute;
    if (mins < 300) return ctrl.t('greet.lateNight');
    if (mins < 540) return ctrl.t('greet.morning');
    if (mins < 690) return ctrl.t('greet.forenoon');
    if (mins < 840) return ctrl.t('greet.noon');
    if (mins < 1080) return ctrl.t('greet.afternoon');
    if (mins < 1350) return ctrl.t('greet.evening');
    return ctrl.t('greet.lateNight');
  }

  IconData _greetingIcon(DateTime now) {
    final mins = now.hour * 60 + now.minute;
    if (mins >= 300 && mins < 540) return Icons.wb_twilight;
    if (mins >= 540 && mins < 1080) return Icons.wb_sunny_outlined;
    return Icons.nights_stay_outlined;
  }

  Future<void> _onRefresh(BuildContext context) async {
    try {
      await ctrl.triggerSync(force: true);
    } on ApiException catch (e) {
      if (!context.mounted) return;
      if (e.statusCode == 409) {
        unawaited(showAccountSheet(context, ctrl));
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } on Object catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = ctrl.dashboard!;
    final prof = d.profile;
    final sess = d.session;
    final gSum = d.grades.summary;
    final curTt = d.timetablesBySem[d.currentSemesterId] ?? d.timetable;
    final curW = curTt.currentWeek ?? 0;
    final now = DateTime.now();
    final dow = now.weekday;
    final daysFull = ctrl.lang == 'en'
        ? AppI18n.daysFullEn
        : AppI18n.daysFullZh;

    final todayList = curTt.courses.where((c) {
      if (c.day != dow) return false;
      if (curW > 0 && c.weeks.isNotEmpty && !c.weeks.contains(curW)) {
        return false;
      }
      return true;
    }).toList()..sort((a, b) => a.startPeriod.compareTo(b.startPeriod));

    final uniqCourses = curTt.courses.map((c) => c.courseName).toSet().length;
    final cets = d.grades.cetScores;
    final cetSub = cets.isNotEmpty
        ? cets
              .map((c) => '${c.subject.replaceAll('全国大学英语', '')} ${c.score}')
              .join(' · ')
        : '—';

    final name = prof.name.isNotEmpty
        ? prof.name
        : (sess.studentName.isNotEmpty ? sess.studentName : sess.studentId);
    final subLine = [
      prof.college,
      prof.major,
      prof.adminClass,
    ].where((s) => s.isNotEmpty).join(' · ');

    return RefreshIndicator(
      color: BegiNingColors.accent,
      onRefresh: () => _onRefresh(context),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
        children: [
          Row(
            children: [
              Icon(_greetingIcon(now), size: 22, color: BegiNingColors.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_greeting(now)}${ctrl.lang == 'zh' ? '，' : ', '}$name',
                  style: context.serifStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
            ],
          ),
          if (subLine.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              subLine,
              style: TextStyle(fontSize: 12.5, color: context.textMuted),
            ),
          ],
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.66,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _OverviewKpi(
                label: ctrl.t('overview.kpiGpa'),
                value: gSum.weightedGpa != null
                    ? gSum.weightedGpa!.toStringAsFixed(2)
                    : '—',
                sub:
                    '${ctrl.t('grades.passed')} ${gSum.passedCourses}/${gSum.totalCourses}',
              ),
              _OverviewKpi(
                label: ctrl.t('overview.kpiAvg'),
                value: gSum.weightedAvg != null
                    ? gSum.weightedAvg!.toStringAsFixed(2)
                    : '—',
                sub:
                    '${ctrl.t('grades.arith')} ${gSum.arithmeticAvg != null ? gSum.arithmeticAvg!.toStringAsFixed(2) : '—'}',
              ),
              _OverviewKpi(
                label: ctrl.t('overview.kpiCredits'),
                value: gSum.totalCredits.toStringAsFixed(
                  gSum.totalCredits.truncateToDouble() == gSum.totalCredits
                      ? 0
                      : 1,
                ),
                sub: cetSub,
              ),
              _OverviewKpi(
                label: ctrl.t('overview.kpiCourses'),
                value: '$uniqCourses',
                sub: curW > 0 ? ctrl.t('tt.weekN', {'n': curW}) : '—',
              ),
            ],
          ),
          if (d.academicWarning != null && d.academicWarning!.hasAlert) ...[
            const SizedBox(height: 12),
            AcademicWarningOverviewCard(ctrl: ctrl, report: d.academicWarning!),
          ],
          if (d.ranking.available) ...[
            const SizedBox(height: 12),
            _OverviewRankCard(ctrl: ctrl, ranking: d.ranking),
          ],
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(
                  title:
                      '${ctrl.t('overview.today')} · ${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')} ${daysFull[dow - 1]}',
                  trailing: GestureDetector(
                    onTap: () => ctrl.setTab(1),
                    child: Text(
                      ctrl.t('overview.moreTt'),
                      style: const TextStyle(
                        color: BegiNingColors.accent,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (todayList.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      ctrl.t('overview.noClass'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: context.textMuted, fontSize: 13),
                    ),
                  )
                else
                  ...List.generate(todayList.length, (i) {
                    final c = todayList[i];
                    return SubtleRowTile(
                      margin: EdgeInsets.only(
                        bottom: i == todayList.length - 1 ? 0 : 8,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.courseName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${c.room.isNotEmpty ? c.room : '—'} · ${c.teacher}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${c.startPeriod}-${c.endPeriod}${ctrl.t('tt.unit')}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: BegiNingColors.accent,
                                  fontSize: 13,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              if (c.timeRange.isNotEmpty)
                                Text(
                                  c.timeRange,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: context.textMuted,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(
                  title: ctrl.t('overview.trend'),
                  trailing: GestureDetector(
                    onTap: () => ctrl.openGradesSubtab('official'),
                    child: Text(
                      ctrl.t('overview.moreGrades'),
                      style: const TextStyle(
                        color: BegiNingColors.accent,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SemesterTrendChart(
                  trend: d.grades.semesterTrend,
                  emptyText: ctrl.t('grades.empty'),
                  onTapSemester: (sem) {
                    ctrl.setGradeSemFilter(sem);
                    ctrl.openGradesSubtab('official');
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(
                  title: ctrl.t('overview.exams'),
                  trailing: GestureDetector(
                    onTap: () => ctrl.setTab(2),
                    child: Text(
                      ctrl.t('overview.moreExams'),
                      style: const TextStyle(
                        color: BegiNingColors.accent,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (d.exams.items.isNotEmpty)
                  ...() {
                    final slice = d.exams.items.take(3).toList();
                    return List.generate(slice.length, (i) {
                      final e = slice[i];
                      return SubtleRowTile(
                        margin: EdgeInsets.only(
                          bottom: i == slice.length - 1 ? 0 : 8,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e.courseName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    '${e.date} ${e.time}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: context.textSecondary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              e.room,
                              style: TextStyle(
                                fontSize: 12,
                                color: context.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    });
                  }()
                else ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      ctrl.t('overview.noExams'),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: context.textMuted,
                      ),
                    ),
                  ),
                  ...List.generate(cets.length, (i) {
                    final c = cets[i];
                    return SubtleRowTile(
                      margin: EdgeInsets.only(
                        bottom: i == cets.length - 1 ? 0 : 8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            c.subject,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          ScoreBadge(text: c.score, tone: BadgeTone.high),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
          CreditFooter(lang: ctrl.lang),
        ],
      ),
    );
  }
}

class _OverviewKpi extends StatelessWidget {
  const _OverviewKpi({
    required this.label,
    required this.value,
    required this.sub,
  });

  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderRadius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: context.textMuted),
          ),
          Text(
            value,
            style: context.serifStyle(
              fontSize: 24,
              fontWeight: FontWeight.w500,
              height: 1.15,
            ),
          ),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: context.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _OverviewRankCard extends StatelessWidget {
  const _OverviewRankCard({required this.ctrl, required this.ranking});

  final PortalController ctrl;
  final RankingData ranking;

  @override
  Widget build(BuildContext context) {
    final cLabel = ctrl.lang == 'en'
        ? ranking.cohortLabelEn
        : ranking.cohortLabelZh;
    final effP = ranking.officialPercentileTop ?? ranking.percentileTop;
    return AppCard(
      onTap: () => ctrl.openGradesSubtab('baoyan'),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '🏆 $cLabel',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: BegiNingColors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: context.textPrimary,
                    ),
                    children: [
                      TextSpan(text: '${ctrl.t('rank.cardTitle')}：'),
                      TextSpan(
                        text: ctrl.t('rank.posFmt', {'pos': ranking.position}),
                        style: const TextStyle(
                          color: BegiNingColors.accent,
                          fontSize: 18,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      TextSpan(
                        text:
                            ' / ${ctrl.t('rank.recordedFmt', {'n': ranking.recordedTotal})}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: context.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${ctrl.t('rank.coreAvg')} ${ranking.coreWeightedAvg.toStringAsFixed(2)} · ×92% ${ranking.baoyanScore92.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: context.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ScoreBadge(
            text: '${ctrl.t('rank.topPct', {'p': effP})} ›',
            tone: ranking.inTop30Pct ? BadgeTone.high : BadgeTone.mid,
          ),
        ],
      ),
    );
  }
}
