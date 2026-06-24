import 'package:flutter/material.dart';

import '../../core/services/customer_service.dart';
import '../../core/theme/app_colors.dart';
import '../../models/results_filter.dart';
import '../settings/customer_manage_view.dart';

class ResultsFilterView extends StatefulWidget {
  const ResultsFilterView({super.key, required this.initialFilter});

  final ResultsFilter initialFilter;

  @override
  State<ResultsFilterView> createState() => _ResultsFilterViewState();
}

class _ResultsFilterViewState extends State<ResultsFilterView> {
  late final TextEditingController _searchController;
  late String? _selectedCustomer;
  List<String> _customerNames = [];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: widget.initialFilter.searchQuery,
    );
    _selectedCustomer = widget.initialFilter.selectedCustomer;
    _loadCustomerNames();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCustomerNames() async {
    final names = await CustomerService.instance.getNamesForAutocomplete();
    if (mounted) {
      setState(() => _customerNames = names);
    }
  }

  ResultsFilter get _currentFilter => ResultsFilter(
        searchQuery: _searchController.text,
        selectedCustomer: _selectedCustomer,
      );

  Future<void> _openCustomerManage() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CustomerManageView()),
    );
    if (mounted) _loadCustomerNames();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          '筛选',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(_currentFilter),
            child: const Text(
              '完成',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            '搜索',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              hintText: '按姓名、备注、标签、关节搜索',
              hintStyle: TextStyle(color: AppColors.textSecondary),
              prefixIcon: Icon(Icons.search, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            '按人员筛选：',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _FilterTile(
                  title: '显示全部',
                  isSelected: _selectedCustomer == null,
                  onTap: () => setState(() => _selectedCustomer = null),
                ),
                const Divider(height: 1, indent: 16),
                ..._customerNames.expand((name) sync* {
                  yield const Divider(height: 1, indent: 16);
                  yield _FilterTile(
                    title: name,
                    icon: Icons.person_outline,
                    iconColor: AppColors.primary,
                    isSelected: _selectedCustomer == name,
                    onTap: () => setState(() => _selectedCustomer = name),
                  );
                }),
                const Divider(height: 1, indent: 16),
                _FilterTile(
                  title: '管理姓名',
                  icon: Icons.manage_accounts_outlined,
                  iconColor: AppColors.textSecondary,
                  titleColor: AppColors.textSecondary,
                  showCheck: false,
                  onTap: _openCustomerManage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterTile extends StatelessWidget {
  const _FilterTile({
    required this.title,
    required this.onTap,
    this.icon,
    this.iconColor,
    this.titleColor,
    this.isSelected = false,
    this.showCheck = true,
  });

  final String title;
  final IconData? icon;
  final Color? iconColor;
  final Color? titleColor;
  final bool isSelected;
  final bool showCheck;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: icon != null
          ? Icon(icon, color: iconColor ?? AppColors.textPrimary, size: 22)
          : null,
      title: Text(
        title,
        style: TextStyle(
          color: titleColor ?? AppColors.textPrimary,
          fontSize: 16,
        ),
      ),
      trailing: showCheck && isSelected
          ? const Icon(Icons.check, color: AppColors.primary, size: 22)
          : null,
    );
  }
}
