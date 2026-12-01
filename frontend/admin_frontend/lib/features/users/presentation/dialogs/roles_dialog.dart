import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../widgets/common/zella_toast.dart';
import 'role_create_dialog.dart';

class RolesDialog extends StatefulWidget {
  const RolesDialog({super.key});

  @override
  State<RolesDialog> createState() => _RolesDialogState();
}

class _RolesDialogState extends State<RolesDialog> {
  late Future<List<Map<String, dynamic>>> _roles = _load();

  Future<List<Map<String, dynamic>>> _load() async {
    final response = await ApiClient().get('/role');
    return List<Map<String, dynamic>>.from(response.data['data'] as List);
  }

  Future<void> _edit([Map<String, dynamic>? role]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => RoleCreateDialog(role: role),
    );
    if (mounted && saved == true) setState(() => _roles = _load());
  }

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
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Vai trò và quyền'),
    content: SizedBox(
      width: 600,
      height: 440,
      child: FutureBuilder(
        future: _roles,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${snapshot.error}'),
                  TextButton(
                    onPressed: () => setState(() => _roles = _load()),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            );
          }
          final roles = snapshot.data;
          if (roles == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            children: [
              if (_deleting) const LinearProgressIndicator(),
              if (_deleteError case final error?)
                Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (roles.isEmpty) const Center(child: Text('Chưa có vai trò')),
              for (final role in roles)
                ExpansionTile(
                  title: Text(role['roleName'] as String),
                  subtitle: Text(role['roleCode'] as String),
                  children: [
                    ListTile(
                      title: Text((role['permissions'] as List).join(', ')),
                    ),
                    if (role['editable'] == true)
                      Wrap(
                        children: [
                          TextButton(
                            onPressed: () => _edit(role),
                            child: const Text('Sửa quyền'),
                          ),
                          if (role['deletable'] == true)
                            TextButton(
                              onPressed: _deleting ? null : () => _delete(role),
                              child: const Text('Xóa'),
                            ),
                        ],
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Đóng'),
      ),
      FilledButton(onPressed: () => _edit(), child: const Text('Thêm vai trò')),
    ],
  );
}
