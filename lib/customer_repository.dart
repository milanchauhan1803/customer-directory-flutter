import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'customer.dart';

abstract interface class CustomerRepository {
  Future<CustomerPage> fetch({required String query, required int skip});
  Future<Customer> detail(int id);
}

const pageSize = 20;

class CustomerApiException implements Exception {
  const CustomerApiException(this.statusCode);
  final int statusCode;
}

class HttpCustomerRepository implements CustomerRepository {
  HttpCustomerRepository(this.client);
  final http.Client client;

  Future<Map<String, dynamic>> _get(
    String path, [
    Map<String, String>? params,
  ]) async {
    final uri = Uri.https('dummyjson.com', path, params);
    final response = await client.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw CustomerApiException(response.statusCode);
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  @override
  Future<CustomerPage> fetch({required String query, required int skip}) async {
    final json = await _get(query.isEmpty ? '/users' : '/users/search', {
      if (query.isNotEmpty) 'q': query,
      'limit': '$pageSize',
      'skip': '$skip',
    });
    return CustomerPage(
      customers: (json['users'] as List<dynamic>)
          .map((entry) => Customer.fromJson(entry as Map<String, dynamic>))
          .toList(),
      total: json['total'] as int,
    );
  }

  @override
  Future<Customer> detail(int id) async =>
      Customer.fromJson(await _get('/users/$id'));
}

String customerError(Object error) {
  if (error is TimeoutException || error is http.ClientException) {
    return 'Check your internet connection and try again.';
  }
  return 'Could not load customer data. Please try again.';
}
