import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../widgets/common/form_draft_guard.dart';

import '../../../../theme/app_theme.dart';
import '../../../../widgets/dialogs/zella_form_dialog.dart';
import '../../data/models/customer_response_model.dart';
import '../providers/customers_provider.dart';
import '../../../../widgets/common/zella_toast.dart';

class CustomerFormDialog extends StatefulWidget {
  final CustomerResponseModel? customer;
  const CustomerFormDialog({super.key, this.customer});
  @override
  State<CustomerFormDialog> createState() => _CustomerFormDialogState();
}

class _CustomerFormDialogState extends State<CustomerFormDialog>
    with FormDraftGuard<CustomerFormDialog> {
  final _key = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _fields;
  late bool _active;
  bool _saving = false;
  @override
  List<Object?> get draftValues => [
    for (final field in _fields.values) field.text,
    _active,
  ];

  @override
  bool get draftBusy => _saving;

  @override
  void leaveDraft() => Navigator.of(context).pop();

  @override
  void initState() {
    super.initState();
    final c = widget.customer;
    _fields = {
      'fullName': TextEditingController(text: c?.fullName),
      'email': TextEditingController(text: c?.email),
      'username': TextEditingController(text: c?.username),
      'password': TextEditingController(),
      'phone': TextEditingController(text: c?.phone),
      'address': TextEditingController(text: c?.address),
    };
    _active = c?.isActive ?? true;
    captureDraft();
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _field(
    String key,
    String label, {
    int maxLength = 100,
    bool obscure = false,
    bool enabled = true,
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: _fields[key],
    maxLength: maxLength,
    obscureText: obscure,
    enabled: enabled,
    decoration: InputDecoration(labelText: label),
    validator: validator,
  );
  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final provider = context.read<CustomersProvider>();
      final customer = widget.customer!;
      await provider.updateItem(customer.id, {
        'fullName': customer.fullName,
        'phone': customer.phone,
        'address': customer.address,
        'isActive': _active,
      });
      if (!mounted) return;
      ZellaToast.show(
        context,
        message: 'Đã lưu khách hàng',
        type: ToastType.success,
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ZellaToast.show(
          context,
          message: 'Không thể lưu khách hàng: $e',
          type: ToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return guardRoute(
      ZellaFormDialog(
        title: 'Chỉnh sửa khách hàng',
        width: (size.width * 2 / 3).clamp(480.0, 1100.0),
        height: size.height * 2 / 3,
        confirmText: 'Lưu thay đổi',
        isLoading: _saving,
        onCancel: requestClose,
        onConfirm: _save,
        content: Form(
          key: _key,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Thông tin khách hàng',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                _field('fullName', 'Họ và tên', enabled: false),
                _field('email', 'Email', enabled: false),
                _field('phone', 'Số điện thoại', enabled: false),
                _field('address', 'Địa chỉ', enabled: false),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tài khoản hoạt động'),
                  value: _active,
                  activeThumbColor: AppTheme.primary,
                  onChanged: (v) => setState(() => _active = v),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
