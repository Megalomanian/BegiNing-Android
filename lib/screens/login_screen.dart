import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../services/api_client.dart';
import '../state/portal_controller.dart';
import '../widgets/common_ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.ctrl});

  final PortalController ctrl;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _sidCtrl = TextEditingController();
  final _pwdCtrl = TextEditingController();
  final _capCtrl = TextEditingController();

  Timer? _precheckTimer;
  bool _obscurePwd = true;
  bool _submitting = false;
  String? _errorMsg;
  String? _updatePopupInFlightKey;

  @override
  void initState() {
    super.initState();
    _sidCtrl.text = widget.ctrl.lastStudentId;
  }

  @override
  void dispose() {
    _precheckTimer?.cancel();
    _sidCtrl.dispose();
    _pwdCtrl.dispose();
    _capCtrl.dispose();
    super.dispose();
  }

  void _onSidChanged(String value) {
    widget.ctrl.forceManualCaptcha = false;
    _precheckTimer?.cancel();
    _precheckTimer = Timer(const Duration(milliseconds: 260), () {
      unawaited(widget.ctrl.checkFastAttach(value));
    });
  }

  Future<void> _submit() async {
    final sid = _sidCtrl.text.trim();
    final pwd = _pwdCtrl.text;
    final usingFast =
        widget.ctrl.fastAttachAvailable && !widget.ctrl.forceManualCaptcha;
    final cap = _capCtrl.text.trim();

    if (sid.isEmpty || pwd.isEmpty) {
      setState(
        () => _errorMsg = widget.ctrl.lang == 'en'
            ? 'Enter ID and password'
            : '请输入学号与密码',
      );
      return;
    }
    if (!usingFast && cap.isEmpty) {
      setState(
        () =>
            _errorMsg = widget.ctrl.lang == 'en' ? 'Enter CAPTCHA' : '请输入图形验证码',
      );
      return;
    }

    setState(() {
      _submitting = true;
      _errorMsg = null;
    });

    try {
      await widget.ctrl.signIn(studentId: sid, password: pwd, captcha: cap);
    } on ApiException catch (e) {
      if (!mounted) return;
      final msg =
          (widget.ctrl.lang == 'en' &&
              e.messageEn != null &&
              e.messageEn!.isNotEmpty)
          ? e.messageEn!
          : e.message;
      setState(() => _errorMsg = msg);
      if (e.errorType == 'need_captcha') {
        widget.ctrl.enableManualCaptcha();
      } else if (!usingFast) {
        _capCtrl.clear();
        unawaited(widget.ctrl.refreshCaptcha());
      }
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _errorMsg = e.toString());
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Widget _fieldLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: context.textSecondary,
        ),
      ),
    );
  }

  InputDecoration _fieldDecor(BuildContext context, {Widget? suffixIcon}) {
    return InputDecoration(
      filled: true,
      fillColor: context.canvasColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      constraints: const BoxConstraints(minHeight: 44),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: context.borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: BegiNingColors.accent, width: 1.3),
      ),
      suffixIcon: suffixIcon,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final usingFast = ctrl.fastAttachAvailable && !ctrl.forceManualCaptcha;
    final pendingUpdate = ctrl.pendingAutoUpdate;
    if (pendingUpdate != null &&
        _updatePopupInFlightKey != pendingUpdate.versionKey) {
      _updatePopupInFlightKey = pendingUpdate.versionKey;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(showAppUpdateDialog(context, ctrl, pendingUpdate));
      });
    }

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 42,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 430),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TopPillButton(
                              onTap: () =>
                                  showServerConfigDialog(context, ctrl),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.dns_outlined,
                                    size: 13,
                                    color: context.textMuted,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    Uri.tryParse(ctrl.serverUrl)?.host ??
                                        ctrl.t('login.serverSetting'),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: context.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                TopPillButton(
                                  onTap: ctrl.toggleLang,
                                  child: Text(ctrl.lang == 'zh' ? 'EN' : '中'),
                                ),
                                const SizedBox(width: 8),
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
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: context.borderColor,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.04,
                                      ),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Image.asset(
                                  'assets/icon.png',
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              ctrl.t('login.title'),
                              textAlign: TextAlign.center,
                              style: context.serifStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              ctrl.t('login.subtitle'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: context.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 24),
                            AppCard(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (_errorMsg != null) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      margin: const EdgeInsets.only(bottom: 12),
                                      decoration: BoxDecoration(
                                        color: context.dangerBgColor,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        _errorMsg!,
                                        style: TextStyle(
                                          color: context.dangerColor,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                  _fieldLabel(context, ctrl.t('login.sid')),
                                  TextField(
                                    controller: _sidCtrl,
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.next,
                                    onChanged: _onSidChanged,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                    decoration: _fieldDecor(context),
                                  ),
                                  const SizedBox(height: 14),
                                  _fieldLabel(context, ctrl.t('login.pwd')),
                                  TextField(
                                    controller: _pwdCtrl,
                                    obscureText: _obscurePwd,
                                    textInputAction: usingFast
                                        ? TextInputAction.done
                                        : TextInputAction.next,
                                    onSubmitted: usingFast
                                        ? (_) => _submit()
                                        : null,
                                    style: const TextStyle(fontSize: 16),
                                    decoration: _fieldDecor(
                                      context,
                                      suffixIcon: IconButton(
                                        onPressed: () => setState(
                                          () => _obscurePwd = !_obscurePwd,
                                        ),
                                        icon: Icon(
                                          _obscurePwd
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          size: 19,
                                          color: context.textMuted,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  if (usingFast) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 9,
                                      ),
                                      margin: const EdgeInsets.only(bottom: 12),
                                      decoration: BoxDecoration(
                                        color: context.okBgColor,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: context.okColor.withValues(
                                            alpha: 0.25,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '● ${ctrl.t('login.fastAttach')}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                height: 1.4,
                                                color: context.okColor,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          GestureDetector(
                                            onTap: ctrl.enableManualCaptcha,
                                            child: Text(
                                              ctrl.t('login.useCaptcha'),
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: context.textSecondary,
                                                decoration:
                                                    TextDecoration.underline,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ] else ...[
                                    _fieldLabel(
                                      context,
                                      ctrl.t('login.captcha'),
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _capCtrl,
                                            maxLength: 6,
                                            textInputAction:
                                                TextInputAction.done,
                                            onSubmitted: (_) => _submit(),
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontFeatures: [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                            decoration: _fieldDecor(context)
                                                .copyWith(counterText: ''),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        InkWell(
                                          onTap: ctrl.loadingCaptcha
                                              ? null
                                              : ctrl.refreshCaptcha,
                                          borderRadius: BorderRadius.circular(
                                            11,
                                          ),
                                          child: Container(
                                            width: 118,
                                            height: 44,
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(11),
                                              border: Border.all(
                                                color: context.borderColor,
                                              ),
                                            ),
                                            alignment: Alignment.center,
                                            child: ctrl.loadingCaptcha
                                                ? const SizedBox(
                                                    width: 18,
                                                    height: 18,
                                                    child:
                                                        CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                        ),
                                                  )
                                                : ctrl.captchaBytes != null
                                                ? ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          10,
                                                        ),
                                                    child: Image.memory(
                                                      ctrl.captchaBytes!,
                                                      fit: BoxFit.contain,
                                                    ),
                                                  )
                                                : Icon(
                                                    Icons.refresh,
                                                    color: context.textMuted,
                                                  ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                  ],
                                  if (ctrl.syncing) ...[
                                    SyncProgressStrip(
                                      percent: ctrl.syncPercent,
                                      label: ctrl.syncMessage.isNotEmpty
                                          ? ctrl.syncMessage
                                          : ctrl.t('sync.starting'),
                                      inlineCard: true,
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  SizedBox(
                                    height: 46,
                                    child: FilledButton(
                                      onPressed: _submitting ? null : _submit,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: BegiNingColors.accent,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        _submitting
                                            ? ctrl.t('login.submitting')
                                            : ctrl.t('login.submit'),
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        CreditFooter(lang: ctrl.lang),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
