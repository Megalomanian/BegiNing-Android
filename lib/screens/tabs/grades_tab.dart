import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme.dart';
import '../../models/portal_models.dart';
import '../../services/api_client.dart';
import '../../services/study_abroad.dart';
import '../../state/portal_controller.dart';
import '../../widgets/account_sheet.dart';
import '../../widgets/common_ui.dart';
import '../../widgets/trend_chart.dart';
import '../../widgets/warning_sheet.dart';

class GradesTab extends StatelessWidget {
  const GradesTab({super.key, required this.ctrl});

  final PortalController ctrl;

  Future<void> _openGradeDetail(BuildContext context, GradeItem item) async {
    if (item.gradeId.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: context.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return FutureBuilder<List<GradeDetailItem>>(
          future: ctrl.loadGradeDetail(item.gradeId),
          builder: (ctx, snap) {
            final dets = snap.data ?? const [];
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: context.borderStrongColor,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.courseName,
                            style: context.serifStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TopPillButton(
                          padding: EdgeInsets.zero,
                          onTap: () => Navigator.of(ctx).pop(),
                          child: const Icon(Icons.close, size: 16),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (snap.connectionState == ConnectionState.waiting)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 10),
                            Text(ctrl.t('sheet.loading')),
                          ],
                        ),
                      )
                    else if (snap.hasError)
                      Builder(
                        builder: (_) {
                          final err = snap.error;
                          if (err is ApiException && err.statusCode == 409) {
                            return Column(
                              children: [
                                Text(ctrl.t('sheet.cached')),
                                const SizedBox(height: 10),
                                FilledButton(
                                  onPressed: () {
                                    Navigator.of(ctx).pop();
                                    unawaited(showAccountSheet(context, ctrl));
                                  },
                                  child: Text(ctrl.t('sheet.reconnect')),
                                ),
                              ],
                            );
                          }
                          return Text('${snap.error}');
                        },
                      )
                    else if (dets.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          ctrl.t('sheet.noDetail'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: context.textMuted),
                        ),
                      )
                    else
                      ...List.generate(dets.length, (i) {
                        final det = dets[i];
                        return SubtleRowTile(
                          margin: EdgeInsets.only(
                            bottom: i == dets.length - 1 ? 0 : 8,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      det.kind,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      [
                                        det.mode,
                                        det.status,
                                      ].where((s) => s.isNotEmpty).join(' · '),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: context.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              ScoreBadge(text: det.score, tone: BadgeTone.mid),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _exportCsv(
    BuildContext context,
    StudyAbroadResult res,
    String sid,
  ) async {
    final csv = StudyAbroadEngine.toCsv(res.items);
    final dir = await getTemporaryDirectory();
    final safeSid = sid.isNotEmpty
        ? sid.replaceAll(RegExp(r'[^0-9A-Za-z_-]'), '')
        : 'export';
    final file = File(
      '${dir.path}${Platform.pathSeparator}BegiNing_Transcript_$safeSid.csv',
    );
    await file.writeAsString(csv);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'BegiNing Transcript ($safeSid)',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = ctrl.dashboard!;
    final gSum = d.grades.summary;
    final rk = d.ranking;
    final abroadTop = StudyAbroadEngine.bestOverview(d.grades);

    final activeTrack = ctrl.electiveTrackOverride.isNotEmpty
        ? ctrl.electiveTrackOverride
        : d.electiveAudit.detectedTrack;
    final natShort = activeTrack == 'humanities_arts'
        ? (2.0 - d.electiveAudit.naturalCredits).clamp(0.0, 2.0)
        : 0.0;
    final humShort = activeTrack == 'stem'
        ? (2.0 - d.electiveAudit.humanitiesCredits).clamp(0.0, 2.0)
        : 0.0;
    final artShort = (2.0 - d.electiveAudit.artsCredits).clamp(0.0, 2.0);
    final elecMet = natShort == 0 && humShort == 0 && artShort == 0;
    String fmtCr(double v) =>
        v.truncateToDouble() == v ? v.toStringAsFixed(0) : '$v';

    final elecShortfall = fmtCr(
      ((natShort + humShort + artShort) * 100).round() / 100,
    );

    final baoyanVal = rk.available ? rk.baoyanScore92.toStringAsFixed(2) : '—';
    final baoyanSub = rk.available
        ? '${ctrl.t('rank.posFmt', {'pos': rk.position})} · ${ctrl.t('rank.topPct', {'p': rk.officialPercentileTop ?? rk.percentileTop})}'
        : (ctrl.lang == 'en' ? 'Rank & core avg' : '同专业排名');

    final abroadVal = abroadTop.top4 != null
        ? abroadTop.top4!.value.toStringAsFixed(2)
        : '—';
    final abroadSub = abroadTop.top100 != null
        ? (ctrl.lang == 'en'
              ? 'Best ${abroadTop.top100!.value.toStringAsFixed(2)}'
              : '均分 ${abroadTop.top100!.value.toStringAsFixed(2)}')
        : ctrl.t('abroad.best4');

    var elecSub = elecMet
        ? ctrl.t('elec.met')
        : ctrl.t('elec.miss', {'x': elecShortfall});
    if (ctrl.electiveTargetMemo > 0) {
      if (d.electiveAudit.earnedTotalCredits < ctrl.electiveTargetMemo) {
        final gap = fmtCr(
          ((ctrl.electiveTargetMemo - d.electiveAudit.earnedTotalCredits) * 100)
                  .round() /
              100,
        );
        elecSub = elecMet
            ? ctrl.t('elec.memoGap', {'m': ctrl.electiveTargetMemo, 'gap': gap})
            : '$elecSub · -$gap';
      } else if (elecMet) {
        elecSub = ctrl.t('elec.memoDone', {'m': ctrl.electiveTargetMemo});
      }
    }

    final earnedTotStr =
        d.electiveAudit.earnedTotalCredits.truncateToDouble() ==
            d.electiveAudit.earnedTotalCredits
        ? d.electiveAudit.earnedTotalCredits.toStringAsFixed(0)
        : '${d.electiveAudit.earnedTotalCredits}';

    final subCards = [
      (
        id: 'official',
        label: ctrl.t('grades.kpiOfficial'),
        val: gSum.weightedGpa != null
            ? gSum.weightedGpa!.toStringAsFixed(2)
            : '—',
        sub:
            '${ctrl.t('overview.kpiAvg')} ${gSum.weightedAvg != null ? gSum.weightedAvg!.toStringAsFixed(2) : '—'}',
        cueTone: BadgeTone.pass,
      ),
      (
        id: 'baoyan',
        label: ctrl.t('grades.kpiBaoyan'),
        val: baoyanVal,
        sub: baoyanSub,
        cueTone: BadgeTone.pass,
      ),
      (
        id: 'abroad',
        label: ctrl.t('grades.kpiAbroad'),
        val: abroadVal,
        sub: abroadSub,
        cueTone: BadgeTone.pass,
      ),
      (
        id: 'electives',
        label: ctrl.t('grades.kpiElectives'),
        val: earnedTotStr,
        sub: elecSub,
        cueTone: elecMet ? BadgeTone.high : BadgeTone.mid,
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
      children: [
        // 1:1 4-button KPI switcher (`m-grades-top.png`)
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.56,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: subCards.map((c) {
            final isAct = ctrl.gradeSubtab == c.id;
            final cueBg = isAct
                ? BegiNingColors.accent
                : (c.id == 'electives'
                      ? (elecMet ? context.okBgColor : context.warnBgColor)
                      : context.subtleColor);
            final cueFg = isAct
                ? Colors.white
                : (c.id == 'electives'
                      ? (elecMet ? context.okColor : context.warnColor)
                      : context.textMuted);

            return Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () => ctrl.openGradesSubtab(c.id),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isAct
                          ? BegiNingColors.accent
                          : context.borderColor,
                    ),
                    gradient: isAct
                        ? LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0.0, 0.75],
                            colors: [context.accentSoft, context.surfaceColor],
                          )
                        : null,
                    color: isAct ? null : context.surfaceColor,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(13, 11, 13, 9),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      c.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: context.textMuted,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: cueBg,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      isAct
                                          ? ctrl.t('grades.btnViewing')
                                          : ctrl.t('grades.btnOpen'),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: cueFg,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                c.val,
                                style: context.serifStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w500,
                                  height: 1.15,
                                ),
                              ),
                              Text(
                                c.sub,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: context.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (isAct)
                        Container(height: 3, color: BegiNingColors.accent),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        if (ctrl.gradeSubtab == 'official') _buildOfficial(context, d),
        if (ctrl.gradeSubtab == 'baoyan') _buildBaoyan(context, d),
        if (ctrl.gradeSubtab == 'abroad') _buildAbroad(context, d),
        if (ctrl.gradeSubtab == 'electives')
          _buildElectives(
            context,
            d,
            activeTrack: activeTrack,
            natShort: natShort,
            humShort: humShort,
            artShort: artShort,
          ),
        CreditFooter(lang: ctrl.lang),
      ],
    );
  }

  Widget _buildOfficial(BuildContext context, DashboardData d) {
    final gSum = d.grades.summary;
    final uSems =
        d.grades.items
            .map((e) => e.semester)
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList()
          ..sort((a, b) => b.compareTo(a));

    var items = d.grades.items.toList();
    if (ctrl.gradeSemFilter != 'all') {
      items = items.where((i) => i.semester == ctrl.gradeSemFilter).toList();
    }
    if (ctrl.gradeQuery.isNotEmpty) {
      final q = ctrl.gradeQuery.toLowerCase();
      items = items
          .where(
            (i) =>
                i.courseName.toLowerCase().contains(q) ||
                i.courseCode.toLowerCase().contains(q),
          )
          .toList();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1:1 `.m-summary-strip`
        AppCard(
          borderRadius: 14,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          child: Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _SummaryPair(
                label: ctrl.t('overview.kpiAvg'),
                value: gSum.weightedAvg?.toStringAsFixed(2) ?? '—',
              ),
              _SummaryPair(
                label: ctrl.t('grades.arith'),
                value: gSum.arithmeticAvg?.toStringAsFixed(2) ?? '—',
              ),
              _SummaryPair(
                label: ctrl.t('overview.kpiCredits'),
                value: '${gSum.totalCredits}',
              ),
              _SummaryPair(
                label: ctrl.t('grades.passed'),
                value: '${gSum.passedCourses}/${gSum.totalCourses}',
              ),
            ],
          ),
        ),
        if (d.academicWarning != null && d.academicWarning!.isDisplayable) ...[
          const SizedBox(height: 10),
          AcademicWarningStatusBar(ctrl: ctrl, report: d.academicWarning!),
        ],
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(
                title: ctrl.t('overview.trend'),
                trailing: Text(
                  ctrl.t('grades.tapNode'),
                  style: TextStyle(fontSize: 11, color: context.textMuted),
                ),
              ),
              const SizedBox(height: 4),
              SemesterTrendChart(
                trend: d.grades.semesterTrend,
                selectedSemester: ctrl.gradeSemFilter == 'all'
                    ? null
                    : ctrl.gradeSemFilter,
                emptyText: ctrl.t('grades.empty'),
                onTapSemester: (sem) {
                  ctrl.setGradeSemFilter(
                    ctrl.gradeSemFilter == sem ? 'all' : sem,
                  );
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
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 9),
                      decoration: BoxDecoration(
                        color: context.surfaceColor,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value:
                              (ctrl.gradeSemFilter == 'all' ||
                                  uSems.contains(ctrl.gradeSemFilter))
                              ? ctrl.gradeSemFilter
                              : 'all',
                          isExpanded: true,
                          style: TextStyle(
                            fontSize: 13,
                            color: context.textPrimary,
                          ),
                          items: [
                            DropdownMenuItem(
                              value: 'all',
                              child: Text(ctrl.t('grades.allSem')),
                            ),
                            ...uSems.map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(s, overflow: TextOverflow.ellipsis),
                              ),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) ctrl.setGradeSemFilter(v);
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 34,
                      child: TextField(
                        onChanged: ctrl.setGradeQuery,
                        style: const TextStyle(fontSize: 13.5),
                        decoration: InputDecoration(
                          hintText: ctrl.t('grades.search'),
                          filled: true,
                          fillColor: context.canvasColor,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(9),
                            borderSide: BorderSide(color: context.borderColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(9),
                            borderSide: const BorderSide(
                              color: BegiNingColors.accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    ctrl.t('grades.tapCardHint'),
                    style: TextStyle(fontSize: 11.5, color: context.textMuted),
                  ),
                  Text(
                    ctrl.t('grades.count', {'n': items.length}),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: context.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Text(
                    ctrl.t('grades.empty'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.textMuted),
                  ),
                )
              else
                ...List.generate(items.length, (idx) {
                  final item = items[idx];
                  var tone = BadgeTone.pass;
                  if (!item.passed) {
                    tone = BadgeTone.fail;
                  } else if ((item.numericScore ?? 0) >= 90) {
                    tone = BadgeTone.high;
                  } else if ((item.numericScore ?? 0) >= 80) {
                    tone = BadgeTone.mid;
                  }
                  return InkWell(
                    onTap: item.gradeId.isEmpty
                        ? null
                        : () => _openGradeDetail(context, item),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 2,
                      ),
                      decoration: BoxDecoration(
                        border: idx < items.length - 1
                            ? Border(
                                bottom: BorderSide(color: context.borderColor),
                              )
                            : null,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.courseName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${item.semester} · ${item.credits}cr · ${item.category}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: context.textMuted,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              ScoreBadge(text: item.score, tone: tone),
                              const SizedBox(height: 3),
                              Text(
                                'GPA ${item.gpa?.toStringAsFixed(1) ?? '—'}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: context.textSecondary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 12),
        DisclaimerBanner(text: ctrl.t('grades.disclaimerOfficial')),
      ],
    );
  }

  Widget _buildBaoyan(BuildContext context, DashboardData d) {
    final rk = d.ranking;
    if (!rk.available) {
      return Column(
        children: [
          AppCard(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(child: Text(ctrl.t('rank.unavailable'))),
            ),
          ),
          const SizedBox(height: 12),
          DisclaimerBanner(text: ctrl.t('rank.disclaimer')),
        ],
      );
    }

    final cLbl = ctrl.lang == 'en' ? rk.cohortLabelEn : rk.cohortLabelZh;
    final den =
        (rk.officialTotal != null && rk.officialTotal! >= rk.recordedTotal)
        ? rk.officialTotal!
        : rk.recordedTotal;
    final frac = den <= 1
        ? 0.08
        : ((rk.position - 0.5) / den).clamp(0.04, 0.96);
    final effP = rk.officialPercentileTop ?? rk.percentileTop;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: context.accentSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '🎓 $cLbl',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: BegiNingColors.accent,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 6,
                children: [
                  RichText(
                    text: TextSpan(
                      style: TextStyle(color: context.textPrimary),
                      children: [
                        TextSpan(
                          text: ctrl.t('rank.posFmt', {'pos': rk.position}),
                          style: context.serifStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w600,
                            height: 1.1,
                          ),
                        ),
                        TextSpan(
                          text:
                              ' / ${ctrl.t('rank.recordedFmt', {'n': rk.recordedTotal})}${rk.officialTotal != null ? ' · ${ctrl.t('rank.officialFmt', {'m': rk.officialTotal})}' : ''}',
                          style: TextStyle(
                            fontSize: 13,
                            color: context.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ScoreBadge(
                    text: ctrl.t('rank.topPct', {'p': effP}),
                    tone: rk.inTop30Pct ? BadgeTone.high : BadgeTone.mid,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (_, box) {
                  return SizedBox(
                    height: 15,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 7,
                          decoration: BoxDecoration(
                            color: context.subtleColor,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: context.borderColor),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: 0.30,
                          child: Container(
                            height: 7,
                            decoration: BoxDecoration(
                              color: context.okBgColor,
                              borderRadius: const BorderRadius.horizontal(
                                left: Radius.circular(999),
                              ),
                              border: Border(
                                right: BorderSide(
                                  color: context.okColor,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: (box.maxWidth - 13) * frac,
                          child: Container(
                            width: 13,
                            height: 13,
                            decoration: BoxDecoration(
                              color: BegiNingColors.accent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: context.surfaceColor,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.22),
                                  blurRadius: 3,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    ctrl.t('rank.zone30'),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: context.okColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '100%',
                    style: TextStyle(fontSize: 10.5, color: context.textMuted),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.48,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _SimpleMetricCard(
              label: ctrl.t('rank.coreAvg'),
              val: rk.coreWeightedAvg.toStringAsFixed(3),
              sub: '100.000',
            ),
            _SimpleMetricCard(
              label: ctrl.t('rank.score92'),
              val: rk.baoyanScore92.toStringAsFixed(3),
              sub: '92.000',
              valueColor: BegiNingColors.accent,
            ),
            _SimpleMetricCard(
              label: ctrl.t('rank.coreGpa'),
              val: rk.coreGpa?.toStringAsFixed(3) ?? '—',
              sub: '4.000',
            ),
            _SimpleMetricCard(
              label: ctrl.t('rank.scope'),
              val: '${rk.coreCoursesCount} / ${rk.coreCredits}',
              sub: 'cr',
            ),
          ],
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(title: ctrl.t('rank.eligTitle')),
              const SizedBox(height: 8),
              _EligRow(
                label: ctrl.t('rank.eligGpa'),
                text:
                    '${rk.eligibility.gpa28Ok == true ? ctrl.t('rank.ok') : ctrl.t('rank.warn')} (${rk.coreGpa?.toStringAsFixed(2) ?? '—'})',
                tone: rk.eligibility.gpa28Ok == true
                    ? BadgeTone.high
                    : BadgeTone.fail,
              ),
              _EligRow(
                label: ctrl.t('rank.eligPass'),
                text: rk.eligibility.noFailedCompulsory
                    ? ctrl.t('rank.ok')
                    : ctrl.t('rank.warn'),
                tone: rk.eligibility.noFailedCompulsory
                    ? BadgeTone.high
                    : BadgeTone.fail,
              ),
              _EligRow(
                label: ctrl.t('rank.eligCet4'),
                text: rk.eligibility.cet4Score != null
                    ? '${rk.eligibility.cet4425Ok == true ? ctrl.t('rank.ok') : ctrl.t('rank.warn')} (${rk.eligibility.cet4Score})'
                    : ctrl.t('rank.cetNone'),
                tone: rk.eligibility.cet4425Ok == true
                    ? BadgeTone.high
                    : (rk.eligibility.cet4425Ok == false
                          ? BadgeTone.fail
                          : BadgeTone.pass),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(title: ctrl.t('rank.exclTitle')),
              const SizedBox(height: 6),
              if (rk.excludedElectives.isEmpty)
                Text(
                  ctrl.t('rank.noExcl'),
                  style: TextStyle(fontSize: 12.5, color: context.textMuted),
                )
              else
                ...rk.excludedElectives.map(
                  (e) => Container(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: context.borderColor),
                      ),
                    ),
                    child: Text(
                      '${e.courseName} · ${e.credits}cr · ${e.score}',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: context.subtleColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '🔒 ${ctrl.t('rank.privacy')}',
                  style: TextStyle(
                    fontSize: 11.8,
                    color: context.textSecondary,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        DisclaimerBanner(text: ctrl.t('rank.disclaimer')),
      ],
    );
  }

  Widget _buildAbroad(BuildContext context, DashboardData d) {
    final res = StudyAbroadEngine.compute(
      d.grades.items,
      d.grades.summary.weightedGpa,
      ctrl.abroadOpts,
    );
    if (d.grades.items.isEmpty || res.count == 0) {
      return Column(
        children: [
          AppCard(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(child: Text(ctrl.t('abroad.noData'))),
            ),
          ),
          const SizedBox(height: 12),
          DisclaimerBanner(text: ctrl.t('abroad.disclaimer')),
        ],
      );
    }

    final sc100 = res.best100?.value;
    final ukTxt = sc100 == null
        ? '—'
        : (sc100 >= 85
              ? '1st (85+)'
              : sc100 >= 80
              ? 'High 2:1'
              : sc100 >= 75
              ? '2:1 (75+)'
              : sc100 >= 70
              ? '2:2'
              : 'Pass');

    final rows = [
      (
        key: 'arith',
        name: ctrl.lang == 'en' ? 'Arithmetic Mean' : '算术平均分（百分制）',
        val: res.arithAvg?.toStringAsFixed(2) ?? '—',
        best: res.best100?.key == 'arith',
        sub: ctrl.lang == 'en' ? 'UK / AU / HK' : '英 / 澳 / 港 / 新',
      ),
      (
        key: 'weighted',
        name: ctrl.lang == 'en' ? 'Weighted Mean' : '加权平均分（百分制）',
        val: res.weightedAvg?.toStringAsFixed(2) ?? '—',
        best: res.best100?.key == 'weighted',
        sub: ctrl.lang == 'en' ? 'UK / EU / HK' : '英 / 欧 / 港 / 新',
      ),
      (
        key: 'wes',
        name: 'WES 4.0',
        val: res.wes4?.toStringAsFixed(3) ?? '—',
        best: res.best4?.key == 'wes',
        sub: '85+=4 · 75–84=3 · 60–74=2',
      ),
      (
        key: 'improved',
        name: ctrl.lang == 'en' ? 'Improved 4.0' : '改进 4.0（港新常用）',
        val: res.improved4?.toStringAsFixed(3) ?? '—',
        best: res.best4?.key == 'improved',
        sub: '85+=4 · 70–84=3 · 60–69=2',
      ),
      (
        key: 'pku',
        name: ctrl.lang == 'en' ? 'PKU 4.0' : '北大 4.0 连续算法',
        val: res.pku4?.toStringAsFixed(3) ?? '—',
        best: res.best4?.key == 'pku',
        sub: '4 − 3(100−x)²/1600',
      ),
      (
        key: 'std',
        name: ctrl.lang == 'en' ? 'Standard 4.0' : '标准 4.0 算法',
        val: res.std4?.toStringAsFixed(3) ?? '—',
        best: res.best4?.key == 'std',
        sub: '90+=4 · 80+=3 · 70+=2 · 60+=1',
      ),
      (
        key: 'nxu',
        name: ctrl.lang == 'en' ? 'NXU Official GPA' : '宁大教务原绩点',
        val: res.nxu4?.toStringAsFixed(3) ?? '—',
        best: res.best4?.key == 'nxu',
        sub: ctrl.lang == 'en' ? 'Transcript native' : '官方成绩单原值',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(title: '🏆 ${ctrl.t('abroad.heroTitle')}'),
              const SizedBox(height: 10),
              // 1:1 `m-abroad-default.png`: Best 4.0 on LEFT, Best 100 on RIGHT
              Row(
                children: [
                  Expanded(
                    child: _SimpleMetricCard(
                      label: ctrl.t('abroad.best4'),
                      val: res.best4?.value.toStringAsFixed(3) ?? '—',
                      sub: res.best4 != null
                          ? (ctrl.lang == 'en'
                                ? res.best4!.labelEn
                                : res.best4!.labelZh)
                          : '—',
                      borderColor: BegiNingColors.accent,
                      valueColor: BegiNingColors.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SimpleMetricCard(
                      label: ctrl.t('abroad.best100'),
                      val: res.best100?.value.toStringAsFixed(2) ?? '—',
                      sub:
                          '${res.best100 != null ? (ctrl.lang == 'en' ? res.best100!.labelEn : res.best100!.labelZh) : '—'} · $ukTxt',
                      borderColor: BegiNingColors.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                ctrl.t('abroad.simTitle'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _SimChip(
                    label: ctrl.t('abroad.optBest'),
                    active: ctrl.abroadOpts.bestAttempt,
                    onTap: () => ctrl.toggleAbroadOption(
                      bestAttempt: !ctrl.abroadOpts.bestAttempt,
                    ),
                  ),
                  _SimChip(
                    label: ctrl.t('abroad.optNoGen'),
                    active: ctrl.abroadOpts.excludeGeneral,
                    onTap: () => ctrl.toggleAbroadOption(
                      excludeGeneral: !ctrl.abroadOpts.excludeGeneral,
                    ),
                  ),
                  _SimChip(
                    label: ctrl.t('abroad.optNoPub'),
                    active: ctrl.abroadOpts.excludePublic,
                    onTap: () => ctrl.toggleAbroadOption(
                      excludePublic: !ctrl.abroadOpts.excludePublic,
                    ),
                  ),
                  _SimChip(
                    label: ctrl.t('abroad.optLast2'),
                    active: ctrl.abroadOpts.lastTwoYears,
                    onTap: () => ctrl.toggleAbroadOption(
                      lastTwoYears: !ctrl.abroadOpts.lastTwoYears,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                ctrl.t('abroad.scopeNote', {
                  'n': res.count,
                  'cr': res.totalCredits,
                  'w': res.weightedAvg?.toStringAsFixed(2) ?? '—',
                  'a': res.arithAvg?.toStringAsFixed(2) ?? '—',
                }),
                style: TextStyle(
                  fontSize: 11.5,
                  color: context.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 36,
                      child: OutlinedButton(
                        onPressed: () async {
                          final summary = [
                            '${d.profile.name} (${d.session.studentId})',
                            'Scope: ${res.count} courses / ${res.totalCredits} cr',
                            'Weighted: ${res.weightedAvg?.toStringAsFixed(2) ?? '—'} | Arithmetic: ${res.arithAvg?.toStringAsFixed(2) ?? '—'}',
                            'WES 4.0: ${res.wes4?.toStringAsFixed(3) ?? '—'} | Improved 4.0: ${res.improved4?.toStringAsFixed(3) ?? '—'} | PKU 4.0: ${res.pku4?.toStringAsFixed(3) ?? '—'} | Std 4.0: ${res.std4?.toStringAsFixed(3) ?? '—'}',
                          ].join('\n');
                          await Clipboard.setData(ClipboardData(text: summary));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(ctrl.t('abroad.copied'))),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: context.textSecondary,
                          side: BorderSide(color: context.borderColor),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          ctrl.t('abroad.copyBtn'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 36,
                      child: OutlinedButton(
                        onPressed: () =>
                            _exportCsv(context, res, d.session.studentId),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: BegiNingColors.accent,
                          side: const BorderSide(color: BegiNingColors.accent),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          '⬇ ${ctrl.t('abroad.exportBtn')}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            children: List.generate(rows.length, (i) {
              final r = rows[i];
              return SubtleRowTile(
                margin: EdgeInsets.only(bottom: i == rows.length - 1 ? 0 : 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  r.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.8,
                                  ),
                                ),
                              ),
                              if (r.best) ...[
                                const SizedBox(width: 6),
                                ScoreBadge(
                                  text: ctrl.t('abroad.bestBadge'),
                                  tone: BadgeTone.high,
                                  fontSize: 10,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            r.sub,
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
                    ),
                    const SizedBox(width: 8),
                    Text(
                      r.val,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: r.best
                            ? BegiNingColors.accent
                            : context.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 12),
        DisclaimerBanner(text: ctrl.t('abroad.disclaimer')),
      ],
    );
  }

  Widget _buildElectives(
    BuildContext context,
    DashboardData d, {
    required String activeTrack,
    required double natShort,
    required double humShort,
    required double artShort,
  }) {
    final ea = d.electiveAudit;
    final isStem = activeTrack == 'stem';
    final mods = [
      (
        key: 'natural',
        title: ctrl.t('elec.modNat'),
        rule: ctrl.t('elec.codeRule1'),
        earned: ea.naturalCredits,
        req: !isStem,
        short: natShort,
      ),
      (
        key: 'humanities',
        title: ctrl.t('elec.modHum'),
        rule: ctrl.t('elec.codeRule2'),
        earned: ea.humanitiesCredits,
        req: isStem,
        short: humShort,
      ),
      (
        key: 'arts',
        title: ctrl.t('elec.modArt'),
        rule: ctrl.t('elec.codeRule3'),
        earned: ea.artsCredits,
        req: true,
        short: artShort,
      ),
    ];

    final missingCats = <String>{
      if (natShort > 0) 'natural',
      if (humShort > 0) 'humanities',
      if (artShort > 0) 'arts',
    };
    final passedCodes = ea.earnedCourses
        .map((c) => c.baseCode)
        .where((s) => s.isNotEmpty)
        .toSet();
    final passedNames = ea.earnedCourses.map((c) => c.courseName).toSet();
    final progCodes = ea.inProgressCourses
        .map((c) => c.baseCode)
        .where((s) => s.isNotEmpty)
        .toSet();

    var catList = d.electiveCatalog.toList();
    if (ctrl.catalogFilter == 'auto' && missingCats.isNotEmpty) {
      catList = catList.where((c) => missingCats.contains(c.category)).toList();
    } else if (ctrl.catalogFilter != 'auto' && ctrl.catalogFilter != 'all') {
      catList = catList.where((c) => c.category == ctrl.catalogFilter).toList();
    }
    if (ctrl.catalogQuery.isNotEmpty) {
      final q = ctrl.catalogQuery.toLowerCase();
      catList = catList
          .where(
            (c) =>
                c.courseName.toLowerCase().contains(q) ||
                c.teacher.toLowerCase().contains(q) ||
                c.courseSeq.toLowerCase().contains(q),
          )
          .toList();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(title: ctrl.t('elec.title')),
              const SizedBox(height: 4),
              Text(
                ctrl.t('elec.sub'),
                style: TextStyle(fontSize: 11.5, color: context.textMuted),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: context.subtleColor,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _TrackTab(
                            label:
                                '${ctrl.t('elec.trackStem')}${ea.detectedTrack == 'stem' ? '·${ctrl.t('elec.autoTag')}' : ''}',
                            active: isStem,
                            onTap: () =>
                                unawaited(ctrl.setElectiveTrack('stem')),
                          ),
                          _TrackTab(
                            label:
                                '${ctrl.t('elec.trackHum')}${ea.detectedTrack == 'humanities_arts' ? '·${ctrl.t('elec.autoTag')}' : ''}',
                            active: !isStem,
                            onTap: () => unawaited(
                              ctrl.setElectiveTrack('humanities_arts'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value:
                            [
                              0,
                              4,
                              6,
                              8,
                              10,
                              12,
                            ].contains(ctrl.electiveTargetMemo)
                            ? ctrl.electiveTargetMemo
                            : 0,
                        style: TextStyle(
                          fontSize: 12,
                          color: context.textPrimary,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 0,
                            child: Text(ctrl.t('elec.memoNone')),
                          ),
                          ...[4, 6, 8, 10, 12].map(
                            (v) => DropdownMenuItem(
                              value: v,
                              child: Text('$v cr'),
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) unawaited(ctrl.setElectiveMemo(v));
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                ctrl.t('elec.offlineTip'),
                style: TextStyle(fontSize: 11.5, color: context.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // 1:1 `.m-elec-mod` with gradient on missing required modules
        ...mods.map((mc) {
          final isMiss = mc.req && mc.short > 0;
          final isOk = mc.req && mc.short == 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              borderRadius: 14,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
              borderColor: isOk
                  ? context.okColor.withValues(alpha: 0.35)
                  : (isMiss ? context.warnColor.withValues(alpha: 0.45) : null),
              gradient: isMiss
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.72],
                      colors: [context.warnBgColor, context.surfaceColor],
                    )
                  : null,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mc.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${mc.rule} · ${mc.req ? ctrl.t('elec.reqMin2') : ctrl.t('elec.reqOpt')}',
                          style: TextStyle(
                            fontSize: 11,
                            color: context.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${mc.earned.truncateToDouble() == mc.earned ? mc.earned.toStringAsFixed(0) : mc.earned} cr',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 2),
                      ScoreBadge(
                        text: mc.req
                            ? (mc.short == 0
                                  ? ctrl.t('elec.met')
                                  : ctrl.t('elec.miss', {
                                      'x':
                                          mc.short.truncateToDouble() ==
                                              mc.short
                                          ? mc.short.toStringAsFixed(0)
                                          : '${mc.short}',
                                    }))
                            : ctrl.t('elec.reqOpt'),
                        tone: mc.req
                            ? (mc.short == 0 ? BadgeTone.high : BadgeTone.fail)
                            : BadgeTone.pass,
                        fontSize: 11.5,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(title: ctrl.t('elec.earnedHead')),
              const SizedBox(height: 8),
              if (ea.earnedCourses.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    ctrl.t('elec.emptyEarned'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.textMuted, fontSize: 12.5),
                  ),
                )
              else
                ...List.generate(ea.earnedCourses.length, (i) {
                  final c = ea.earnedCourses[i];
                  final modN = c.module == 'natural'
                      ? ctrl.t('elec.modNat')
                      : (c.module == 'humanities'
                            ? ctrl.t('elec.modHum')
                            : (c.module == 'arts'
                                  ? ctrl.t('elec.modArt')
                                  : '—'));
                  return SubtleRowTile(
                    margin: EdgeInsets.only(
                      bottom: i == ea.earnedCourses.length - 1 ? 0 : 8,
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
                                  fontSize: 13.8,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  _ElectiveCodeHighlight(
                                    code: c.courseCode.isNotEmpty
                                        ? c.courseCode
                                        : c.courseSeq,
                                  ),
                                  Text(
                                    ' · $modN',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: context.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            ScoreBadge(
                              text: c.score.isNotEmpty ? c.score : '—',
                              tone: BadgeTone.high,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${c.credits}cr',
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
              if (ea.inProgressCourses.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '${ctrl.t('elec.inProgHead')}: ${ea.inProgressCourses.map((c) => c.courseName).join('、')}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: BegiNingColors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (ea.failedCourses.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${ctrl.t('elec.failedHead')}: ${ea.failedCourses.map((c) => c.courseName).join('、')}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: context.dangerColor,
                    ),
                  ),
                ),
              if (ea.duplicateCourses.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${ctrl.t('elec.dupHead')}: ${ea.duplicateCourses.map((c) => c.courseName).join('、')}',
                    style: TextStyle(fontSize: 11.5, color: context.warnColor),
                  ),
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
                title: ctrl.t('elec.catTitle'),
                trailing: Text(
                  ctrl.t('elec.catCount', {'n': d.electiveCatalog.length}),
                  style: TextStyle(fontSize: 11, color: context.textMuted),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 9),
                      decoration: BoxDecoration(
                        color: context.surfaceColor,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: ctrl.catalogFilter,
                          isExpanded: true,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.textPrimary,
                          ),
                          items: [
                            DropdownMenuItem(
                              value: 'auto',
                              child: Text(ctrl.t('elec.catFilterAuto')),
                            ),
                            DropdownMenuItem(
                              value: 'all',
                              child: Text(ctrl.t('elec.catFilterAll')),
                            ),
                            DropdownMenuItem(
                              value: 'natural',
                              child: Text('${ctrl.t('elec.modNat')} (1)'),
                            ),
                            DropdownMenuItem(
                              value: 'humanities',
                              child: Text('${ctrl.t('elec.modHum')} (2)'),
                            ),
                            DropdownMenuItem(
                              value: 'arts',
                              child: Text('${ctrl.t('elec.modArt')} (3)'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) ctrl.setCatalogFilter(v);
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 34,
                      child: TextField(
                        onChanged: ctrl.setCatalogQuery,
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          hintText: ctrl.t('elec.catSearch'),
                          filled: true,
                          fillColor: context.canvasColor,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(9),
                            borderSide: BorderSide(color: context.borderColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(9),
                            borderSide: const BorderSide(
                              color: BegiNingColors.accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (catList.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    ctrl.t('grades.empty'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.textMuted),
                  ),
                )
              else
                ...() {
                  final slice = catList.take(40).toList();
                  return List.generate(slice.length, (i) {
                    final c = slice[i];
                    final done =
                        passedCodes.contains(c.baseCode) ||
                        passedNames.contains(c.courseName);
                    final prog = progCodes.contains(c.baseCode);
                    final modN = c.category == 'natural'
                        ? ctrl.t('elec.modNat')
                        : (c.category == 'humanities'
                              ? ctrl.t('elec.modHum')
                              : ctrl.t('elec.modArt'));
                    return SubtleRowTile(
                      margin: EdgeInsets.only(
                        bottom: i == slice.length - 1 ? 0 : 8,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  c.courseName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              ScoreBadge(
                                text: done
                                    ? ctrl.t('elec.catPassedTag')
                                    : (prog ? ctrl.t('elec.catProgTag') : modN),
                                tone: prog ? BadgeTone.mid : BadgeTone.pass,
                                fontSize: 10.5,
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _ElectiveCodeHighlight(code: c.courseSeq),
                              Text(
                                ' · ${c.teacher}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: context.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${c.schedule} (${c.weeks}w)',
                            style: TextStyle(
                              fontSize: 11,
                              color: context.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          if (c.requirement.isNotEmpty)
                            Text(
                              '⚠ ${c.requirement}',
                              style: TextStyle(
                                fontSize: 11,
                                color: context.warnColor,
                              ),
                            ),
                        ],
                      ),
                    );
                  });
                }(),
            ],
          ),
        ),
        const SizedBox(height: 12),
        DisclaimerBanner(text: ctrl.t('elec.disclaimer')),
      ],
    );
  }
}

class _SummaryPair extends StatelessWidget {
  const _SummaryPair({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: TextStyle(fontSize: 12, color: context.textSecondary),
        children: [
          TextSpan(text: '$label: '),
          TextSpan(
            text: value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: context.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _SimpleMetricCard extends StatelessWidget {
  const _SimpleMetricCard({
    required this.label,
    required this.val,
    required this.sub,
    this.borderColor,
    this.valueColor,
  });

  final String label;
  final String val;
  final String sub;
  final Color? borderColor;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderRadius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      borderColor: borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.2,
              color: context.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              val,
              style: context.serifStyle(
                fontSize: 21,
                height: 1.15,
                fontWeight: FontWeight.w500,
                color: valueColor ?? context.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              height: 1.2,
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EligRow extends StatelessWidget {
  const _EligRow({required this.label, required this.text, required this.tone});

  final String label;
  final String text;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13)),
          ScoreBadge(text: text, tone: tone, fontSize: 12),
        ],
      ),
    );
  }
}

class _SimChip extends StatelessWidget {
  const _SimChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? context.accentSoft : context.canvasColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? BegiNingColors.accent : context.borderColor,
          ),
        ),
        child: Text(
          '${active ? '✓' : '○'} $label',
          style: TextStyle(
            fontSize: 11.8,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            color: active ? BegiNingColors.accent : context.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _TrackTab extends StatelessWidget {
  const _TrackTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: active ? context.surfaceColor : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: active ? context.textPrimary : context.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _ElectiveCodeHighlight extends StatelessWidget {
  const _ElectiveCodeHighlight({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final s = code.trim();
    if (s.isEmpty) {
      return Text(
        '—',
        style: TextStyle(fontSize: 11, color: context.textMuted),
      );
    }
    if (s.length >= 3 && (s[2] == '1' || s[2] == '2' || s[2] == '3')) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            s.substring(0, 2),
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 11,
              color: context.textMuted,
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            padding: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: context.accentSoft,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              s[2],
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: BegiNingColors.accent,
              ),
            ),
          ),
          Text(
            s.substring(3),
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 11,
              color: context.textMuted,
            ),
          ),
        ],
      );
    }
    return Text(
      s,
      style: TextStyle(
        fontFamily: 'monospace',
        fontSize: 11,
        color: context.textMuted,
      ),
    );
  }
}
