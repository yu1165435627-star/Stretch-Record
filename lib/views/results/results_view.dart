import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/services/measurement_service.dart';
import '../../core/theme/app_colors.dart';
import '../../models/measurement_model.dart';
import '../../models/results_filter.dart';
import '../../widgets/measurement_grid_card.dart';
import '../../widgets/measurement_thumbnail.dart';
import '../measure/canvas_measure_view.dart';
import 'compare_view.dart';
import 'results_filter_view.dart';
import 'trend_view.dart';

class ResultsView extends StatefulWidget {
  const ResultsView({super.key});

  @override
  State<ResultsView> createState() => ResultsViewState();
}

class ResultsViewState extends State<ResultsView> {
  bool _isGridView = false;
  bool _isSelectMode = false;
  final List<MeasurementModel> _selectedItems = [];
  ResultsFilter _filter = const ResultsFilter();

  void refresh() {
    setState(() {});
  }

  List<MeasurementModel> _filtered(List<MeasurementModel> all) {
    return _filter.applyTo(all);
  }

  Future<void> _openFilter() async {
    final result = await Navigator.of(context).push<ResultsFilter>(
      MaterialPageRoute(
        builder: (_) => ResultsFilterView(initialFilter: _filter),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _filter = result;
      });
    }
  }

  void _toggleSelectMode() {
    setState(() {
      _isSelectMode = !_isSelectMode;
      if (!_isSelectMode) _selectedItems.clear();
    });
  }

  void _toggleSelection(MeasurementModel item) {
    setState(() {
      if (_selectedItems.any((m) => m.id == item.id)) {
        _selectedItems.removeWhere((m) => m.id == item.id);
      } else {
        _selectedItems.add(item);
      }
    });
  }

  Future<void> _deleteSelected() async {
    if (_selectedItems.isEmpty) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定删除选中的 ${_selectedItems.length} 条记录？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    await MeasurementService.instance.deleteMany(List.from(_selectedItems));
    if (!mounted) return;
    setState(() {
      _selectedItems.clear();
      _isSelectMode = false;
    });
  }

  void _openCompare() {
    if (_selectedItems.length != 2) return;
    final sorted = List<MeasurementModel>.from(_selectedItems)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CompareView(items: sorted)),
    );
  }

  void _openTrend() {
    if (_selectedItems.length < 2) return;
    final sorted = List<MeasurementModel>.from(_selectedItems)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TrendView(items: sorted)),
    );
  }

  Future<void> _openEdit(MeasurementModel item) async {
    if (item.imageUrl.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('图片地址无效，无法编辑')),
      );
      return;
    }

    if (item.isPendingSync) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('该记录待同步，请等待网络恢复后编辑')),
      );
      return;
    }

    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CanvasMeasureView(
          imageUrl: item.isRemoteImage ? item.imageUrl : null,
          localImagePath: item.isRemoteImage ? null : item.imageUrl,
          initialCustomerName: item.customerName,
          initialJointTag: item.jointTag,
          editingMeasurement: item,
        ),
      ),
    );
  }

  String _emptyMessage(List<MeasurementModel> all) {
    if (all.isEmpty) return '暂无测量记录';
    if (_filter.isActive) return '没有符合条件的记录';
    return '暂无测量记录';
  }

  SliverGridDelegate _gridDelegate(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final maxExtent = width > 900 ? 200.0 : (width > 600 ? 220.0 : 180.0);

    return SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: maxExtent,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 0.72,
    );
  }

  void _onCardTap(MeasurementModel item) {
    if (_isSelectMode) {
      _toggleSelection(item);
    } else {
      _openEdit(item);
    }
  }

  void _onCardLongPress(MeasurementModel item) {
    if (!_isSelectMode) {
      setState(() => _isSelectMode = true);
      _toggleSelection(item);
    }
  }

  Widget _buildContent(List<MeasurementModel> allMeasurements) {
    final dateFormat = DateFormat('yyyy/MM/dd HH:mm');
    final filtered = _filtered(allMeasurements);

    if (filtered.isEmpty) {
      return Center(child: Text(_emptyMessage(allMeasurements)));
    }

    if (_isGridView) {
      return GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: _gridDelegate(context),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          final item = filtered[index];
          return MeasurementGridCard(
            measurement: item,
            isSelectMode: _isSelectMode,
            isSelected: _selectedItems.any((m) => m.id == item.id),
            onTap: () => _onCardTap(item),
            onLongPress: () => _onCardLongPress(item),
          );
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filtered.length,
      itemBuilder: (context, index) =>
          _buildCard(filtered[index], dateFormat),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MeasurementModel>>(
      stream: MeasurementService.instance.streamForCurrentTherapist(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final allMeasurements = snapshot.data ?? [];

        return Scaffold(
          appBar: AppBar(
            title: Text(_isSelectMode ? '已选 ${_selectedItems.length} 项' : '历史结果'),
            leading: _isSelectMode
                ? TextButton(
                    onPressed: _toggleSelectMode,
                    child: const Text('取消'),
                  )
                : TextButton(
                    onPressed: _openFilter,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '筛选',
                          style: TextStyle(
                            color: _filter.isActive
                                ? AppColors.primary
                                : AppColors.textPrimary,
                            fontWeight: _filter.isActive
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                        if (_filter.isActive) ...[
                          const SizedBox(width: 4),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
            leadingWidth: 72,
            actions: [
              if (_isSelectMode && _selectedItems.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: _deleteSelected,
                ),
              if (!_isSelectMode) ...[
                IconButton(
                  icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view),
                  onPressed: () => setState(() => _isGridView = !_isGridView),
                ),
                TextButton(
                  onPressed: _toggleSelectMode,
                  child: const Text('选择'),
                ),
              ],
            ],
          ),
          body: _buildContent(allMeasurements),
          bottomNavigationBar: _isSelectMode && _selectedItems.length >= 2
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        if (_selectedItems.length == 2)
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _openCompare,
                              icon: const Icon(Icons.compare_arrows),
                              label: Text('对比 (${_selectedItems.length})'),
                            ),
                          ),
                        if (_selectedItems.length == 2) const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _openTrend,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.success,
                            ),
                            icon: const Icon(Icons.trending_up),
                            label: Text('趋势变化 (${_selectedItems.length})'),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }

  Widget _buildCard(MeasurementModel item, DateFormat dateFormat) {
    final isSelected = _selectedItems.any((m) => m.id == item.id);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () => _onCardTap(item),
          onLongPress: () => _onCardLongPress(item),
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 80,
                        height: 80,
                        child: MeasurementThumbnail(measurement: item),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.customerName} - ${item.jointTag}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            dateFormat.format(item.createdAt),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${item.angleValue.toStringAsFixed(1)}°',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_isSelectMode)
                Positioned(
                  top: 8,
                  left: 8,
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor:
                        isSelected ? AppColors.primary : Colors.white,
                    child: Icon(
                      isSelected ? Icons.check : Icons.circle_outlined,
                      size: 18,
                      color:
                          isSelected ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
