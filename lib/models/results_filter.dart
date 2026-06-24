import '../models/measurement_model.dart';

class ResultsFilter {
  const ResultsFilter({
    this.searchQuery = '',
    this.selectedCustomer,
  });

  final String searchQuery;
  final String? selectedCustomer;

  bool get isActive =>
      searchQuery.trim().isNotEmpty || selectedCustomer != null;

  ResultsFilter copyWith({
    String? searchQuery,
    String? selectedCustomer,
    bool clearCustomer = false,
  }) {
    return ResultsFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCustomer:
          clearCustomer ? null : (selectedCustomer ?? this.selectedCustomer),
    );
  }

  List<MeasurementModel> applyTo(List<MeasurementModel> source) {
    final query = searchQuery.trim().toLowerCase();
    return source.where((m) {
      final matchCustomer =
          selectedCustomer == null || m.customerName == selectedCustomer;
      final matchSearch = query.isEmpty ||
          m.customerName.toLowerCase().contains(query) ||
          m.remark.toLowerCase().contains(query) ||
          m.jointTag.toLowerCase().contains(query);
      return matchCustomer && matchSearch;
    }).toList();
  }
}
