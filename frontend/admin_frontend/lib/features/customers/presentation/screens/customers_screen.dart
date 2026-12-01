import 'package:material_symbols_icons/symbols.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:zella_admin_flutter/features/auth/presentation/provider/auth_provider.dart';
import 'package:zella_admin_flutter/features/users/presentation/providers/users_provider.dart';

import '../../../../theme/app_theme.dart';
import '../../../../widgets/common/action_menu.dart';
import '../../../../widgets/common/feature_header.dart';
import '../../../../widgets/common/feature_toolbar.dart';
import '../../../../widgets/common/filter_dropdown.dart';
import '../../../../widgets/common/pagination_footer.dart';
import '../../../../widgets/common/status_badge.dart';
import '../../../../widgets/common/bulk_action_bar.dart';
import '../../../../widgets/common/zella_checkbox.dart';
import '../../../../widgets/common/zella_toast.dart';
import '../../data/models/customer_response_model.dart';
import '../dialogs/customer_detail_dialog.dart';
import '../dialogs/customer_form_dialog.dart';
import '../providers/customers_provider.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});
  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  String _tier = 'all';
  Set<int> selectedIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CustomersProvider>().loadItems();
      context.read<UsersProvider>().loadItems();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    body: Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FeatureHeader(
                title: 'Khách hàng',
                subtitle: 'Quản lý hồ sơ và tài khoản khách hàng',
                actionLabel: "",
                actionIcon: Symbols.add,
                onExportPressed:
                    context.watch<AuthProvider>().hasPermission(
                      'CUSTOMER_EDIT',
                      legacy: context.watch<AuthProvider>().hasRole('ADMIN'),
                    )
                    ? () {
                        ZellaToast.show(
                          context,
                          message: 'Tính năng xuất dữ liệu đang phát triển',
                          type: ToastType.info,
                        );
                      }
                    : null,
                onActionPressed: () => showDialog(
                  context: context,
                  builder: (_) => const CustomerFormDialog(),
                ),
                showAction: false,
              ),
              const SizedBox(height: 24),
              FeatureToolbar(
                searchHint: 'Tìm theo tên, SĐT, email hoặc tài khoản',
                onSearchChanged: context.read<CustomersProvider>().setQuery,
                filterWidget: FilterDropdown<String>(
                  label: 'Hạng',
                  searchHint: 'Tìm kiếm hạng',
                  value: _tier,
                  defaultValue: 'all',
                  options: const [
                    FilterOption(value: 'STANDARD', label: 'Thường'),
                    FilterOption(value: 'SILVER', label: 'Bạc'),
                    FilterOption(value: 'GOLD', label: 'Vàng'),
                    FilterOption(value: 'DIAMOND', label: 'Kim cương'),
                  ],
                  onChanged: (v) {
                    setState(() => _tier = v);
                    context.read<CustomersProvider>().setFilter(v);
                  },
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Consumer<CustomersProvider>(
                  builder: (context, provider, _) {
                    if (provider.isLoading && provider.items.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(48),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (provider.error != null && provider.items.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(48),
                        child: Center(child: Text('Lỗi: ${provider.error}')),
                      );
                    }
                    return Column(
                      children: [
                        Container(
                          color: AppTheme.surface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                alignment: Alignment.centerLeft,
                                child: ZellaCheckbox(
                                  value:
                                      provider.pageItems.isNotEmpty &&
                                      selectedIds.length ==
                                          provider.pageItems.length,
                                  onChanged: (v) {
                                    setState(() {
                                      if (v == true) {
                                        selectedIds.addAll(
                                          provider.pageItems.map((e) => e.id),
                                        );
                                      } else {
                                        selectedIds.clear();
                                      }
                                    });
                                  },
                                ),
                              ),
                              Expanded(flex: 3, child: _header('Khách hàng')),
                              Expanded(flex: 2, child: _header('Liên hệ')),
                              Expanded(flex: 1, child: _header('Hạng')),
                              Expanded(flex: 2, child: _header('Trạng thái')),
                              const SizedBox(width: 48),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        if (provider.pageItems.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(48),
                            child: Text('Không có dữ liệu'),
                          )
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: provider.pageItems.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) =>
                                _row(provider.pageItems[index]),
                          ),
                        const Divider(height: 1),
                        PaginationFooter(
                          currentPage: provider.currentPage,
                          totalPages: provider.totalElements == 0
                              ? 1
                              : (provider.totalElements / provider.pageSize)
                                    .ceil(),
                          totalElements: provider.totalElements,
                          pageSize: provider.pageSize,
                          onPageChanged: provider.setPage,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        if (context.watch<AuthProvider>().hasPermission(
          'CUSTOMER_EDIT',
          legacy: context.watch<AuthProvider>().hasRole('ADMIN'),
        ))
          BulkActionBar(
            selectedCount: selectedIds.length,
            itemLabel: 'khách hàng',
            onClear: () => setState(() => selectedIds.clear()),
            actions: [
              BulkActionButton(
                icon: Symbols.lock,
                tooltip: 'Khóa',
                onPressed: () async {
                  final ids = selectedIds.toList();
                  await context.read<CustomersProvider>().toggleActiveBulk(
                    ids,
                    false,
                  );
                  if (context.mounted) {
                    ZellaToast.show(
                      context,
                      message: 'Đã khóa ${ids.length} khách hàng',
                      type: ToastType.success,
                    );
                  }
                  setState(() => selectedIds.clear());
                },
              ),
              BulkActionButton(
                icon: Symbols.lock_open,
                tooltip: 'Mở khóa',
                onPressed: () async {
                  final ids = selectedIds.toList();
                  await context.read<CustomersProvider>().toggleActiveBulk(
                    ids,
                    true,
                  );
                  if (context.mounted) {
                    ZellaToast.show(
                      context,
                      message: 'Đã mở khóa ${ids.length} khách hàng',
                      type: ToastType.success,
                    );
                  }
                  setState(() => selectedIds.clear());
                },
              ),
            ],
          ),
      ],
    ),
  );

  Widget _header(String label) => Text(
    label,
    style: const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: AppTheme.textSecondary,
    ),
  );
  Widget _row(CustomerResponseModel c) => Material(
    color: Colors.transparent,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 48,
            alignment: Alignment.centerLeft,
            child: ZellaCheckbox(
              value: selectedIds.contains(c.id),
              onChanged: (v) {
                setState(() {
                  if (v == true) {
                    selectedIds.add(c.id);
                  } else {
                    selectedIds.remove(c.id);
                  }
                });
              },
            ),
          ),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '@${c.username}',
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.phone ?? '—'),
                Text(
                  c.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          Expanded(flex: 1, child: Text(c.membershipTier)),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: StatusBadge(
                text: c.isActive ? 'Hoạt động' : 'Đã khóa',
                textColor: c.isActive ? AppTheme.success : AppTheme.danger,
                backgroundColor:
                    (c.isActive ? AppTheme.success : AppTheme.danger).withAlpha(
                      25,
                    ),
              ),
            ),
          ),
          SizedBox(
            width: 48,
            child: ActionMenu(
              items: [
                ActionMenuItem(
                  value: 'view',
                  label: 'Xem chi tiết',
                  icon: Symbols.visibility,
                ),
                if (context.watch<AuthProvider>().hasPermission(
                  'CUSTOMER_EDIT',
                  legacy: context.watch<AuthProvider>().hasRole('ADMIN'),
                ))
                  const ActionMenuItem(
                    value: 'edit',
                    label: 'Chỉnh sửa',
                    icon: Symbols.edit,
                  ),
              ],
              onSelected: (value) {
                if (value == 'view') {
                  showDialog(
                    context: context,
                    builder: (_) => CustomerDetailDialog(customerId: c.id),
                  );
                }
                if (value == 'edit') {
                  showDialog(
                    context: context,
                    builder: (_) => CustomerFormDialog(customer: c),
                  );
                }
              },
            ),
          ),
        ],
      ),
    ),
  );
}
