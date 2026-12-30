import 'dart:async';
import 'package:customer_directory/customer.dart';
import 'package:customer_directory/customer_repository.dart';
import 'package:customer_directory/directory_controller.dart';
import 'package:flutter_test/flutter_test.dart';

Customer makeCustomer(int id) => Customer(
  id: id,
  name: 'Customer $id',
  email: '',
  photo: '',
  company: '',
  title: '',
  phone: '',
  address: '',
);

class FakeRepository implements CustomerRepository {
  final calls = <(String, int)>[];
  final responses = <Completer<CustomerPage>>[];

  @override
  Future<CustomerPage> fetch({required String query, required int skip}) {
    calls.add((query, skip));
    final response = Completer<CustomerPage>();
    responses.add(response);
    return response.future;
  }

  @override
  Future<Customer> detail(int id) async => makeCustomer(id);
}

void main() {
  test(
    'paginates at offset 20 and ignores overlapping scroll events',
    () async {
      final repo = FakeRepository();
      final state = DirectoryController(repo);
      addTearDown(state.dispose);
      final first = state.refresh();
      repo.responses[0].complete(
        CustomerPage(
          customers: List.generate(20, (i) => makeCustomer(i + 1)),
          total: 21,
        ),
      );
      await first;
      final more = state.loadMore();
      await state.loadMore();
      expect(repo.calls, [('', 0), ('', 20)]);
      repo.responses[1].complete(
        CustomerPage(customers: [makeCustomer(21)], total: 21),
      );
      await more;
      expect(state.customers.length, 21);
      expect(state.hasMore, isFalse);
    },
  );

  test('refresh supersedes a slower response', () async {
    final repo = FakeRepository();
    final state = DirectoryController(repo);
    addTearDown(state.dispose);
    final first = state.refresh();
    final latest = state.refresh();
    repo.responses[1].complete(
      CustomerPage(customers: [makeCustomer(2)], total: 1),
    );
    await latest;
    repo.responses[0].complete(
      CustomerPage(customers: [makeCustomer(1)], total: 1),
    );
    await first;
    expect(state.customers.single.id, 2);
  });

  test(
    'failed pagination keeps visible customers and retries the same offset',
    () async {
      final repo = FakeRepository();
      final state = DirectoryController(repo);
      addTearDown(state.dispose);
      final first = state.refresh();
      repo.responses[0].complete(
        CustomerPage(
          customers: List.generate(20, (i) => makeCustomer(i + 1)),
          total: 21,
        ),
      );
      await first;
      final second = state.loadMore();
      repo.responses[1].completeError(TimeoutException('offline'));
      await second;
      expect(state.customers, hasLength(20));
      expect(state.pageError, isNotNull);
      final retry = state.loadMore();
      expect(repo.calls.last, ('', 20));
      repo.responses[2].complete(
        CustomerPage(customers: [makeCustomer(21)], total: 21),
      );
      await retry;
      expect(state.customers, hasLength(21));
      expect(state.pageError, isNull);
    },
  );
}
