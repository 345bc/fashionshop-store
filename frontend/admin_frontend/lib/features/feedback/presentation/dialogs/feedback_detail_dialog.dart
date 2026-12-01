import 'package:material_symbols_icons/symbols.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../theme/app_theme.dart';
import '../../../../widgets/common/form_draft_guard.dart';
import '../../../../widgets/dialogs/zella_dialog.dart';
import '../../data/models/product_review_model.dart';
import '../providers/feedback_provider.dart';
import '../widgets/review_status_badge.dart';
import '../../../../widgets/common/zella_toast.dart';

class FeedbackDetailDialog extends StatefulWidget {
  final int reviewId;
  const FeedbackDetailDialog({super.key, required this.reviewId});
  @override
  State<FeedbackDetailDialog> createState() => _FeedbackDetailDialogState();
}

class _FeedbackDetailDialogState extends State<FeedbackDetailDialog>
    with FormDraftGuard<FeedbackDetailDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _reply;

  @override
  List<Object?> get draftValues => [_reply.text];

  @override
  bool get draftBusy => context.read<FeedbackProvider>().saving;

  @override
  VoidCallback get keepDraftOnExit => () {
    context.read<FeedbackProvider>().drafts[widget.reviewId] = _reply.text;
  };

  @override
  void leaveDraft() => Navigator.of(context).pop();

  @override
  void initState() {
    super.initState();
    _reply = TextEditingController(
      text:
          context.read<FeedbackProvider>().drafts[widget.reviewId] ??
          context.read<FeedbackProvider>().detail(widget.reviewId).adminReply,
    );
    captureDraft();
  }

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FeedbackProvider>();
    final r = provider.detail(widget.reviewId);
    final size = MediaQuery.sizeOf(context);
    return guardRoute(
      ZellaDialog(
        width: size.width * 2 / 3,
        height: size.height * .85,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Chi tiết phản hồi',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: requestClose,
                  icon: const Icon(Symbols.close),
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: ListView(
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'RV-${r.id}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      ReviewStatusBadge(visibility: r.visibility),
                      ReviewStars(rating: r.rating),
                      const Chip(
                        label: Text('Đã mua hàng'),
                        avatar: Icon(Symbols.verified, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _section('Khách hàng & đơn hàng', [
                    _info(
                      'Khách hàng',
                      '${r.customerName}${r.customerId == null ? ' • Khách vãng lai' : ''}',
                    ),
                    _info('Email', r.customerEmail),
                    _info('Đơn hàng', r.orderCode),
                    _info('Sản phẩm', r.productName),
                    _info('SKU', r.sku),
                    _info('Ngày gửi', _date(r.createdAt)),
                  ]),
                  _section('Đánh giá của khách hàng', [
                    SelectableText(r.comment),
                  ]),
                  if (r.moderationReason != null)
                    _section('Lần xử lý nội dung gần nhất', [
                      Text(r.moderationReason!),
                    ]),
                  _section('Trả lời khách hàng', [
                    if (r.repliedAt != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          'Đã trả lời lúc ${_date(r.repliedAt!)}',
                          style: const TextStyle(color: AppTheme.textSecondary),
                        ),
                      ),
                    Form(
                      key: _form,
                      child: TextFormField(
                        controller: _reply,
                        minLines: 3,
                        maxLines: 6,
                        maxLength: 1000,
                        decoration: const InputDecoration(
                          hintText:
                              'Nhập câu trả lời sẽ hiển thị cùng đánh giá',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Vui lòng nhập câu trả lời'
                            : value.trim().length > 1000
                            ? 'Tối đa 1000 ký tự'
                            : value.trim().length > 500
                            ? 'Tối đa 500 ký tự'
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        onPressed: provider.saving || provider.loading
                            ? null
                            : () async {
                                if (!_form.currentState!.validate()) return;
                                try {
                                  final reply = _reply.text;
                                  await provider.reply(r.id, reply, 'CSKH');
                                  if (!context.mounted) return;
                                  if (_reply.text == reply) captureDraft();
                                  ZellaToast.show(
                                    context,
                                    message: 'Đã lưu câu trả lời',
                                    type: ToastType.success,
                                  );
                                } catch (_) {
                                  if (!context.mounted) return;
                                  ZellaToast.show(
                                    context,
                                    message:
                                        provider.error ??
                                        'Không thể lưu câu trả lời',
                                    type: ToastType.error,
                                  );
                                }
                              },
                        icon: const Icon(Symbols.send, size: 18),
                        label: Text(
                          r.adminReply == null
                              ? 'Gửi trả lời'
                              : 'Cập nhật trả lời',
                        ),
                      ),
                    ),
                  ]),
                  _section('Kiểm soát nội dung', [
                    const Text(
                      'Chỉ ẩn nội dung vi phạm, spam hoặc chứa thông tin cá nhân. Đánh giá ít sao vẫn được hiển thị.',
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: provider.saving || provider.loading
                            ? null
                            : () => _moderate(provider, r),
                        icon: Icon(
                          r.visibility == ReviewVisibility.visible
                              ? Symbols.visibility_off
                              : Symbols.visibility,
                        ),
                        label: Text(
                          r.visibility == ReviewVisibility.visible
                              ? 'Ẩn đánh giá'
                              : 'Hiển thị lại',
                        ),
                      ),
                    ),
                  ]),
                  _section('Lịch sử xử lý', [
                    for (final event in r.history.reversed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event.action,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(event.note),
                            Text(
                              '${_date(event.createdAt)} • ${event.actor}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _moderate(
    FeedbackProvider provider,
    ProductReviewModel review,
  ) async {
    final value = review.visibility == ReviewVisibility.visible
        ? ReviewVisibility.hidden
        : ReviewVisibility.visible;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) =>
          _ModerationDialog(hiding: value == ReviewVisibility.hidden),
    );
    if (reason == null || !mounted) return;
    try {
      await provider.moderate(review.id, value, reason, 'CSKH');
    } catch (_) {
      if (!mounted) return;
      ZellaToast.show(
        context,
        message: provider.error ?? 'Không thể cập nhật đánh giá',
        type: ToastType.error,
      );
      return;
    }
    if (!mounted) return;
    ZellaToast.show(
      context,
      message: value == ReviewVisibility.hidden
          ? 'Đã ẩn đánh giá'
          : 'Đã hiển thị lại đánh giá',
      type: ToastType.success,
    );
  }

  String _date(DateTime value) =>
      DateFormat('dd/MM/yyyy HH:mm').format(value.toLocal());
  Widget _info(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text('$label: $value'),
  );
  Widget _section(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );
}

class _ModerationDialog extends StatefulWidget {
  final bool hiding;
  const _ModerationDialog({required this.hiding});
  @override
  State<_ModerationDialog> createState() => _ModerationDialogState();
}

class _ModerationDialogState extends State<_ModerationDialog>
    with FormDraftGuard<_ModerationDialog> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();

  @override
  List<Object?> get draftValues => [_reason.text];

  @override
  bool get draftBusy => false;

  @override
  void leaveDraft() => Navigator.of(context).pop();

  @override
  void initState() {
    super.initState();
    captureDraft();
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => guardRoute(
    AlertDialog(
      title: Text(widget.hiding ? 'Ẩn đánh giá' : 'Hiển thị lại đánh giá'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _form,
          child: TextFormField(
            controller: _reason,
            maxLength: 500,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Lý do xử lý *',
              border: OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Vui lòng nhập lý do'
                : value.trim().length > 500
                ? 'Tối đa 500 ký tự'
                : null,
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: requestClose, child: const Text('Hủy')),
        ElevatedButton(
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.pop(context, _reason.text.trim());
            }
          },
          child: const Text('Xác nhận'),
        ),
      ],
    ),
  );
}
