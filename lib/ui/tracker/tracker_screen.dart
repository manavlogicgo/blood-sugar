import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/tracker/tracker_controller.dart';
import '../../data/models/blood_sugar_record_model.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../record/condition_picker_sheet.dart';

class TrackerScreen extends StatefulWidget {
  const TrackerScreen({super.key});

  @override
  State<TrackerScreen> createState() => _TrackerScreenState();
}

class _TrackerScreenState extends State<TrackerScreen> {
  final _chartKey = GlobalKey<_BloodSugarChartState>();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<TrackerController>();
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      floatingActionButton: Obx(() {
        if (controller.records.isEmpty) return const SizedBox.shrink();
        return FloatingActionButton(
          onPressed: () {
            LogEventManager.logTrackerAddClick();
            ADService.showInterstitial(
              ADLabelKey.trackerAddTap,
              onComplete: () => Get.toNamed(AppRoutes.addEditRecord),
            );
          },
          backgroundColor: AppColors.accentMint,
          foregroundColor: AppColors.whiteText,
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.add_rounded, size: 30),
        );
      }),
      body: Obx(() {
        final hasRecords = controller.records.isNotEmpty;
        final filtered = controller.filteredRecords;
        final latest = controller.latestRecord;
        final filter = controller.selectedFilter.value;
        final avgDays = controller.averageDays.value;
        final avg = controller.averageForSelectedDaysMgDl;
        final latestStatus = latest != null
            ? controller.statusOf(latest)
            : null;
        final avgStatus = avg != null
            ? controller.rangeController.classify(
                avg,
                filter ?? SugarCondition.defaultCondition,
              )
            : null;
        final unit = controller.unit.value;

        return Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.bloodSugar.tr,
                    style: TextStyle(
                      color: AppColors.whiteText,
                      fontSize: FontSizes.text22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                  if (hasRecords)
                    TextButton(
                      onPressed: () {
                        LogEventManager.logTrackerHistoryClick();
                        ADService.showInterstitial(
                          ADLabelKey.trackerHistoryTap,
                          onComplete: () => Get.toNamed(AppRoutes.history),
                        );
                      },
                      child: Text(
                        AppStrings.history.tr,
                        style: TextStyle(
                          color: AppColors.whiteText,
                          fontSize: FontSizes.text15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Body
            Expanded(
              child: !hasRecords
                  ? _EmptyTrackerState(
                      onAdd: () {
                        LogEventManager.logTrackerAddClick();
                        Get.toNamed(AppRoutes.addEditRecord);
                      },
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: ListView(
                            padding: EdgeInsets.zero,
                            children: [
                              // Filter pill + Today button above the graph
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    GestureDetector(
                                      onTap: () => showConditionPickerSheet(
                                        context: context,
                                        selected: filter,
                                        includeAll: true,
                                        onSelect: controller.setFilter,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.cardSurface,
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.filter_alt_outlined,
                                              color: AppColors.secondaryText,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              filter == null
                                                  ? AppStrings.allConditions.tr
                                                  : filter.labelKey.tr,
                                              style: TextStyle(
                                                color: AppColors.whiteText,
                                                fontSize: FontSizes.text13,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () => _chartKey.currentState
                                          ?.scrollToToday(),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.cardSurface,
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          border: Border.all(
                                            color: AppColors.accentMint
                                                .withValues(alpha: 0.45),
                                            width: 1,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.today_rounded,
                                              color: AppColors.accentMint,
                                              size: 14,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              'Today',
                                              style: TextStyle(
                                                color: AppColors.accentMint,
                                                fontSize: FontSizes.text12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Recent & Average (selectable 3–7 days) themed stat cards
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _StatCard(
                                        label: AppStrings.recent.tr,
                                        value: latest != null
                                            ? latest.formattedValue(unit)
                                            : '--',
                                        unit: unit,
                                        accentColor:
                                            latestStatus?.color ??
                                            AppColors.accentMint,
                                        trailing: latestStatus != null
                                            ? Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 7,
                                                      vertical: 2.5,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: latestStatus.color
                                                      .withValues(alpha: 0.18),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  latestStatus.labelKey.tr,
                                                  style: TextStyle(
                                                    color: latestStatus.color,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              )
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _StatCard(
                                        label: 'Average',
                                        value: avg != null
                                            ? controller.formatValueFromMgDl(
                                                avg,
                                              )
                                            : '--',
                                        unit: unit,
                                        accentColor:
                                            avgStatus?.color ??
                                            AppColors.accentMint,
                                        onTap: () => _showAverageDaysSheet(
                                          context: context,
                                          selectedDays: avgDays,
                                          onSelect: controller.setAverageDays,
                                        ),
                                        trailing: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.accentMint
                                                .withValues(alpha: 0.16),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '${avgDays}D',
                                                style: const TextStyle(
                                                  color: AppColors.accentMint,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              const Icon(
                                                Icons
                                                    .keyboard_arrow_down_rounded,
                                                color: AppColors.accentMint,
                                                size: 13,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Interactive scrollable curved gradient chart
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: _BloodSugarChart(
                                  key: _chartKey,
                                  records: filtered.reversed.toList(),
                                  unit: unit,
                                  controller: controller,
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Section header below graph: Records (left) | View all (right)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Records',
                                      style: TextStyle(
                                        color: AppColors.whiteText,
                                        fontSize: FontSizes.text17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () {
                                        LogEventManager.logTrackerHistoryClick();
                                        ADService.showInterstitial(
                                          ADLabelKey.trackerHistoryTap,
                                          onComplete: () =>
                                              Get.toNamed(AppRoutes.history),
                                        );
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 4,
                                          horizontal: 2,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'View all',
                                              style: TextStyle(
                                                color: AppColors.accentMint,
                                                fontSize: FontSizes.text13,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            const Icon(
                                              Icons.chevron_right_rounded,
                                              color: AppColors.accentMint,
                                              size: 18,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),

                              // Recent records list
                              if (filtered.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 40,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.receipt_long_outlined,
                                        color: AppColors.secondaryText
                                            .withValues(alpha: 0.55),
                                        size: 38,
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        AppStrings.noRecordsFound.tr,
                                        style: TextStyle(
                                          color: AppColors.secondaryText,
                                          fontSize: FontSizes.text15,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    4,
                                    16,
                                    92,
                                  ),
                                  itemCount: filtered.length > 5
                                      ? 5
                                      : filtered.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final record = filtered[index];
                                    return RecordListCard(
                                      record: record,
                                      unit: unit,
                                      status: controller.statusOf(record),
                                      onEdit: () => Get.toNamed(
                                        AppRoutes.addEditRecord,
                                        arguments: record,
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        );
      }),
    );
  }
}

class _EmptyTrackerState extends StatelessWidget {
  const _EmptyTrackerState({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 36).clamp(0.0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Hero blood-sugar emblem with soft mint glow (tappable to add)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onAdd,
                  child: SizedBox(
                    width: 164,
                    height: 164,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Outer radial ambient glow
                        Container(
                          width: 158,
                          height: 158,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.accentMint.withValues(alpha: 0.20),
                                AppColors.primary.withValues(alpha: 0.06),
                                AppColors.transparent,
                              ],
                            ),
                          ),
                        ),
                        // Subtle outer ring
                        Container(
                          width: 124,
                          height: 124,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.accentMint.withValues(
                                alpha: 0.22,
                              ),
                              width: 1.2,
                            ),
                          ),
                        ),
                        // Main circular surface badge
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.cardSurface,
                            border: Border.all(
                              color: AppColors.accentMint.withValues(
                                alpha: 0.45,
                              ),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.deepSurface.withValues(
                                  alpha: 0.55,
                                ),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.water_drop_rounded,
                            color: AppColors.accentMint,
                            size: 46,
                          ),
                        ),
                        // Small floating "+" badge
                        Positioned(
                          right: 26,
                          bottom: 26,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.accentMint,
                              border: Border.all(
                                color: AppColors.appBackground,
                                width: 3,
                              ),
                            ),
                            child: const Icon(
                              Icons.add_rounded,
                              color: AppColors.whiteText,
                              size: 18,
                            ),
                          ),
                        ),
                        // Decorative status dots around the ring
                        Positioned(
                          top: 24,
                          left: 34,
                          child: _StatusDot(
                            color: AppColors.statusLow,
                            size: 8,
                          ),
                        ),
                        Positioned(
                          top: 32,
                          right: 28,
                          child: _StatusDot(
                            color: AppColors.statusNormal,
                            size: 9,
                          ),
                        ),
                        Positioned(
                          bottom: 34,
                          left: 24,
                          child: _StatusDot(
                            color: AppColors.statusPreDiabetes,
                            size: 7,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Headline
                Text(
                  'No records yet',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.whiteText,
                    fontSize: FontSizes.text24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 10),

                // Supporting description
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'Log your first blood sugar reading to track daily trends, averages, and health zones.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: FontSizes.text14,
                      fontWeight: FontWeight.w400,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 26),

                // Compact feature preview row
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.dividerColor.withValues(alpha: 0.45),
                      width: 0.9,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Row(
                        children: [
                          Expanded(
                            child: _EmptyFeatureTile(
                              icon: Icons.show_chart_rounded,
                              iconColor: AppColors.accentMint,
                              title: 'Trends',
                              subtitle: 'Daily chart',
                            ),
                          ),
                          _VerticalDividerLine(),
                          Expanded(
                            child: _EmptyFeatureTile(
                              icon: Icons.analytics_outlined,
                              iconColor: AppColors.statusLow,
                              title: 'Averages',
                              subtitle: '3–7 day view',
                            ),
                          ),
                          _VerticalDividerLine(),
                          Expanded(
                            child: _EmptyFeatureTile(
                              icon: Icons.favorite_outline_rounded,
                              iconColor: AppColors.statusNormal,
                              title: 'Zones',
                              subtitle: 'Auto status',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        height: 1,
                        color: AppColors.dividerColor.withValues(alpha: 0.35),
                      ),
                      const SizedBox(height: 12),
                      // Blood sugar zone legend strip
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 14,
                        runSpacing: 6,
                        children: [
                          _ZoneLegendChip(
                            color: AppColors.statusLow,
                            label: AppStrings.statusLow.tr,
                          ),
                          _ZoneLegendChip(
                            color: AppColors.statusNormal,
                            label: AppStrings.statusNormal.tr,
                          ),
                          _ZoneLegendChip(
                            color: AppColors.statusPreDiabetes,
                            label: AppStrings.statusPreDiabetes.tr,
                          ),
                          _ZoneLegendChip(
                            color: AppColors.statusDiabetes,
                            label: AppStrings.statusDiabetes.tr,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Primary CTA button
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accentMint.withValues(alpha: 0.28),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: CommonButton(
                    text: 'Add First Record',
                    icon: Icons.add_rounded,
                    backgroundColor: AppColors.accentMint,
                    height: 54,
                    borderRadius: 16,
                    onTap: onAdd,
                  ),
                ),
                const SizedBox(height: 16),

                // Privacy reassurance footer
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      color: AppColors.mutedText,
                      size: 14,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Stored privately on this device',
                      style: TextStyle(
                        color: AppColors.mutedText,
                        fontSize: FontSizes.text12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.85),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 6,
          ),
        ],
      ),
    );
  }
}

class _VerticalDividerLine extends StatelessWidget {
  const _VerticalDividerLine();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 54,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: AppColors.dividerColor.withValues(alpha: 0.35),
    );
  }
}

class _EmptyFeatureTile extends StatelessWidget {
  const _EmptyFeatureTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: iconColor, size: 19),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: AppColors.whiteText,
            fontSize: FontSizes.text12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.mutedText,
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _ZoneLegendChip extends StatelessWidget {
  const _ZoneLegendChip({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.secondaryText,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.accentColor,
    this.trailing,
    this.onTap,
  });

  final String label;
  final String value;
  final String unit;
  final Color accentColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardSurface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.dividerColor.withValues(alpha: 0.45),
              width: 0.9,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: FontSizes.text12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 6),
                    trailing!,
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      color: AppColors.whiteText,
                      fontSize: FontSizes.text26,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    unit,
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: FontSizes.text11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showAverageDaysSheet({
  required BuildContext context,
  required int selectedDays,
  required ValueChanged<int> onSelect,
}) {
  const options = [3, 4, 5, 6, 7];
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            decoration: BoxDecoration(
              color: AppColors.cardSurfaceElevated,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Average Period',
                      style: TextStyle(
                        color: AppColors.whiteText,
                        fontSize: FontSizes.text19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: AppColors.secondaryText.withValues(
                            alpha: 0.72,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: AppColors.cardSurfaceElevated,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: options.map((d) {
                    final active = d == selectedDays;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: GestureDetector(
                          onTap: () {
                            Navigator.of(ctx).pop();
                            onSelect(d);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.accentMint
                                  : AppColors.cardSurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: active
                                    ? AppColors.accentMint
                                    : AppColors.dividerColor.withValues(
                                        alpha: 0.5,
                                      ),
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  '$d',
                                  style: TextStyle(
                                    color: AppColors.whiteText,
                                    fontSize: FontSizes.text18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'days',
                                  style: TextStyle(
                                    color: active
                                        ? AppColors.whiteText
                                        : AppColors.secondaryText,
                                    fontSize: FontSizes.text11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _BloodSugarChart extends StatefulWidget {
  const _BloodSugarChart({
    super.key,
    required this.records,
    required this.unit,
    required this.controller,
  });

  final List<BloodSugarRecordModel> records;
  final String unit;
  final TrackerController controller;

  @override
  State<_BloodSugarChart> createState() => _BloodSugarChartState();
}

class _BloodSugarChartState extends State<_BloodSugarChart> {
  static const double _dayWidth = 56.0;
  static const double _topPad = 34.0;
  static const double _bottomPad = 26.0;
  static const double _chartHeight = 220.0;

  final ScrollController _scrollController = ScrollController();
  String? _selectedRecordId;
  bool _hasInitialScrolled = false;

  @override
  void initState() {
    super.initState();
    _syncDefaultSelection();
  }

  @override
  void didUpdateWidget(covariant _BloodSugarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.records.length != widget.records.length) {
      _syncDefaultSelection();
    }
  }

  void _syncDefaultSelection() {
    if (widget.records.isNotEmpty) {
      final stillExists = widget.records.any((r) => r.id == _selectedRecordId);
      if (!stillExists) {
        _selectedRecordId = widget.records.last.id;
      }
    } else {
      _selectedRecordId = null;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  DateTime _startDateOf(DateTime today) {
    final minWindow = today.subtract(const Duration(days: 7));
    if (widget.records.isEmpty) return minWindow;
    final earliest = DateTime(
      widget.records.first.dateTime.year,
      widget.records.first.dateTime.month,
      widget.records.first.dateTime.day,
    ).subtract(const Duration(days: 2));
    return earliest.isBefore(minWindow) ? earliest : minWindow;
  }

  void scrollToToday({bool animate = true}) {
    if (!_scrollController.hasClients) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final startDate = _startDateOf(today);
    final totalDays = today.difference(startDate).inDays + 2;
    final contentWidth = totalDays * _dayWidth;
    final viewport = _scrollController.position.viewportDimension;
    final todayX = (today.difference(startDate).inDays + 0.5) * _dayWidth;
    final target = (todayX - viewport * 0.72).clamp(
      0.0,
      (contentWidth - viewport).clamp(0.0, double.infinity),
    );
    if (animate) {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollController.jumpTo(target);
    }
  }

  double _niceMaxY(List<double> values, bool isMmol) {
    if (values.isEmpty) return isMmol ? 12.0 : 200.0;
    final rawMax = values.reduce((a, b) => a > b ? a : b);
    if (isMmol) {
      if (rawMax <= 10) return 12.0;
      if (rawMax <= 18) return 20.0;
      if (rawMax <= 26) return 30.0;
      return 36.0;
    } else {
      if (rawMax <= 150) return 180.0;
      if (rawMax <= 260) return 300.0;
      if (rawMax <= 400) return 450.0;
      return 600.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = widget.unit;
    final isMmol = unit == 'mmol/l';
    final records = widget.records;
    final values = records.map((r) => r.valueInUnit(unit)).toList();
    final maxY = _niceMaxY(values, isMmol);
    const minY = 0.0;
    const tickCount = 7;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final startDate = _startDateOf(today);
    final totalDays = today.difference(startDate).inDays + 2;
    final canvasWidth = (totalDays * _dayWidth).clamp(280.0, 20000.0);

    // Precompute plot coordinates for real readings
    final plotHeight = _chartHeight - _topPad - _bottomPad;
    final points = <Offset>[];
    final colors = <Color>[];
    for (int i = 0; i < records.length; i++) {
      final r = records[i];
      final dayOffset = r.dateTime.difference(startDate).inMinutes / (24 * 60);
      final x = (dayOffset + 0.5) * _dayWidth;
      final normalizedY = ((values[i] - minY) / (maxY - minY)).clamp(0.0, 1.0);
      final y = _topPad + plotHeight * (1.0 - normalizedY);
      points.add(Offset(x, y));
      colors.add(widget.controller.statusOf(r).color);
    }

    int selectedIdx = records.isEmpty
        ? -1
        : records.indexWhere((r) => r.id == _selectedRecordId);
    if (selectedIdx < 0 && records.isNotEmpty) {
      selectedIdx = records.length - 1;
    }

    if (!_hasInitialScrolled) {
      _hasInitialScrolled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        scrollToToday(animate: false);
      });
    }

    return Container(
      height: _chartHeight,
      padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.deepSurface.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          // Fixed Y-axis labels
          Padding(
            padding: const EdgeInsets.only(
              top: _topPad - 6,
              bottom: _bottomPad - 6,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(tickCount, (i) {
                final v = maxY - ((maxY - minY) * i / (tickCount - 1));
                return Text(
                  v.toStringAsFixed(1),
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 10,
                  ),
                );
              }),
            ),
          ),
          const SizedBox(width: 8),

          // Horizontally scrollable timeline canvas
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) {
                  if (points.isEmpty) return;
                  final tap = details.localPosition;
                  int best = 0;
                  double bestDist = double.infinity;
                  for (int i = 0; i < points.length; i++) {
                    final d = (points[i] - tap).distance;
                    if (d < bestDist) {
                      bestDist = d;
                      best = i;
                    }
                  }
                  if (bestDist <= 38) {
                    setState(() => _selectedRecordId = records[best].id);
                  }
                },
                child: SizedBox(
                  width: canvasWidth,
                  height: _chartHeight,
                  child: CustomPaint(
                    painter: _ScrollableCurveChartPainter(
                      startDate: startDate,
                      totalDays: totalDays,
                      dayWidth: _dayWidth,
                      topPad: _topPad,
                      bottomPad: _bottomPad,
                      points: points,
                      colors: colors,
                      values: values,
                      selectedIndex: selectedIdx,
                      today: today,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScrollableCurveChartPainter extends CustomPainter {
  _ScrollableCurveChartPainter({
    required this.startDate,
    required this.totalDays,
    required this.dayWidth,
    required this.topPad,
    required this.bottomPad,
    required this.points,
    required this.colors,
    required this.values,
    required this.selectedIndex,
    required this.today,
  });

  final DateTime startDate;
  final int totalDays;
  final double dayWidth;
  final double topPad;
  final double bottomPad;
  final List<Offset> points;
  final List<Color> colors;
  final List<double> values;
  final int selectedIndex;
  final DateTime today;

  @override
  void paint(Canvas canvas, Size size) {
    final plotBottom = size.height - bottomPad;
    final gridPaint = Paint()
      ..color = AppColors.dividerColor.withValues(alpha: 0.35)
      ..strokeWidth = 0.7;

    // 1. Vertical day gridlines, day numbers & month label
    final monthFmt = DateFormat('MMM yyyy');
    for (int i = 0; i < totalDays; i++) {
      final date = startDate.add(Duration(days: i));
      final x = (i + 0.5) * dayWidth;
      final isToday =
          date.year == today.year &&
          date.month == today.month &&
          date.day == today.day;

      canvas.drawLine(
        Offset(x, topPad - 6),
        Offset(x, plotBottom),
        isToday
            ? (Paint()
                ..color = AppColors.accentMint.withValues(alpha: 0.32)
                ..strokeWidth = 1.0)
            : gridPaint,
      );

      if (date.day == 1) {
        final mp = TextPainter(
          text: TextSpan(
            text: monthFmt.format(date),
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        mp.paint(canvas, Offset(x - mp.width / 2, 4));
      }

      final dp = TextPainter(
        text: TextSpan(
          text: '${date.day}',
          style: TextStyle(
            color: isToday ? AppColors.accentMint : AppColors.secondaryText,
            fontSize: 10,
            fontWeight: isToday ? FontWeight.w800 : FontWeight.w400,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      dp.paint(canvas, Offset(x - dp.width / 2, plotBottom + 7));
    }

    if (points.isEmpty) return;

    // 2. Build smooth cubic bezier curve path
    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    if (points.length > 1) {
      for (int i = 0; i < points.length - 1; i++) {
        final p0 = points[i];
        final p1 = points[i + 1];
        final midX = (p0.dx + p1.dx) / 2;
        linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }

      // Compute horizontal gradient matching each reading's status color
      final minX = points.first.dx;
      final maxX = points.last.dx;
      final spanX = (maxX - minX).clamp(1.0, double.infinity);
      final stops = points
          .map((p) => ((p.dx - minX) / spanX).clamp(0.0, 1.0))
          .toList();

      // Soft translucent gradient fill underneath curve
      final fillPath = Path.from(linePath)
        ..lineTo(points.last.dx, plotBottom)
        ..lineTo(points.first.dx, plotBottom)
        ..close();

      final fillShader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: colors.map((c) => c.withValues(alpha: 0.24)).toList(),
        stops: stops,
      ).createShader(Rect.fromLTRB(minX, topPad, maxX, plotBottom));

      canvas.drawPath(fillPath, Paint()..shader = fillShader);

      // Multi-color smooth curve stroke
      final strokeShader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: colors,
        stops: stops,
      ).createShader(Rect.fromLTRB(minX, topPad, maxX, plotBottom));

      canvas.drawPath(
        linePath,
        Paint()
          ..shader = strokeShader
          ..strokeWidth = 2.8
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // 3. Draw dot markers for every reading
    for (int i = 0; i < points.length; i++) {
      final isSelected = i == selectedIndex;
      final pt = points[i];
      if (isSelected) {
        canvas.drawCircle(
          pt,
          7.0,
          Paint()..color = colors[i].withValues(alpha: 0.32),
        );
      }
      canvas.drawCircle(
        pt,
        isSelected ? 4.5 : 3.6,
        Paint()..color = AppColors.whiteText,
      );
    }

    // 4. White floating speech-bubble tooltip above selected reading
    if (selectedIndex >= 0 && selectedIndex < points.length) {
      final pt = points[selectedIndex];
      final label = values[selectedIndex].toStringAsFixed(1);
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: AppColors.darkText,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final bubbleW = tp.width + 18;
      final bubbleH = tp.height + 10;
      const pointerH = 5.0;
      final centerX = pt.dx.clamp(
        bubbleW / 2 + 2,
        size.width - bubbleW / 2 - 2,
      );
      final bubbleBottom = pt.dy - 11;
      final bubbleTop = (bubbleBottom - bubbleH).clamp(
        2.0,
        plotBottom - bubbleH,
      );

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(centerX - bubbleW / 2, bubbleTop, bubbleW, bubbleH),
        const Radius.circular(8),
      );
      final bubblePaint = Paint()..color = AppColors.whiteText;
      canvas.drawRRect(rect, bubblePaint);

      // Small downward pointer triangle
      final pointer = Path()
        ..moveTo(pt.dx - 5, bubbleTop + bubbleH - 1)
        ..lineTo(pt.dx + 5, bubbleTop + bubbleH - 1)
        ..lineTo(pt.dx, bubbleTop + bubbleH + pointerH)
        ..close();
      canvas.drawPath(pointer, bubblePaint);

      tp.paint(
        canvas,
        Offset(centerX - tp.width / 2, bubbleTop + (bubbleH - tp.height) / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScrollableCurveChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.totalDays != totalDays ||
      oldDelegate.colors != colors;
}

class RecordListCard extends StatefulWidget {
  const RecordListCard({
    super.key,
    required this.record,
    required this.unit,
    required this.status,
    required this.onEdit,
  });

  final BloodSugarRecordModel record;
  final String unit;
  final BloodSugarStatus status;
  final VoidCallback onEdit;

  @override
  State<RecordListCard> createState() => _RecordListCardState();
}

class _RecordListCardState extends State<RecordListCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    final unit = widget.unit;
    final status = widget.status;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 68,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.formattedValue(unit),
                      style: TextStyle(
                        color: AppColors.whiteText,
                        fontSize: FontSizes.text19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      unit,
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: FontSizes.text11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 3,
                height: 36,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: status.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${status.labelKey.tr} · ${record.condition.labelKey.tr}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.whiteText,
                        fontSize: FontSizes.text14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      DateFormat('MMM dd, HH:mm').format(record.dateTime),
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: FontSizes.text12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: widget.onEdit,
                icon: const Icon(
                  Icons.edit_rounded,
                  color: AppColors.secondaryText,
                  size: 19,
                ),
              ),
            ],
          ),
          if (record.tags.isNotEmpty || record.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Divider(
              color: AppColors.dividerColor.withValues(alpha: 0.45),
              height: 1,
            ),
            const SizedBox(height: 8),
            if (record.tags.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: record.tags
                    .map(
                      (tag) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentMint.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.accentMint.withValues(alpha: 0.55),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          tag,
                          style: const TextStyle(
                            color: AppColors.accentMint,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              if (record.note.isNotEmpty) const SizedBox(height: 8),
            ],
            if (record.note.isNotEmpty)
              _ExpandableRecordNote(
                text: record.note,
                expanded: _expanded,
                onToggle: () => setState(() => _expanded = !_expanded),
              ),
          ],
        ],
      ),
    );
  }
}

class _ExpandableRecordNote extends StatelessWidget {
  const _ExpandableRecordNote({
    required this.text,
    required this.expanded,
    required this.onToggle,
  });

  final String text;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final defaultStyle = DefaultTextStyle.of(context).style;
    final noteStyle = defaultStyle.copyWith(
      color: AppColors.whiteText,
      fontSize: 12.5,
      fontWeight: FontWeight.w400,
      height: 1.4,
    );
    final linkStyle = defaultStyle.copyWith(
      color: AppColors.accentMint,
      fontSize: 12.5,
      fontWeight: FontWeight.w700,
      height: 1.4,
    );
    const moreSuffix = ' More...';
    const lessSuffix = ' Less';

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final fullTp = TextPainter(
          text: TextSpan(text: text, style: noteStyle),
          maxLines: 2,
          textDirection: TextDirection.ltr,
          textScaler: textScaler,
        )..layout(maxWidth: maxW);
        final overflows = fullTp.didExceedMaxLines;

        String truncated = text;
        if (overflows && !expanded) {
          // Use a small width buffer (-6px) and matching textScaler so
          // " More..." is guaranteed to stay visible at the end of line 2.
          final safeW = (maxW - 6).clamp(1.0, maxW);
          int low = 0;
          int high = text.length;
          while (low < high) {
            final mid = (low + high + 1) >> 1;
            final candidateTp = TextPainter(
              text: TextSpan(
                children: [
                  TextSpan(text: text.substring(0, mid), style: noteStyle),
                  TextSpan(text: moreSuffix, style: linkStyle),
                ],
              ),
              maxLines: 2,
              textDirection: TextDirection.ltr,
              textScaler: textScaler,
            )..layout(maxWidth: safeW);
            if (candidateTp.didExceedMaxLines) {
              high = mid - 1;
            } else {
              low = mid;
            }
          }
          truncated = text.substring(0, low).trimRight();
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: overflows ? onToggle : null,
          child: AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topLeft,
            child: !overflows
                ? Text(text, style: noteStyle)
                : Text.rich(
                    TextSpan(
                      children: expanded
                          ? [
                              TextSpan(text: text, style: noteStyle),
                              TextSpan(
                                text: lessSuffix,
                                style: linkStyle,
                              ),
                            ]
                          : [
                              TextSpan(text: truncated, style: noteStyle),
                              TextSpan(
                                text: moreSuffix,
                                style: linkStyle,
                              ),
                            ],
                    ),
                    maxLines: expanded ? null : 2,
                    overflow: expanded
                        ? TextOverflow.visible
                        : TextOverflow.clip,
                  ),
          ),
        );
      },
    );
  }
}
