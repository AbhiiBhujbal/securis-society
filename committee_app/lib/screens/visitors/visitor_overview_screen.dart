import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class VisitorOverviewScreen extends StatefulWidget {
  const VisitorOverviewScreen({super.key});

  @override
  State<VisitorOverviewScreen> createState() => _VisitorOverviewScreenState();
}

class _VisitorOverviewScreenState extends State<VisitorOverviewScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  List<dynamic> _todayVisitors = [];
  List<dynamic> _blacklist = [];
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiClient.get('committee/visitors/today'),
        ApiClient.get('committee/visitors/blacklist'),
        ApiClient.get('committee/visitors/stats'),
      ]);
      setState(() {
        _todayVisitors = results[0]['data'] ?? [];
        _blacklist = results[1]['data'] ?? [];
        _stats = results[2]['data'] ?? {};
      });
    } catch (e) {
      AppHelpers.showError('Failed to load data');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Visitor Management'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accent,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: 'Visitor Log'),
            Tab(text: 'Blacklist'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Stats row
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      _buildStat('Today', '${_stats['today'] ?? 0}',
                          AppColors.info),
                      const SizedBox(width: 8),
                      _buildStat('This Week',
                          '${_stats['this_week'] ?? 0}', AppColors.success),
                      const SizedBox(width: 8),
                      _buildStat('Blacklisted',
                          '${_blacklist.length}', AppColors.error),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildVisitorLog(),
                      _buildBlacklist(),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStat(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
        ),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _buildVisitorLog() {
    if (_todayVisitors.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 56, color: AppColors.textHint),
            SizedBox(height: 12),
            Text('No visitors today',
                style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _todayVisitors.length,
        itemBuilder: (_, i) => _buildVisitorTile(_todayVisitors[i]),
      ),
    );
  }

  Widget _buildVisitorTile(Map<String, dynamic> visitor) {
    final status = visitor['status'] ?? 'expected';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppHelpers.getStatusColor(status).withOpacity(0.12),
            child: Icon(Icons.person,
                color: AppHelpers.getStatusColor(status), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(visitor['name'] ?? 'Unknown',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(
                  'Flat ${visitor['flat_number'] ?? ''} - ${visitor['visitor_type'] ?? ''}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
                if (visitor['check_in_time'] != null)
                  Text(
                    'In: ${visitor['check_in_time']}',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textHint),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppHelpers.getStatusBgColor(status),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              status.replaceAll('_', ' ').capitalizeFirst ?? status,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppHelpers.getStatusColor(status),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlacklist() {
    if (_blacklist.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.block, size: 56, color: AppColors.textHint),
            SizedBox(height: 12),
            Text('No blacklisted visitors',
                style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _blacklist.length,
      itemBuilder: (_, i) {
        final b = _blacklist[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: const Border(
                left: BorderSide(color: AppColors.error, width: 3)),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.rejectedBg,
                child: Icon(Icons.block, color: AppColors.error, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b['name'] ?? '',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary)),
                    Text(
                      'Reason: ${b['reason'] ?? 'N/A'}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () async {
                  try {
                    await ApiClient.post(
                        'committee/visitors/unblock/${b['id']}', body: {});
                    AppHelpers.showSuccess('Visitor unblocked');
                    _loadData();
                  } catch (_) {}
                },
                child: const Text('Unblock',
                    style: TextStyle(color: AppColors.error, fontSize: 12)),
              ),
            ],
          ),
        );
      },
    );
  }
}
