import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../state/portal_controller.dart';
import '../../widgets/common_ui.dart';

class ExamsTab extends StatelessWidget {
  const ExamsTab({super.key, required this.ctrl});

  final PortalController ctrl;

  @override
  Widget build(BuildContext context) {
    final d = ctrl.dashboard!;
    final items = d.exams.items;
    final cets = d.exams.cetScores.isNotEmpty
        ? d.exams.cetScores
        : d.grades.cetScores;
    final regs = d.exams.externalRegistrations;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(title: ctrl.t('exams.finalTitle')),
              const SizedBox(height: 10),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    ctrl.t('exams.empty'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13.5, color: context.textMuted),
                  ),
                )
              else
                ...List.generate(items.length, (i) {
                  final e = items[i];
                  var badge = ctrl.t('exams.done');
                  var tone = BadgeTone.pass;
                  if (e.daysLeft == 0) {
                    badge = ctrl.t('exams.today');
                    tone = BadgeTone.mid;
                  } else if (e.daysLeft != null && e.daysLeft! > 0) {
                    badge = ctrl.t('exams.inDays', {'n': e.daysLeft});
                    tone = BadgeTone.high;
                  }
                  return SubtleRowTile(
                    margin: EdgeInsets.only(
                      bottom: i == items.length - 1 ? 0 : 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                e.courseName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ScoreBadge(text: badge, tone: tone),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${e.date} ${e.time}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: context.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${e.room.isNotEmpty ? e.room : '—'}${e.seat.isNotEmpty ? ' · #${e.seat}' : ''}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: context.textMuted,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        if (cets.isNotEmpty || regs.isNotEmpty) ...[
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(title: ctrl.t('exams.cetTitle')),
                const SizedBox(height: 10),
                ...List.generate(cets.length, (i) {
                  final c = cets[i];
                  final isLast = i == cets.length - 1 && regs.isEmpty;
                  return SubtleRowTile(
                    margin: EdgeInsets.only(bottom: isLast ? 0 : 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.subject,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                c.semester,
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
                        ScoreBadge(text: c.score, tone: BadgeTone.high),
                      ],
                    ),
                  );
                }),
                ...List.generate(regs.length, (i) {
                  final r = regs[i];
                  return SubtleRowTile(
                    margin: EdgeInsets.only(
                      bottom: i == regs.length - 1 ? 0 : 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.subject,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                r.signupTime,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: context.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          r.examTime.isNotEmpty ? r.examTime : '已报名',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
        CreditFooter(lang: ctrl.lang),
      ],
    );
  }
}
