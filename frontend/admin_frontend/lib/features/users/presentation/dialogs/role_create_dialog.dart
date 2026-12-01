import 'package:flutter/material.dart';

import '../../../../widgets/common/form_draft_guard.dart';

import '../../../../core/network/api_client.dart';
import '../../../../widgets/dialogs/zella_form_dialog.dart';

class RoleCreateDialog extends StatefulWidget {
  const RoleCreateDialog({super.key, this.role});

  final Map<String, dynamic>? role;
  @override
  State<RoleCreateDialog> createState() => _RoleCreateDialogState();
}

class _RoleCreateDialogState extends State<RoleCreateDialog>
    with FormDraftGuard<RoleCreateDialog> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController(),
      _name = TextEditingController(),
      _description = TextEditingController();
  final Set<String> _selected = {};
  List<Map<String, dynamic>>? _permissions;
  bool _busy = false;
  String _query = '';
  bool _selectedOnly = false;
  String? _error;
  @override
  List<Object?> get draftValues => [
    _code.text,
    _name.text,
    ...(_selected.toList()..sort()),
  ];

  @override
  bool get draftBusy => _busy;

  @override
  void leaveDraft() => Navigator.of(context).pop();

  @override
  void initState() {
    super.initState();
    final role = widget.role;
    _code.text = role?['roleCode'] as String? ?? '';
    _name.text = role?['roleName'] as String? ?? '';
    _description.text = role?['description'] as String? ?? '';
    _selected.addAll(List<String>.from(role?['permissions'] as List? ?? []));
    _loadPermissions();
    captureDraft();
  }

  Future<void> _loadPermissions() async {
    try {
      final response = await ApiClient().get('/permission');
      final groups = List<Map<String, dynamic>>.from(
        response.data['data'] as List,
      );
      final permissions = [
        for (final group in groups)
          for (final item in List<Map<String, dynamic>>.from(
            group['permissions'] as List,
          ))
            {...item, 'group': group['groupName']},
      ];
      if (mounted) {
        setState(() {
          _permissions = permissions;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final permissions = _permissions;
    if (permissions == null || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = {
        'roleCode': _code.text.trim().toUpperCase(),
        'roleName': _name.text.trim(),
        'description': _description.text.trim(),
        'permissions': permissions
            .where((permission) => permission['grantable'] == true)
            .map((permission) => permission['code'] as String)
            .where(_selected.contains)
            .toList(),
      };
      final role = widget.role;
      if (role == null) {
        await ApiClient().post('/role', data: data);
      } else {
        await ApiClient().put('/role/${role['id']}', data: data);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final permissions = _permissions;
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final permission in permissions ?? <Map<String, dynamic>>[]) {
      final code = permission['code'] as String;
      final description = permission['description'] as String? ?? '';
      if (_selectedOnly && !_selected.contains(code)) continue;
      if (!code.toLowerCase().contains(_query) &&
          !description.toLowerCase().contains(_query)) {
        continue;
      }
      (groups[permission['group'] as String] ??= []).add(permission);
    }
    return guardRoute(
      ZellaFormDialog(
        title: widget.role == null ? 'Thêm vai trò' : 'Cập nhật vai trò',
        subtitle: 'Chọn quyền nghiệp vụ cho vai trò.',
        width: 520,
        height: 620,
        isLoading: _busy,
        confirmText: 'Lưu',
        onCancel: requestClose,
        onConfirm: _save,
        content: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _code,
                  enabled: !_busy && widget.role == null,
                  maxLength: 50,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Mã vai trò',
                    hintText: 'Ví dụ: ACCOUNTANT',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final code = (v ?? '').trim().toUpperCase();
                    if (!RegExp(r'^[A-Z][A-Z0-9_]{0,49}$').hasMatch(code)) {
                      return 'Nhập mã gồm chữ, số và dấu gạch dưới';
                    }
                    if (code.startsWith('ROLE_') ||
                        ['EMPLOYEE', 'CUSTOMER'].contains(code)) {
                      return 'Mã vai trò không hợp lệ';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  enabled: !_busy,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Tên vai trò',
                    hintText: 'Ví dụ: Kế toán',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Nhập tên vai trò' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  enabled: !_busy,
                  maxLength: 255,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Mô tả (không bắt buộc)',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (permissions == null && _error == null)
                  const Center(child: CircularProgressIndicator()),
                if (permissions == null && _error != null)
                  TextButton(
                    onPressed: _loadPermissions,
                    child: const Text('Tải lại quyền'),
                  ),
                if (permissions != null) ...[
                  const SizedBox(height: 8),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Tìm theo mã hoặc mô tả quyền',
                      prefixIcon: Icon(Icons.search, size: 20),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (value) =>
                        setState(() => _query = value.trim().toLowerCase()),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilterChip(
                      label: Text('Đã chọn (${_selected.length})'),
                      selected: _selectedOnly,
                      onSelected: (value) =>
                          setState(() => _selectedOnly = value),
                    ),
                  ),
                  if (groups.isEmpty) const Text('Không có quyền phù hợp'),
                ],
                for (final group in groups.entries)
                  ExpansionTile(
                    key: ValueKey((
                      group.key,
                      _query.isNotEmpty || _selectedOnly,
                    )),
                    initiallyExpanded: _query.isNotEmpty || _selectedOnly,
                    title: Text(group.key),
                    children: [
                      for (final permission in group.value)
                        CheckboxListTile(
                          title: Text(permission['code'] as String),
                          subtitle: permission['description'] is String
                              ? Text(permission['description'] as String)
                              : null,
                          value: _selected.contains(permission['code']),
                          onChanged: _busy || permission['grantable'] != true
                              ? null
                              : (checked) => setState(() {
                                  final code = permission['code'] as String;
                                  if (checked == true) {
                                    _selected.add(code);
                                  } else {
                                    _selected.remove(code);
                                  }
                                }),
                        ),
                    ],
                  ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
