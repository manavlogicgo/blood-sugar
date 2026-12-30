import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../constant/font_sizes.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/common_textfield.dart';

/// Full-screen tag manager matching Image 1:
/// "Long press and drag to reorder", red minus delete badges, + ADD, and SAVE.
class EditNotesTagsScreen extends StatefulWidget {
  const EditNotesTagsScreen({super.key, required this.initialTags});

  final List<String> initialTags;

  @override
  State<EditNotesTagsScreen> createState() => _EditNotesTagsScreenState();
}

class _EditNotesTagsScreenState extends State<EditNotesTagsScreen> {
  late List<String> _tags;

  @override
  void initState() {
    super.initState();
    _tags = List<String>.from(widget.initialTags);
  }

  Future<void> _showAddTagDialog() async {
    final added = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _AddBadgeSheet(),
    );
    if (added != null && !_tags.contains(added) && mounted) {
      setState(() => _tags.add(added));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(
        backgroundColor: AppColors.appBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.close_rounded,
            color: AppColors.whiteText,
            size: 26,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Long press and drag to reorder',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.whiteText,
                fontSize: FontSizes.text22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 32),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 14,
                children: List.generate(_tags.length, (index) {
                  final tag = _tags[index];
                  return DragTarget<int>(
                    onWillAcceptWithDetails: (details) => details.data != index,
                    onAcceptWithDetails: (details) {
                      setState(() {
                        final moved = _tags.removeAt(details.data);
                        _tags.insert(index, moved);
                      });
                    },
                    builder: (context, candidateData, rejectedData) {
                      final isHovered = candidateData.isNotEmpty;
                      final chip = _TagEditChip(
                        label: tag,
                        highlighted: isHovered,
                        onRemove: () => setState(() => _tags.removeAt(index)),
                      );
                      return LongPressDraggable<int>(
                        data: index,
                        feedback: Material(
                          color: Colors.transparent,
                          child: Transform.scale(
                            scale: 1.05,
                            child: _TagEditChip(
                              label: tag,
                              highlighted: true,
                              onRemove: () {},
                            ),
                          ),
                        ),
                        childWhenDragging: Opacity(opacity: 0.3, child: chip),
                        child: chip,
                      );
                    },
                  );
                }),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
            child: CommonButton(
              text: AppStrings.add.tr,
              icon: Icons.add_rounded,
              backgroundColor: AppColors.cardSurfaceElevated,
              height: 50,
              borderRadius: 14,
              onTap: _showAddTagDialog,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: CommonButton(
              text: AppStrings.save.tr,
              backgroundColor: AppColors.accentMint,
              height: 50,
              borderRadius: 14,
              onTap: () => Navigator.of(context).pop(_tags),
            ),
          ),
        ],
      ),
    );
  }
}

class _TagEditChip extends StatelessWidget {
  const _TagEditChip({
    required this.label,
    required this.highlighted,
    required this.onRemove,
  });

  final String label;
  final bool highlighted;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.accentMint.withValues(alpha: 0.3)
            : AppColors.cardSurfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: highlighted
            ? Border.all(color: AppColors.accentMint, width: 1.2)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColors.whiteText,
              fontSize: FontSizes.text14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onRemove,
            child: Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(
                color: Color(0xFFFF4D3D),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.remove_rounded,
                color: AppColors.whiteText,
                size: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddBadgeSheet extends StatefulWidget {
  const _AddBadgeSheet();

  @override
  State<_AddBadgeSheet> createState() => _AddBadgeSheetState();
}

class _AddBadgeSheetState extends State<_AddBadgeSheet> {
  final _textCtrl = TextEditingController();

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 14,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        decoration: BoxDecoration(
          color: AppColors.cardSurfaceElevated,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Add Badge',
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
            const SizedBox(height: 16),
            CommonTextField(
              controller: _textCtrl,
              hintText: 'e.g. After coffee',
            ),
            const SizedBox(height: 20),
            CommonButton(
              text: AppStrings.add.tr,
              backgroundColor: AppColors.accentMint,
              height: 50,
              borderRadius: 14,
              onTap: () {
                final val = _textCtrl.text.trim();
                Navigator.of(context).pop(val.isEmpty ? null : val);
              },
            ),
          ],
        ),
      ),
    );
  }
}
