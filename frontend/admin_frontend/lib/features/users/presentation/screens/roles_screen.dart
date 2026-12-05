import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../widgets/common/zella_toast.dart';
import '../../../../theme/app_theme.dart';
import '../../../../widgets/common/action_menu.dart';
import '../../../../widgets/common/feature_header.dart';
import '../../../../widgets/common/feature_toolbar.dart';
import '../../../../widgets/common/pagination_footer.dart';
import '../../../auth/presentation/provider/auth_provider.dart';

class RolesScreen extends StatefulWidget {
  const RolesScreen({super.key, required this.onBack, required this.onEdit});

  final VoidCallback onBack;
  final void Function(Map<String, dynamic>? role, {bool readOnly}) onEdit;

  @override
  State<RolesScreen> createState() => _RolesScreenState();
}

class _RolesScreenState extends State<RolesScreen> {
  late Future<List<Map<String, dynamic>>> _roles = _load();

  Future<List<Map<String, dynamic>>> _load() async {
    final response = await ApiClient().get('/role');
    return List<Map<String, dynamic>>.from(response.data['data'] as List);
  }

  static const _pageSize = 12;
  String _query = '';
  int _page = 0;

  String? _deleteError;
  bool _deleting = false;

  Future<void> _delete(Map<String, dynamic> role) async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Xóa vai trò ${role['roleName']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      _deleting = true;
      _deleteError = null;
    });
    try {
      await ApiClient().delete('/role/${role['id']}');
      if (mounted) setState(() => _roles = _load());
    } catch (error) {
      if (mounted) {
        setState(() => _deleteError = '$error');
        ZellaToast.show(context, message: '$error', type: ToastType.error);
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final legacy = auth.hasRole('ADMIN');
    final canReadCatalog = auth.hasPermission(
      'PERMISSION_VIEW',
      legacy: legacy,
    );
    final canCreate =
        canReadCatalog && auth.hasPermission('ROLE_CREATE', legacy: legacy);
    final canEdit =
        canReadCatalog && auth.hasPermission('ROLE_EDIT', legacy: legacy);
    final canDelete = auth.hasPermission('ROLE_DELETE', legacy: legacy);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FeatureHeader(
            title: 'Vai trò và quyền',
            subtitle: 'Quản lý vai trò và quyền truy cập theo nghiệp vụ',
            secondaryAction: OutlinedButton.icon(
              onPressed: widget.onBack,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Quay lại'),
            ),
            actionLabel: 'Thêm vai trò',
            actionIcon: Icons.add,
            onActionPressed: canCreate ? () => widget.onEdit(null) : null,
          ),
          const SizedBox(height: 24),
          FeatureToolbar(
            searchHint: 'Tìm theo mã hoặc tên vai trò',
            onSearchChanged: (value) => setState(() {
              _query = value.trim().toLowerCase();
              _page = 0;
            }),
          ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: FutureBuilder(
              future: _roles,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Text('Không tải được danh sách vai trò'),
                        TextButton(
                          onPressed: () => setState(() => _roles = _load()),
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                final roles = (snapshot.data ?? [])
                    .where(
                      (role) => '${role['roleCode']} ${role['roleName']}'
                          .toLowerCase()
                          .contains(_query),
                    )
                    .toList();
                final pages = (roles.length / _pageSize).ceil();
                final page = pages == 0 ? 0 : _page.clamp(0, pages - 1);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_deleting) const LinearProgressIndicator(),
                    if (_deleteError case final error?)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          error,
                          style: const TextStyle(color: AppTheme.danger),
                        ),
                      ),
                    if (roles.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            _query.isEmpty
                                ? 'Chưa có vai trò'
                                : 'Không tìm thấy vai trò phù hợp',
                          ),
                        ),
                      )
                    else
                      LayoutBuilder(
                        builder: (context, constraints) =>
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minWidth: constraints.maxWidth,
                                ),
                                child: SizedBox(
                                  width: constraints.maxWidth < 520
                                      ? 520
                                      : constraints.maxWidth,
                                  child: Column(
                                    children: [
                                      ColoredBox(
                                        color: AppTheme.surface,
                                        child: _tableRow(
                                          code: _columnHeading('Mã vai trò'),
                                          name: _columnHeading('Tên hiển thị'),
                                          count: _columnHeading('Số quyền'),
                                        ),
                                      ),
                                      for (final role
                                          in roles
                                              .skip(page * _pageSize)
                                              .take(_pageSize)) ...[
                                        const Divider(height: 1),
                                        _roleRow(
                                          role,
                                          canEdit: canEdit,
                                          canDelete: canDelete,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                      ),
                    const Divider(height: 1),
                    PaginationFooter(
                      currentPage: page,
                      totalPages: pages,
                      totalElements: roles.length,
                      pageSize: _pageSize,
                      onPageChanged: (value) => setState(() => _page = value),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _columnHeading(String label) => Text(
    label,
    style: const TextStyle(
      color: AppTheme.textSecondary,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    ),
  );

  Widget _roleRow(
    Map<String, dynamic> role, {
    required bool canEdit,
    required bool canDelete,
  }) {
    final editable = canEdit && role['editable'] == true;
    return _tableRow(
      code: Text(
        role['roleCode'] as String,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      name: Text(role['roleName'] as String),
      count: Text('${(role['permissions'] as List).length}'),
      action: ActionMenu(
        items: [
          ActionMenuItem(
            value: 'open',
            label: editable ? 'Sửa quyền' : 'Xem quyền',
            icon: editable ? Symbols.edit : Symbols.visibility,
          ),
          if (!_deleting && canDelete && role['deletable'] == true)
            const ActionMenuItem(
              value: 'delete',
              label: 'Xóa vai trò',
              icon: Symbols.delete,
              color: AppTheme.danger,
            ),
        ],
        onSelected: (value) {
          if (value == 'delete') {
            _delete(role);
          } else {
            widget.onEdit(role, readOnly: !editable);
          }
        },
      ),
    );
  }

  Widget _tableRow({
    required Widget code,
    required Widget name,
    required Widget count,
    Widget? action,
  }) => Padding(
    padding: EdgeInsets.symmetric(
      horizontal: 24,
      vertical: action == null ? 12 : 8,
    ),
    child: Row(
      children: [
        Expanded(flex: 3, child: code),
        const SizedBox(width: 16),
        Expanded(flex: 4, child: name),
        const SizedBox(width: 16),
        Expanded(flex: 2, child: count),
        SizedBox(width: 48, child: action),
      ],
    ),
  );
}
