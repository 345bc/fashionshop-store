import 'package:material_symbols_icons/symbols.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';

import '../../../../widgets/common/form_draft_guard.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../theme/app_theme.dart';
import '../../../../widgets/dialogs/zella_form_dialog.dart';
import '../../../sizeguides/presentation/providers/size_guides_provider.dart';
import '../../data/attribute_kind.dart';
import '../providers/attribute_provider.dart';
import '../../../../widgets/common/zella_toast.dart';

class AttributeFormDialog extends StatefulWidget {
  final AttributeKind kind;
  final Map<String, dynamic>? item;
  const AttributeFormDialog({super.key, required this.kind, this.item});

  @override
  State<AttributeFormDialog> createState() => _AttributeFormDialogState();
}

class _AttributeFormDialogState extends State<AttributeFormDialog>
    with FormDraftGuard<AttributeFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _code;
  late final TextEditingController _hex;
  late final TextEditingController _order;
  late final TextEditingController _description;
  String? _currentImageUrl;
  PlatformFile? _selectedImage;
  bool _removeImage = false;
  int? _createdGuideId;
  bool _isActive = true;
  bool _saving = false;

  @override
  List<Object?> get draftValues => [
    _name.text,
    _code.text,
    _hex.text,
    _order.text,
    _description.text,
    _currentImageUrl,
    _selectedImage,
    _removeImage,
    _isActive,
  ];

  @override
  bool get draftBusy => _saving;

  @override
  void leaveDraft() => Navigator.of(context).pop();

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _name = TextEditingController(text: item?['name']?.toString() ?? '');
    _code = TextEditingController(text: item?['code']?.toString() ?? '');
    _hex = TextEditingController(text: item?['hexCode']?.toString() ?? '');
    _order = TextEditingController(
      text: item?['displayOrder']?.toString() ?? '0',
    );
    _description = TextEditingController(
      text: item?['description']?.toString() ?? '',
    );
    _currentImageUrl = item?['guideImageUrl'] as String?;
    _isActive = item?['isActive'] != false;
    captureDraft();
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _hex.dispose();
    _order.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_formKey.currentState?.validate() != true) return;
    setState(() => _saving = true);
    var detailsSaved = false;
    try {
      final Map<String, dynamic> data;
      switch (widget.kind) {
        case AttributeKind.color:
          data = {
            'name': _name.text.trim(),
            'code': _code.text.trim().toUpperCase(),
            'hexCode': _hex.text.trim().toUpperCase(),
          };
        case AttributeKind.size:
          data = {
            'name': _name.text.trim(),
            'displayOrder': int.parse(_order.text.trim()),
          };
        case AttributeKind.sizeGuide:
          data = {
            'name': _name.text.trim(),
            'description': _description.text.trim(),
            'guideImageUrl': _currentImageUrl,
            'isActive': _isActive,
          };
      }
      final provider = context.read<AttributeProvider>();
      if (widget.item == null) {
        if (_createdGuideId == null) {
          final created = await provider.create(data);
          if (widget.kind == AttributeKind.sizeGuide) {
            _createdGuideId = (created['id'] as num).toInt();
          }
        } else {
          await provider.update(_createdGuideId!, data);
        }
      } else {
        await provider.update((widget.item!['id'] as num).toInt(), data);
      }
      detailsSaved = true;
      if (widget.kind == AttributeKind.sizeGuide) {
        final guideId = _createdGuideId ?? (widget.item!['id'] as num).toInt();
        if (_selectedImage != null) {
          final updated = await provider.uploadSizeGuideImage(
            guideId,
            _selectedImage!.name,
            _selectedImage!.bytes!,
          );
          _currentImageUrl = updated['guideImageUrl'] as String?;
          _selectedImage = null;
          await provider.load();
        } else if (_removeImage) {
          await provider.removeSizeGuideImage(guideId);
          _currentImageUrl = null;
          _removeImage = false;
          await provider.load();
        }
      }
      if (!mounted) return;
      if (widget.kind == AttributeKind.sizeGuide) {
        context.read<SizeGuidesProvider>().loadItems();
      }
      ZellaToast.show(
        context,
        message: widget.item == null
            ? 'Thêm thành công'
            : 'Cập nhật thành công',
        type: ToastType.success,
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        ZellaToast.show(
          context,
          message: detailsSaved && widget.kind == AttributeKind.sizeGuide
              ? 'Thông tin Size Guide đã lưu, nhưng ảnh chưa lưu xong: $error'
              : 'Không thể lưu ${widget.kind.singular}: $error',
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
      if (!mounted || result == null || result.files.isEmpty) return;
      final file = result.files.first;
      if (file.bytes == null || file.size == 0 || file.size > 10485760) {
        ZellaToast.show(
          context,
          message: 'Ảnh cần có dung lượng từ 1 byte đến 10 MB.',
          type: ToastType.warning,
        );
        return;
      }
      setState(() {
        _selectedImage = file;
        _removeImage = false;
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

  String _imageUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri != null && uri.hasScheme) return url;
    final base = Uri.parse(ApiEndpoints.baseUrl);
    return base.origin + (url.startsWith('/') ? url : '/$url');
  }

  String? _required(String? value, int limit) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Vui lòng nhập thông tin';
    return text.length > limit ? 'Tối đa $limit ký tự' : null;
  }

  @override
  Widget build(BuildContext context) {
    return guardRoute(
      ZellaFormDialog(
        title: widget.item == null
            ? 'Thêm ${widget.kind.singular}'
            : 'Chỉnh sửa ${widget.kind.singular}',
        width: widget.kind == AttributeKind.color ? 720 : 560,
        subtitle: widget.kind == AttributeKind.color
            ? 'Thông tin tên, mã và màu hiển thị.'
            : null,
        confirmText: widget.item == null ? 'Thêm mới' : 'Lưu thay đổi',
        isLoading: _saving,
        onCancel: requestClose,
        onConfirm: _save,
        content: widget.kind == AttributeKind.color
            ? _buildColorForm(context)
            : Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.kind == AttributeKind.size)
                        TextFormField(
                          controller: _name,
                          textCapitalization: TextCapitalization.characters,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(100),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Size *',
                            hintText: 'Ví dụ: S, XL, 39 hoặc 39-40',
                          ),
                          validator: (value) => _required(value, 100),
                        )
                      else
                        TextFormField(
                          controller: _name,
                          decoration: InputDecoration(
                            labelText: 'Tên ${widget.kind.singular} *',
                          ),
                          validator: (value) => _required(
                            value,
                            widget.kind == AttributeKind.color ? 50 : 100,
                          ),
                        ),
                      const SizedBox(height: 18),
                      if (widget.kind == AttributeKind.size)
                        TextFormField(
                          controller: _order,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Thứ tự hiển thị *',
                          ),
                          validator: (value) {
                            final number = int.tryParse(value?.trim() ?? '');
                            return number == null || number < 0
                                ? 'Nhập số nguyên từ 0 trở lên'
                                : null;
                          },
                        ),
                      if (widget.kind == AttributeKind.sizeGuide) ...[
                        TextFormField(
                          controller: _description,
                          maxLines: 3,
                          decoration: const InputDecoration(labelText: 'Mô tả'),
                          validator: (value) => (value?.length ?? 0) > 500
                              ? 'Tối đa 500 ký tự'
                              : null,
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Ảnh hướng dẫn',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 10),
                        if (_selectedImage != null)
                          Image.memory(
                            _selectedImage!.bytes!,
                            height: 180,
                            fit: BoxFit.contain,
                          )
                        else if (_currentImageUrl != null && !_removeImage)
                          Image.network(
                            _imageUrl(_currentImageUrl!),
                            height: 180,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const SizedBox(
                              height: 120,
                              child: Icon(Symbols.broken_image),
                            ),
                          ),
                        if (_selectedImage == null &&
                            (_currentImageUrl == null || _removeImage))
                          const Text('Chưa có ảnh hướng dẫn.'),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _saving ? null : _pickImage,
                              icon: const Icon(Symbols.upload_file),
                              label: Text(
                                _currentImageUrl == null
                                    ? 'Chọn ảnh từ máy'
                                    : 'Thay ảnh',
                              ),
                            ),
                            if (_selectedImage != null ||
                                (_currentImageUrl != null && !_removeImage))
                              TextButton.icon(
                                onPressed: _saving
                                    ? null
                                    : () => setState(() {
                                        _selectedImage = null;
                                        _removeImage = _currentImageUrl != null;
                                      }),
                                icon: const Icon(Symbols.delete),
                                label: const Text('Xóa ảnh'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Hoạt động'),
                          value: _isActive,
                          activeThumbColor: AppTheme.primary,
                          onChanged: (value) =>
                              setState(() => _isActive = value),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildColorForm(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          hintStyle: const TextStyle(color: AppTheme.textMuted),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 16,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(9)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: const BorderSide(color: AppTheme.borderLight),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: const BorderSide(color: AppTheme.primary),
          ),
        ),
      ),
      child: AbsorbPointer(
        absorbing: _saving,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 12, right: 6, bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _colorRow(
                  'Tên màu *',
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(
                      hintText: 'Ví dụ: Đen, Trắng, Xanh navy',
                    ),
                    validator: (value) => _required(value, 50),
                  ),
                ),
                const SizedBox(height: 24),
                _colorRow(
                  'Mã màu *',
                  TextFormField(
                    controller: _code,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      hintText: 'Ví dụ: BLK, WHT, NAVY',
                    ),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return 'Vui lòng nhập mã màu';
                      return RegExp(r'^[A-Za-z0-9_-]{1,10}$').hasMatch(text)
                          ? null
                          : 'Tối đa 10 ký tự: chữ, số, _ hoặc -';
                    },
                  ),
                ),
                const SizedBox(height: 24),
                _colorRow(
                  'Mã HEX',
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _hex,
                    builder: (context, value, _) {
                      final valid = RegExp(r'^#[0-9A-Fa-f]{6}$')
                          .hasMatch(value.text.trim());
                      final color = valid
                          ? Color(
                              int.parse(
                                'FF${value.text.trim().substring(1)}',
                                radix: 16,
                              ),
                            )
                          : null;
                      return TextFormField(
                        controller: _hex,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: '#000000',
                          helperText:
                              'Mã màu hiển thị trên sản phẩm, ví dụ #1A1A1A.',
                          helperMaxLines: 2,
                          suffixIcon: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: color ?? AppTheme.surface,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppTheme.border),
                              ),
                              child: color == null
                                  ? const Icon(
                                      Icons.palette_outlined,
                                      size: 16,
                                      color: AppTheme.textMuted,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          return text.isEmpty ||
                                  RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(text)
                              ? null
                              : 'Mã HEX phải có dạng #RRGGBB';
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _colorRow(String label, Widget field) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final title = Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, color: AppTheme.text),
          ),
        );
        if (constraints.maxWidth < 560) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [title, const SizedBox(height: 10), field],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 190, child: title),
            Expanded(child: field),
          ],
        );
      },
    );
  }
}
