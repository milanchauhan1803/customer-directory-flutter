class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.email,
    required this.photo,
    required this.company,
    required this.title,
    required this.phone,
    required this.address,
  });

  final int id;
  final String name, email, photo, company, title, phone, address;

  factory Customer.fromJson(Map<String, dynamic> json) {
    final company = json['company'] as Map<String, dynamic>? ?? {};
    final address = json['address'] as Map<String, dynamic>? ?? {};
    String join(Iterable<Object?> values, String separator) => values
        .whereType<String>()
        .where((s) => s.trim().isNotEmpty)
        .join(separator);
    return Customer(
      id: json['id'] as int,
      name: join([json['firstName'], json['lastName']], ' '),
      email: json['email'] as String? ?? '',
      photo: json['image'] as String? ?? '',
      company: company['name'] as String? ?? '',
      title: company['title'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      address: join([
        address['address'],
        join([address['city'], address['state']], ', '),
        address['postalCode'],
        address['country'],
      ], ', '),
    );
  }
}

class CustomerPage {
  const CustomerPage({required this.customers, required this.total});
  final List<Customer> customers;
  final int total;
}
