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

class _VisitorOverviewScreenState extends State<VisitorOverviewScreen> {
  bool _isLoading = true;
  bool _hasError = false;
  List<dynamic> _pendingVisitors = [];
  List<dynamic> _blacklist = [];
  Map<String, dynamic> _stats = {};

  // 🔥 Helper to safely convert any numeric value to int
  int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    try {
      final today = DateTime.now();
      final dateFrom = today.subtract(const Duration(days: 30)).toIso8601String().split('T').first;
      final dateTo = today.toIso8601String().split('T').first;

      final results = await Future.wait([
        ApiClient.get('visitors/pending'),
        ApiClient.get('visitors/blacklist'),
        ApiClient.get('visitors/analytics?date_from=$dateFrom&date_to=$dateTo'),
      ]);

      setState(() {
        _pendingVisitors = results[0]['data'] ?? [];
        _blacklist = results[1]['data'] ?? [];
        final analyticsData = results[2]['data'] ?? {};
        _stats = _computeStats(analyticsData);
        _isLoading = false;
        _hasError = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
      Get.snackbar('Error', 'Could not load visitor data');
    }
  }

  Map<String, dynamic> _computeStats(Map<String, dynamic> data) {
    final total = _toInt(data['total_visitors']);
    int pending = 0;

    final statusBreakdown = data['status_breakdown'];
    if (statusBreakdown is List) {
      // If it's a list, look for entries with status 'expected' or 'pending'
      for (var item in statusBreakdown) {
        final status = item['status'] as String?;
        if (status == 'expected' || status == 'pending') {
          pending += _toInt(item['count']);
        }
      }
    } else if (statusBreakdown is Map) {
      // Original map handling
      if (statusBreakdown.containsKey('expected')) {
        pending = _toInt(statusBreakdown['expected']);
      } else if (statusBreakdown.containsKey('pending')) {
        pending = _toInt(statusBreakdown['pending']);
      }
    }

    final dailyTrend = data['daily_trend'] as List? ?? [];
    final todayStr = DateTime.now().toIso8601String().split('T').first;
    int today = 0;
    for (var entry in dailyTrend) {
      if (entry['date'] == todayStr) {
        today = _toInt(entry['count']);
        break;
      }
    }

    int thisWeek = 0;
    final last7Days = dailyTrend.reversed.take(7).toList();
    for (var entry in last7Days) {
      thisWeek += _toInt(entry['count']);
    }

    return {
      'today': today,
      'this_week': thisWeek,
      'total': total,
      'pending': pending,
    };
  }

  // Map<String, dynamic> _computeStats(Map<String, dynamic> data) {
  //   // Use _toInt() everywhere – no num/int errors
  //   final total = _toInt(data['total_visitors']);
  //
  //   final statusBreakdown = data['status_breakdown'] ?? {};
  //   int pending = 0;
  //   if (statusBreakdown.containsKey('expected')) {
  //     pending = _toInt(statusBreakdown['expected']);
  //   } else if (statusBreakdown.containsKey('pending')) {
  //     pending = _toInt(statusBreakdown['pending']);
  //   }
  //
  //   final dailyTrend = data['daily_trend'] as List? ?? [];
  //
  //   final todayStr = DateTime.now().toIso8601String().split('T').first;
  //   int today = 0;
  //   for (var entry in dailyTrend) {
  //     if (entry['date'] == todayStr) {
  //       today = _toInt(entry['count']);
  //       break;
  //     }
  //   }
  //
  //   int thisWeek = 0;
  //   final last7Days = dailyTrend.reversed.take(7).toList();
  //   for (var entry in last7Days) {
  //     thisWeek += _toInt(entry['count']);
  //   }
  //
  //   return {
  //     'today': today,
  //     'this_week': thisWeek,
  //     'total': total,
  //     'pending': pending,
  //   };
  // }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_hasError) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Visitors Overview'),
          backgroundColor: Colors.blue.shade700,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 56, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              const Text(
                'Unable to load visitor data',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Text(
                'Please try again later',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _loadData,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Visitors Overview'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _buildStatCard('Today', _stats['today']?.toString() ?? '0', Colors.blue),
                  const SizedBox(width: 10),
                  _buildStatCard('This Week', _stats['this_week']?.toString() ?? '0', Colors.green),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildStatCard('Total', _stats['total']?.toString() ?? '0', Colors.orange),
                  const SizedBox(width: 10),
                  _buildStatCard('Pending', _stats['pending']?.toString() ?? '0', Colors.red),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'Pending Visitors',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              if (_pendingVisitors.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No pending visitors'),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _pendingVisitors.length,
                  itemBuilder: (ctx, i) => _buildVisitorItem(_pendingVisitors[i]),
                ),
              const SizedBox(height: 24),
              if (_blacklist.isNotEmpty) ...[
                const Text(
                  'Blacklisted',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _blacklist.length,
                  itemBuilder: (ctx, i) => _buildBlacklistItem(_blacklist[i]),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 4)],
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildVisitorItem(Map<String, dynamic> visitor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 4)],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.blue.shade100,
            child: Text(
              (visitor['name'] ?? 'V')[0].toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(visitor['name'] ?? 'Unknown',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(visitor['phone'] ?? '',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
                if (visitor['flat_number'] != null)
                  Text('Flat: ${visitor['flat_number']}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: visitor['status'] == 'approved'
                  ? Colors.green.shade100
                  : Colors.orange.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              visitor['status'] ?? 'pending',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: visitor['status'] == 'approved'
                    ? Colors.green.shade700
                    : Colors.orange.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlacklistItem(Map<String, dynamic> entry) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.block, color: Colors.red, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry['name'] ?? 'Unknown',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(entry['reason'] ?? '',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}