import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/pref_service.dart';
import 'edit_notes_tags_screen.dart';

const List<String> defaultNoteTags = [
  'Feel good',
  'Feel uncomfortable',
  'After oral medication',
  'After insulin',
  'Pregnancy',
  'Healthy diet',
  'Morning',
  'Daytime',
  'Evening',
];

List<String> loadSavedNoteTags() {
  final saved = PrefService.getStringList(PrefService.savedNoteTags);
  return saved.isNotEmpty ? List<String>.from(saved) : List<String>.from(defaultNoteTags);
}

Future<void> saveNoteTags(List<String> tags) async {
  await PrefService.setValue(PrefService.savedNoteTags, tags);
}

/// Floating rounded "Blood Sugar Notes" badge selector sheet matching Image 2.
Future<void> showNotesTagSheet({
  required BuildContext context,
  required List<String> selectedTags,
  required ValueChanged<List<String>> onSave,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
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
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Blood Sugar Notes',
                    style: TextStyle(
                      color: AppColors.whiteText,
                      fontSize: FontSizes.text19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.secondaryText.withValues(alpha: 0.72),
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
                              const Icon(
                                Icons.edit_rounded,
                                color: AppColors.whiteText,
                                size: 15,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Edit/Add',
                                style: TextStyle(
                                  color: AppColors.whiteText,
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
                                  ? AppColors.accentMint
                                  : AppColors.dividerColor
                                      .withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                color: AppColors.whiteText,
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
                backgroundColor: AppColors.accentMint,
                height: 50,
                borderRadius: 14,
                onTap: () {
                  final ordered = _allTags
                      .where((t) => _selected.contains(t))
                      .toList();
                  widget.onSave(ordered);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
