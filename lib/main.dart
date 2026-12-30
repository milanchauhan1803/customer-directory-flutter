import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'customer.dart';
import 'customer_repository.dart';
import 'directory_controller.dart';

void main() => runApp(const DirectoryApp());

class DirectoryApp extends StatefulWidget {
  const DirectoryApp({super.key, this.repository});
  final CustomerRepository? repository;

  @override
  State<DirectoryApp> createState() => _DirectoryAppState();
}

class _DirectoryAppState extends State<DirectoryApp> {
  http.Client? _client;
  late final CustomerRepository _repository =
      widget.repository ?? HttpCustomerRepository(_client = http.Client());

  @override
  void dispose() {
    _client?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Customer Directory',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff24594f)),
    ),
    darkTheme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff24594f),
        brightness: Brightness.dark,
      ),
    ),
    home: DirectoryScreen(repository: _repository),
  );
}

class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({super.key, required this.repository});
  final CustomerRepository repository;

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  late final DirectoryController _state;
  final _scroll = ScrollController();
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _state = DirectoryController(widget.repository);
    _scroll.addListener(_maybeLoadMore);
    _state.refresh();
  }

  void _maybeLoadMore() {
    if (_scroll.hasClients &&
        _scroll.position.extentAfter < 360 &&
        _state.pageError == null) {
      _state.loadMore();
    }
  }

  void _setQuery(String value) {
    _state.changeQuery(value);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Customer Directory'),
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: _state.refresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: _setQuery,
                  decoration: InputDecoration(
                    hintText: 'Search customers by name',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _search,
                      builder: (context, value, child) => value.text.isEmpty
                          ? const SizedBox.shrink()
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                _search.clear();
                                _setQuery('');
                              },
                              icon: const Icon(Icons.close),
                            ),
                    ),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: _state,
                  builder: _buildDirectory,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildDirectory(BuildContext context, Widget? child) {
    if (_state.loading) return const Center(child: CircularProgressIndicator());
    final customers = _state.customers;
    return Column(
      children: [
        if (_state.refreshing) const LinearProgressIndicator(),
        if (_state.error != null && customers.isNotEmpty)
          ListTile(
            title: Text(_state.error!),
            trailing: TextButton(
              onPressed: _state.refresh,
              child: const Text('Retry'),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _state.refresh,
            child: customers.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      vertical: 48,
                      horizontal: 24,
                    ),
                    children: [
                      if (_state.error case final error?)
                        _Notice(message: error, retry: _state.refresh)
                      else
                        const _Notice(
                          message: 'No customers found. Try a different name.',
                        ),
                    ],
                  )
                : ListView.builder(
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                    itemCount: customers.length + (_state.hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == customers.length) {
                        if (_state.loadingMore) {
                          return const Padding(
                            padding: EdgeInsets.all(20),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        if (_state.pageError case final error?) {
                          return _Notice(
                            message: error,
                            retry: _state.loadMore,
                          );
                        }
                        return Center(
                          child: TextButton(
                            onPressed: _state.loadMore,
                            child: const Text('Load more customers'),
                          ),
                        );
                      }
                      final customer = customers[index];
                      return Card(
                        child: ListTile(
                          leading: _Avatar(customer: customer),
                          title: Text(
                            customer.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            [
                              customer.email,
                              customer.company,
                            ].where((s) => s.isNotEmpty).join('\n'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => CustomerDetailScreen(
                                repository: widget.repository,
                                summary: customer,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class CustomerDetailScreen extends StatefulWidget {
  const CustomerDetailScreen({
    super.key,
    required this.repository,
    required this.summary,
  });
  final CustomerRepository repository;
  final Customer summary;

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  late final CustomerDetailController _state;

  @override
  void initState() {
    super.initState();
    _state = CustomerDetailController(widget.repository, widget.summary.id)
      ..load();
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Customer details')),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListenableBuilder(
            listenable: _state,
            builder: (context, child) {
              if (_state.loading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (_state.error case final error?) {
                return _Notice(message: error, retry: _state.load);
              }
              final customer = _state.customer ?? widget.summary;
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Center(child: _Avatar(customer: customer, size: 76)),
                  const SizedBox(height: 12),
                  Text(
                    customer.name,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 20),
                  _detail(Icons.email_outlined, 'Email', customer.email),
                  _detail(Icons.phone_outlined, 'Phone', customer.phone),
                  _detail(Icons.place_outlined, 'Address', customer.address),
                  _detail(Icons.business_outlined, 'Company', customer.company),
                  _detail(Icons.badge_outlined, 'Job title', customer.title),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );

  Widget _detail(IconData icon, String label, String value) => ListTile(
    leading: Icon(icon),
    title: Text(label),
    subtitle: SelectableText(value.isEmpty ? 'Not available' : value),
  );
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.customer, this.size = 42});
  final Customer customer;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initials = customer.name
        .split(' ')
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
    final fallback = Center(child: Text(initials.isEmpty ? '?' : initials));
    return SizedBox.square(
      dimension: size,
      child: ClipOval(
        child: ColoredBox(
          color: Theme.of(context).colorScheme.secondaryContainer,
          child: customer.photo.isEmpty
              ? fallback
              : Image.network(
                  customer.photo,
                  fit: BoxFit.cover,
                  errorBuilder: (_, error, stack) => fallback,
                ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.message, this.retry});
  final String message;
  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message, textAlign: TextAlign.center),
        if (retry != null)
          TextButton(onPressed: retry, child: const Text('Retry')),
      ],
    ),
  );
}
