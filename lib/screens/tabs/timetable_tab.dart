import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import '../../core/theme.dart';
import '../../models/portal_models.dart';
import '../../state/portal_controller.dart';
import '../../widgets/common_ui.dart';

class TimetableTab extends StatelessWidget {
  const TimetableTab({super.key, required this.ctrl});

  final PortalController ctrl;

  DateTime? _parseIsoLocal(String iso) {
    final parts = iso.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  String _fmtMD(DateTime d) =>
      '${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';

  String _fmtIso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _showCourseSheet(
    BuildContext context,
    List<CourseItem> group,
    List<String> daysFull,
    Map<int, DateTime> colDates,
  ) async {
    final first = group.first;
    final dt = colDates[first.day];
    final dtSuffix = dt != null ? ' (${_fmtMD(dt)})' : '';

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: context.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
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
                    Text(
                      ctrl.t('sheet.courseInfo'),
                      style: context.serifStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TopPillButton(
                      padding: EdgeInsets.zero,
                      onTap: () => Navigator.of(ctx).pop(),
                      child: const Icon(Icons.close, size: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...List.generate(group.length, (i) {
                  final c = group[i];
                  return SubtleRowTile(
                    margin: EdgeInsets.only(
                      bottom: i == group.length - 1 ? 0 : 10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.courseName,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _DetailLine(
                          label: ctrl.t('sheet.room'),
                          value: c.room.isNotEmpty ? c.room : '—',
                        ),
                        _DetailLine(
                          label: ctrl.t('sheet.teacher'),
                          value: c.teacher.isNotEmpty ? c.teacher : '—',
                        ),
                        _DetailLine(
                          label: ctrl.t('sheet.time'),
                          value:
                              '${(c.day >= 1 && c.day <= 7) ? daysFull[c.day - 1] : ''}$dtSuffix · ${c.startPeriod}-${c.endPeriod}${ctrl.t('tt.unit')} ${c.timeRange.isNotEmpty ? '(${c.timeRange})' : ''}',
                        ),
                        _DetailLine(
                          label: ctrl.t('sheet.weeks'),
                          value: c.weeksText.isNotEmpty ? c.weeksText : '—',
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${ctrl.t('sheet.code')}：${c.courseCode.isNotEmpty ? c.courseCode : '—'}',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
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
  }

  @override
  Widget build(BuildContext context) {
    final d = ctrl.dashboard!;
    final tt = d.timetable;
    final curW = tt.currentWeek ?? 0;
    final totalW = tt.totalWeeks > 0 ? tt.totalWeeks : 18;
    final w1Mon = _parseIsoLocal(tt.week1Monday);
    final todayIso = _fmtIso(DateTime.now());
    final daysShort = ctrl.lang == 'en'
        ? AppI18n.daysShortEn
        : AppI18n.daysShortZh;
    final daysFull = ctrl.lang == 'en'
        ? AppI18n.daysFullEn
        : AppI18n.daysFullZh;

    final colDates = <int, DateTime>{};
    var weekDatesText = '';
    if (w1Mon != null && ctrl.selectedWeek > 0) {
      final wm = w1Mon.add(Duration(days: (ctrl.selectedWeek - 1) * 7));
      final ws = wm.add(const Duration(days: 6));
      weekDatesText = '${wm.year}.${_fmtMD(wm)} – ${_fmtMD(ws)}';
      for (var i = 1; i <= 7; i++) {
        colDates[i] = wm.add(Duration(days: i - 1));
      }
    } else if (w1Mon != null) {
      final se = w1Mon.add(Duration(days: totalW * 7 - 1));
      weekDatesText = '${w1Mon.year}.${_fmtMD(w1Mon)} – ${_fmtMD(se)}';
    }

    final courses = ctrl.selectedWeek == 0
        ? tt.courses
        : tt.courses
              .where(
                (c) => c.weeks.isEmpty || c.weeks.contains(ctrl.selectedWeek),
              )
              .toList();

    final colorMap = <String, int>{};
    var cIdx = 0;
    for (final c in tt.courses) {
      if (!colorMap.containsKey(c.courseName)) {
        colorMap[c.courseName] = cIdx++ % 6;
      }
    }

    final weekTitle = ctrl.selectedWeek == 0
        ? ctrl.t('tt.allWeeks')
        : (ctrl.selectedWeek == curW
              ? ctrl.t('tt.curWeekN', {'n': ctrl.selectedWeek})
              : ctrl.t('tt.weekN', {'n': ctrl.selectedWeek}));

    final selectedSem = d.semesters.any((s) => s.id == ctrl.selectedSemester)
        ? ctrl.selectedSemester
        : (d.semesters.isNotEmpty ? d.semesters.first.id : null);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
      children: [
        // 1:1 `.m-tt-bar`
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Container(
                height: 34,
                constraints: const BoxConstraints(maxWidth: 168),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: context.borderColor),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedSem,
                    isExpanded: true,
                    icon: Icon(
                      Icons.keyboard_arrow_down,
                      size: 18,
                      color: context.textSecondary,
                    ),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: context.textPrimary,
                    ),
                    items: d.semesters
                        .map(
                          (s) => DropdownMenuItem<String>(
                            value: s.id,
                            child: Text(
                              ctrl.lang == 'zh'
                                  ? s.label
                                  : (s.labelEn.isNotEmpty
                                        ? s.labelEn
                                        : s.label),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        unawaited(ctrl.selectSemester(val));
                      }
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // 1:1 `.m-seg`
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: context.subtleColor,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: context.borderColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _SegTab(
                    label: ctrl.t('tt.weekView'),
                    active: !ctrl.dayViewMode,
                    onTap: () => ctrl.setDayView(false),
                  ),
                  _SegTab(
                    label: ctrl.t('tt.dayView'),
                    active: ctrl.dayViewMode,
                    onTap: () => ctrl.setDayView(true),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // 1:1 `.m-week-nav`
        AppCard(
          borderRadius: 12,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            children: [
              _StepSquareBtn(
                icon: Icons.chevron_left,
                enabled: ctrl.selectedWeek > 0,
                onTap: () => ctrl.setWeek(ctrl.selectedWeek - 1),
              ),
              Expanded(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          weekTitle,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (curW > 0 && ctrl.selectedWeek != curW) ...[
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => ctrl.setWeek(curW),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: context.accentSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                ctrl.t('tt.backNow'),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: BegiNingColors.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (weekDatesText.isNotEmpty)
                      Text(
                        weekDatesText,
                        style: TextStyle(
                          fontSize: 11,
                          color: context.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
              ),
              _StepSquareBtn(
                icon: Icons.chevron_right,
                enabled: ctrl.selectedWeek < totalW,
                onTap: () => ctrl.setWeek(ctrl.selectedWeek + 1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // 1:1 `.m-pills-scroll`
        SizedBox(
          height: 30,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: totalW + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final act = idx == ctrl.selectedWeek;
              final isC = idx > 0 && idx == curW;
              final lbl = idx == 0
                  ? ctrl.t('tt.shortAll')
                  : (isC
                        ? ctrl.t('tt.shortCur', {'n': idx})
                        : ctrl.t('tt.shortW', {'n': idx}));
              return GestureDetector(
                onTap: () => ctrl.setWeek(idx),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: act ? BegiNingColors.accent : context.surfaceColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: (act || isC)
                          ? BegiNingColors.accent
                          : context.borderColor,
                    ),
                  ),
                  child: Text(
                    lbl,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: act
                          ? Colors.white
                          : (isC
                                ? BegiNingColors.accent
                                : context.textSecondary),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onHorizontalDragEnd: (details) {
            final v = details.primaryVelocity ?? 0;
            if (v < -280) {
              ctrl.setWeek(ctrl.selectedWeek + 1);
            } else if (v > 280) {
              ctrl.setWeek(ctrl.selectedWeek - 1);
            }
          },
          child: ctrl.dayViewMode
              ? _buildDayView(context, courses, daysShort, daysFull, colDates)
              : _buildWeekMatrix(
                  context,
                  courses,
                  daysShort,
                  daysFull,
                  colDates,
                  todayIso,
                  colorMap,
                ),
        ),
        CreditFooter(lang: ctrl.lang),
      ],
    );
  }

  Widget _buildDayView(
    BuildContext context,
    List<CourseItem> courses,
    List<String> daysShort,
    List<String> daysFull,
    Map<int, DateTime> colDates,
  ) {
    final dayCourses = courses.where((c) => c.day == ctrl.selectedDay).toList()
      ..sort((a, b) => a.startPeriod.compareTo(b.startPeriod));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: List.generate(7, (idx) {
            final dIdx = idx + 1;
            final act = ctrl.selectedDay == dIdx;
            final dt = colDates[dIdx];
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: idx < 6 ? 4 : 0),
                child: InkWell(
                  onTap: () => ctrl.setSelectedDay(dIdx),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: act ? BegiNingColors.accent : context.surfaceColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: act
                            ? BegiNingColors.accent
                            : context.borderColor,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          daysShort[idx],
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: act ? Colors.white : context.textSecondary,
                          ),
                        ),
                        if (dt != null)
                          Text(
                            _fmtMD(dt),
                            style: TextStyle(
                              fontSize: 10,
                              color: act
                                  ? Colors.white.withValues(alpha: 0.88)
                                  : context.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 10),
        if (dayCourses.isEmpty)
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 26),
            child: Center(
              child: Text(
                ctrl.t('tt.emptyDay'),
                style: TextStyle(color: context.textMuted, fontSize: 13.5),
              ),
            ),
          )
        else
          AppCard(
            child: Column(
              children: List.generate(dayCourses.length, (i) {
                final c = dayCourses[i];
                return SubtleRowTile(
                  margin: EdgeInsets.only(
                    bottom: i == dayCourses.length - 1 ? 0 : 8,
                  ),
                  onTap: () =>
                      _showCourseSheet(context, [c], daysFull, colDates),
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
                                fontSize: 14.5,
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
                            if (c.weeksText.isNotEmpty)
                              Text(
                                c.weeksText,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: context.textMuted,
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
                              fontWeight: FontWeight.w700,
                              color: BegiNingColors.accent,
                              fontSize: 13.5,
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
            ),
          ),
      ],
    );
  }

  Widget _buildWeekMatrix(
    BuildContext context,
    List<CourseItem> courses,
    List<String> daysShort,
    List<String> daysFull,
    Map<int, DateTime> colDates,
    String todayIso,
    Map<String, int> colorMap,
  ) {
    final maxP = math.max(
      10,
      courses.fold<int>(0, (prev, c) => math.max(prev, c.endPeriod)),
    );
    const periodH = 46.0;
    const headerH = 44.0;
    const leftW = 24.0;

    final groups = <String, List<CourseItem>>{};
    for (final c in courses) {
      if (c.day < 1 || c.day > 7 || c.startPeriod <= 0) continue;
      final endP = c.endPeriod > 0 ? c.endPeriod : c.startPeriod;
      final key = '${c.day}:${c.startPeriod}:$endP';
      groups.putIfAbsent(key, () => []).add(c);
    }

    final cornerMonth = colDates[1] != null ? '${colDates[1]!.month}' : '';
    final palettes = context.coursePalettes;

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final dayW = (constraints.maxWidth - leftW) / 7;
              return Column(
                children: [
                  SizedBox(
                    height: headerH,
                    child: Row(
                      children: [
                        Container(
                          width: leftW,
                          height: headerH,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: context.subtleColor,
                            border: Border(
                              right: BorderSide(color: context.borderColor),
                              bottom: BorderSide(color: context.borderColor),
                            ),
                          ),
                          child: Text(
                            cornerMonth,
                            style: TextStyle(
                              fontSize: 10,
                              color: context.textMuted,
                            ),
                          ),
                        ),
                        ...List.generate(7, (idx) {
                          final dIdx = idx + 1;
                          final dt = colDates[dIdx];
                          final isToday = dt != null && _fmtIso(dt) == todayIso;
                          return Container(
                            width: dayW,
                            height: headerH,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isToday
                                  ? context.accentSoft
                                  : context.subtleColor,
                              border: Border(
                                right: dIdx < 7
                                    ? BorderSide(color: context.borderColor)
                                    : BorderSide.none,
                                bottom: BorderSide(color: context.borderColor),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  daysShort[idx],
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    height: 1.15,
                                    fontWeight: isToday
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: isToday
                                        ? BegiNingColors.accent
                                        : context.textSecondary,
                                  ),
                                ),
                                if (dt != null)
                                  Text(
                                    _fmtMD(dt),
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      height: 1.15,
                                      fontWeight: isToday
                                          ? FontWeight.w700
                                          : FontWeight.w400,
                                      color: isToday
                                          ? BegiNingColors.accent
                                          : context.textMuted,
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
                    ),
                  ),
                  SizedBox(
                    height: maxP * periodH,
                    child: Stack(
                      children: [
                        Column(
                          children: List.generate(maxP, (pIdx) {
                            final p = pIdx + 1;
                            return SizedBox(
                              height: periodH,
                              child: Row(
                                children: [
                                  Container(
                                    width: leftW,
                                    height: periodH,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: context.subtleColor,
                                      border: Border(
                                        right: BorderSide(
                                          color: context.borderColor,
                                        ),
                                        bottom: p < maxP
                                            ? BorderSide(
                                                color: context.borderColor,
                                              )
                                            : BorderSide.none,
                                      ),
                                    ),
                                    child: Text(
                                      '$p',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: context.textMuted,
                                      ),
                                    ),
                                  ),
                                  ...List.generate(7, (dZero) {
                                    final dIdx = dZero + 1;
                                    final dt = colDates[dIdx];
                                    final isToday =
                                        dt != null && _fmtIso(dt) == todayIso;
                                    return Container(
                                      width: dayW,
                                      height: periodH,
                                      decoration: BoxDecoration(
                                        color: isToday
                                            ? BegiNingColors.accent.withValues(
                                                alpha: 0.035,
                                              )
                                            : null,
                                        border: Border(
                                          right: dIdx < 7
                                              ? BorderSide(
                                                  color: context.borderColor,
                                                )
                                              : BorderSide.none,
                                          bottom: p < maxP
                                              ? BorderSide(
                                                  color: context.borderColor,
                                                )
                                              : BorderSide.none,
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            );
                          }),
                        ),
                        ...groups.values.map((grp) {
                          final first = grp.first;
                          final endP = first.endPeriod > 0
                              ? first.endPeriod
                              : first.startPeriod;
                          final span = math.max(
                            1,
                            endP - first.startPeriod + 1,
                          );
                          final pal = palettes[colorMap[first.courseName] ?? 0];
                          final shortRoom = first.room.replaceFirst(
                            RegExp(r'-\S+$'),
                            '',
                          );
                          return Positioned(
                            left: leftW + (first.day - 1) * dayW + 1.5,
                            top: (first.startPeriod - 1) * periodH + 1.5,
                            width: math.max(8, dayW - 3),
                            height: math.max(16, span * periodH - 3),
                            child: GestureDetector(
                              onTap: () => _showCourseSheet(
                                context,
                                grp,
                                daysFull,
                                colDates,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  color: pal.bg,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border(
                                    top: BorderSide(color: pal.top, width: 2),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${first.courseName}${grp.length > 1 ? ' +${grp.length - 1}' : ''}',
                                      maxLines: span >= 2 ? 3 : 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: pal.fg,
                                        fontSize: 10,
                                        height: 1.2,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (shortRoom.isNotEmpty)
                                      Text(
                                        shortRoom,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: pal.fg.withValues(alpha: 0.85),
                                          fontSize: 9.2,
                                          height: 1.15,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        if (courses.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              ctrl.t('tt.emptyWeek'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: context.textMuted),
            ),
          ),
      ],
    );
  }
}

class _SegTab extends StatelessWidget {
  const _SegTab({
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? context.surfaceColor : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: active ? context.textPrimary : context.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _StepSquareBtn extends StatelessWidget {
  const _StepSquareBtn({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: context.subtleColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: context.borderColor),
        ),
        child: Icon(
          icon,
          size: 18,
          color: enabled
              ? context.textPrimary
              : context.textPrimary.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label：',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.textSecondary,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontSize: 13, color: context.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
