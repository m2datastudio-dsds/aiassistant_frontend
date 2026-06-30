import 'package:flutter/material.dart';

import '../net/clipboard_api.dart';
import 'clipboard_ai_widget.dart';

Future<void> showClipboardAiBottomSheet({
  required BuildContext context,
  required ClipboardAnalysis analysis,
  required ValueChanged<ClipboardActionSuggestion> onAction,
  VoidCallback? onDisable,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF071022)
        : const Color(0xFFF8FAFC),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            8,
            18,
            MediaQuery.viewInsetsOf(sheetContext).bottom + 22,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipboardAiCard(
                analysis: analysis,
                onAction: (action) {
                  Navigator.of(sheetContext).pop();
                  onAction(action);
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close_outlined),
                    label: const Text('Not now'),
                  ),
                  const Spacer(),
                  if (onDisable != null)
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        onDisable();
                      },
                      icon: const Icon(Icons.visibility_off_outlined),
                      label: const Text('Disable'),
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