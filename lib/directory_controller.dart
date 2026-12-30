import 'dart:async';
import 'package:flutter/foundation.dart';
import 'customer.dart';
import 'customer_repository.dart';

class DirectoryController extends ChangeNotifier {
  DirectoryController(
    this._repository, {
    this.debounce = const Duration(milliseconds: 350),
  });
  final CustomerRepository _repository;
  final Duration debounce;

  Timer? _timer;
  int _generation = 0, _skip = 0, _total = 0;
  bool _disposed = false;
  String _query = '';
  List<Customer> _customers = const [];

  List<Customer> get customers => _customers;
  bool get hasMore => _skip < _total;
  bool loading = true, refreshing = false, loadingMore = false;
  String? error, pageError;

  void changeQuery(String value) {
    final next = value.trim();
    if (next == _query) return;
    _query = next;
    final generation = ++_generation;
    _timer?.cancel();
    _customers = const [];
    _skip = _total = 0;
    loading = true;
    refreshing = loadingMore = false;
    error = pageError = null;
    notifyListeners();
    _timer = Timer(debounce, () => _firstPage(generation, keep: false));
  }

  Future<void> refresh() {
    _timer?.cancel();
    return _firstPage(++_generation, keep: _customers.isNotEmpty);
  }

  Future<void> _firstPage(int generation, {required bool keep}) async {
    loading = !keep;
    refreshing = keep;
    loadingMore = false;
    error = pageError = null;
    notifyListeners();
    try {
      final page = await _repository.fetch(query: _query, skip: 0);
      if (!_current(generation)) return;
      _customers = List.unmodifiable(page.customers);
      _skip = page.customers.length;
      _total = page.total;
    } catch (e) {
      if (_current(generation)) error = customerError(e);
    } finally {
      if (_current(generation)) {
        loading = refreshing = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMore() async {
    if (!hasMore || loading || refreshing || loadingMore) return;
    final generation = _generation;
    loadingMore = true;
    pageError = null;
    notifyListeners();
    try {
      final page = await _repository.fetch(query: _query, skip: _skip);
      if (!_current(generation)) return;
      _skip += page.customers.length;
      _total = page.customers.isEmpty ? _skip : page.total;
      final ids = _customers.map((customer) => customer.id).toSet();
      _customers = List.unmodifiable([
        ..._customers,
        ...page.customers.where((customer) => ids.add(customer.id)),
      ]);
    } catch (e) {
      if (_current(generation)) pageError = customerError(e);
    } finally {
      if (_current(generation)) {
        loadingMore = false;
        notifyListeners();
      }
    }
  }

  bool _current(int generation) => !_disposed && generation == _generation;

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}

class CustomerDetailController extends ChangeNotifier {
  CustomerDetailController(this._repository, this.id);
  final CustomerRepository _repository;
  final int id;
  bool _disposed = false;
  bool loading = false;
  Customer? customer;
  String? error;

  Future<void> load() async {
    if (loading) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      customer = await _repository.detail(id);
    } catch (e) {
      error = customerError(e);
    } finally {
      loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
