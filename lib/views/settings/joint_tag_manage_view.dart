import 'package:flutter/material.dart';

import '../../core/services/joint_tag_service.dart';
import '../../models/joint_tag_model.dart';

class JointTagManageView extends StatefulWidget {
  const JointTagManageView({super.key});

  @override
  State<JointTagManageView> createState() => _JointTagManageViewState();
}

class _JointTagManageViewState extends State<JointTagManageView> {
  List<JointTagModel> _tags = [];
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
      _tags = JointTagService.instance.getAllForCurrentUser();
    });
  }

  Future<void> _add() async {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    await JointTagService.instance.add(name);
    _controller.clear();
    _load();
  }

  Future<void> _delete(JointTagModel tag) async {
    await JointTagService.instance.delete(tag);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('标签管理')),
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
                      hintText: '输入关节标签名称',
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
            child: _tags.isEmpty
                ? const Center(child: Text('暂无标签'))
                : ListView.builder(
                    itemCount: _tags.length,
                    itemBuilder: (context, index) {
                      final tag = _tags[index];
                      return ListTile(
                        title: Text(tag.name),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(tag),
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
