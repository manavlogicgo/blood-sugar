import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_sheet.dart';
import '../../utils/common_button.dart';
import '../../utils/pref_service.dart';
import 'edit_notes_tags_screen.dart';

/// The badges of the app. Records keep the English text, so they stay correct
/// when the language changes; [noteTagLabel] is what the user reads.
const _defaultTagKeys = {
  'Feel good': AppStrings.tagFeelGood,
  'Feel uncomfortable': AppStrings.tagFeelUncomfortable,
  'After oral medication': AppStrings.tagAfterMedication,
  'After insulin': AppStrings.tagAfterInsulin,
  'Pregnancy': AppStrings.tagPregnancy,
  'Healthy diet': AppStrings.tagHealthyDiet,
  'Morning': AppStrings.tagMorning,
  'Daytime': AppStrings.tagDaytime,
  'Evening': AppStrings.tagEvening,
};

/// Badges written by the user stay as they are.
String noteTagLabel(String tag) => _defaultTagKeys[tag]?.tr ?? tag;

List<String> loadSavedNoteTags() {
  final saved = PrefService.getStringList(PrefService.savedNoteTags);
  return saved.isNotEmpty ? List<String>.from(saved) : _defaultTagKeys.keys.toList();
}

Future<void> saveNoteTags(List<String> tags) async {
  await PrefService.setValue(PrefService.savedNoteTags, tags);
}

/// "Blood Sugar Notes": picks the badges of a record.
Future<void> showNotesTagSheet({
  required BuildContext context,
  required List<String> selectedTags,
  required ValueChanged<List<String>> onSave,
}) {
  LogEventManager.logSheetShow('notes_sheet');
  return showAppSheet(
    context: context,
    builder: (ctx) => _NotesTagSheetContent(
      initialSelected: selectedTags,
      onSave: (tags) {
        Navigator.of(ctx).pop();
        onSave(tags);
      },
    ),
  );
}

class _NotesTagSheetContent extends StatefulWidget {
  const _NotesTagSheetContent({
    required this.initialSelected,
    required this.onSave,
  });

  final List<String> initialSelected;
  final ValueChanged<List<String>> onSave;

  @override
  State<_NotesTagSheetContent> createState() => _NotesTagSheetContentState();
}

class _NotesTagSheetContentState extends State<_NotesTagSheetContent> {
  late List<String> _allTags;
  late Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _allTags = loadSavedNoteTags();
    _selected = Set<String>.from(widget.initialSelected);
  }

  Future<void> _openEditor() async {
    LogEventManager.logClick('notes_sheet', 'edit');
    final updated = await Navigator.of(context).push<List<String>>(
      MaterialPageRoute(
        builder: (_) => EditNotesTagsScreen(initialTags: _allTags),
      ),
    );
    if (updated != null && mounted) {
      await saveNoteTags(updated);
      setState(() {
        _allTags = updated;
        _selected.removeWhere((t) => !_allTags.contains(t));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  AppStrings.notesTitle.tr,
                  style: TextStyle(
                    color: AppColors.primaryText,
                    fontSize: FontSizes.text19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  LogEventManager.logClick('notes_sheet', 'close');
                  Navigator.of(context).pop();
                },
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryText.withValues(alpha: 0.72),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close_rounded,
                    color: AppColors.cardSurfaceElevated,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Badge Wrap (max height scrollable)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 260),
            child: SingleChildScrollView(
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 12,
                children: [
                  // Edit/Add pill button
                  GestureDetector(
                    onTap: _openEditor,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.deepSurface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.edit_rounded,
                            color: AppColors.primaryText,
                            size: 15,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AppStrings.editAdd.tr,
                            style: TextStyle(
                              color: AppColors.primaryText,
                              fontSize: FontSizes.text14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Selectable tag badges
                  ..._allTags.map((tag) {
                    final active = _selected.contains(tag);
                    return GestureDetector(
                      onTap: () {
                        // Never the tag itself: it is health data.
                        LogEventManager.logClick('notes_sheet', 'tag', {
                          'selected': !active,
                        });
                        setState(() {
                          if (active) {
                            _selected.remove(tag);
                          } else {
                            _selected.add(tag);
                          }
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.accentFill
                              : AppColors.dividerColor
                                  .withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          noteTagLabel(tag),
                          style: TextStyle(
                            color: active
                                ? AppColors.onAccent
                                : AppColors.primaryText,
                            fontSize: FontSizes.text14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),

          // Full-width mint SAVE button
          CommonButton(
            text: AppStrings.save.tr,
            backgroundColor: AppColors.accentFill,
            height: 50,
            borderRadius: 14,
            onTap: () {
              final ordered = _allTags
                  .where((t) => _selected.contains(t))
                  .toList();
              LogEventManager.logClick('notes_sheet', 'save', {
                'count': ordered.length,
              });
              widget.onSave(ordered);
            },
          ),
        ],
      ),
    );
  }
}
