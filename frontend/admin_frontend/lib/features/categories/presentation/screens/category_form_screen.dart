import 'package:material_symbols_icons/symbols.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';

import '../../../../widgets/common/form_draft_guard.dart';

import 'dart:typed_data';

import '../../../../theme/app_theme.dart';
import '../../../../widgets/common/searchable_select_field.dart';
import '../../../../widgets/common/zella_toast.dart';
import '../../data/models/category_response_model.dart';
import '../providers/categories_provider.dart';

class CategoryFormScreen extends StatefulWidget {
  final CategoryResponseModel? category;
  final VoidCallback? onClose;
  final bool creatingParent;

  const CategoryFormScreen({
    super.key,
    this.category,
    this.onClose,
    this.creatingParent = false,
  });

  @override
  State<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends State<CategoryFormScreen>
    with FormDraftGuard<CategoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late Future<List<CategoryResponseModel>> _parentsFuture;
  late bool _isRoot;
  int? _parentId;
  late bool _isActive;
  bool _saving = false;
  Uint8List? _imageBytes;
  String? _imageName, _imageUrl;
  int? _persistedId;

  @override
  List<Object?> get draftValues => [
    _name.text,
    _isRoot,
    _parentId,
    _isActive,
    _imageBytes,
    _imageUrl,
  ];

  @override
  bool get draftBusy => _saving;

  @override
  void leaveDraft() =>
      widget.onClose == null ? Navigator.of(context).pop() : widget.onClose!();

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.category?.name ?? '');
    _parentId = widget.category?.parentId;
    _isRoot =
        widget.creatingParent || (widget.category != null && _parentId == null);
    _isActive = widget.category?.isActive ?? true;
    _persistedId = widget.category?.id;
    _imageUrl = widget.category?.imageUrl;
    captureDraft();
    _parentsFuture = widget.creatingParent || _isRoot
        ? Future.value(const <CategoryResponseModel>[])
        : context.read<CategoriesProvider>().loadParentOptions();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    if (!_isRoot && _parentId == null) {
      ZellaToast.show(
        context,
        message: 'Vui lòng chọn danh mục cha',
        type: ToastType.warning,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final data = {
        'name': _name.text.trim(),
        'parentId': _isRoot ? null : _parentId,
        'isActive': _isActive,
        'imageUrl': _imageUrl,
      };
      final provider = context.read<CategoriesProvider>();
      if (_persistedId == null) {
        final saved = await provider.createItem(data);
        _persistedId = saved.id;
      } else {
        await provider.updateItem(_persistedId!, data);
      }
      if (_imageBytes != null) {
        final saved = await provider.uploadImage(
          _persistedId!,
          _imageName!,
          _imageBytes!,
        );
        _imageUrl = saved.imageUrl;
        _imageBytes = null;
      }
      if (!mounted) return;
      ZellaToast.show(
        context,
        message: widget.category == null
            ? 'Thêm danh mục thành công'
            : 'Cập nhật danh mục thành công',
        type: ToastType.success,
      );
      if (widget.onClose case final close?) {
        close();
      } else {
        Navigator.of(context).pop(_persistedId);
      }
    } catch (error) {
      if (mounted) {
        ZellaToast.show(
          context,
          message:
              'Không thể hoàn tất lưu danh mục: $error. Bạn có thể thử lưu lại.',
          type: ToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'gif', 'webp'],
        withData: true,
      );
      if (result == null || !mounted) return;
      final file = result.files.single;
      if (file.bytes == null || file.bytes!.isEmpty) {
        throw Exception('Không đọc được ảnh');
      }
      setState(() {
        _imageBytes = file.bytes;
        _imageName = file.name;
      });
    } catch (error) {
      if (mounted) {
        ZellaToast.show(
          context,
          message: 'Không thể chọn ảnh: $error',
          type: ToastType.error,
        );
      }
    }
  }

  bool _canBeParent(
    CategoryResponseModel candidate,
    Map<int, CategoryResponseModel> byId,
  ) {
    if (!candidate.isActive) return false;
    final editedId = widget.category?.id;
    if (editedId == null) return true;
    var current = candidate;
    final visited = <int>{};
    while (visited.add(current.id)) {
      if (current.id == editedId) return false;
      final next = byId[current.parentId];
      if (next == null) break;
      current = next;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.creatingParent
        ? 'Thêm danh mục cha'
        : widget.category == null
        ? 'Thêm danh mục'
        : 'Chỉnh sửa danh mục';
    final screen = Scaffold(
      backgroundColor: const Color(0xFFF8F9FC),
      body: Theme(
        data: Theme.of(context).copyWith(
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 15,
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppTheme.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppTheme.primary),
            ),
          ),
        ),
        child: Form(
          key: _formKey,
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: EdgeInsets.all(box.maxWidth < 700 ? 16 : 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Về danh sách danh mục',
                        onPressed: _saving ? null : requestClose,
                        icon: const Icon(Symbols.arrow_back),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  AbsorbPointer(
                    absorbing: _saving,
                    child: _section(
                      'Thông tin cơ bản',
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _name,
                            decoration: const InputDecoration(
                              labelText: 'Tên danh mục *',
                              hintText: 'Nhập tên danh mục',
                            ),
                            maxLength: 100,
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Vui lòng nhập tên danh mục'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          if (widget.category == null && !widget.creatingParent)
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Tạo danh mục cha'),
                              value: _isRoot,
                              onChanged: (value) =>
                                  setState(() => _isRoot = value),
                            ),
                          if (!_isRoot)
                            FutureBuilder<List<CategoryResponseModel>>(
                              future: _parentsFuture,
                              builder: (context, snapshot) {
                                if (!snapshot.hasData) {
                                  return Text(
                                    snapshot.hasError
                                        ? 'Không tải được danh mục cha: ${snapshot.error}'
                                        : 'Đang tải danh mục cha',
                                  );
                                }
                                final byId = {
                                  for (final item in snapshot.data!)
                                    item.id: item,
                                };
                                final choices = snapshot.data!
                                    .where((item) => _canBeParent(item, byId))
                                    .toList();
                                final validParent = choices.any(
                                  (item) => item.id == _parentId,
                                );
                                return SearchableSelectField<int>(
                                  key: ValueKey(_parentId),
                                  initialValue: validParent ? _parentId : null,
                                  decoration: const InputDecoration(
                                    labelText: 'Danh mục cha *',
                                  ),
                                  items: [
                                    ...choices.map(
                                      (item) => DropdownMenuItem<int>(
                                        value: item.id,
                                        child: Text(item.name),
                                      ),
                                    ),
                                  ],
                                  onChanged: (value) =>
                                      setState(() => _parentId = value),
                                  validator: (_) {
                                    if (!_isRoot && _parentId == null) {
                                      return 'Vui lòng chọn danh mục cha';
                                    }
                                    return _parentId != null && !validParent
                                        ? 'Danh mục cha không hợp lệ'
                                        : null;
                                  },
                                );
                              },
                            ),
                          if (!_isRoot)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: _createParent,
                                icon: const Icon(Symbols.add),
                                label: const Text('Thêm danh mục cha'),
                              ),
                            ),
                          const SizedBox(height: 16),
                          SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            tileColor: AppTheme.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            title: const Text('Trạng thái hoạt động'),
                            subtitle: const Text(
                              'Cho phép hiển thị danh mục',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            value: _isActive,
                            activeThumbColor: AppTheme.primary,
                            onChanged: widget.creatingParent
                                ? null
                                : (value) => setState(() => _isActive = value),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _section(
                    'Ảnh danh mục',
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          height: 152,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.borderLight),
                          ),
                          child: _imageBytes != null
                              ? Image.memory(
                                  _imageBytes!,
                                  height: 160,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) =>
                                      const Text('Không thể xem trước ảnh'),
                                )
                              : _imageUrl != null
                              ? Image.network(
                                  _imageUrl!,
                                  height: 160,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) =>
                                      const Text('Không tải được ảnh danh mục'),
                                )
                              : const Center(
                                  child: Icon(
                                    Symbols.add_photo_alternate,
                                    size: 32,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _saving ? null : _pickImage,
                              icon: const Icon(Symbols.upload_file),
                              label: const Text('Chọn ảnh từ máy'),
                            ),
                            if (_imageBytes != null || _imageUrl != null)
                              TextButton.icon(
                                onPressed: _saving
                                    ? null
                                    : () => setState(() {
                                        _imageBytes = null;
                                        _imageName = null;
                                        _imageUrl = null;
                                      }),
                                icon: const Icon(Symbols.delete),
                                label: const Text('Bỏ ảnh'),
                              ),
                          ],
                        ),
                        const Text(
                          'Hỗ trợ JPG, PNG, GIF, WebP.',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      spacing: 12,
                      children: [
                        OutlinedButton(
                          onPressed: _saving ? null : requestClose,
                          child: const Text('Hủy'),
                        ),
                        FilledButton(
                          onPressed: _saving ? null : _submit,
                          child: Text(_saving ? 'Đang lưu…' : 'Lưu danh mục'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return widget.onClose == null ? guardRoute(screen) : screen;
  }

  Future<void> _createParent() async {
    final id = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => const CategoryFormScreen(creatingParent: true),
      ),
    );
    if (id == null || !mounted) return;
    setState(() {
      _parentId = id;
      _parentsFuture = context.read<CategoriesProvider>().loadParentOptions();
    });
  }

  Widget _section(String title, Widget content) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppTheme.borderLight),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
        ),
        const Divider(height: 1),
        Padding(padding: const EdgeInsets.all(24), child: content),
      ],
    ),
  );
}
