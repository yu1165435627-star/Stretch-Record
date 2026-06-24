import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../models/customer_model.dart';
import 'auth_service.dart';
import 'measurement_service.dart';
import 'preferences_service.dart';

class CustomerService {
  CustomerService._();
  static final CustomerService instance = CustomerService._();

  String _storageKey(String userId) => 'customers_$userId';

  List<CustomerModel> getAllForCurrentUser() {
    final userId = AuthService.instance.therapistId;
    if (userId == null) return [];

    final raw = PreferencesService.instance.prefs.getString(_storageKey(userId));
    if (raw == null) return [];

    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((item) => CustomerModel.fromMap(Map<String, dynamic>.from(item)))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<List<String>> getNamesForAutocomplete() async {
    final fromCustomers = getAllForCurrentUser().map((c) => c.name);
    final fromMeasurements =
        await MeasurementService.instance.fetchDistinctCustomerNames();
    return {...fromCustomers, ...fromMeasurements}.toList()..sort();
  }

  Future<void> add(String name) async {
    final userId = AuthService.instance.therapistId!;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    final customers = getAllForCurrentUser();
    if (customers.any((c) => c.name == trimmed)) return;

    customers.add(
      CustomerModel(
        id: const Uuid().v4(),
        userId: userId,
        name: trimmed,
        createdAt: DateTime.now(),
      ),
    );
    await _save(userId, customers);
  }

  Future<void> delete(CustomerModel customer) async {
    final userId = AuthService.instance.therapistId!;
    final customers = getAllForCurrentUser()
      ..removeWhere((c) => c.id == customer.id);
    await _save(userId, customers);
  }

  Future<void> ensureCustomerExists(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await add(trimmed);
  }

  Future<void> _save(String userId, List<CustomerModel> customers) async {
    final encoded = jsonEncode(customers.map((c) => c.toMap()).toList());
    await PreferencesService.instance.prefs.setString(_storageKey(userId), encoded);
  }
}
