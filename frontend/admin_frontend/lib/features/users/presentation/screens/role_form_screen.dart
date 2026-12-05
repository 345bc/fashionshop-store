import 'package:flutter/material.dart';

import '../../../../widgets/common/form_draft_guard.dart';

import '../../../../core/network/api_client.dart';
import '../../../../theme/app_theme.dart';
import '../../../../widgets/common/feature_header.dart';

class RoleFormScreen extends StatefulWidget {
  const RoleFormScreen({
    super.key,
    this.role,
    this.readOnly = false,
    this.showCatalog = true,
    required this.onClose,
  });

  final bool readOnly;
  final bool showCatalog;
  final VoidCallback onClose;

  final Map<String, dynamic>? role;
  @override
  State<RoleFormScreen> createState() => _RoleFormScreenState();
}

class _RoleFormScreenState extends State<RoleFormScreen>
    with FormDraftGuard<RoleFormScreen> {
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
    _description.text,
    ...(_selected.toList()..sort()),
  ];

  @override
  bool get draftBusy => _busy;

  @override
  void leaveDraft() => widget.onClose();

  @override
  void initState() {
    super.initState();
    final role = widget.role;
    _code.text = role?['roleCode'] as String? ?? '';
    _name.text = role?['roleName'] as String? ?? '';
    _description.text = role?['description'] as String? ?? '';
    _selected.addAll(List<String>.from(role?['permissions'] as List? ?? []));
    if (widget.showCatalog) _loadPermissions();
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
    if (widget.readOnly ||
        _busy ||
        permissions == null ||
        !_form.currentState!.validate()) {
      return;
    }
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
      if (mounted) widget.onClose();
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
    final selected = _selected.toList()..sort();
    final grantable = [
      for (final permission in permissions ?? <Map<String, dynamic>>[])
        if (permission['grantable'] == true) permission['code'] as String,
    ];
    final allSelected =
        grantable.isNotEmpty && grantable.every(_selected.contains);
    final canChange = !_busy && !widget.readOnly;
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Thông tin vai trò',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final code = TextFormField(
              controller: _code,
              enabled: !_busy && !widget.readOnly && widget.role == null,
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
            );
            final name = TextFormField(
              controller: _name,
              enabled: !_busy && !widget.readOnly,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Tên vai trò',
                hintText: 'Ví dụ: Kế toán',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Nhập tên vai trò' : null,
            );
            if (constraints.maxWidth < 560) {
              return Column(children: [code, const SizedBox(height: 12), name]);
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: code),
                const SizedBox(width: 16),
                Expanded(child: name),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _description,
          enabled: !_busy && !widget.readOnly,
          maxLength: 255,
          minLines: 2,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Mô tả (không bắt buộc)',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
    final catalog = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            border: Border.all(color: AppTheme.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  'Danh mục quyền',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (canChange && grantable.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => _toggle(grantable, !allSelected),
                    icon: Icon(
                      allSelected ? Icons.remove_done : Icons.done_all,
                      size: 18,
                    ),
                    label: Text(allSelected ? 'Bỏ chọn tất cả' : 'Chọn tất cả'),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (permissions == null && _error == null)
          const LinearProgressIndicator(),
        if (permissions == null && _error != null)
          OutlinedButton(
            onPressed: _loadPermissions,
            child: const Text('Tải lại quyền'),
          ),
        if (permissions != null) ...[
          TextField(
            decoration: const InputDecoration(
              labelText: 'Tìm quyền',
              hintText: 'Nhập mã hoặc mô tả',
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
              label: Text('Chỉ hiện quyền đã chọn (${selected.length})'),
              selected: _selectedOnly,
              onSelected: (value) => setState(() => _selectedOnly = value),
            ),
          ),
          if (groups.isEmpty) const Text('Không có quyền phù hợp'),
          const SizedBox(height: 8),
        ],
        for (final (index, group) in groups.entries.indexed)
          _permissionGroup(
            group,
            initiallyExpanded: index == 0 || _query.isNotEmpty || _selectedOnly,
          ),
      ],
    );
    final summary = Card(
      color: AppTheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Quyền đã chọn',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              widget.role?['roleCode'] == 'ADMIN'
                  ? 'ADMIN có toàn quyền quản trị.'
                  : '${selected.length} quyền được chọn',
            ),
            if (selected.isNotEmpty) ...[
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 240),
                child: ListView.separated(
                  primary: false,
                  shrinkWrap: true,
                  itemCount: selected.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 4),
                  itemBuilder: (_, index) => SelectableText(selected[index]),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FeatureHeader(
            title: widget.readOnly
                ? 'Chi tiết vai trò'
                : widget.role == null
                ? 'Thêm vai trò'
                : 'Chỉnh sửa vai trò',
            subtitle: 'Thông tin vai trò và quyền truy cập',
            secondaryAction: OutlinedButton.icon(
              onPressed: _busy ? null : requestClose,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Quay lại'),
            ),
            actionLabel: 'Lưu vai trò',
            actionIcon: Icons.save_outlined,
            onActionPressed: canChange && permissions != null ? _save : null,
          ),
          const SizedBox(height: 24),
          if (_busy) const LinearProgressIndicator(),
          if (_error case final error?)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    info,
                    const Divider(height: 32),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        if (!widget.showCatalog) return summary;
                        if (constraints.maxWidth < 740) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              summary,
                              const SizedBox(height: 16),
                              catalog,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 2, child: catalog),
                            const SizedBox(width: 20),
                            Expanded(child: summary),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _toggle(Iterable<String> codes, bool checked) {
    setState(() {
      if (checked) {
        _selected.addAll(codes);
      } else {
        _selected.removeAll(codes);
      }
    });
  }

  Widget _permissionGroup(
    MapEntry<String, List<Map<String, dynamic>>> group, {
    required bool initiallyExpanded,
  }) {
    // Apply group changes to the entire group, including permissions hidden by search.
    final codes = [
      for (final permission in _permissions!)
        if (permission['group'] == group.key && permission['grantable'] == true)
          permission['code'] as String,
    ];
    final count = codes.where(_selected.contains).length;
    final all = codes.isNotEmpty && count == codes.length;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: ValueKey((group.key, _query.isNotEmpty || _selectedOnly)),
        initiallyExpanded: initiallyExpanded,
        backgroundColor: AppTheme.surface,
        collapsedBackgroundColor: AppTheme.surface,
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          group.key,
          style: const TextStyle(
            color: AppTheme.text,
            fontWeight: FontWeight.w600,
          ),
        ),
        children: [
          Material(
            color: AppTheme.background,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Divider(height: 1),
                if (!widget.readOnly && codes.isNotEmpty)
                  CheckboxListTile(
                    controlAffinity: ListTileControlAffinity.leading,
                    tileColor: AppTheme.surface,
                    title: const Text(
                      'Chọn cả nhóm',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    tristate: true,
                    value: all
                        ? true
                        : count > 0
                        ? null
                        : false,
                    onChanged: _busy ? null : (_) => _toggle(codes, !all),
                  ),
                for (final permission in group.value) ...[
                  const Divider(height: 1, color: AppTheme.borderLight),
                  _permissionOption(permission),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _permissionOption(Map<String, dynamic> permission) {
    final code = permission['code'] as String;
    final description = (permission['description'] as String?)?.trim() ?? '';
    return CheckboxListTile(
      controlAffinity: ListTileControlAffinity.leading,
      dense: true,
      title: Text(
        description.isEmpty ? code : description,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: description.isEmpty
          ? null
          : Text(code, style: const TextStyle(color: AppTheme.textSecondary)),
      value: _selected.contains(code),
      onChanged: _busy || widget.readOnly || permission['grantable'] != true
          ? null
          : (checked) => _toggle([code], checked == true),
    );
  }
}
