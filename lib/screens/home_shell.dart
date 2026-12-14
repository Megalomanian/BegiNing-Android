import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../services/api_client.dart';
import '../state/portal_controller.dart';
import '../widgets/account_sheet.dart';
import '../widgets/common_ui.dart';
import 'tabs/ba24_tab.dart';
import 'tabs/exams_tab.dart';
import 'tabs/grades_tab.dart';
import 'tabs/overview_tab.dart';
import 'tabs/timetable_tab.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.ctrl});

  final PortalController ctrl;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  String? _autoPopupInFlightId;
  String? _updatePopupInFlightKey;

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSync(BuildContext context) async {
    try {
      await widget.ctrl.triggerSync(force: true);
    } on ApiException catch (e) {
      if (!context.mounted) return;
      if (e.statusCode == 409) {
        unawaited(showAccountSheet(context, widget.ctrl));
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
    final ctrl = widget.ctrl;
    final d = ctrl.dashboard;
    if (d == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (ctrl.syncing) {
      if (!_spinCtrl.isAnimating) {
        unawaited(_spinCtrl.repeat());
      }
    } else {
      if (_spinCtrl.isAnimating) {
        _spinCtrl.stop();
        _spinCtrl.reset();
      }
    }

    final showBa24 = ctrl.isBA24Eligible;
    final activeIdx = (!showBa24 && ctrl.tabIndex >= 4) ? 0 : ctrl.tabIndex;
    final rawName = d.profile.name.isNotEmpty
        ? d.profile.name
        : d.session.studentName;
    final shortName = rawName.isNotEmpty
        ? (rawName.length > 4 ? rawName.substring(0, 4) : rawName)
        : d.session.studentId;

    final tabs = <Widget>[
      OverviewTab(ctrl: ctrl),
      TimetableTab(ctrl: ctrl),
      ExamsTab(ctrl: ctrl),
      GradesTab(ctrl: ctrl),
      if (showBa24) BA24Tab(ctrl: ctrl),
    ];

    final navItems = <({IconData icon, String label})>[
      (icon: Icons.grid_view_outlined, label: ctrl.t('nav.overview')),
      (icon: Icons.calendar_today_outlined, label: ctrl.t('nav.timetable')),
      (icon: Icons.access_time, label: ctrl.t('nav.exams')),
      (icon: Icons.menu_book_outlined, label: ctrl.t('nav.grades')),
      if (showBa24)
        (icon: Icons.check_box_outlined, label: ctrl.t('nav.baElectives')),
    ];

    final showSyncBar = ctrl.syncing || ctrl.syncDoneBanner;
    final pendingUpdate = ctrl.pendingAutoUpdate;
    final pendingAnn = ctrl.pendingAutoAnnouncement;
    if (pendingUpdate != null &&
        _updatePopupInFlightKey != pendingUpdate.versionKey) {
      _updatePopupInFlightKey = pendingUpdate.versionKey;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(showAppUpdateDialog(context, ctrl, pendingUpdate));
      });
    } else if (pendingUpdate == null &&
        pendingAnn != null &&
        _autoPopupInFlightId != pendingAnn.id) {
      _autoPopupInFlightId = pendingAnn.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(showPromoAnnouncementDialog(context, ctrl, pendingAnn));
      });
    }

    return Scaffold(
      body: Column(
        children: [
          // 1:1 `.m-topbar`
          Container(
            decoration: BoxDecoration(
              color: context.elevatedColor,
              border: Border(bottom: BorderSide(color: context.borderColor)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(color: context.borderColor),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Image.asset(
                                'assets/icon.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Text(
                              ctrl.t('app.brand'),
                              style: context.serifStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (d.announcement != null) ...[
                              TopPillButton(
                                tooltip: 'Notice',
                                padding: EdgeInsets.zero,
                                onTap: () {
                                  unawaited(
                                    showPromoAnnouncementDialog(
                                      context,
                                      ctrl,
                                      d.announcement!,
                                    ),
                                  );
                                },
                                child: const Text(
                                  '✦',
                                  style: TextStyle(
                                    color: BegiNingColors.accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            TopPillButton(
                              tooltip: 'Sync',
                              padding: EdgeInsets.zero,
                              onTap: ctrl.syncing
                                  ? null
                                  : () => _handleSync(context),
                              child: RotationTransition(
                                turns: _spinCtrl,
                                child: Icon(
                                  Icons.sync,
                                  size: 16,
                                  color: context.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            TopPillButton(
                              onTap: ctrl.toggleLang,
                              child: Text(ctrl.lang == 'zh' ? 'EN' : '中'),
                            ),
                            const SizedBox(width: 6),
                            TopPillButton(
                              padding: EdgeInsets.zero,
                              onTap: ctrl.cycleTheme,
                              child: Icon(
                                ctrl.themePref == 'dark'
                                    ? Icons.nights_stay_outlined
                                    : ctrl.themePref == 'light'
                                    ? Icons.wb_sunny_outlined
                                    : Icons.brightness_auto_outlined,
                                size: 16,
                                color: context.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            TopPillButton(
                              onTap: () => showAccountSheet(context, ctrl),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: d.session.upstreamAlive
                                          ? context.okColor
                                          : context.warnColor,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(shortName),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (showSyncBar) ...[
                      const SizedBox(height: 8),
                      SyncProgressStrip(
                        percent: ctrl.syncPercent,
                        label: ctrl.syncMessage.isNotEmpty
                            ? ctrl.syncMessage
                            : ctrl.t('sync.starting'),
                        isDone: ctrl.syncDoneBanner,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(index: activeIdx, children: tabs),
          ),
          // 1:1 `.m-tabbar`
          Container(
            decoration: BoxDecoration(
              color: context.elevatedColor,
              border: Border(top: BorderSide(color: context.borderColor)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  children: List.generate(navItems.length, (i) {
                    final item = navItems[i];
                    final selected = i == activeIdx;
                    final color = selected
                        ? BegiNingColors.accent
                        : context.textMuted;
                    return Expanded(
                      child: InkWell(
                        onTap: () => ctrl.setTab(i),
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(item.icon, size: 21, color: color),
                              const SizedBox(height: 3),
                              Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: showBa24 ? 10.2 : 11,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: color,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
