import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../models/portal_models.dart';
import '../../state/portal_controller.dart';
import '../../widgets/common_ui.dart';

class BA24Tab extends StatelessWidget {
  const BA24Tab({super.key, required this.ctrl});

  final PortalController ctrl;

  @override
  Widget build(BuildContext context) {
    final audit = ctrl.dashboard?.ba24Audit;
    if (audit == null || !audit.eligible) {
      return const SizedBox.shrink();
    }

    final major = audit.majorElective;
    final pers = audit.personalized;
    final majOfferings = audit.knownOfferings
        .where((o) => o.module == 'major_elective')
        .toList();
    final perOfferings = audit.knownOfferings
        .where((o) => o.module == 'personalized')
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
      children: [
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ScoreBadge(
                      text: '✦ ${ctrl.t('ba24.cohortBadge')}',
                      tone: BadgeTone.mid,
                    ),
                    GestureDetector(
                      onTap: () => ctrl.openGradesSubtab('electives'),
                      child: Text(
                        ctrl.t('ba24.jumpGenElec'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: BegiNingColors.accent,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                audit.hasInProgressSync
                    ? ctrl.t('ba24.sub')
                    : ctrl.t('ba24.syncHint'),
                style: TextStyle(fontSize: 12, color: context.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _ModuleAuditCard(
          ctrl: ctrl,
          title: ctrl.t('ba24.majorTitle'),
          targetDesc: ctrl.t('ba24.majorTarget'),
          mod: major,
          extraFooter: Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: context.subtleColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: context.borderStrongColor),
            ),
            child: Text(
              '${ctrl.t('ba24.exclTitle')}：${audit.excludedItems.isNotEmpty ? audit.excludedItems.map((e) => '${e.courseName}(${e.credits}分)').join('、') : ctrl.t('ba24.exclFallback')}',
              style: TextStyle(fontSize: 11.5, color: context.textSecondary),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ModuleAuditCard(
          ctrl: ctrl,
          title: ctrl.t('ba24.persTitle'),
          targetDesc: ctrl.t('ba24.persTarget'),
          mod: pers,
          practiceSection: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              Text(
                ctrl.t('ba24.practiceTitle'),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.15,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: audit.practiceItems
                    .map(
                      (p) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: context.subtleColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${p.name} (${p.credits}必)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            ScoreBadge(
                              text: p.recognized
                                  ? ctrl.t('ba24.practiceDone')
                                  : ctrl.t('ba24.practicePending'),
                              tone: p.recognized
                                  ? BadgeTone.high
                                  : BadgeTone.pass,
                              fontSize: 10.5,
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(title: ctrl.t('ba24.refTitle')),
              const SizedBox(height: 4),
              Text(
                ctrl.t('ba24.refSub'),
                style: TextStyle(fontSize: 11.5, color: context.textMuted),
              ),
              const SizedBox(height: 8),
              Text(
                ctrl.t('ba24.refMajor'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              _OfferingChips(ctrl: ctrl, list: majOfferings),
              const SizedBox(height: 10),
              Text(
                ctrl.t('ba24.refPers'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              _OfferingChips(ctrl: ctrl, list: perOfferings),
            ],
          ),
        ),
        const SizedBox(height: 12),
        DisclaimerBanner(text: ctrl.t('ba24.disclaimer')),
        CreditFooter(lang: ctrl.lang),
      ],
    );
  }
}

class _ModuleAuditCard extends StatelessWidget {
  const _ModuleAuditCard({
    required this.ctrl,
    required this.title,
    required this.targetDesc,
    required this.mod,
    this.practiceSection,
    this.extraFooter,
  });

  final PortalController ctrl;
  final String title;
  final String targetDesc;
  final BA24ModuleSummary mod;
  final Widget? practiceSection;
  final Widget? extraFooter;

  @override
  Widget build(BuildContext context) {
    final target = mod.targetCredits > 0 ? mod.targetCredits : 1.0;
    final earnedRatio = (mod.earnedCredits / target).clamp(0.0, 1.0);
    final inProgRatio = (mod.inProgressCredits / target).clamp(
      0.0,
      1.0 - earnedRatio,
    );

    return AppCard(
      padding: const EdgeInsets.all(14),
      borderColor: mod.projectedMet
          ? context.okColor.withValues(alpha: 0.38)
          : BegiNingColors.accent.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: context.serifStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      targetDesc,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: context.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              ScoreBadge(
                text: mod.projectedMet
                    ? ctrl.t('ba24.statusMet')
                    : ctrl.t('ba24.statusShort', {
                        'cr': mod.projectedShortfall,
                        'n': mod.projectedMissingCourses,
                      }),
                tone: mod.projectedMet ? BadgeTone.high : BadgeTone.mid,
              ),
            ],
          ),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              style: TextStyle(color: context.textPrimary),
              children: [
                TextSpan(
                  text: '${mod.projectedCredits}',
                  style: context.serifStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w600,
                    height: 1.08,
                  ),
                ),
                TextSpan(
                  text: ' / ${mod.targetCredits} 分',
                  style: TextStyle(fontSize: 13, color: context.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // 1:1 `.m-ba24-track` with diagonal stripes for in-progress credits
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: context.subtleColor,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: context.borderColor),
            ),
            clipBehavior: Clip.antiAlias,
            child: LayoutBuilder(
              builder: (_, box) {
                return Row(
                  children: [
                    if (earnedRatio > 0)
                      Container(
                        width: box.maxWidth * earnedRatio,
                        color: context.okColor,
                      ),
                    if (inProgRatio > 0)
                      CustomPaint(
                        size: Size(box.maxWidth * inProgRatio, 8),
                        painter: _StripeProgressPainter(
                          color: BegiNingColors.accent,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  '${ctrl.t('ba24.earnedLabel', {'cr': mod.earnedCredits})} · ${ctrl.t('ba24.inProgLabel', {'cr': mod.inProgressCredits})}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: context.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  mod.earnedMet
                      ? ctrl.t('ba24.earnedOnlyDone')
                      : ctrl.t('ba24.earnedOnlyNote', {
                          'cr': mod.earnedShortfall,
                          'n': mod.earnedMissingCourses,
                        }),
                  style: TextStyle(fontSize: 11.5, color: context.textMuted),
                ),
              ],
            ),
          ),
          if (mod.oddCreditTrap) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: context.warnBgColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: context.warnColor.withValues(alpha: 0.28),
                ),
              ),
              child: Text(
                ctrl.t('ba24.oddTrap', {'cr': mod.projectedShortfall}),
                style: TextStyle(fontSize: 11.8, color: context.warnColor),
              ),
            ),
          ],
          ?practiceSection,
          _courseList(
            context,
            ctrl.t('ba24.secEarned'),
            mod.earnedCourses,
            BadgeTone.high,
            ctrl.t('ba24.emptyEarned'),
          ),
          _courseList(
            context,
            ctrl.t('ba24.secInProg'),
            mod.inProgressCourses,
            BadgeTone.mid,
            ctrl.t('ba24.emptyInProg'),
          ),
          ?extraFooter,
        ],
      ),
    );
  }

  Widget _courseList(
    BuildContext context,
    String title,
    List<BA24CourseRecord> list,
    BadgeTone tone,
    String emptyText,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$title (${list.length})',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          if (list.isEmpty)
            Text(
              emptyText,
              style: TextStyle(fontSize: 12, color: context.textMuted),
            )
          else
            ...List.generate(list.length, (i) {
              final c = list[i];
              return SubtleRowTile(
                margin: EdgeInsets.only(bottom: i == list.length - 1 ? 0 : 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.courseName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${c.semester.isNotEmpty ? c.semester : '本学期在修'} · ${c.courseCode.isNotEmpty ? c.courseCode : c.courseSeq} · ${c.credits}分',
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
                    ScoreBadge(
                      text: c.score.isNotEmpty ? c.score : '在修',
                      tone: tone,
                      fontSize: 11,
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _StripeProgressPainter extends CustomPainter {
  _StripeProgressPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = color.withValues(alpha: 0.36),
    );
    final stripePaint = Paint()
      ..color = color.withValues(alpha: 0.72)
      ..strokeWidth = 4;
    for (var x = -size.height; x < size.width + size.height; x += 10) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        stripePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StripeProgressPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _OfferingChips extends StatelessWidget {
  const _OfferingChips({required this.ctrl, required this.list});

  final PortalController ctrl;
  final List<BA24KnownOffering> list;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: list.map((o) {
        final tag = o.status == 'earned'
            ? ctrl.t('ba24.tagEarned')
            : (o.status == 'in_progress'
                  ? ctrl.t('ba24.tagInProg')
                  : ctrl.t('ba24.tagUnselected'));
        final (bg, bd, fg) = switch (o.status) {
          'earned' => (
            context.okBgColor,
            context.okColor.withValues(alpha: 0.35),
            context.okColor,
          ),
          'in_progress' => (
            context.accentSoft,
            BegiNingColors.accent.withValues(alpha: 0.4),
            BegiNingColors.accent,
          ),
          _ => (
            context.canvasColor,
            context.borderColor,
            context.textSecondary,
          ),
        };
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: bd),
          ),
          child: Text(
            '${o.courseName} ${o.credits}分 · $tag',
            style: TextStyle(
              fontSize: 11.5,
              color: fg,
              fontWeight: o.status != 'unselected'
                  ? FontWeight.w500
                  : FontWeight.w400,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        );
      }).toList(),
    );
  }
}
