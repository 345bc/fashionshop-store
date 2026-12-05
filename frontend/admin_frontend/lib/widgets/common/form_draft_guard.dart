import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

mixin FormDraftGuard<T extends StatefulWidget> on State<T> {
  List<Object?> get draftValues;
  List<Object?> get draftAttachments => const [];
  bool get draftBusy;
  VoidCallback? get keepDraftOnExit => null;
  void leaveDraft();

  late List<Object?> _savedValues;
  List<Object?> _savedAttachments = const [];
  bool _confirming = false;

  void captureDraft() {
    _savedValues = draftValues;
    captureDraftAttachments();
  }

  void captureDraftAttachments() {
    _savedAttachments = draftAttachments;
  }

  bool get hasDraftChanges =>
      !listEquals(draftValues, _savedValues) ||
      !listEquals(draftAttachments, _savedAttachments);

  Future<bool> confirmExit() async {
    if (draftBusy || _confirming) return false;
    if (!hasDraftChanges) return true;
    final keepDraft = keepDraftOnExit;
    _confirming = true;
    try {
      return await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Bỏ thay đổi chưa lưu?'),
              content: const Text('Các chỉnh sửa trong form sẽ bị mất.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Tiếp tục chỉnh sửa'),
                ),
                if (keepDraft != null)
                  TextButton(
                    onPressed: () {
                      keepDraft();
                      Navigator.pop(context, true);
                    },
                    child: const Text('Giữ bản nháp và đóng'),
                  ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Bỏ thay đổi'),
                ),
              ],
            ),
          ) ??
          false;
    } finally {
      _confirming = false;
    }
  }

  Future<void> requestClose() async {
    if (await confirmExit() && mounted) leaveDraft();
  }

  Widget guardRoute(Widget child) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) requestClose();
    },
    child: child,
  );
}
