// GENERATED FROM TEMPLATE: templates/feature_provider.dart.template
import 'package:flutter/foundation.dart';

import '../../data/models/user_response_model.dart';
import '../../data/api/users_repository.dart';

class UsersProvider extends ChangeNotifier {
  final UsersRepository _repository;

  UsersProvider({UsersRepository? repository})
    : _repository = repository ?? UsersRepository();
  int _requestId = 0;
  String _currentStatus = 'ALL';
  String get currentStatus => _currentStatus;

  bool _isLoading = false;
  String? _error;
  List<UserResponseModel> _items = [];
  int _totalElements = 0;
  int _currentPage = 0;
  int _requestedPage = 0;

  Future<void> retry() => loadItems(page: _requestedPage);
  final int _pageSize = 15;

  String? _currentQuery;
  String? _currentRole;

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<UserResponseModel> get items => _items;
  int get totalElements => _totalElements;
  int get currentPage => _currentPage;
  int get pageSize => _pageSize;
  String? get currentQuery => _currentQuery;
  String? get currentRole => _currentRole;

  void resetFilters() {
    _currentQuery = null;
    _currentRole = null;
    _currentStatus = 'ALL';
    _currentPage = 0;
    _requestedPage = 0;
    _requestId++;
    _isLoading = false;
  }

  Future<void> loadItems({
    int page = 0,
    String? query,
    String? role,
    String? status,
  }) async {
    final requestId = ++_requestId;
    _requestedPage = page;
    try {
      _isLoading = true;
      _error = null;
      if (query != null) _currentQuery = query;
      if (role != null) _currentRole = role;
      if (status != null) _currentStatus = status;
      notifyListeners();

      final result = await _repository.getAll(
        page: page,
        size: _pageSize,
        query: _currentQuery,
        role: _currentRole == 'ALL' ? null : _currentRole,
        active: _currentStatus == 'ALL' ? null : _currentStatus == 'ACTIVE',
      );

      if (requestId != _requestId) return;
      _items = (result['content'] as List)
          .map((e) => UserResponseModel.fromJson(e))
          .toList();
      _totalElements = result['totalElements'] ?? 0;
      _currentPage = result['number'] ?? 0;
    } catch (e) {
      if (requestId != _requestId) return;
      _error = e.toString();
    } finally {
      if (requestId == _requestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> createItem(Map<String, dynamic> data) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _repository.create(data);
      await loadItems(page: _currentPage);
    } catch (e) {
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateItem(int id, Map<String, dynamic> data) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _repository.update(id, data);
      await loadItems(page: _currentPage);
    } catch (e) {
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Set<int>> toggleActiveBulk(List<int> ids, bool isActive) async {
    final users = {for (final user in _items) user.id: user};
    final results = await Future.wait(
      ids.map((id) async {
        try {
          final user =
              users[id] ??
              UserResponseModel.fromJson(await _repository.getById(id));
          final data = user.toJson()..['isActive'] = isActive;
          await _repository.update(id, data);
          return null;
        } catch (_) {
          return id;
        }
      }),
    );
    await loadItems(page: _currentPage);
    return results.whereType<int>().toSet();
  }

  Future<void> deleteItem(int id) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _repository.delete(id);
      await loadItems(page: _currentPage);
    } catch (e) {
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
