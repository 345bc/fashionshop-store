import '../../../../core/security/role_access.dart';
import '../../../../core/network/api_client.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../widgets/common/form_draft_guard.dart';

import '../../../../theme/app_theme.dart';
import '../../../../widgets/dialogs/zella_form_dialog.dart';
import '../providers/users_provider.dart';
import '../../../../widgets/common/zella_toast.dart';

class UserEditDialog extends StatefulWidget {
  final Map<String, dynamic>? user;

  const UserEditDialog({super.key, this.user});

  @override
  State<UserEditDialog> createState() => _UserEditDialogState();
}

class _UserEditDialogState extends State<UserEditDialog>
    with FormDraftGuard<UserEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _passwordController;
  final Set<String> _selectedRoles = {'USER'};
  Map<String, String> _roleOptions = RoleAccess.labels;
  bool _loadingRoles = true;
  String? _roleError;
  bool _isActive = true;
  bool _isLoading = false;

  @override
  List<Object?> get draftValues => [
    _nameController.text,
    _emailController.text,
    _passwordController.text,
    _isActive,
    ...(_selectedRoles.toList()..sort()),
  ];

  @override
  bool get draftBusy => _isLoading;

  @override
  void leaveDraft() => Navigator.of(context).pop();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user?['name']);
    _emailController = TextEditingController(text: widget.user?['email']);
    _passwordController = TextEditingController();

    if (widget.user != null) {
      if (widget.user!['roles'] != null &&
          (widget.user!['roles'] as List).isNotEmpty) {
        _selectedRoles.clear();
        _selectedRoles.addAll(
          (widget.user!['roles'] as List).map((role) => role.toString()),
        );
      }
      _isActive = widget.user!['isActive'] ?? true;
    }
    _loadRoles();
    captureDraft();
  }

  Future<void> _loadRoles() async {
    try {
      final response = await ApiClient().get('/role/options');
      final roles = List<Map<String, dynamic>>.from(
        response.data['data'] as List,
      );
      if (mounted) {
        setState(() {
          _roleOptions = {
            for (final role in roles)
              role['roleCode'] as String: role['roleName'] as String,
          };
          _roleError = null;
          _loadingRoles = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _roleError = '$error';
          _loadingRoles = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _saveUser() async {
    if (_loadingRoles ||
        _roleError != null ||
        !_formKey.currentState!.validate()) {
      return;
    }
    if (_selectedRoles.isEmpty) {
      ZellaToast.show(
        context,
        message: 'Chọn ít nhất một vai trò',
        type: ToastType.warning,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final provider = context.read<UsersProvider>();
      final isEditing = widget.user != null;

      final data = {
        'username': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'roles': _selectedRoles.toList(),
      };

      if (!isEditing || _passwordController.text.isNotEmpty) {
        data['password'] = _passwordController.text;
      }

      if (isEditing) {
        data['isActive'] = _isActive;
        await provider.updateItem(widget.user!['id'], data);
        if (mounted) {
          ZellaToast.show(
            context,
            message: 'Cập nhật tài khoản thành công',
            type: ToastType.success,
          );
        }
      } else {
        await provider.createItem(data);
        if (mounted) {
          ZellaToast.show(
            context,
            message: 'Tạo tài khoản thành công',
            type: ToastType.success,
          );
        }
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        final errorMsg = e.toString().replaceAll('Exception: ', '');
        ZellaToast.show(
          context,
          message: 'Lỗi: $errorMsg',
          type: ToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildFieldRow(String label, Widget child) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.text,
                ),
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _buildTextField(
    String label,
    String hint,
    TextEditingController controller, {
    bool obscureText = false,
    bool required = true,
  }) {
    return _buildFieldRow(
      label,
      TextFormField(
        controller: controller,
        obscureText: obscureText,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 14),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppTheme.borderLight),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppTheme.borderLight),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppTheme.primary),
          ),
          isDense: true,
        ),
        style: const TextStyle(fontSize: 14),
        validator: (value) {
          if (required && (value == null || value.trim().isEmpty)) {
            return 'Vui lòng nhập trường này';
          }
          if (obscureText &&
              value != null &&
              value.isNotEmpty &&
              value.length < 6) {
            return 'Mật khẩu tối thiểu 6 ký tự';
          }
          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.user != null;
    final size = MediaQuery.sizeOf(context);

    return guardRoute(
      ZellaFormDialog(
        title: isEditing ? 'Chỉnh sửa tài khoản' : 'Thêm mới tài khoản',
        subtitle: isEditing
            ? 'Cập nhật thông tin tài khoản. Nhấn lưu khi hoàn tất.'
            : 'Tạo tài khoản mới. Nhấn lưu khi hoàn tất.',
        width: (size.width * 2 / 3).clamp(480.0, 700.0),
        confirmText: isEditing ? 'Lưu thay đổi' : 'Tạo tài khoản',
        isLoading: _isLoading,
        onCancel: requestClose,
        onConfirm: _saveUser,
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),

                // Form Fields
                _buildTextField(
                  'Tên đăng nhập',
                  'Nhập tên đăng nhập',
                  _nameController,
                ),
                _buildTextField(
                  'Email',
                  'Nhập địa chỉ email',
                  _emailController,
                ),
                _buildTextField(
                  isEditing ? 'Mật khẩu mới' : 'Mật khẩu',
                  isEditing ? 'Để trống nếu không đổi' : 'Nhập mật khẩu',
                  _passwordController,
                  obscureText: true,
                  required: !isEditing,
                ),

                if (_roleError != null)
                  TextButton(
                    onPressed: _loadRoles,
                    child: Text('Tải lại vai trò: $_roleError'),
                  ),
                // Role Dropdown
                _buildFieldRow(
                  'Vai trò',
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _roleOptions.keys
                        .map(
                          (role) => FilterChip(
                            label: Text(_roleOptions[role] ?? role),
                            selected: _selectedRoles.contains(role),
                            onSelected:
                                _isLoading ||
                                    _loadingRoles ||
                                    _roleError != null
                                ? null
                                : (selected) => setState(() {
                                    if (selected) {
                                      _selectedRoles.add(role);
                                    } else {
                                      _selectedRoles.remove(role);
                                    }
                                  }),
                          ),
                        )
                        .toList(),
                  ),
                ),

                if (isEditing) ...[
                  Row(
                    children: [
                      const SizedBox(
                        width: 160,
                        child: Text(
                          'Trạng thái hoạt động',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.text,
                          ),
                        ),
                      ),
                      Switch(
                        value: _isActive,
                        onChanged: (v) => setState(() => _isActive = v),
                        activeThumbColor: AppTheme.primary,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
