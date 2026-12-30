import 'dart:async';
import 'package:customer_directory/customer.dart';
import 'package:customer_directory/customer_repository.dart';
import 'package:customer_directory/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const sample = Customer(
  id: 1,
  name: 'Maya Rao',
  email: 'maya@example.test',
  photo: '',
  company: 'Example Studio',
  title: 'Designer',
  phone: '555-0100',
  address: 'Pune, India',
);

class FakeRepository implements CustomerRepository {
  FakeRepository({this.failFirst = false});
  final bool failFirst;
  final queries = <String>[];

  @override
  Future<CustomerPage> fetch({required String query, required int skip}) async {
    queries.add(query);
    if (failFirst && queries.length == 1) throw TimeoutException('offline');
    if (query.isNotEmpty &&
        !sample.name.toLowerCase().contains(query.toLowerCase())) {
      return const CustomerPage(customers: [], total: 0);
    }
    return const CustomerPage(customers: [sample], total: 1);
  }

  @override
  Future<Customer> detail(int id) async => sample;
}

void main() {
  testWidgets('shows retry, recovers and opens the details screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      DirectoryApp(repository: FakeRepository(failFirst: true)),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Check your internet connection and try again.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Maya Rao'), findsOneWidget);
    expect(find.textContaining('maya@example.test'), findsOneWidget);
    await tester.tap(find.text('Maya Rao'));
    await tester.pumpAndSettle();
    for (final value in [
      '555-0100',
      'Pune, India',
      'Example Studio',
      'Designer',
    ]) {
      expect(find.text(value), findsOneWidget);
    }
  });

  testWidgets(
    'debounces typing, shows empty search and clears back to the list',
    (tester) async {
      final repo = FakeRepository();
      await tester.pumpWidget(DirectoryApp(repository: repo));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'z');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'zz');
      await tester.pump(const Duration(milliseconds: 349));
      expect(repo.queries, ['']);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(repo.queries, ['', 'zz']);
      expect(
        find.text('No customers found. Try a different name.'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(repo.queries, ['', 'zz', '']);
      expect(find.text('Maya Rao'), findsOneWidget);
    },
  );
}
