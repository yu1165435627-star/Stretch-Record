import 'package:flutter/material.dart';
import '../../core/constants/app_config.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/offline_queue_service.dart';
import '../../core/theme/app_colors.dart';
import '../auth/login_view.dart';
import 'customer_manage_view.dart';
import 'joint_tag_manage_view.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '当前拉伸师',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.name ?? '未登录',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () async {
                      await AuthService.instance.logout();
                      if (!context.mounted) return;
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginView()),
                        (_) => false,
                      );
                    },
                    child: const Text('退出登录'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (AppConfig.cloudSyncEnabled &&
              OfflineQueueService.instance.hasPending)
            Card(
              color: Colors.orange.shade50,
              child: ListTile(
                leading: Icon(Icons.cloud_off, color: Colors.orange.shade800),
                title: const Text('离线暂存模式'),
                subtitle: const Text('有待同步的测量记录，网络恢复后将自动上传'),
              ),
            ),
          if (AppConfig.cloudSyncEnabled &&
              OfflineQueueService.instance.hasPending)
            const SizedBox(height: 16),
          _PremiumLockCard(),
          const SizedBox(height: 16),
          _SettingsTile(
            icon: Icons.people_outline,
            title: '管理人员姓名',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CustomerManageView()),
              );
            },
          ),
          _SettingsTile(
            icon: Icons.label_outline,
            title: '标签管理',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const JointTagManageView()),
              );
            },
          ),
          _SettingsTile(
            icon: Icons.storage_outlined,
            title: '备份与恢复',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('即将推出')),
              );
            },
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              AppConfig.cloudSyncEnabled
                  ? '测量数据经云端 API 同步保存'
                  : '测量数据仅保存在本机',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumLockCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.grey.shade100,
      child: InkWell(
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('高级版即将推出')),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.workspace_premium, color: Colors.amber.shade700),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '升级到高级版',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '解锁自定义颜色、导出 PDF 报告等',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.lock_outline, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
