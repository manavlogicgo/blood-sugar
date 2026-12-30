import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../controllers/tracker/tracker_controller.dart';
import '../../data/models/blood_sugar_record_model.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_appbar.dart';
import '../record/condition_picker_sheet.dart';
import 'tracker_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with ScreenAnalyticsMixin<HistoryScreen> {
  final controller = Get.find<TrackerController>();

  @override
  String get analyticsScreenName => AnalyticsScreen.history;

  String _dayHeading(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('MMM dd, yyyy').format(date);
  }

  List<_DaySection> _groupByDay(List<BloodSugarRecordModel> records) {
    final Map<String, List<BloodSugarRecordModel>> map = {};
    final Map<String, DateTime> dateMap = {};
    for (final r in records) {
      final key =
          '${r.dateTime.year}-${r.dateTime.month.toString().padLeft(2, '0')}-${r.dateTime.day.toString().padLeft(2, '0')}';
      map.putIfAbsent(key, () => []).add(r);
      dateMap.putIfAbsent(
        key,
        () => DateTime(r.dateTime.year, r.dateTime.month, r.dateTime.day),
      );
    }
    final keys = map.keys.toList()..sort((a, b) => b.compareTo(a));
    return keys
        .map(
          (k) => _DaySection(
            title: _dayHeading(dateMap[k]!),
            records: map[k]!,
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: CommonAppBar(
        title: AppStrings.history.tr,
        onBack: () {
          logBackClick();
          Get.back();
        },
      ),
      body: Obx(() {
        final filtered = controller.filteredRecords;
        final unit = controller.unit.value;
        final filter = controller.selectedFilter.value;
        final sections = _groupByDay(filtered);

        return Column(
          children: [
            // Filter header
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => showConditionPickerSheet(
                context: context,
                selected: filter,
                includeAll: true,
                onSelect: controller.setFilter,
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                child: Row(
                  children: [
                    const Icon(
                      Icons.arrow_drop_down_rounded,
                      color: AppColors.whiteText,
                    ),
                    Text(
                      filter == null
                          ? AppStrings.allConditions.tr
                          : filter.labelKey.tr,
                      style: TextStyle(
                        color: AppColors.whiteText,
                        fontSize: FontSizes.text15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '(${AppStrings.recordsCount.trParams({'count': '${filtered.length}'})})',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: FontSizes.text13,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Day-wise grouped records
            Expanded(
              child: filtered.isEmpty
                  ? Center(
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
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: sections.length,
                      itemBuilder: (context, sectionIdx) {
                        final section = sections[sectionIdx];
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Day section header
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                4,
                                sectionIdx == 0 ? 4 : 16,
                                4,
                                8,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 4,
                                        height: 14,
                                        decoration: BoxDecoration(
                                          color: AppColors.accentMint,
                                          borderRadius:
                                              BorderRadius.circular(2),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        section.title,
                                        style: TextStyle(
                                          color: AppColors.whiteText,
                                          fontSize: FontSizes.text14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.cardSurface,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${section.records.length}',
                                      style: TextStyle(
                                        color: AppColors.secondaryText,
                                        fontSize: FontSizes.text11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ...section.records.map(
                              (record) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: RecordListCard(
                                  record: record,
                                  unit: unit,
                                  status: controller.statusOf(record),
                                  onEdit: () => Get.toNamed(
                                    AppRoutes.addEditRecord,
                                    arguments: record,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
            const DynamicAdWidget(placement: ADLabelKey.historyBottomAd),
          ],
        );
      }),
    );
  }
}

class _DaySection {
  final String title;
  final List<BloodSugarRecordModel> records;
  const _DaySection({required this.title, required this.records});
}
