import 'dart:async';

import 'package:material_symbols_icons/symbols.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../main.dart';
import '../../../../widgets/common/action_menu.dart';
import '../../../../widgets/common/feature_header.dart';
import '../../../../theme/app_theme.dart';
import '../../../../widgets/common/feature_toolbar.dart';
import '../../../../widgets/common/filter_dropdown.dart';
import '../../../../widgets/common/warehouse_table.dart';
import '../../data/models/inventory_response_model.dart';
import '../providers/inventory_provider.dart';
import '../../../auth/presentation/provider/auth_provider.dart';
import '../../../suppliers/presentation/providers/suppliers_provider.dart';
import '../dialogs/inventory_adjustment_dialog.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  late Future<({int lowStock, int outOfStock})> _alerts;
  late final Timer _alertTimer;
  bool _loadingSuppliers = true;

  @override
  void initState() {
    super.initState();
    _alerts = context.read<InventoryProvider>().stockAlerts();
    _alertTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _refreshAlerts(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<InventoryProvider>().loadItems();
      final suppliers = context.read<SuppliersProvider?>();
      if (suppliers != null && _canListSuppliers) _loadSuppliers(suppliers);
    });
  }

  bool get _canListSuppliers =>
      context.read<AuthProvider?>()?.hasPermission(
        'SUPPLIER_VIEW',
        legacy: true,
      ) ??
      true;

  Future<void> _loadSuppliers(SuppliersProvider suppliers) async {
    setState(() => _loadingSuppliers = true);
    await suppliers.loadOptions();
    if (mounted) setState(() => _loadingSuppliers = false);
  }

  @override
  void dispose() {
    _alertTimer.cancel();
    super.dispose();
  }

  void _refreshAlerts() {
    final alerts = context.read<InventoryProvider>().stockAlerts();
    setState(() {
      _alerts = alerts;
    });
  }

  @override
  Widget build(BuildContext context) => Consumer<InventoryProvider>(
    builder: (context, p, _) => SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FeatureHeader(
            showAction: false,
            title: 'Tồn kho',
            subtitle: 'Quản lý tồn theo biến thể sản phẩm',
          ),
          const SizedBox(height: 24),
          FutureBuilder(
            future: _alerts,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: _refreshAlerts,
                    child: const Text('Không tải được cảnh báo kho. Thử lại'),
                  ),
                );
              }
              final alerts = snapshot.data;
              return Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  FilterChip(
                    label: Text('Sắp hết hàng: ${alerts?.lowStock ?? '…'}'),
                    selected: p.status == 'low' && p.query.isEmpty,
                    onSelected: (selected) =>
                        p.filter(selected ? 'low' : 'all', clearSearch: true),
                    avatar: const Icon(
                      Symbols.warning,
                      color: AppTheme.warning,
                    ),
                  ),
                  FilterChip(
                    label: Text('Hết hàng: ${alerts?.outOfStock ?? '…'}'),
                    selected: p.status == 'out' && p.query.isEmpty,
                    onSelected: (selected) =>
                        p.filter(selected ? 'out' : 'all', clearSearch: true),
                    avatar: const Icon(Symbols.cancel, color: AppTheme.danger),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          FeatureToolbar(
            searchHint: 'Tìm theo tên sản phẩm, danh mục, kích cỡ hoặc màu sắc',
            initialSearchText: p.query,
            onSearchChanged: p.search,
            filterWidget: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilterDropdown<String>(
                  label: 'Trạng thái',
                  searchHint: 'Tìm trạng thái',
                  value: p.status,
                  defaultValue: 'all',
                  options: const [
                    FilterOption(
                      value: 'low',
                      label: 'Sắp hết hàng',
                      icon: Symbols.warning,
                      iconColor: AppTheme.warning,
                    ),
                    FilterOption(
                      value: 'available',
                      label: 'Còn hàng',
                      icon: Symbols.check_circle,
                      iconColor: AppTheme.success,
                    ),
                    FilterOption(
                      value: 'out',
                      label: 'Hết hàng khả dụng',
                      icon: Symbols.cancel,
                    ),
                  ],
                  onChanged: (v) => p.filter(v),
                ),
                if (_canListSuppliers)
                  Consumer<SuppliersProvider?>(
                    builder: (context, suppliers, _) {
                      if (suppliers == null) return const SizedBox.shrink();
                      if (_loadingSuppliers) {
                        return const Text('Đang tải nhà cung cấp…');
                      }
                      if (suppliers.optionsError != null) {
                        return TextButton(
                          onPressed: () => _loadSuppliers(suppliers),
                          child: const Text('Tải lại nhà cung cấp'),
                        );
                      }
                      return FilterDropdown<int?>(
                        label: 'Nhà cung cấp',
                        searchHint: 'Tìm nhà cung cấp',
                        value: p.supplierId,
                        defaultValue: null,
                        options: [
                          for (final supplier in suppliers.options)
                            FilterOption(
                              value: supplier.id,
                              label: supplier.name,
                            ),
                        ],
                        onChanged: p.filterSupplier,
                      );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          WarehouseTable(
            flexes: const [3, 2, 1, 1, 1],
            headers: const [
              'Sản phẩm',
              'Kích cỡ / màu',
              'Tồn / đã giữ',
              'Có thể bán',
              '',
            ],
            rows: p.pageItems.map(_row).toList(),
            loading: p.isLoading,
            error: p.error,
            page: p.currentPage,
            total: p.totalElements,
            pageSize: p.pageSize,
            onPage: p.page,
            onRetry: p.loadItems,
          ),
        ],
      ),
    ),
  );
  Widget _row(InventoryResponseModel item) => Padding(
    padding: const EdgeInsets.all(20),
    child: Row(
      children: [
        Expanded(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(
              item.productName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text('${item.sizeName} / ${item.colorName}'),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text('${item.stockQuantity} / ${item.reservedQuantity}'),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(
              '${item.availableQuantity}',
              style: TextStyle(
                color: item.availableQuantity <= 0 ? Colors.red : Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 48,
              child: ActionMenu(
                items: const [
                  ActionMenuItem(
                    value: 'detail',
                    label: 'Chi tiết kho',
                    icon: Symbols.visibility,
                  ),
                  ActionMenuItem(
                    value: 'adjust',
                    label: 'Điều chỉnh tồn',
                    icon: Symbols.tune,
                  ),
                ],
                onSelected: (action) async {
                  if (action == 'detail') {
                    MainScreen.of(context)
                        .navigate('/inventory/detail', {'item': item});
                  } else if (action == 'adjust') {
                    final adjusted = await showDialog<bool>(
                      context: context,
                      builder: (_) => InventoryAdjustmentDialog(item: item),
                    );
                    if (mounted && adjusted == true) _refreshAlerts();
                  }
                },
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
