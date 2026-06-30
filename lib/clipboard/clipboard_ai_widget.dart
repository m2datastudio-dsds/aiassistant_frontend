import 'package:flutter/material.dart';

import '../net/clipboard_api.dart';

IconData clipboardActionIcon(String icon) {
  switch (icon) {
    case 'notifications':
      return Icons.notifications_none_outlined;
    case 'calendar_month':
      return Icons.calendar_month_outlined;
    case 'inventory_2':
      return Icons.inventory_2_outlined;
    case 'open_in_new':
      return Icons.open_in_new_outlined;
    case 'article':
      return Icons.article_outlined;
    case 'code':
      return Icons.code_outlined;
    case 'auto_fix_high':
      return Icons.auto_fix_high_outlined;
    case 'data_object':
      return Icons.data_object_outlined;
    case 'map':
      return Icons.map_outlined;
    case 'place':
      return Icons.place_outlined;
    case 'near_me':
      return Icons.near_me_outlined;
    case 'reply':
      return Icons.reply_outlined;
    case 'summarize':
      return Icons.summarize_outlined;
    case 'priority_high':
      return Icons.priority_high_outlined;
    case 'phone':
      return Icons.phone_outlined;
    case 'person_add':
      return Icons.person_add_alt_outlined;
    case 'auto_awesome':
    default:
      return Icons.auto_awesome_outlined;
  }
}

IconData clipboardTypeIcon(String type) {
  switch (type) {
    case 'url':
      return Icons.link_outlined;
    case 'email':
      return Icons.mail_outline;
    case 'phone':
      return Icons.phone_outlined;
    case 'location':
      return Icons.place_outlined;
    case 'task':
      return Icons.event_available_outlined;
    case 'code':
      return Icons.code_outlined;
    case 'note':
      return Icons.sticky_note_2_outlined;
    default:
      return Icons.auto_awesome_outlined;
  }
}

class ClipboardAiCard extends StatelessWidget {
  const ClipboardAiCard({
    super.key,
    required this.analysis,
    required this.onAction,
    this.compact = false,
  });

  final ClipboardAnalysis analysis;
  final ValueChanged<ClipboardActionSuggestion> onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF101827) : Colors.white;
    final borderColor = isDark ? const Color(0xFF33405A) : const Color(0xFFE2E8F0);
    final primaryText = isDark ? const Color(0xFFE6ECFF) : const Color(0xFF0F172A);
    final secondaryText = isDark ? const Color(0xFFA8A2B4) : const Color(0xFF64748B);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.all(compact ? 16 : 18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.08),
            blurRadius: 28,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE7B4FF), Color(0xFF40E4D2)],
                  ),
                ),
                child: Icon(clipboardTypeIcon(analysis.type), color: const Color(0xFF071022)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Contextual Clipboard AI',
                      style: TextStyle(
                        color: primaryText,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      analysis.aiRefined ? 'AI-refined smart suggestions' : 'Smart suggestions from copied text',
                      style: TextStyle(
                        color: secondaryText,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            analysis.headline,
            style: TextStyle(
              color: isDark ? const Color(0xFF40E4D2) : const Color(0xFF0F766E),
              fontWeight: FontWeight.w900,
              fontSize: 14,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF151D32) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              analysis.preview,
              maxLines: compact ? 3 : 5,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: secondaryText,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: analysis.actions.map((action) {
              return ActionChip(
                side: BorderSide(color: isDark ? const Color(0xFF33405A) : const Color(0xFFDCE5F3)),
                backgroundColor: isDark ? const Color(0xFF111A2D) : const Color(0xFFEFF6FF),
                avatar: Icon(clipboardActionIcon(action.icon), size: 18, color: const Color(0xFF2563EB)),
                label: Text(
                  action.label,
                  style: TextStyle(
                    color: primaryText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onPressed: () => onAction(action),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}