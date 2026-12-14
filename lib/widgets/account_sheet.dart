import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/theme.dart';
import '../services/api_client.dart';
import '../state/portal_controller.dart';
import 'common_ui.dart';

Future<void> showAccountSheet(
  BuildContext context,
  PortalController ctrl,
) async {
  if (!ctrl.dashboard!.session.upstreamAlive) {
    unawaited(ctrl.refreshCaptcha());
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.surfaceColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _AccountSheetBody(ctrl: ctrl),
  );
}

class _AccountSheetBody extends StatefulWidget {
  const _AccountSheetBody({required this.ctrl});

  final PortalController ctrl;

  @override
  State<_AccountSheetBody> createState() => _AccountSheetBodyState();
}

class _AccountSheetBodyState extends State<_AccountSheetBody> {
  final _pwdCtrl = TextEditingController();
  final _capCtrl = TextEditingController();
  bool _submitting = false;
  String? _errorMsg;
  String? _updateNote;
  bool _updateNoteIsError = false;
  bool _updateShowDirectDownload = false;

  @override
  void dispose() {
    _pwdCtrl.dispose();
    _capCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitReconnect() async {
    if (_pwdCtrl.text.isEmpty || _capCtrl.text.trim().isEmpty) return;
    setState(() {
      _submitting = true;
      _errorMsg = null;
    });
    try {
      await widget.ctrl.reconnectUpstream(
        password: _pwdCtrl.text,
        captcha: _capCtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMsg = (widget.ctrl.lang == 'en' && e.messageEn != null)
            ? e.messageEn!
            : e.message;
      });
      _capCtrl.clear();
      unawaited(widget.ctrl.refreshCaptcha());
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _errorMsg = e.toString());
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _handleCheckUpdate() async {
    final ctrl = widget.ctrl;
    setState(() {
      _updateNote = null;
      _updateNoteIsError = false;
      _updateShowDirectDownload = false;
    });
    final res = await ctrl.checkForUpdates(manual: true);
    if (!mounted) return;

    switch (res.status) {
      case UpdateCheckStatus.updateAvailable:
        final info = res.update;
        if (info != null) {
          await showAppUpdateDialog(context, ctrl, info);
        }
      case UpdateCheckStatus.upToDate:
        setState(() {
          _updateNote =
              '✓ ${ctrl.t('sheet.upToDate', {'v': ctrl.currentAppVersion})}';
          _updateNoteIsError = false;
          _updateShowDirectDownload = false;
        });
      case UpdateCheckStatus.unsupported:
        setState(() {
          _updateNote = ctrl.t('sheet.updateUnsupported');
          _updateNoteIsError = false;
          _updateShowDirectDownload = true;
        });
      case UpdateCheckStatus.error:
        if (ctrl.availableUpdate != null) {
          await showAppUpdateDialog(context, ctrl, ctrl.availableUpdate!);
          return;
        }
        setState(() {
          _updateNote = ctrl.t('update.checkFailed', {
            'err': res.errorMessage ?? 'Network error',
          });
          _updateNoteIsError = true;
          _updateShowDirectDownload = true;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.ctrl,
      builder: (context, _) {
        final ctrl = widget.ctrl;
        final d = ctrl.dashboard;
        if (d == null) return const SizedBox.shrink();
        final sess = d.session;
        final prof = d.profile;
        final alive = sess.upstreamAlive;
        final devCnt = sess.activeDevices;
        final statusText = alive
            ? (devCnt > 1
                  ? ctrl.t('sheet.onlineMulti', {'n': devCnt})
                  : ctrl.t('sheet.online'))
            : ctrl.t('sheet.cached');

        return Padding(
          padding: EdgeInsets.only(
            left: 18,
            right: 18,
            top: 12,
            bottom: MediaQuery.of(context).viewInsets.bottom + 18,
          ),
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
                      ctrl.t('sheet.account'),
                      style: context.serifStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TopPillButton(
                      padding: EdgeInsets.zero,
                      onTap: () => Navigator.of(context).pop(),
                      child: const Icon(Icons.close, size: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SubtleRowTile(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            prof.name.isNotEmpty ? prof.name : sess.studentName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            sess.studentId,
                            style: TextStyle(
                              fontSize: 13,
                              color: context.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          prof.college,
                          prof.major,
                          prof.campus,
                        ].where((s) => s.isNotEmpty).join(' · '),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: context.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '● $statusText',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: alive ? context.okColor : context.warnColor,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!alive) ...[
                  if (_errorMsg != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: context.dangerBgColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _errorMsg!,
                        style: TextStyle(
                          color: context.dangerColor,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                  Text(
                    ctrl.t('login.pwd'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  TextField(
                    controller: _pwdCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: context.canvasColor,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 10,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    ctrl.t('login.captcha'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _capCtrl,
                          maxLength: 6,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: context.canvasColor,
                            counterText: '',
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: ctrl.refreshCaptcha,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 118,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: context.borderColor),
                          ),
                          alignment: Alignment.center,
                          child: ctrl.captchaBytes != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(9),
                                  child: Image.memory(
                                    ctrl.captchaBytes!,
                                    fit: BoxFit.contain,
                                  ),
                                )
                              : const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                  if (ctrl.syncing) ...[
                    const SizedBox(height: 10),
                    SyncProgressStrip(
                      percent: ctrl.syncPercent,
                      label: ctrl.syncMessage,
                      inlineCard: true,
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 44,
                    child: FilledButton(
                      onPressed: _submitting ? null : _submitReconnect,
                      style: FilledButton.styleFrom(
                        backgroundColor: BegiNingColors.accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(ctrl.t('sheet.reconnect')),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.palette_outlined, size: 20),
                  title: Text(
                    ctrl.t('sheet.theme'),
                    style: const TextStyle(fontSize: 13.5),
                  ),
                  trailing: SegmentedButton<String>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      side: BorderSide(color: context.borderColor),
                      selectedBackgroundColor: context.accentSoft,
                      selectedForegroundColor: BegiNingColors.accent,
                      visualDensity: VisualDensity.compact,
                    ),
                    segments: [
                      ButtonSegment(
                        value: 'system',
                        label: Text(
                          ctrl.t('theme.system'),
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                      ButtonSegment(
                        value: 'light',
                        label: Text(
                          ctrl.t('theme.light'),
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                      ButtonSegment(
                        value: 'dark',
                        label: Text(
                          ctrl.t('theme.dark'),
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ],
                    selected: {ctrl.themePref},
                    onSelectionChanged: (sel) => ctrl.setThemePref(sel.first),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.translate, size: 20),
                  title: Text(
                    ctrl.t('sheet.lang'),
                    style: const TextStyle(fontSize: 13.5),
                  ),
                  trailing: OutlinedButton(
                    onPressed: ctrl.toggleLang,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: context.borderColor),
                      foregroundColor: BegiNingColors.accent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: Text(
                      ctrl.lang == 'zh' ? '切换为 English' : 'Switch to 中文',
                    ),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.dns_outlined, size: 20),
                  title: Text(
                    ctrl.t('sheet.server'),
                    style: const TextStyle(fontSize: 13.5),
                  ),
                  subtitle: Text(
                    ctrl.serverUrl,
                    style: TextStyle(fontSize: 11.5, color: context.textMuted),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showServerConfigDialog(context, ctrl),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.system_update_outlined, size: 20),
                  title: Text(
                    ctrl.t('sheet.update'),
                    style: const TextStyle(fontSize: 13.5),
                  ),
                  subtitle: Text(
                    ctrl.checkingUpdate
                        ? ctrl.t('sheet.checkingUpdate')
                        : ctrl.availableUpdate != null
                        ? ctrl.t('sheet.newVerAvail', {
                            'cur': ctrl.currentAppVersion,
                            'latest': ctrl.availableUpdate!.displayVersion,
                          })
                        : ctrl.t('sheet.currentVer', {
                            'v': ctrl.currentAppVersion,
                            'b': ctrl.currentAppBuild,
                          }),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: ctrl.availableUpdate != null
                          ? BegiNingColors.accent
                          : context.textMuted,
                      fontWeight: ctrl.availableUpdate != null
                          ? FontWeight.w600
                          : FontWeight.w400,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  trailing: ctrl.checkingUpdate
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : ctrl.availableUpdate != null
                      ? const ScoreBadge(
                          text: 'NEW',
                          tone: BadgeTone.mid,
                          fontSize: 11,
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: ctrl.checkingUpdate ? null : _handleCheckUpdate,
                ),
                if (_updateNote != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: _updateNoteIsError
                          ? context.dangerBgColor
                          : context.subtleColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _updateNoteIsError
                            ? context.dangerColor.withValues(alpha: 0.25)
                            : context.borderColor,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _updateNote!,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              color: _updateNoteIsError
                                  ? context.dangerColor
                                  : context.textSecondary,
                            ),
                          ),
                        ),
                        if (_updateShowDirectDownload) ...[
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () {
                              final uri = AppConfig.resolveSafeExternalUri(
                                AppConfig.defaultApkDownloadPath,
                                ctrl.serverUrl,
                              );
                              if (uri != null) {
                                unawaited(
                                  launchUrl(
                                    uri,
                                    mode: LaunchMode.externalApplication,
                                  ),
                                );
                              }
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: BegiNingColors.accent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              ctrl.t('sheet.openDownload'),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: OutlinedButton(
                    onPressed: () async {
                      Navigator.of(context).pop();
                      await ctrl.signOut();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.dangerColor,
                      side: BorderSide(
                        color: context.dangerColor.withValues(alpha: 0.35),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: Text(ctrl.t('sheet.logout')),
                  ),
                ),
                CreditFooter(lang: ctrl.lang),
              ],
            ),
          ),
        );
      },
    );
  }
}
