import 'package:flutter/material.dart';

import '../../core/services/customer_service.dart';
import '../../models/customer_model.dart';

class CustomerManageView extends StatefulWidget {
  const CustomerManageView({super.key});

  @override
  State<CustomerManageView> createState() => _CustomerManageViewState();
}

class _CustomerManageViewState extends State<CustomerManageView> {
  List<CustomerModel> _customers = [];
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _load() {
    setState(() {
      _customers = CustomerService.instance.getAllForCurrentUser();
    });
  }

  Future<void> _add() async {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    await CustomerService.instance.add(name);
    _controller.clear();
    _load();
  }

  Future<void> _delete(CustomerModel customer) async {
    await CustomerService.instance.delete(customer);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('管理人员姓名')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: '输入客户姓名',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _add,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(80, 48),
                  ),
                  child: const Text('添加'),
                ),
              ],
            ),
          ),
          Expanded(
            child: _customers.isEmpty
                ? const Center(child: Text('暂无客户'))
                : ListView.builder(
                    itemCount: _customers.length,
                    itemBuilder: (context, index) {
                      final customer = _customers[index];
                      return ListTile(
                        title: Text(customer.name),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(customer),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
