import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';

class MonitorDashboard extends StatefulWidget {
  const MonitorDashboard({super.key});

  @override
  State<MonitorDashboard> createState() => _MonitorDashboardState();
}

class _MonitorDashboardState extends State<MonitorDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedLogLevel = 'All';
  String _searchQuery = '';
  
  // API Service for live data
  final ApiService _apiService = ApiService();
  
  // Live audit logs data - loaded from API
  List<Map<String, dynamic>> _auditLogs = [];
  bool _isLoadingLogs = false;
  
  // Accuracy metrics - loaded from API
  Map<String, dynamic> _accuracyMetrics = {};
  bool _isLoadingMetrics = false;
  
  // RAG stats
  Map<String, dynamic> _ragStats = {};
  bool _isLoadingRagStats = false;
  
  // Service code stats
  Map<String, dynamic> _serviceCodeStats = {};
  bool _isLoadingServiceCodeStats = false;
  
  // Timer for auto-refresh
  Timer? _refreshTimer;

  List<Map<String, dynamic>> get _filteredLogs {
    return _auditLogs.where((log) {
      final matchesLevel = _selectedLogLevel == 'All' || (log['level'] ?? '').toString() == _selectedLogLevel;
      final logAction = (log['action'] ?? '').toString();
      final logInvoiceId = (log['invoice_id'] ?? '').toString();
      final logDetails = (log['details'] ?? '').toString();
      final matchesSearch = _searchQuery.isEmpty ||
          logAction.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          logInvoiceId.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          logDetails.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesLevel && matchesSearch;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Set user role for Technical Monitor
    _apiService.setUserRole('Technical Monitor');
    // Load initial data
    _loadAuditLogs();
    _loadAuditStats();
    _loadRagStats();
    _loadServiceCodeStats();
    // Set up auto-refresh every 30 seconds
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _loadAuditLogs();
      _loadAuditStats();
      _loadRagStats();
      _loadServiceCodeStats();
    });
  }

  Future<void> _loadAuditLogs() async {
    setState(() => _isLoadingLogs = true);
    try {
      final logs = await _apiService.getAuditLogs(limit: 100);
      setState(() {
        _auditLogs = List<Map<String, dynamic>>.from(logs);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading audit logs: $e')),
        );
      }
    } finally {
      setState(() => _isLoadingLogs = false);
    }
  }

  Future<void> _loadAuditStats() async {
    setState(() => _isLoadingMetrics = true);
    try {
      final stats = await _apiService.getAuditStats();
      setState(() {
        _accuracyMetrics = Map<String, dynamic>.from(stats);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading audit stats: $e')),
        );
      }
    } finally {
      setState(() => _isLoadingMetrics = false);
    }
  }

  Future<void> _loadRagStats() async {
    setState(() => _isLoadingRagStats = true);
    try {
      final stats = await _apiService.getRagStats();
      setState(() {
        _ragStats = Map<String, dynamic>.from(stats);
      });
    } catch (e) {
      // Silently handle - RAG stats may not be available
    } finally {
      setState(() => _isLoadingRagStats = false);
    }
  }

  Future<void> _loadServiceCodeStats() async {
    setState(() => _isLoadingServiceCodeStats = true);
    try {
      final stats = await _apiService.getServiceCodeStats();
      setState(() {
        _serviceCodeStats = Map<String, dynamic>.from(stats);
      });
    } catch (e) {
      // Silently handle - service code stats may not be available
    } finally {
      setState(() => _isLoadingServiceCodeStats = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  Color _getLevelColor(String level) {
    switch (level) {
      case 'INFO':
        return AppTheme.deepNavy;
      case 'WARN':
        return AppTheme.warningAmber;
      case 'ERROR':
        return AppTheme.errorRed;
      case 'DEBUG':
        return AppTheme.mediumGray;
      default:
        return AppTheme.mediumGray;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'success':
        return AppTheme.successGreen;
      case 'flagged':
        return AppTheme.warningAmber;
      case 'manual override':
        return AppTheme.deepNavy;
      case 'failed':
        return AppTheme.errorRed;
      default:
        return AppTheme.mediumGray;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 1024;

    return Scaffold(
      backgroundColor: AppTheme.lightGray,
      body: Row(
        children: [
          // Side Navigation Rail for Desktop
          if (isDesktop)
            Container(
              width: 240,
              decoration: const BoxDecoration(
                gradient: AppTheme.primaryGradient,
              ),
              child: Column(
                children: [
                  // Logo Section
                  Container(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.pureWhite.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.monitor_heart,
                            color: AppTheme.pureWhite,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'System Monitor',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.pureWhite,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: AppTheme.pureWhite, height: 1),
                  // Navigation Items
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      children: [
                        _buildNavItem(Icons.terminal, 'System Logs', 0),
                        _buildNavItem(Icons.analytics, 'Accuracy Metrics', 1),
                        _buildNavItem(Icons.bug_report, 'Debug Console', 2),
                        _buildNavItem(Icons.settings, 'Settings', 3),
                      ],
                    ),
                  ),
                  // Logout Button
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pushReplacementNamed(context, '/'),
                      icon: const Icon(Icons.logout, size: 18),
                      label: const Text('Sign Out'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.pureWhite,
                        side: const BorderSide(color: AppTheme.pureWhite),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          // Main Content
          Expanded(
            child: Column(
              children: [
                // App Bar
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: isDesktop ? 16 : 12,
                  ),
                  decoration: BoxDecoration(
                    color: isDesktop ? AppTheme.deepNavy : AppTheme.pureWhite,
                    boxShadow: isDesktop ? null : [
                      BoxShadow(
                        color: AppTheme.deepNavy.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      if (!isDesktop)
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.softBlue,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.monitor_heart,
                            color: AppTheme.deepNavy,
                          ),
                        ),
                      if (!isDesktop) const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isDesktop ? '' : 'Technical Monitor',
                              style: TextStyle(
                                fontSize: isDesktop ? 0 : 20,
                                fontWeight: FontWeight.bold,
                                color: isDesktop ? AppTheme.pureWhite : AppTheme.darkGray,
                              ),
                            ),
                            if (!isDesktop)
                              Text(
                                'System logs and RAG reasoning traces',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.mediumGray.withOpacity(0.8),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: isDesktop
                              ? AppTheme.pureWhite.withOpacity(0.15)
                              : AppTheme.lightGray,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.admin_panel_settings,
                              size: 18,
                              color: isDesktop ? AppTheme.pureWhite : AppTheme.darkGray,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Technical Monitor',
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: isDesktop ? AppTheme.pureWhite : AppTheme.darkGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Refresh button
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: () {
                          _loadAuditLogs();
                          _loadAuditStats();
                          _loadRagStats();
                          _loadServiceCodeStats();
                        },
                        color: isDesktop ? AppTheme.pureWhite : AppTheme.deepNavy,
                        tooltip: 'Refresh logs',
                      ),
                    ],
                  ),
                ),
                // Tab Bar
                Container(
                  color: AppTheme.pureWhite,
                  child: TabBar(
                    controller: _tabController,
                    labelColor: AppTheme.deepNavy,
                    unselectedLabelColor: AppTheme.mediumGray,
                    indicatorColor: AppTheme.deepNavy,
                    tabs: const [
                      Tab(text: 'System Logs', icon: Icon(Icons.terminal)),
                      Tab(text: 'Accuracy Metrics', icon: Icon(Icons.analytics)),
                    ],
                  ),
                ),
                // Tab Content
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // System Logs Tab
                      _buildLogsTab(),
                      // Accuracy Metrics Tab
                      _buildMetricsTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogsTab() {
    return Column(
      children: [
        // Filter Bar
        Container(
          padding: const EdgeInsets.all(16),
          color: AppTheme.pureWhite,
          child: Row(
            children: [
              // Log Level Filter
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.mediumGray.withOpacity(0.3)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedLogLevel,
                    items: ['All', 'INFO', 'WARN', 'ERROR', 'DEBUG'].map((level) {
                      return DropdownMenuItem(
                        value: level,
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: _getLevelColor(level),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(level),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _selectedLogLevel = value!);
                    },
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Search
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    onChanged: (value) => setState(() => _searchQuery = value),
                    decoration: InputDecoration(
                      hintText: 'Search logs...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide(color: AppTheme.mediumGray.withOpacity(0.3)),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Auto-refresh indicator
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.successGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.autorenew, size: 14, color: AppTheme.successGreen),
                    SizedBox(width: 4),
                    Text(
                      'Live',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.successGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Logs List
        Expanded(
          child: _isLoadingLogs
              ? const Center(child: CircularProgressIndicator())
              : _filteredLogs.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inbox, size: 64, color: AppTheme.mediumGray),
                          const SizedBox(height: 16),
                          Text(
                            'No logs found',
                            style: TextStyle(color: AppTheme.mediumGray),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filteredLogs.length,
                      itemBuilder: (context, index) {
                        final log = _filteredLogs[index];
                        return _buildLogCard(log);
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildLogCard(Map<String, dynamic> log) {
    final level = log['level'] ?? 'INFO';
    final status = log['status'] ?? 'Success';
    final levelColor = _getLevelColor(level);
    final statusColor = _getStatusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.pureWhite,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: levelColor.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppTheme.cardRadius),
                topRight: Radius.circular(AppTheme.cardRadius),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: levelColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    level,
                    style: const TextStyle(
                      color: AppTheme.pureWhite,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    log['action'] ?? 'Unknown Action',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.darkGray,
                    ),
                  ),
                ),
                Text(
                  log['timestamp'] ?? '',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.mediumGray.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
          // Body
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (log['invoice_id'] != null)
                  Row(
                    children: [
                      const Icon(Icons.receipt, size: 14, color: AppTheme.mediumGray),
                      const SizedBox(width: 6),
                      Text(
                        'Invoice: ${log['invoice_id']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          color: AppTheme.deepNavy,
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                  ),
                if (log['user_id'] != null)
                  Row(
                    children: [
                      const Icon(Icons.person, size: 14, color: AppTheme.mediumGray),
                      const SizedBox(width: 6),
                      Text(
                        'User: ${log['user_id']}',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.mediumGray.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                Text(
                  log['details'] ?? log['reasoning'] ?? '',
                  style: TextStyle(
                    color: AppTheme.darkGray.withOpacity(0.9),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            status == 'Success' || status == 'Manual Override'
                                ? Icons.check_circle
                                : (status == 'Failed' ? Icons.error : Icons.warning),
                            size: 12,
                            color: statusColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            status,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Live Metrics Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.pureWhite.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.analytics,
                    color: AppTheme.pureWhite,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Live Accuracy Metrics',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.pureWhite,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Real-time RAG performance and invoice processing statistics',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.pureWhite.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.pureWhite.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.autorenew, size: 14, color: AppTheme.pureWhite),
                      SizedBox(width: 4),
                      Text(
                        'Auto-refresh: 30s',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.pureWhite,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Metrics Grid
          if (_isLoadingMetrics)
            const Center(child: CircularProgressIndicator())
          else if (_accuracyMetrics.isEmpty)
            Center(
              child: Column(
                children: [
                  Icon(Icons.analytics, size: 64, color: AppTheme.mediumGray),
                  const SizedBox(height: 16),
                  Text(
                    'No metrics available',
                    style: TextStyle(color: AppTheme.mediumGray),
                  ),
                ],
              ),
            )
          else
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1.5,
              children: [
                _buildMetricCard(
                  'Total Processed',
                  '${_accuracyMetrics['total_processed'] ?? 0}',
                  Icons.receipt_long,
                  AppTheme.deepNavy,
                ),
                _buildMetricCard(
                  'Auto Approved',
                  '${_accuracyMetrics['auto_approved'] ?? 0}',
                  Icons.check_circle,
                  AppTheme.successGreen,
                ),
                _buildMetricCard(
                  'Manual Review',
                  '${_accuracyMetrics['manual_review'] ?? 0}',
                  Icons.rate_review,
                  AppTheme.warningAmber,
                ),
                _buildMetricCard(
                  'Code Overrides',
                  '${_accuracyMetrics['overrides'] ?? 0}',
                  Icons.edit,
                  AppTheme.softBlue,
                ),
                _buildMetricCard(
                  'Avg Confidence',
                  '${((_accuracyMetrics['avg_confidence'] ?? 0.0) * 100).toStringAsFixed(1)}%',
                  Icons.psychology,
                  const Color(0xFF9370DB),
                ),
                _buildMetricCard(
                  'Accuracy Rate',
                  '${((_accuracyMetrics['accuracy_rate'] ?? 0.0) * 100).toStringAsFixed(1)}%',
                  Icons.precision_manufacturing,
                  AppTheme.successGreen,
                ),
              ],
            ),
            const SizedBox(height: 24),
            // RAG Stats Section
            _buildRagStatsSection(),
            const SizedBox(height: 24),
            // Service Code Stats Section
            _buildServiceCodeStatsSection(),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.pureWhite,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.mediumGray.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _tabController.index == index;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: isSelected ? AppTheme.pureWhite.withOpacity(0.15) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: isSelected ? AppTheme.pureWhite : AppTheme.pureWhite.withOpacity(0.7),
        ),
        title: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppTheme.pureWhite : AppTheme.pureWhite.withOpacity(0.7),
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        onTap: () {
          _tabController.animateTo(index);
        },
      ),
    );
  }

  Widget _buildRagStatsSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.pureWhite,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF9370DB).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.psychology,
                  color: Color(0xFF9370DB),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'RAG Engine Stats',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkGray,
                ),
              ),
              const Spacer(),
              if (_isLoadingRagStats)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (_ragStats.isEmpty && !_isLoadingRagStats)
            Text(
              'No RAG stats available',
              style: TextStyle(color: AppTheme.mediumGray),
            )
          else
            Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                _buildInfoChip('Initialized', '${_ragStats['initialized'] ?? 'N/A'}'),
                _buildInfoChip('Pinecone Index', '${_ragStats['pinecone_index'] ?? 'N/A'}'),
                _buildInfoChip('Current API', '${_ragStats['current_api'] ?? 'N/A'}'),
                _buildInfoChip('MongoDB Docs', '${_ragStats['mongodb_docs'] ?? 0}'),
                _buildInfoChip('Service Codes', '${_ragStats['service_codes'] ?? 0}'),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildServiceCodeStatsSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.pureWhite,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.deepNavy.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.list_alt,
                  color: AppTheme.deepNavy,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Service Code Stats',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkGray,
                ),
              ),
              const Spacer(),
              if (_isLoadingServiceCodeStats)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (_serviceCodeStats.isEmpty && !_isLoadingServiceCodeStats)
            Text(
              'No service code stats available',
              style: TextStyle(color: AppTheme.mediumGray),
            )
          else
            Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                _buildInfoChip('Total Codes', '${_serviceCodeStats['total'] ?? 0}'),
                _buildInfoChip('Active', '${_serviceCodeStats['active'] ?? 0}'),
                _buildInfoChip('Categories', '${_serviceCodeStats['categories'] ?? 0}'),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.softBlue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.mediumGray.withOpacity(0.8),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.deepNavy,
            ),
          ),
        ],
      ),
    );
  }
}
