import 'package:flutter/foundation.dart';

import '../../data/api/product_variant_repository.dart';
import '../../data/api/variant_image_repository.dart';

class ProductVariantsProvider extends ChangeNotifier {
  final ProductVariantRepository _repository = ProductVariantRepository();
  final VariantImageRepository _imageRepository = VariantImageRepository();
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = false;
  String? _error;
  int _productId = 0;
  int _currentPage = 0;
  int _totalElements = 0;
  final int _pageSize = 15;
  String _query = '';

  List<Map<String, dynamic>> get items => _items;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get productId => _productId;
  int get currentPage => _currentPage;
  int get totalElements => _totalElements;
  int get pageSize => _pageSize;
  String get query => _query;

  void resetFilters() {
    _query = '';
    _currentPage = 0;
  }

  Future<void> loadItems({
    required int productId,
    int page = 0,
    String? query,
  }) async {
    if (_productId != productId) {
      _items = [];
      _totalElements = 0;
      _currentPage = 0;
      _query = '';
    }
    if (query != null) _query = query;
    _productId = productId;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _repository.getAll(
        productId: productId,
        page: page,
        size: _pageSize,
        query: _query,
        groupByColor: true,
      );
      _items = (data['content'] as List<dynamic>).cast<Map<String, dynamic>>();
      _totalElements = (data['totalElements'] as num).toInt();
      _currentPage = (data['number'] as num).toInt();
    } catch (error) {
      _error = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> createItem(
    Map<String, dynamic> data, {
    bool refresh = true,
  }) async {
    final variant = await _repository.create(data);
    if (refresh) await loadItems(productId: _productId, page: _currentPage);
    return variant;
  }

  Future<void> updateItem(
    int id,
    Map<String, dynamic> data, {
    bool refresh = true,
  }) async {
    await _repository.update(id, data);
    if (refresh) await loadItems(productId: _productId, page: _currentPage);
  }

  Future<Set<({int sizeId, int colorId})>> loadExistingCombinations(
    int productId,
  ) async {
    final combinations = <({int sizeId, int colorId})>{};
    var page = 0;
    while (true) {
      final data = await _repository.getAll(
        productId: productId,
        page: page,
        size: 100,
      );
      for (final item in data['content'] as List) {
        final size = item['sizeId'] as num?;
        final color = item['colorId'] as num?;
        if (size != null && color != null) {
          combinations.add((sizeId: size.toInt(), colorId: color.toInt()));
        }
      }
      page++;
      if (page >= (data['totalPages'] as num).toInt()) return combinations;
    }
  }

  Future<void> toggleActiveBulk(List<int> ids, bool isActive) async {
    _isLoading = true;
    notifyListeners();
    try {
      final futures = ids.map((id) {
        final item = _items.firstWhere((e) => (e['id'] as num).toInt() == id);
        final data = Map<String, dynamic>.from(item);
        data['isActive'] = isActive;
        return _repository.update(id, data);
      });
      await Future.wait(futures);
      await loadItems(productId: _productId, page: _currentPage);
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<({Set<int> deleted, Map<int, String> errors})> deleteItems(
    int productId,
    Set<int> ids,
  ) async {
    final deleted = <int>{};
    final errors = <int, String>{};
    for (final id in ids) {
      try {
        await _repository.delete(id);
        deleted.add(id);
      } catch (error) {
        errors[id] = error.toString().replaceFirst('Exception: ', '');
      }
    }
    if (_productId == productId) {
      await loadItems(productId: productId, page: _currentPage);
      if (_productId == productId &&
          _error == null &&
          _items.isEmpty &&
          _currentPage > 0) {
        final lastPage = _totalElements == 0
            ? 0
            : (_totalElements - 1) ~/ _pageSize;
        await loadItems(productId: productId, page: lastPage);
      }
    }
    return (deleted: deleted, errors: errors);
  }

  Future<
    ({List<Map<String, dynamic>> sizes, List<Map<String, dynamic>> colors})
  >
  loadOptions() async {
    final results = await Future.wait([
      _repository.getSizes(),
      _repository.getColors(),
    ]);
    return (sizes: results[0], colors: results[1]);
  }

  Future<List<Map<String, dynamic>>> loadImages(int variantId) =>
      _imageRepository.getByVariantId(variantId);

  Future<Map<String, dynamic>> uploadImage({
    required int variantId,
    required String fileName,
    required Uint8List bytes,
    required bool isPrimary,
    required int displayOrder,
  }) => _imageRepository.upload(
    variantId: variantId,
    fileName: fileName,
    bytes: bytes,
    isPrimary: isPrimary,
    displayOrder: displayOrder,
  );

  Future<Map<String, dynamic>> updateImage({
    required int id,
    required int variantId,
    required String imageUrl,
    required bool isPrimary,
    required int displayOrder,
  }) => _imageRepository.update(
    id: id,
    variantId: variantId,
    imageUrl: imageUrl,
    isPrimary: isPrimary,
    displayOrder: displayOrder,
  );

  Future<void> deleteImage(int id) => _imageRepository.delete(id);
}
