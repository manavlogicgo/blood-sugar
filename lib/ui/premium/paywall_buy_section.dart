import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/premium/premium_controller.dart';
import '../../data/models/paywall_config_model.dart';
import '../../services/log_event_manager.dart';
import '../../services/remote_config_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_sheet.dart';
import 'paywall_texts.dart';
import 'premium_button.dart';

/// Plans, buy button, terms and links, fixed at the bottom of the paywall.
class PaywallBuySection extends StatelessWidget {
  const PaywallBuySection({super.key, required this.controller});
  final PremiumController controller;

  Future<void> _openViewAll(BuildContext context) async {
    LogEventManager.logPaywall('view_all_click');
    final closedBy = await showAppSheet<String>(
      context: context,
      builder: (_) =>
          PaywallDirection(child: _ViewAllSheet(controller: controller)),
    );
    if (closedBy == _bought) return;
    LogEventManager.logPaywall('view_all_close', {
      // Back, a swipe down or a tap outside give no result.
      'source': closedBy ?? 'system',
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // The texts may arrive from Remote Config together with the plans.
      controller.isLoadingPlans.value;
      final config = RemoteConfigService.paywall;
      final plans = controller.paywallPlans;
      final viewAll = remoteText(config.viewAllText('button_text'));
      final hasMore = controller.viewAllPlans.isNotEmpty && viewAll.isNotEmpty;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (plans.isEmpty && !hasMore)
            controller.isLoadingPlans.value
                ? Padding(
                    padding: EdgeInsets.symmetric(vertical: 24.h),
                    child: CircularProgressIndicator(color: AppColors.accent),
                  )
                : _PlansUnavailable(
                    onRetry: () {
                      LogEventManager.logPaywall('retry_click');
                      controller.loadPlans();
                    },
                  ),
          _PlansAndButton(
            controller: controller,
            source: 'paywall',
            plans: plans,
            selectedId: controller.selectedId.value,
            onSelect: (id) => controller.selectedId.value = id,
          ),
          if (hasMore)
            _FooterLink(
              text: viewAll,
              fontSize: FontSizes.text14,
              onTap: () => _openViewAll(context),
            ),
          _Links(controller: controller, text: config.text),
        ],
      );
    });
  }
}

/// What the sheet is closed with after buying.
const _bought = 'bought';

/// Every plan of `view_all` in Remote Config, with its own selection.
class _ViewAllSheet extends StatefulWidget {
  const _ViewAllSheet({required this.controller});
  final PremiumController controller;

  @override
  State<_ViewAllSheet> createState() => _ViewAllSheetState();
}

class _ViewAllSheetState extends State<_ViewAllSheet> {
  PremiumController get controller => widget.controller;

  late String _selectedId =
      RemoteConfigService.paywall.viewAll.selectedOf(controller.viewAllPlans) ??
      '';
  late final Worker _worker;

  @override
  void initState() {
    super.initState();
    // The paywall below shows the premium state.
    _worker = ever(controller.isPremium, (premium) {
      if (premium && mounted) Navigator.of(context).pop(_bought);
    });
  }

  @override
  void dispose() {
    _worker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = RemoteConfigService.paywall;
    return AppSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 34),
                alignment: Alignment.center,
                // Keeps a long title off the button.
                padding: const EdgeInsets.symmetric(horizontal: 36),
                child: Text(
                  remoteText(config.viewAllText('sheet_title')),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.primaryText,
                    fontSize: FontSizes.text20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              PositionedDirectional(
                top: 0,
                end: 0,
                child: _CloseButton(
                  label: remoteText(config.viewAllText('close_text')),
                  onTap: () => Navigator.of(context).pop('close_button'),
                ),
              ),
            ],
          ),
          SizedBox(height: 4.h),
          Text(
            remoteText(config.viewAllText('sheet_subtitle')),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: FontSizes.text12,
            ),
          ),
          SizedBox(height: 16.h),
          _PlansAndButton(
            controller: controller,
            source: 'plans_sheet',
            plans: controller.viewAllPlans,
            selectedId: _selectedId,
            onSelect: (id) => setState(() => _selectedId = id),
          ),
          _Links(controller: controller, text: config.viewAllText),
        ],
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.label, required this.onTap});

  /// Read by screen readers; the button itself is an icon.
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Material(
        color: AppColors.accent.withValues(alpha: 0.14),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: 34,
            child: Icon(
              Icons.close_rounded,
              size: 20,
              color: AppColors.primaryText,
            ),
          ),
        ),
      ),
    );
  }
}

/// Plan cards, the buy button, and the subtitle and terms of the selected plan.
class _PlansAndButton extends StatelessWidget {
  const _PlansAndButton({
    required this.controller,
    required this.source,
    required this.plans,
    required this.selectedId,
    required this.onSelect,
  });

  final PremiumController controller;

  /// Sent as `purchase_source`.
  final String source;
  final List<PaywallPlanConfig> plans;
  final String selectedId;
  final ValueChanged<String> onSelect;

  /// Follows the prices of Google Play and a running purchase.
  @override
  Widget build(BuildContext context) => Obx(_build);

  Widget _build() {
    final config = RemoteConfigService.paywall;
    final selected = plans.firstWhereOrNull((p) => p.productId == selectedId);
    final product = controller.planOf(selectedId);
    final busy = controller.isBusy.value;
    final canTap = selected != null && !busy;
    final texts = selected == null
        ? null
        : PlanCardTexts(selected, product, controller.monthlyPlan);
    final description = texts?.description ?? '';
    final button = [
      texts?.button ?? '',
      remoteText(config.text('cta_button_text')),
    ].firstWhere((text) => text.isNotEmpty, orElse: () => '');
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final plan in plans)
          Padding(
            padding: EdgeInsets.only(bottom: 8.h),
            child: _PlanCard(
              texts: PlanCardTexts(
                plan,
                controller.planOf(plan.productId),
                controller.monthlyPlan,
              ),
              selected: plan.productId == selectedId,
              onTap: () {
                LogEventManager.logPaywall('plan_select', {
                  ...controller.planDetails(plan.productId),
                  'purchase_source': source,
                });
                onSelect(plan.productId);
              },
            ),
          ),
        SizedBox(height: 2.h),
        // Of the selected plan, such as "3 days free, then $1.49/week".
        if (description.isNotEmpty) ...[
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.primaryText,
              fontSize: FontSizes.text12,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 6.h),
        ],
        if (button.isNotEmpty)
          PremiumButton(
            text: busy ? paywallStatus(AppStrings.pleaseWait) : button,
            enabled: canTap,
            onTap: canTap
                ? () {
                    LogEventManager.logPaywall('continue_click', {
                      ...controller.planDetails(selectedId),
                      'purchase_source': source,
                    });
                    product == null
                        ? controller.retryPrice(selectedId)
                        : controller.buy(product, source: source);
                  }
                : null,
          ),
        if (texts != null && texts.terms.isNotEmpty) ...[
          SizedBox(height: 6.h),
          Text(
            texts.terms,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: FontSizes.text11,
            ),
          ),
        ],
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.texts,
    required this.selected,
    required this.onTap,
  });

  final PlanCardTexts texts;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badge = texts.badge;
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(1.5.r),
          decoration: BoxDecoration(
            gradient: selected ? AppColors.premiumGradient : null,
            color: selected ? null : AppColors.dividerColor,
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.cardSurfaceElevated
                  : AppColors.cardSurface,
              borderRadius: BorderRadius.circular(14.5.r),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        texts.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.primaryText,
                          fontSize: FontSizes.text14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 3.h),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text.rich(
                          TextSpan(
                            text: texts.price,
                            children: [
                              TextSpan(
                                text: ' ${texts.priceNote}',
                                style: TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: FontSizes.text12,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: FontSizes.text17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (badge != null) ...[
                  SizedBox(width: 8.w),
                  PlanBadge(text: badge),
                ],
                SizedBox(width: 12.w),
                _RadioDot(selected: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20.r,
      height: 20.r,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? AppColors.accent : AppColors.mutedText,
          width: 1.5.r,
        ),
      ),
      child: selected
          ? Container(
              width: 11.r,
              height: 11.r,
              decoration: BoxDecoration(
                gradient: AppColors.premiumGradient,
                shape: BoxShape.circle,
              ),
            )
          : null,
    );
  }
}

/// Pill such as "SAVE 44%".
class PlanBadge extends StatelessWidget {
  const PlanBadge({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
      decoration: BoxDecoration(
        gradient: AppColors.premiumGradient,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: AppColors.onAccent,
          fontSize: FontSizes.text10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PlansUnavailable extends StatelessWidget {
  const _PlansUnavailable({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(Icons.wifi_off_rounded, color: AppColors.mutedText, size: 32),
          const SizedBox(height: 8),
          Text(
            paywallStatus(AppStrings.storeUnavailable),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: FontSizes.text14,
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(
              paywallStatus(AppStrings.retry),
              style: TextStyle(
                color: AppColors.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Restore, terms and privacy. [text] reads their Remote Config texts.
class _Links extends StatelessWidget {
  const _Links({required this.controller, required this.text});

  final PremiumController controller;
  final String? Function(String key) text;

  @override
  Widget build(BuildContext context) {
    final links = [
      ('restore', 'restore_text', controller.restore),
      ('terms', 'terms_text', () => openExternalUrl(termsAndConditionsUrl)),
      ('privacy', 'privacy_text', () => openExternalUrl(privacyPolicyUrl)),
    ].where((link) => text(link.$2) != null);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final (index, (name, key, open)) in links.indexed) ...[
          if (index > 0) const _FooterDivider(),
          Flexible(
            child: _FooterLink(
              text: remoteText(text(key)),
              onTap: () {
                LogEventManager.logPaywall('${name}_click');
                open();
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({required this.text, required this.onTap, this.fontSize});

  final String text;
  final VoidCallback onTap;

  /// [FontSizes.text11] when null.
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            style: TextStyle(
              color: AppColors.accent,
              fontSize: fontSize ?? FontSizes.text11,
              decoration: TextDecoration.underline,
              decorationColor: AppColors.accent,
            ),
          ),
        ),
      ),
    );
  }
}

class _FooterDivider extends StatelessWidget {
  const _FooterDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: Text(
        '|',
        style: TextStyle(
          color: AppColors.mutedText,
          fontSize: FontSizes.text11,
        ),
      ),
    );
  }
}
