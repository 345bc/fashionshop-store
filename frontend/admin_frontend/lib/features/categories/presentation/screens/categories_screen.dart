import 'package:material_symbols_icons/symbols.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../theme/app_theme.dart';
import '../../../../widgets/common/action_menu.dart';
import '../../../../widgets/common/bulk_action_bar.dart';
import '../../../../widgets/dialogs/zella_confirm_dialog.dart';
import '../../../../widgets/common/feature_header.dart';
import '../../../../widgets/common/feature_toolbar.dart';
import '../../../../widgets/common/filter_dropdown.dart';
import '../../../../widgets/common/pagination_footer.dart';
import '../../../../widgets/common/status_badge.dart';
import '../../../../widgets/common/zella_checkbox.dart';
import '../../../../widgets/common/zella_toast.dart';
import '../../data/models/category_response_model.dart';
import '../dialogs/category_delete_dialog.dart';
import '../../../../main.dart';
import '../providers/categories_provider.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  late Future<List<CategoryResponseModel>> _parentOptions;
  Set<int> selectedIds = {};
  bool _bulkBusy = false;

  Future<void> _bulk({bool? active}) async {
    if (_bulkBusy) return;
    final ids = selectedIds.toList();
    if (active == null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => ZellaConfirmDialog(
          title: 'Xóa ${ids.length} danh mục?',
          content: const Text(
            'Các danh mục đã chọn sẽ bị xóa. Thao tác này không thể hoàn tác.',
          ),
          confirmText: 'Xóa danh mục',
          onCancel: () => Navigator.pop(dialogContext, false),
          onConfirm: () => Navigator.pop(dialogContext, true),
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() => _bulkBusy = true);
    final succeeded = <int>[];
    final errors = <String>[];
    final provider = context.read<CategoriesProvider>();
    for (final id in ids) {
      try {
        await provider.applyBulkItem(id, active: active);
        succeeded.add(id);
      } catch (error) {
        errors.add(error.toString());
      }
    }
    await provider.loadItems(page: provider.currentPage);
    if (!mounted) return;
    setState(() {
      selectedIds.removeAll(succeeded);
      _bulkBusy = false;
    });
    ZellaToast.show(
      context,
      message: errors.isEmpty
          ? 'Đã ${active == null
                ? 'xóa'
                : active
                ? 'hiện'
                : 'ẩn'} ${succeeded.length} danh mục'
          : 'Đã xử lý ${succeeded.length}/${ids.length} danh mục. ${errors.first}',
      type: errors.isEmpty
          ? ToastType.success
          : succeeded.isEmpty
          ? ToastType.error
          : ToastType.warning,
    );
  }

  @override
  void initState() {
    super.initState();
    _parentOptions = context.read<CategoriesProvider>().loadParentOptions();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CategoriesProvider>().loadItems();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 640;
          final gutter = compact ? 16.0 : 32.0;
          return Stack(
            children: [
              SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(gutter, 24, gutter, 96),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FeatureHeader(
                      title: 'Danh mục',
                      subtitle:
                          'Sắp xếp sản phẩm theo danh mục và danh mục cha',
                      actionLabel: 'Thêm danh mục',
                      actionIcon: Symbols.add,
                      onActionPressed: () =>
                          MainScreen.of(context).navigate('/categories/form'),
                    ),
                    const SizedBox(height: 24),
                    FeatureToolbar(
                      searchHint: 'Tìm theo tên hoặc slug',
                      initialSearchText: context
                          .read<CategoriesProvider>()
                          .currentQuery,
                      onSearchChanged: (query) => context
                          .read<CategoriesProvider>()
                          .loadItems(query: query),
                      filterWidget: Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          FilterDropdown<String>(
                            label: 'Trạng thái',
                            searchHint: 'Tìm trạng thái',
                            value: context.read<CategoriesProvider>().status,
                            defaultValue: 'all',
                            options: const [
                              FilterOption(
                                value: 'active',
                                label: 'Hoạt động',
                                icon: Symbols.check_circle,
                                iconColor: AppTheme.success,
                              ),
                              FilterOption(
                                value: 'inactive',
                                label: 'Đã ẩn',
                                icon: Symbols.cancel,
                              ),
                            ],
                            onChanged: (value) {
                              setState(() => selectedIds.clear());
                              context.read<CategoriesProvider>().setStatus(
                                value,
                              );
                            },
                          ),
                          FutureBuilder<List<CategoryResponseModel>>(
                            future: _parentOptions,
                            builder: (context, snapshot) {
                              if (snapshot.hasError) {
                                return TextButton.icon(
                                  onPressed: () => setState(() {
                                    _parentOptions = context
                                        .read<CategoriesProvider>()
                                        .loadParentOptions();
                                  }),
                                  icon: const Icon(Symbols.refresh),
                                  label: const Text('Tải lại danh mục cha'),
                                );
                              }
                              final provider = context
                                  .watch<CategoriesProvider>();
                              return FilterDropdown<int?>(
                                label: 'Danh mục cha',
                                searchHint: 'Tìm danh mục cha',
                                value: provider.parentId,
                                defaultValue: null,
                                options: [
                                  const FilterOption(
                                    value: 0,
                                    label: 'Danh mục cấp cao nhất',
                                  ),
                                  for (final parent in snapshot.data ?? [])
                                    FilterOption(
                                      value: parent.id,
                                      label: parent.name,
                                    ),
                                ],
                                onChanged: (value) {
                                  setState(() => selectedIds.clear());
                                  provider.setParent(value);
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Consumer<CategoriesProvider>(
                        builder: (context, provider, _) {
                          if (provider.isLoading) {
                            return const Padding(
                              padding: EdgeInsets.all(48),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          if (provider.error != null) {
                            return _listMessage(
                              title: 'Không tải được danh mục',
                              detail: 'Kiểm tra kết nối rồi thử lại.',
                              action: OutlinedButton.icon(
                                onPressed: () => provider.loadItems(
                                  page: provider.currentPage,
                                ),
                                icon: const Icon(Symbols.refresh, size: 18),
                                label: const Text('Thử lại'),
                              ),
                            );
                          }
                          final visible = provider.pageItems;
                          if (visible.isEmpty) {
                            final filtered =
                                provider.currentQuery.trim().isNotEmpty ||
                                provider.status != 'all' ||
                                provider.parentId != null;
                            return _listMessage(
                              title: filtered
                                  ? 'Không tìm thấy danh mục'
                                  : 'Chưa có danh mục',
                              detail: filtered
                                  ? 'Thử đổi từ khóa hoặc bộ lọc.'
                                  : 'Chọn Thêm danh mục để tạo danh mục sản phẩm đầu tiên.',
                            );
                          }
                          return Column(
                            children: [
                              Container(
                                color: AppTheme.surface,
                                padding: EdgeInsets.symmetric(
                                  horizontal: compact ? 12 : 20,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    ZellaCheckbox(
                                      value:
                                          visible.isNotEmpty &&
                                          visible.every(
                                            (item) =>
                                                selectedIds.contains(item.id),
                                          ),
                                      onChanged: (val) {
                                        setState(() {
                                          if (val == true) {
                                            selectedIds.addAll(
                                              visible.map((e) => e.id),
                                            );
                                          } else {
                                            selectedIds.removeAll(
                                              visible.map((e) => e.id),
                                            );
                                          }
                                        });
                                      },
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 5,
                                      child: _header('Danh mục'),
                                    ),
                                    if (!compact) ...[
                                      Expanded(
                                        flex: 3,
                                        child: _header('Danh mục cha'),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: _header('Trạng thái'),
                                      ),
                                    ],
                                    const SizedBox(width: 48),
                                  ],
                                ),
                              ),
                              const Divider(height: 1),
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: visible.length,
                                separatorBuilder: (_, _) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) =>
                                    _row(visible[index], compact: compact),
                              ),
                              const Divider(height: 1),
                              PaginationFooter(
                                currentPage: provider.currentPage,
                                totalPages: provider.totalElements == 0
                                    ? 1
                                    : (provider.totalElements /
                                              provider.pageSize)
                                          .ceil(),
                                totalElements: provider.totalElements,
                                pageSize: provider.pageSize,
                                onPageChanged: (page) =>
                                    provider.loadItems(page: page),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              AbsorbPointer(
                absorbing: _bulkBusy,
                child: BulkActionBar(
                  selectedCount: selectedIds.length,
                  itemLabel: _bulkBusy ? 'đang xử lý...' : 'danh mục đã chọn',
                  onClear: () => setState(() => selectedIds.clear()),
                  actions: [
                    BulkActionButton(
                      icon: Symbols.visibility,
                      tooltip: 'Hiện danh mục',
                      onPressed: () => _bulk(active: true),
                    ),
                    BulkActionButton(
                      icon: Symbols.visibility_off,
                      tooltip: 'Ẩn danh mục',
                      onPressed: () => _bulk(active: false),
                    ),
                    BulkActionButton(
                      icon: Symbols.delete,
                      tooltip: 'Xóa danh mục',
                      isDanger: true,
                      onPressed: () => _bulk(),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _edit(CategoryResponseModel category) {
    MainScreen.of(context).navigate('/categories/form', {'category': category});
  }

  Text _header(String label) => Text(
    label,
    style: const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: AppTheme.textSecondary,
    ),
  );

  Widget _listMessage({
    required String title,
    required String detail,
    Widget? action,
  }) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          detail,
          style: const TextStyle(color: AppTheme.textSecondary),
          textAlign: TextAlign.center,
        ),
        if (action != null) ...[const SizedBox(height: 12), action],
      ],
    ),
  );

  Widget _row(CategoryResponseModel category, {required bool compact}) {
    final selected = selectedIds.contains(category.id);
    final parent = Text(
      category.parentName ?? 'Cấp cao nhất',
      maxLines: compact ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: AppTheme.textSecondary),
    );
    final status = StatusBadge(
      text: category.isActive ? 'Hoạt động' : 'Đã ẩn',
      textColor: category.isActive ? AppTheme.success : AppTheme.text,
      backgroundColor: category.isActive
          ? AppTheme.success.withAlpha(25)
          : AppTheme.surface,
    );
    return Material(
      color: selected ? AppTheme.surface : AppTheme.background,
      child: InkWell(
        onTap: () => _edit(category),
        mouseCursor: SystemMouseCursors.click,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 20,
            vertical: 10,
          ),
          child: Row(
            children: [
              ZellaCheckbox(
                value: selected,
                onChanged: (checked) => setState(() {
                  if (checked == true) {
                    selectedIds.add(category.id);
                  } else {
                    selectedIds.remove(category.id);
                  }
                }),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 5,
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        width: compact ? 36 : 44,
                        height: compact ? 44 : 52,
                        color: AppTheme.surface,
                        child: category.imageUrl == null
                            ? const Icon(
                                Symbols.image,
                                size: 18,
                                color: AppTheme.textMuted,
                              )
                            : Image.network(
                                category.imageUrl!,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => const Icon(
                                  Symbols.broken_image,
                                  size: 18,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (compact) ...[
                            const SizedBox(height: 4),
                            parent,
                            const SizedBox(height: 4),
                            status,
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                ),
              ),
              if (!compact) ...[
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: parent,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Align(alignment: Alignment.centerLeft, child: status),
                ),
              ],
              SizedBox(
                width: 48,
                child: ActionMenu(
                  items: const [
                    ActionMenuItem(
                      value: 'edit',
                      label: 'Chỉnh sửa',
                      icon: Symbols.edit,
                    ),
                    ActionMenuItem(
                      value: 'delete',
                      label: 'Xóa danh mục',
                      icon: Symbols.delete,
                      color: AppTheme.danger,
                    ),
                  ],
                  onSelected: (value) {
                    if (value == 'edit') {
                      _edit(category);
                    } else if (value == 'delete') {
                      showDialog(
                        context: context,
                        builder: (_) =>
                            CategoryDeleteDialog(category: category),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
