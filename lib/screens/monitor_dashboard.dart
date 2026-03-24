import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class MonitorDashboard extends StatefulWidget {
  const MonitorDashboard({super.key});

  @override
  State<MonitorDashboard> createState() => _MonitorDashboardState();
}

class _MonitorDashboardState extends State<MonitorDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedLogLevel = 'All';
  String _searchQuery = '';

  // Mock audit logs data
  final List<Map<String, dynamic>> _auditLogs = [
    {
      'timestamp': '2024-03-20 14:32:15',
      'level': 'INFO',
      'action': 'Invoice Processed',
      'invoice_id': 'INV-001',
      'supplier': 'Aged Care Services',
      'reasoning': 'Extracted 3 line items. RAG query: "Personal care assistance - morning routine". Retrieved: Personal Care (01_111_1117_1_1) with similarity 0.92. LLM response: {\"suggested_code\": \"Personal Care (01_111_1117_1_1)\", \"confidence\": 0.92, \"reasoning\": \"High semantic match to personal care category\"}.',
      'status': 'Success',
    },
    {
      'timestamp': '2024-03-20 14:31:45',
      'level': 'WARN',
      'action': 'Low Confidence Detected',
      'invoice_id': 'INV-003',
      'supplier': 'Meals on Wheels',
      'reasoning': 'Extracted 1 line item. RAG query: "Meal delivery service". Retrieved: Meals (01_131_1117_1_1) with similarity 0.72. LLM confidence: 0.72 (below 0.90 threshold). Flagged for manual review.',
      'status': 'Flagged',
    },
    {
      'timestamp': '2024-03-20 14:30:22',
      'level': 'INFO',
      'action': 'Code Override',
      'invoice_id': 'INV-002',
      'supplier': 'Healthcare Solutions',
      'reasoning': 'User manually changed code from "Allied Health" to "Nursing". Learning flag enabled. Vector update scheduled for next sync.',
      'status': 'Manual Override',
    },
    {
      'timestamp': '2024-03-20 14:28:10',
      'level': 'INFO',
      'action': 'Vector Sync',
      'invoice_id': null,
      'supplier': 'System',
      'reasoning': 'ChromaDB sync completed. 15 service codes indexed. 124 learned mappings imported. Total embeddings: 139.',
      'status': 'Success',
    },
    {
      'timestamp': '2024-03-20 14:25:33',
      'level': 'ERROR',
      'action': 'PDF Parse Error',
      'invoice_id': 'INV-005',
      'supplier': 'Transport Services',
      'reasoning': 'Failed to extract text from PDF. Error: Invalid PDF format or password protected. Manual upload required.',
      'status': 'Failed',
    },
    {
      'timestamp': '2024-03-20 14:22:08',
      'level': 'INFO',
      'action': 'Invoice Approved',
      'invoice_id': 'INV-004',
      'supplier': 'Meals on Wheels',
      'reasoning': 'Finance officer confirmed all 4 line items. Codes verified against master service list. Invoice approved for payment.',
      'status': 'Success',
    },
    {
      'timestamp': '2024-03-20 14:18:45',
      'level': 'INFO',
      'action': 'Invoice Processed',
      'invoice_id': 'INV-004',
      'supplier': 'Meals on Wheels',
      'reasoning': 'Extracted 4 line items. RAG pipeline processed: 4/4 items with confidence >0.90. No manual review required.',
      'status': 'Success',
    },
  ];

  // Mock accuracy metrics
  final Map<String, dynamic> _accuracyMetrics = {
    'total_processed': 1247,
    'auto_approved': 892,
    'manual_review': 312,
    'overrides': 43,
    'avg_confidence': 0.91,
    'accuracy_rate': 0.94,
  };

  List<Map<String, dynamic>> get _filteredLogs {
    return _auditLogs.where((log) {
      final matchesLevel = _selectedLogLevel == 'All' || log['level'] == _selectedLogLevel;
      final matchesSearch = _searchQuery.isEmpty ||
          log['action'].toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (log['invoice_id'] != null && log['invoice_id'].toString().toLowerCase().contains(_searchQuery.toLowerCase())) ||
          log['reasoning'].toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesLevel && matchesSearch;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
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
    switch (status) {
      case 'Success':
        return AppTheme.successGreen;
      case 'Flagged':
        return AppTheme.warningAmber;
      case 'Manual Override':
        return AppTheme.deepNavy;
      case 'Failed':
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
                    ],
                  ),
                ),
                // Content
                Expanded(
                  child: isDesktop
                      ? _buildDesktopView()
                      : _buildMobileView(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopView() {
    return Column(
      children: [
        // Stats Row
        Container(
          padding: const EdgeInsets.all(20),
          color: AppTheme.pureWhite,
          child: Row(
            children: [
              _buildMetricCard('Total Processed', '${_accuracyMetrics['total_processed']}', Icons.receipt_long, AppTheme.deepNavy),
              const SizedBox(width: 16),
              _buildMetricCard('Auto Approved', '${_accuracyMetrics['auto_approved']}', Icons.verified_user, AppTheme.successGreen),
              const SizedBox(width: 16),
              _buildMetricCard('Manual Review', '${_accuracyMetrics['manual_review']}', Icons.rate_review, AppTheme.warningAmber),
              const SizedBox(width: 16),
              _buildMetricCard('Avg Confidence', '${(_accuracyMetrics['avg_confidence'] * 100).toInt()}%', Icons.psychology, AppTheme.deepNavy),
              const SizedBox(width: 16),
              _buildMetricCard('Accuracy Rate', '${(_accuracyMetrics['accuracy_rate'] * 100).toInt()}%', Icons.track_changes, AppTheme.successGreen),
            ],
          ),
        ),
        // Tabs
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
              _buildLogsView(),
              _buildMetricsView(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileView() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          // Stats Row (compact)
          Container(
            padding: const EdgeInsets.all(16),
            color: AppTheme.pureWhite,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildCompactMetric('Processed', '${_accuracyMetrics['total_processed']}'),
                  _buildCompactMetric('Auto', '${_accuracyMetrics['auto_approved']}'),
                  _buildCompactMetric('Review', '${_accuracyMetrics['manual_review']}'),
                  _buildCompactMetric('Accuracy', '${(_accuracyMetrics['accuracy_rate'] * 100).toInt()}%'),
                ],
              ),
            ),
          ),
          // Tabs
          const TabBar(
            labelColor: AppTheme.deepNavy,
            unselectedLabelColor: AppTheme.mediumGray,
            indicatorColor: AppTheme.deepNavy,
            tabs: [
              Tab(text: 'Logs'),
              Tab(text: 'Metrics'),
            ],
          ),
          // Tab Content
          Expanded(
            child: TabBarView(
              children: [
                _buildLogsView(),
                _buildMetricsView(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogsView() {
    return Column(
      children: [
        // Filter Bar
        Container(
          padding: const EdgeInsets.all(16),
          color: AppTheme.pureWhite,
          child: Row(
            children: [
              // Search
              SizedBox(
                width: 250,
                height: 40,
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search logs...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide(color: AppTheme.mediumGray.withOpacity(0.3)),
                    ),
                  ),
                  onChanged: (value) => setState(() => _searchQuery = value),
                ),
              ),
              const SizedBox(width: 16),
              // Level Filter
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.mediumGray.withOpacity(0.3)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedLogLevel,
                    items: const [
                      DropdownMenuItem(value: 'All', child: Text('All Levels')),
                      DropdownMenuItem(value: 'INFO', child: Text('INFO')),
                      DropdownMenuItem(value: 'WARN', child: Text('WARN')),
                      DropdownMenuItem(value: 'ERROR', child: Text('ERROR')),
                    ],
                    onChanged: (value) => setState(() => _selectedLogLevel = value!),
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${_filteredLogs.length} entries',
                style: TextStyle(
                  color: AppTheme.mediumGray.withOpacity(0.8),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        // Logs List
        Expanded(
          child: ListView.builder(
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
    final levelColor = _getLevelColor(log['level']);
    final statusColor = _getStatusColor(log['status']);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
              gradient: AppTheme.cardGradient,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppTheme.cardRadius),
                topRight: Radius.circular(AppTheme.cardRadius),
              ),
            ),
            child: Row(
              children: [
                // Level Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: levelColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: levelColor.withOpacity(0.3)),
                  ),
                  child: Text(
                    log['level'],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: levelColor,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Action
                Text(
                  log['action'],
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.darkGray,
                  ),
                ),
                const Spacer(),
                // Status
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
                        log['status'] == 'Success'
                            ? Icons.check_circle
                            : log['status'] == 'Failed'
                                ? Icons.error
                                : Icons.warning,
                        size: 12,
                        color: statusColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        log['status'],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Meta Info
                Row(
                  children: [
                    Icon(Icons.schedule, size: 14, color: AppTheme.mediumGray.withOpacity(0.7)),
                    const SizedBox(width: 4),
                    Text(
                      log['timestamp'],
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.mediumGray.withOpacity(0.8),
                      ),
                    ),
                    const SizedBox(width: 16),
                    if (log['invoice_id'] != null) ...[
                      Icon(Icons.receipt, size: 14, color: AppTheme.mediumGray.withOpacity(0.7)),
                      const SizedBox(width: 4),
                      Text(
                        log['invoice_id'],
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.deepNavy,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                    Icon(Icons.business, size: 14, color: AppTheme.mediumGray.withOpacity(0.7)),
                    const SizedBox(width: 4),
                    Text(
                      log['supplier'],
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.mediumGray.withOpacity(0.8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Terminal-style reasoning block
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1D21),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2D2D2D),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'RAG TRACE',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF4CAF50),
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        log['reasoning'],
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: Color(0xFFE0E0E0),
                          height: 1.5,
                        ),
                      ),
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

  Widget _buildMetricsView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // System Health
          const Text(
            'System Health',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.darkGray,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildHealthCard('MongoDB', 'Connected', '45ms', AppTheme.successGreen),
              const SizedBox(width: 16),
              _buildHealthCard('ChromaDB', 'Connected', '12ms', AppTheme.successGreen),
              const SizedBox(width: 16),
              _buildHealthCard('LLM Engine', 'Online', 'Ready', AppTheme.successGreen),
              const SizedBox(width: 16),
              _buildHealthCard('OCR Service', 'Active', 'Ready', AppTheme.successGreen),
            ],
          ),
          const SizedBox(height: 32),
          // Processing Stats
          const Text(
            'Processing Statistics',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.darkGray,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.pureWhite,
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Column(
              children: [
                _buildStatRow('Total Invoices Processed', '${_accuracyMetrics['total_processed']}'),
                const Divider(),
                _buildStatRow('Auto-Approved (High Confidence)', '${_accuracyMetrics['auto_approved']}'),
                const Divider(),
                _buildStatRow('Sent for Manual Review', '${_accuracyMetrics['manual_review']}'),
                const Divider(),
                _buildStatRow('Manual Code Overrides', '${_accuracyMetrics['overrides']}'),
                const Divider(),
                _buildStatRow('Average AI Confidence', '${(_accuracyMetrics['avg_confidence'] * 100).toInt()}%'),
                const Divider(),
                _buildStatRow('Overall Accuracy Rate', '${(_accuracyMetrics['accuracy_rate'] * 100).toInt()}%'),
              ],
            ),
          ),
          const SizedBox(height: 32),
          // Confidence Distribution
          const Text(
            'Confidence Distribution',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.darkGray,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.pureWhite,
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Column(
              children: [
                _buildDistributionBar('>90% (Auto-Approved)', 0.72, AppTheme.successGreen),
                const SizedBox(height: 16),
                _buildDistributionBar('70-90% (Review Required)', 0.20, AppTheme.warningAmber),
                const SizedBox(height: 16),
                _buildDistributionBar('<70% (Flagged)', 0.08, AppTheme.errorRed),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.pureWhite,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.mediumGray.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactMetric(String label, String value) {
    return Container(
      margin: const EdgeInsets.only(right: 16),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.deepNavy,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.mediumGray.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthCard(String service, String status, String latency, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.pureWhite,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Column(
          children: [
            Text(
              service,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppTheme.darkGray,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                status,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              latency,
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.mediumGray.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppTheme.darkGray),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppTheme.deepNavy,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDistributionBar(String label, double percentage, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: AppTheme.darkGray)),
            Text(
              '${(percentage * 100).toInt()}%',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 12,
          decoration: BoxDecoration(
            color: AppTheme.lightGray,
            borderRadius: BorderRadius.circular(6),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: percentage,
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: AppTheme.pureWhite.withOpacity(0.7),
        ),
        title: Text(
          label,
          style: TextStyle(
            color: AppTheme.pureWhite.withOpacity(0.7),
          ),
        ),
        onTap: () {},
      ),
    );
  }
}