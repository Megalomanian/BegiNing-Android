import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/theme.dart';
import '../models/portal_models.dart';
import '../state/portal_controller.dart';

enum BadgeTone { high, mid, pass, fail }

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(15),
    this.borderColor,
    this.backgroundColor,
    this.gradient,
    this.borderRadius = 16,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final Color? backgroundColor;
  final Gradient? gradient;
  final double borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final box = Container(
      decoration: BoxDecoration(
        color: gradient == null
            ? (backgroundColor ?? context.surfaceColor)
            : null,
        gradient: gradient,
        borderRadius: radius,
        border: Border.all(color: borderColor ?? context.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: context.isDark ? 0.22 : 0.035,
            ),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(onTap: onTap, borderRadius: radius, child: box),
    );
  }
}

/// 1:1 port of `.m-row-item` subtle rounded inner tile (`#F3F0E7` light / `#2F2E29` dark).
class SubtleRowTile extends StatelessWidget {
  const SubtleRowTile({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    this.margin = const EdgeInsets.only(bottom: 8),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    final inner = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.subtleColor,
        borderRadius: radius,
      ),
      child: child,
    );
    return Padding(
      padding: margin,
      child: onTap == null
          ? inner
          : Material(
              color: Colors.transparent,
              borderRadius: radius,
              child: InkWell(onTap: onTap, borderRadius: radius, child: inner),
            ),
    );
  }
}

/// 1:1 port of `.m-icon-btn` circular/pill button (`height: 32`, hairline border).
class TopPillButton extends StatelessWidget {
  const TopPillButton({
    super.key,
    required this.child,
    required this.onTap,
    this.tooltip,
    this.padding = const EdgeInsets.symmetric(horizontal: 9),
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? tooltip;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final btn = Material(
      color: context.surfaceColor,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 32,
          constraints: const BoxConstraints(minWidth: 32),
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: context.borderColor),
          ),
          alignment: Alignment.center,
          child: DefaultTextStyle.merge(
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.textSecondary,
            ),
            child: child,
          ),
        ),
      ),
    );
    if (tooltip != null) {
      return Tooltip(message: tooltip, child: btn);
    }
    return btn;
  }
}

class ScoreBadge extends StatelessWidget {
  const ScoreBadge({
    super.key,
    required this.text,
    required this.tone,
    this.fontSize = 12.5,
    this.padding = const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
  });

  final String text;
  final BadgeTone tone;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      BadgeTone.high => (context.okBgColor, context.okColor),
      BadgeTone.mid => (context.accentSoft, BegiNingColors.accent),
      BadgeTone.pass => (context.subtleColor, context.textSecondary),
      BadgeTone.fail => (context.dangerBgColor, context.dangerColor),
    };
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: context.serifStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class DisclaimerBanner extends StatelessWidget {
  const DisclaimerBanner({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.subtleColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 15, color: context.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.48,
                color: context.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SyncProgressStrip extends StatelessWidget {
  const SyncProgressStrip({
    super.key,
    required this.percent,
    required this.label,
    this.isDone = false,
    this.inlineCard = false,
  });

  final int percent;
  final String label;
  final bool isDone;
  final bool inlineCard;

  @override
  Widget build(BuildContext context) {
    final v = percent.clamp(0, 100);
    final accentColor = isDone ? context.okColor : BegiNingColors.accent;
    final textColor = isDone ? context.okColor : context.textSecondary;

    final inner = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: textColor,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$v%',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: accentColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: v / 100.0,
            minHeight: 5,
            backgroundColor: context.borderColor,
            valueColor: AlwaysStoppedAnimation<Color>(accentColor),
          ),
        ),
      ],
    );

    if (!inlineCard) return inner;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: context.subtleColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.borderColor),
      ),
      child: inner,
    );
  }
}

class CreditFooter extends StatelessWidget {
  const CreditFooter({super.key, required this.lang});

  final String lang;

  @override
  Widget build(BuildContext context) {
    final prefix = lang == 'en' ? 'By' : '作者';
    final icpNo = AppConfig.icpFilingNumber.trim();
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              InkWell(
                onTap: () {
                  unawaited(
                    launchUrl(
                      Uri.parse('https://github.com/Megalomanian/BegiNing'),
                      mode: LaunchMode.externalApplication,
                    ),
                  );
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.code, size: 14, color: context.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      'GitHub · BegiNing',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  '·',
                  style: TextStyle(fontSize: 12, color: context.textMuted),
                ),
              ),
              InkWell(
                onTap: () {
                  unawaited(
                    launchUrl(
                      Uri.parse('https://github.com/Megalomanian'),
                      mode: LaunchMode.externalApplication,
                    ),
                  );
                },
                child: Text(
                  '$prefix VioLina',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: context.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          if (icpNo.isNotEmpty) ...[
            const SizedBox(height: 6),
            InkWell(
              onTap: () {
                unawaited(
                  launchUrl(
                    Uri.parse(AppConfig.miitBeianUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                );
              },
              child: Text(
                icpNo,
                style: TextStyle(
                  fontSize: 11,
                  color: context.textMuted,
                  decoration: TextDecoration.underline,
                  decorationColor: context.borderStrongColor,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Future<void> showServerConfigDialog(
  BuildContext context,
  PortalController ctrl,
) async {
  final textCtrl = TextEditingController(text: ctrl.serverUrl);
  String? errorText;
  var testing = false;
  String? healthResult;

  await showDialog<void>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setLocal) {
          return AlertDialog(
            title: Text(ctrl.t('sheet.server')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: textCtrl,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: InputDecoration(
                    hintText: AppConfig.defaultServerUrl,
                    errorText: errorText,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    ActionChip(
                      label: const Text('生产线 (HTTPS)'),
                      backgroundColor: ctx.subtleColor,
                      side: BorderSide(color: ctx.borderColor),
                      onPressed: () {
                        setLocal(() {
                          textCtrl.text = AppConfig.defaultServerUrl;
                          errorText = null;
                          healthResult = null;
                        });
                      },
                    ),
                    ActionChip(
                      label: const Text('模拟器本地 (10.0.2.2)'),
                      backgroundColor: ctx.subtleColor,
                      side: BorderSide(color: ctx.borderColor),
                      onPressed: () {
                        setLocal(() {
                          textCtrl.text =
                              'http://10.0.2.2:18580'; // audit:allow SEC-01
                          errorText = null;
                          healthResult = null;
                        });
                      },
                    ),
                  ],
                ),
                if (healthResult != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    healthResult!,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: healthResult!.startsWith('✓')
                          ? ctx.okColor
                          : ctx.dangerColor,
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: testing
                    ? null
                    : () async {
                        final err = AppConfig.validateServerUrl(textCtrl.text);
                        if (err != null) {
                          setLocal(() => errorText = err);
                          return;
                        }
                        setLocal(() {
                          errorText = null;
                          testing = true;
                          healthResult = null;
                        });
                        try {
                          final ok = await ctrl.testServerHealth(textCtrl.text);
                          if (!ctx.mounted) return;
                          setLocal(() {
                            testing = false;
                            healthResult = ok
                                ? '✓ /api/health OK'
                                : '✗ Unexpected response';
                          });
                        } on Object catch (e) {
                          if (!ctx.mounted) return;
                          setLocal(() {
                            testing = false;
                            healthResult = '✗ $e';
                          });
                        }
                      },
                child: Text(testing ? '...' : '测试连通'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(ctrl.lang == 'en' ? 'Cancel' : '取消'),
              ),
              FilledButton(
                onPressed: () async {
                  final err = AppConfig.validateServerUrl(textCtrl.text);
                  if (err != null) {
                    setLocal(() => errorText = err);
                    return;
                  }
                  await ctrl.updateServerUrl(textCtrl.text);
                  if (!ctx.mounted) return;
                  Navigator.of(ctx).pop();
                },
                child: Text(ctrl.lang == 'en' ? 'Save' : '保存'),
              ),
            ],
          );
        },
      );
    },
  );
  textCtrl.dispose();
}

Future<void> showPromoAnnouncementDialog(
  BuildContext context,
  PortalController ctrl,
  PromoAnnouncement ann,
) async {
  final isEn = ctrl.lang == 'en';
  final badge = (isEn && ann.badgeEn.isNotEmpty) ? ann.badgeEn : ann.badgeZh;
  final title = (isEn && ann.titleEn.isNotEmpty) ? ann.titleEn : ann.titleZh;
  final body = (isEn && ann.bodyEn.isNotEmpty) ? ann.bodyEn : ann.bodyZh;
  final ctaLabel = (isEn && ann.ctaLabelEn.isNotEmpty)
      ? ann.ctaLabelEn
      : (ann.ctaLabelZh.isNotEmpty
            ? ann.ctaLabelZh
            : (isEn ? 'Open →' : '立即前往 →'));
  final dismissLabel = (isEn && ann.dismissLabelEn.isNotEmpty)
      ? ann.dismissLabelEn
      : (ann.dismissLabelZh.isNotEmpty
            ? ann.dismissLabelZh
            : (isEn ? 'Got it' : '我知道了'));
  final ctaUri = AppConfig.resolveSafeExternalUri(ann.ctaUrl, ctrl.serverUrl);
  final paragraphs = body
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();

  await showDialog<void>(
    context: context,
    builder: (ctx) {
      return Dialog(
        backgroundColor: ctx.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: ctx.borderColor),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (badge.isNotEmpty)
                      ScoreBadge(text: '✦ $badge', tone: BadgeTone.mid),
                    const Spacer(),
                    TopPillButton(
                      padding: EdgeInsets.zero,
                      onTap: () => Navigator.of(ctx).pop(),
                      child: Icon(
                        Icons.close,
                        size: 15,
                        color: ctx.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (title.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: ctx.serifStyle(
                      fontSize: 19.5,
                      fontWeight: FontWeight.w600,
                      height: 1.32,
                    ),
                  ),
                ],
                if (paragraphs.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < paragraphs.length; i++) ...[
                            if (i > 0) const SizedBox(height: 7),
                            Text(
                              paragraphs[i],
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.6,
                                color: ctx.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 42,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: ctx.subtleColor,
                            foregroundColor: ctx.textSecondary,
                            side: BorderSide(color: ctx.borderColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          child: Text(dismissLabel),
                        ),
                      ),
                    ),
                    if (ctaUri != null) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 1,
                        child: SizedBox(
                          height: 42,
                          child: FilledButton(
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              unawaited(
                                launchUrl(
                                  ctaUri,
                                  mode: LaunchMode.externalApplication,
                                ),
                              );
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: BegiNingColors.accent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            child: Text(
                              ctaLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  await ctrl.acknowledgePromo(ann);
}

Future<void> showAppUpdateDialog(
  BuildContext context,
  PortalController ctrl,
  AppUpdateInfo info,
) async {
  final isEn = ctrl.lang == 'en';
  final isForced = info.isForceRequiredFor(
    currentBuild: ctrl.currentAppBuild,
    currentVersion: ctrl.currentAppVersion,
  );
  final rawNotes = (isEn && info.changelogEn.trim().isNotEmpty)
      ? info.changelogEn
      : (info.changelogZh.trim().isNotEmpty
            ? info.changelogZh
            : ctrl.t('update.defaultNotes'));
  final paragraphs = rawNotes
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();

  final rawPrimary = info.downloadUrl.trim().isNotEmpty
      ? info.downloadUrl
      : AppConfig.defaultApkDownloadPath;
  final primaryUri =
      AppConfig.resolveSafeExternalUri(rawPrimary, ctrl.serverUrl) ??
      AppConfig.resolveSafeExternalUri(
        AppConfig.defaultApkDownloadPath,
        ctrl.serverUrl,
      );
  final rawFallback = info.fallbackUrl.trim().isNotEmpty
      ? info.fallbackUrl
      : AppConfig.fallbackReleasesUrl;
  final parsedFallback = AppConfig.resolveSafeExternalUri(
    rawFallback,
    ctrl.serverUrl,
  );
  final fallbackUri = (parsedFallback != null && parsedFallback != primaryUri)
      ? parsedFallback
      : null;

  var skipped = false;
  await showDialog<void>(
    context: context,
    barrierDismissible: !isForced,
    builder: (ctx) {
      return PopScope(
        canPop: !isForced,
        child: Dialog(
          backgroundColor: ctx.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: ctx.borderColor),
          ),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ScoreBadge(
                        text: isForced
                            ? '✦ ${ctrl.t('update.forceBadge')}'
                            : '✦ ${ctrl.t('update.badge')}',
                        tone: isForced ? BadgeTone.fail : BadgeTone.mid,
                      ),
                      const Spacer(),
                      if (!isForced)
                        TopPillButton(
                          padding: EdgeInsets.zero,
                          onTap: () => Navigator.of(ctx).pop(),
                          child: Icon(
                            Icons.close,
                            size: 15,
                            color: ctx.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    ctrl.t('update.title', {'ver': info.displayVersion}),
                    style: ctx.serifStyle(
                      fontSize: 19.5,
                      fontWeight: FontWeight.w600,
                      height: 1.32,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      ctrl.t('update.versionMeta', {
                        'cur': ctrl.currentAppVersion,
                        'latest': info.displayVersion,
                      }),
                      if (info.publishedAt.trim().isNotEmpty)
                        info.publishedAt.trim(),
                    ].join(' · '),
                    style: TextStyle(
                      fontSize: 12,
                      color: ctx.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (isForced) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: ctx.dangerBgColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        ctrl.t('update.forceHint'),
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: ctx.dangerColor,
                        ),
                      ),
                    ),
                  ],
                  if (paragraphs.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < paragraphs.length; i++) ...[
                              if (i > 0) const SizedBox(height: 6),
                              Text(
                                paragraphs[i],
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.58,
                                  color: ctx.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (!isForced) ...[
                        Expanded(
                          child: SizedBox(
                            height: 42,
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: ctx.subtleColor,
                                foregroundColor: ctx.textSecondary,
                                side: BorderSide(color: ctx.borderColor),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(11),
                                ),
                              ),
                              child: Text(ctrl.t('update.laterBtn')),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (primaryUri != null)
                        Expanded(
                          flex: isForced ? 1 : 2,
                          child: SizedBox(
                            height: 42,
                            child: FilledButton(
                              onPressed: () {
                                if (!isForced) {
                                  Navigator.of(ctx).pop();
                                }
                                unawaited(
                                  launchUrl(
                                    primaryUri,
                                    mode: LaunchMode.externalApplication,
                                  ),
                                );
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: BegiNingColors.accent,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(11),
                                ),
                              ),
                              child: Text(
                                ctrl.t('update.downloadBtn'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (!isForced || fallbackUri != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (!isForced)
                          TextButton(
                            onPressed: () {
                              skipped = true;
                              Navigator.of(ctx).pop();
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: ctx.textMuted,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              ctrl.t('update.skipBtn'),
                              style: const TextStyle(fontSize: 12),
                            ),
                          )
                        else
                          const SizedBox.shrink(),
                        if (fallbackUri != null)
                          TextButton(
                            onPressed: () {
                              unawaited(
                                launchUrl(
                                  fallbackUri,
                                  mode: LaunchMode.externalApplication,
                                ),
                              );
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: ctx.textSecondary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              ctrl.t('update.mirrorBtn'),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  if (skipped) {
    await ctrl.ignoreUpdateVersion(info);
  } else if (!isForced) {
    ctrl.dismissPendingUpdate();
  }
}
