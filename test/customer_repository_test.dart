import 'dart:convert';

import 'package:customer_directory/customer_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'encodes the search query and requests 20 records at the requested offset',
    () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'dummyjson.com');
        expect(request.url.path, '/users/search');
        expect(request.url.queryParameters, {
          'q': 'Ana María',
          'limit': '20',
          'skip': '20',
        });
        return http.Response(
          jsonEncode({
            'users': [
              {'id': 42, 'firstName': 'Ana', 'lastName': 'María'},
            ],
            'total': 21,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      addTearDown(client.close);
      final result = await HttpCustomerRepository(
        client,
      ).fetch(query: 'Ana María', skip: 20);
      expect(result.total, 21);
      expect(result.customers.single.name, 'Ana María');
    },
  );

  test('maps details from the customer address and nested company', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/users/42');
      return http.Response(
        jsonEncode({
          'id': 42,
          'firstName': 'Ana',
          'lastName': 'Rao',
          'phone': '555-0101',
          'address': {
            'address': '12 High St',
            'city': 'Pune',
            'country': 'India',
          },
          'company': {
            'name': 'Example Studio',
            'title': 'Designer',
            'address': {'address': 'Office address'},
          },
        }),
        200,
      );
    });
    addTearDown(client.close);
    final result = await HttpCustomerRepository(client).detail(42);
    expect(result.address, '12 High St, Pune, India');
    expect(result.title, 'Designer');
    expect(result.company, 'Example Studio');
    expect(result.phone, '555-0101');
  });
}
