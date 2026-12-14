import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../models/portal_models.dart';
import '../state/portal_controller.dart';
import 'common_ui.dart';

String _formatCredit(double v) =>
    v.truncateToDouble() == v ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

String _warningCountsSummary(
  PortalController ctrl,
  AcademicWarningReport report,
) {
  if (report.redlineCount > 0 && report.todoCount > 0) {
    return ctrl.t('warn.summaryCounts', {
      'r': report.redlineCount,
      't': report.todoCount,
    });
  }
  if (report.redlineCount > 0) {
    return ctrl.t('warn.summaryRedlineOnly', {'r': report.redlineCount});
  }
  if (report.todoCount > 0) {
    return ctrl.t('warn.summaryTodoOnly', {'t': report.todoCount});
  }
  return '';
}

class _WarnPill extends StatelessWidget {
  const _WarnPill({required this.text, required this.fg, required this.bg});

  final String text;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Compact Overview card — rendered ONLY when `report.hasAlert` is true.
class AcademicWarningOverviewCard extends StatelessWidget {
  const AcademicWarningOverviewCard({
    super.key,
    required this.ctrl,
    required this.report,
  });

  final PortalController ctrl;
  final AcademicWarningReport report;

  @override
  Widget build(BuildContext context) {
    if (!report.hasAlert || report.alerts.isEmpty) {
      return const SizedBox.shrink();
    }
    final isCrit = report.status == 'critical';
    final accent = isCrit ? context.dangerColor : context.warnColor;
    final tintBg = isCrit ? context.dangerBgColor : context.warnBgColor;
    final badgeText = isCrit
        ? ctrl.t('warn.badgeCritical')
        : ctrl.t('warn.badgeUrgent');
    final first = report.alerts.first;
    final countsText = _warningCountsSummary(ctrl, report);

    return AppCard(
      padding: EdgeInsets.zero,
      borderColor: accent.withValues(alpha: 0.34),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [tintBg, context.surfaceColor],
        stops: const [0.0, 0.72],
      ),
      onTap: () => unawaited(showAcademicWarningSheet(context, ctrl, report)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Container(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: accent, width: 4)),
          ),
          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _WarnPill(
                    text: '${isCrit ? '●' : '▲'} $badgeText',
                    fg: accent,
                    bg: tintBg,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$countsText · ${ctrl.t('warn.viewDetail')}',
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: context.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                first.title(ctrl.lang),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                first.summary(ctrl.lang),
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: context.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact clickable self-check bar placed inside the Official Transcript subtab.
class AcademicWarningStatusBar extends StatelessWidget {
  const AcademicWarningStatusBar({
    super.key,
    required this.ctrl,
    required this.report,
  });

  final PortalController ctrl;
  final AcademicWarningReport report;

  @override
  Widget build(BuildContext context) {
    if (!report.isDisplayable) {
      return const SizedBox.shrink();
    }
    final Color fg;
    final Color bg;
    final String label;
    if (report.status == 'critical') {
      fg = context.dangerColor;
      bg = context.dangerBgColor;
      label = ctrl.t('warn.barCritical', {
        'n': report.redlineCount > 0 ? report.redlineCount : 1,
      });
    } else if (report.status == 'urgent') {
      fg = context.warnColor;
      bg = context.warnBgColor;
      label = ctrl.t('warn.barUrgent', {
        'n': report.todoCount > 0 ? report.todoCount : 1,
      });
    } else {
      fg = context.okColor;
      bg = context.okBgColor;
      label = ctrl.t('warn.barOk');
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => unawaited(showAcademicWarningSheet(context, ctrl, report)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: fg.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                ctrl.t('warn.viewDetail'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showAcademicWarningSheet(
  BuildContext context,
  PortalController ctrl,
  AcademicWarningReport report,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.surfaceColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _AcademicWarningSheetBody(ctrl: ctrl, report: report),
  );
}

class _AcademicWarningSheetBody extends StatelessWidget {
  const _AcademicWarningSheetBody({required this.ctrl, required this.report});

  final PortalController ctrl;
  final AcademicWarningReport report;

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.sizeOf(context).height * 0.85;
    final Color statusFg;
    final Color statusBg;
    final String badgeText;
    if (report.status == 'critical') {
      statusFg = context.dangerColor;
      statusBg = context.dangerBgColor;
      badgeText = ctrl.t('warn.badgeCritical');
    } else if (report.status == 'urgent') {
      statusFg = context.warnColor;
      statusBg = context.warnBgColor;
      badgeText = ctrl.t('warn.badgeUrgent');
    } else {
      statusFg = context.okColor;
      statusBg = context.okBgColor;
      badgeText = ctrl.t('warn.badgeOk');
    }

    final dg = report.degreeGpa;
    final gpaText = dg.currentGpa != null
        ? dg.currentGpa!.toStringAsFixed(2)
        : '—';

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: context.borderStrongColor,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 10, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    ctrl.t('warn.sheetTitle'),
                    style: context.serifStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, size: 20),
                  color: context.textSecondary,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.borderColor),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Status Hero
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: statusFg.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _WarnPill(
                              text: badgeText,
                              fg: statusFg,
                              bg: context.surfaceColor.withValues(alpha: 0.72),
                            ),
                            if (report.hasAlert)
                              Flexible(
                                child: Text(
                                  _warningCountsSummary(ctrl, report),
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: statusFg,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (!report.hasAlert) ...[
                          const SizedBox(height: 6),
                          Text(
                            ctrl.t('warn.heroOk'),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: context.textPrimary,
                            ),
                          ),
                        ],
                        if (report.clearedHistoryCount > 0) ...[
                          const SizedBox(height: 6),
                          Text(
                            ctrl.t('warn.clearedHistory', {
                              'n': report.clearedHistoryCount,
                            }),
                            style: TextStyle(
                              fontSize: 12,
                              color: context.okColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Active Alerts
                  if (report.alerts.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _SheetSectionHead(title: ctrl.t('warn.secAlerts')),
                    const SizedBox(height: 8),
                    ...report.alerts.map((a) {
                      final isCrit = a.severity == 'critical';
                      final c = isCrit
                          ? context.dangerColor
                          : context.warnColor;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: context.subtleColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(color: c, width: 3),
                              ),
                            ),
                            padding: const EdgeInsets.all(11),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  a.title(ctrl.lang),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: context.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  a.summary(ctrl.lang),
                                  style: TextStyle(
                                    fontSize: 12.2,
                                    height: 1.48,
                                    color: context.textSecondary,
                                  ),
                                ),
                                if (a.ruleRef(ctrl.lang).isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    a.ruleRef(ctrl.lang),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: context.textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],

                  // Upcoming Make-up Exams
                  if (report.upcomingMakeups.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _SheetSectionHead(
                      title: ctrl.t('warn.secMakeups'),
                      trailing: '${report.upcomingMakeups.length}',
                    ),
                    const SizedBox(height: 8),
                    ...report.upcomingMakeups.map((m) {
                      final badge = m.daysLeft == 0
                          ? ctrl.t('exams.today')
                          : (m.daysLeft != null
                                ? ctrl.t('exams.inDays', {'n': m.daysLeft})
                                : m.examType);
                      final loc = [
                        if (m.room.isNotEmpty) m.room else '—',
                        if (m.seat.isNotEmpty) '#${m.seat}',
                      ].join(' ');
                      return SubtleRowTile(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.courseName,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${m.date.isNotEmpty ? m.date : '—'} ${m.time} · $loc',
                                    style: TextStyle(
                                      fontSize: 11.8,
                                      color: context.textSecondary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            _WarnPill(
                              text: badge,
                              fg: context.warnColor,
                              bg: context.warnBgColor,
                            ),
                          ],
                        ),
                      );
                    }),
                    Text(
                      ctrl.t('warn.makeupTip'),
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.45,
                        color: context.warnColor,
                      ),
                    ),
                  ],

                  // Uncleared Failed Courses
                  if (report.unclearedFailures.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _SheetSectionHead(
                      title: ctrl.t('warn.secUncleared'),
                      trailing:
                          '${report.unclearedCount} · ${_formatCredit(report.unclearedCredits)} cr',
                    ),
                    const SizedBox(height: 8),
                    ...report.unclearedFailures.map((f) {
                      final policyText = f.retakePolicy == 'must_retake'
                          ? ctrl.t('warn.policyMust')
                          : (f.retakePolicy == 'optional_replace'
                                ? ctrl.t('warn.policyOpt')
                                : ctrl.t('warn.policyMajorElec'));
                      return SubtleRowTile(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    f.courseName,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${f.category.isNotEmpty ? f.category : '—'} · ${_formatCredit(f.credits)} cr · ${f.latestSemester} (${f.latestScore.isNotEmpty ? f.latestScore : '—'})',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: context.textSecondary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            _WarnPill(
                              text: policyText,
                              fg: f.isCompulsory
                                  ? context.dangerColor
                                  : context.warnColor,
                              bg: f.isCompulsory
                                  ? context.dangerBgColor
                                  : context.warnBgColor,
                            ),
                          ],
                        ),
                      );
                    }),
                    if (report.retakeLimitExceeded)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: context.warnBgColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          ctrl.t('warn.retakeCapTip', {
                            'n': report.unclearedCount,
                            'm': report.retakeLimitPerTerm > 0
                                ? report.retakeLimitPerTerm
                                : 4,
                          }),
                          style: TextStyle(
                            fontSize: 11.8,
                            height: 1.45,
                            color: context.warnColor,
                          ),
                        ),
                      )
                    else
                      Text(
                        ctrl.t('warn.retakeScoreTip'),
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.45,
                          color: context.textMuted,
                        ),
                      ),
                  ],

                  // Degree GPA 2.0 & CET-4 Check
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.subtleColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                ctrl.t('warn.secDegree'),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: context.textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              gpaText,
                              style: context.serifStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: dg.redlineTriggered
                                    ? context.dangerColor
                                    : context.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        if (dg.safetyMargin != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            dg.belowThreshold
                                ? ctrl.t('warn.degMarginLow', {
                                    'm': dg.safetyMargin!.toStringAsFixed(2),
                                  })
                                : ctrl.t('warn.degMarginOk', {
                                    'm': dg.safetyMargin!.toStringAsFixed(2),
                                  }),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: dg.belowThreshold
                                  ? context.dangerColor
                                  : context.okColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                        if (dg.belowThreshold) ...[
                          const SizedBox(height: 6),
                          if (dg.cet4Exempt && dg.cet4Score != null)
                            Text(
                              ctrl.t('warn.degCet4Passed', {
                                'cet': dg.cet4Score!.round(),
                              }),
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.45,
                                color: context.okColor,
                              ),
                            )
                          else if (dg.isForeignLangMajor)
                            Text(
                              ctrl.t('warn.degForeign'),
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.45,
                                color: context.warnColor,
                              ),
                            )
                          else
                            Text(
                              ctrl.t('warn.degCet4Missing'),
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.45,
                                color: context.warnColor,
                              ),
                            ),
                          if (dg.recoveryNeededGpa != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              ctrl.t('warn.degRecovery', {
                                'next': _formatCredit(
                                  dg.recoveryNextCredits > 0
                                      ? dg.recoveryNextCredits
                                      : 20,
                                ),
                                'need': dg.recoveryNeededGpa!.toStringAsFixed(
                                  2,
                                ),
                              }),
                              style: TextStyle(
                                fontSize: 11.8,
                                color: context.textSecondary,
                              ),
                            ),
                          ] else if (dg.recoveryNeedsRetake) ...[
                            const SizedBox(height: 4),
                            Text(
                              ctrl.t('warn.degRecoveryRetake'),
                              style: TextStyle(
                                fontSize: 11.8,
                                color: context.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),

                  // Academic-Year Credit Ratios
                  if (report.yearlyRisks.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _SheetSectionHead(title: ctrl.t('warn.secYearly')),
                    const SizedBox(height: 8),
                    ...report.yearlyRisks.map((y) {
                      Color barColor = context.okColor;
                      Color tagFg = context.okColor;
                      Color tagBg = context.okBgColor;
                      var tagText = ctrl.t('warn.yearTagOk');
                      if (y.level == 'demotion_1_2') {
                        barColor = context.dangerColor;
                        if (y.allClearedLater && !y.activeRisk) {
                          tagText = ctrl.t('warn.yearTagCleared');
                        } else {
                          tagFg = context.dangerColor;
                          tagBg = context.dangerBgColor;
                          tagText = ctrl.t('warn.yearTagDemotion');
                        }
                      } else if (y.level == 'warning_1_3') {
                        barColor = context.warnColor;
                        if (y.allClearedLater && !y.activeRisk) {
                          tagText = ctrl.t('warn.yearTagCleared');
                        } else {
                          tagFg = context.dangerColor;
                          tagBg = context.dangerBgColor;
                          tagText = ctrl.t('warn.yearTagWarning');
                        }
                      }
                      final ratio = (y.earnedPercent / 100.0).clamp(0.0, 1.0);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    y.isCurrentYear
                                        ? '${y.schoolYear} · ${ctrl.t('warn.yearTagCurrent')}'
                                        : y.schoolYear,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.2,
                                      fontWeight: FontWeight.w600,
                                      color: context.textPrimary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _WarnPill(text: tagText, fg: tagFg, bg: tagBg),
                              ],
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 6,
                                backgroundColor: context.borderColor,
                                color: barColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              ctrl.t('warn.yearEarnedFmt', {
                                'earn': _formatCredit(y.earnedCredits),
                                'att': _formatCredit(y.attemptedCredits),
                                'pct': y.failedPercent.toStringAsFixed(1),
                              }),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: context.textSecondary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],

                  const SizedBox(height: 6),
                  DisclaimerBanner(text: ctrl.t('warn.disclaimer')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetSectionHead extends StatelessWidget {
  const _SheetSectionHead({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: context.textPrimary,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: TextStyle(
              fontSize: 11.8,
              color: context.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
      ],
    );
  }
}
