import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  bool _isSyncing = false;
  double _syncProgress = 0.0;
  String _selectedCategory = 'All';
  String _selectedGender = 'All';
  int _currentNavIndex = 0;

  // Data loaded from API
  List<Map<String, dynamic>> _serviceCodes = [];
  List<Map<String, dynamic>> _categoryRequests = [];
  List<Map<String, dynamic>> _invoices = [];
  List<String> _categories = [];
  bool _isLoadingServiceCodes = false;
  bool _isLoadingCategoryRequests = false;
  bool _isLoadingInvoices = false;

  // Gender list for filtering
  final List<String> _genders = ['All', 'Male', 'Female', 'Unknown'];

  @override
  void initState() {
    super.initState();
    // Set admin role for API calls (must match backend role name "Administrator")
    _apiService.setUserRole('Administrator');
    // Load initial data
    _loadServiceCodes();
    _loadCategoryRequests();
    _loadInvoices();
  }

  Future<void> _loadServiceCodes() async {
    setState(() => _isLoadingServiceCodes = true);
    try {
      final codes = await _apiService.getServiceCodes();
      setState(() {
        _serviceCodes = List<Map<String, dynamic>>.from(codes);
        // Extract unique categories
        final uniqueCategories = _serviceCodes
            .map((c) => c['category'] as String?)
            .where((c) => c != null && c.isNotEmpty)
            .toSet()
            .toList();
        _categories = ['All', ...uniqueCategories.cast<String>()];
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading service codes: $e')),
        );
      }
    } finally {
      setState(() => _isLoadingServiceCodes = false);
    }
  }

  Future<void> _loadCategoryRequests() async {
    setState(() => _isLoadingCategoryRequests = true);
    try {
      final requests = await _apiService.getCategoryRequests();
      setState(() {
        _categoryRequests = List<Map<String, dynamic>>.from(requests);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading category requests: $e')),
        );
      }
    } finally {
      setState(() => _isLoadingCategoryRequests = false);
    }
  }

  Future<void> _loadInvoices() async {
    setState(() => _isLoadingInvoices = true);
    try {
      final invoices = await _apiService.getInvoices();
      setState(() {
        _invoices = List<Map<String, dynamic>>.from(invoices);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading invoices: $e')),
        );
      }
    } finally {
      setState(() => _isLoadingInvoices = false);
    }
  }

  List<Map<String, dynamic>> _getFilteredInvoices() {
    return _invoices.where((invoice) {
      // Search filter - search by service code
      final searchQuery = _searchController.text.toLowerCase();
      if (searchQuery.isNotEmpty) {
        bool found = false;
        final lineItems = invoice['line_items'] as List<dynamic>?;
        if (lineItems != null) {
          for (final item in lineItems) {
            final itemMap = item as Map<String, dynamic>;
            final suggestedCode = itemMap['suggested_code'] as String? ?? '';
            if (suggestedCode.isNotEmpty && suggestedCode.toLowerCase().contains(searchQuery)) {
              found = true;
              break;
            }
          }
        }
        if (!found) return false;
      }

      // Category filter
      if (_selectedCategory != 'All') {
        bool found = false;
        final lineItems = invoice['line_items'] as List<dynamic>?;
        if (lineItems != null) {
          for (final item in lineItems) {
            final itemMap = item as Map<String, dynamic>;
            
            // First check detected_category
            final detectedCategory = itemMap['detected_category'] as String? ?? '';
            if (detectedCategory.isNotEmpty && detectedCategory.toLowerCase() == _selectedCategory.toLowerCase()) {
              found = true;
              break;
            }
            
            // Then check retrieved_codes
            final retrievedCodes = itemMap['retrieved_codes'] as List<dynamic>?;
            if (retrievedCodes != null && retrievedCodes.isNotEmpty) {
              final firstCode = retrievedCodes.first as Map<String, dynamic>;
              final category = firstCode['category'] as String? ?? '';
              if (category.toLowerCase() == _selectedCategory.toLowerCase()) {
                found = true;
                break;
              }
            }
          }
        }
        if (!found) return false;
      }

      // Gender filter
      if (_selectedGender != 'All') {
        final invoiceGender = invoice['gender'] as String? ?? 'Unknown';
        if (invoiceGender != _selectedGender) return false;
      }

      return true;
    }).toList();
  }

  Future<void> _approveCategoryRequest(String requestId) async {
    try {
      await _apiService.approveCategoryRequest(requestId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Category request approved'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
        // Reload data
        await _loadCategoryRequests();
        await _loadServiceCodes();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error approving request: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    }
  }

  Future<void> _rejectCategoryRequest(String requestId, {String? notes}) async {
    try {
      await _apiService.rejectCategoryRequest(requestId, notes: notes);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Category request rejected'),
            backgroundColor: AppTheme.warningAmber,
          ),
        );
        // Reload data
        await _loadCategoryRequests();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error rejecting request: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    }
  }

  void _showApproveDialog(Map<String, dynamic> request) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve Category Request'),
        content: Text(
          'Are you sure you want to approve this category request?\n\n'
          'Description: ${request['description'] ?? 'N/A'}\n'
          'Category: ${request['category'] ?? 'N/A'}\n'
          'Suggested Code: ${request['suggested_code'] ?? 'N/A'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.successGreen,
              foregroundColor: AppTheme.pureWhite,
            ),
            onPressed: () {
              Navigator.pop(context);
              _approveCategoryRequest(request['_id'] ?? request['id']);
            },
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(Map<String, dynamic> request) {
    final notesController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Category Request'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to reject this category request?\n\n'
              'Description: ${request['description'] ?? 'N/A'}\n'
              'Category: ${request['category'] ?? 'N/A'}',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: notesController,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
              foregroundColor: AppTheme.pureWhite,
            ),
            onPressed: () {
              Navigator.pop(context);
              _rejectCategoryRequest(
                request['_id'] ?? request['id'],
                notes: notesController.text.isNotEmpty ? notesController.text : null,
              );
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredCodes {
    return _serviceCodes.where((code) {
      final codeDesc = (code['description'] ?? '').toString();
      final codeVal = (code['code'] ?? '').toString();
      final searchText = _searchController.text;
      final matchesSearch = searchText.isEmpty ||
          codeDesc.toLowerCase().contains(searchText.toLowerCase()) ||
          codeVal.toLowerCase().contains(searchText.toLowerCase());
      final codeCategory = (code['category'] ?? '').toString();
      final matchesCategory = _selectedCategory == 'All' || codeCategory == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  Future<void> _syncVectorStore() async {
    setState(() {
      _isSyncing = true;
      _syncProgress = 0.0;
    });

    // Simulate sync process
    for (int i = 0; i <= 20; i++) {
      await Future.delayed(const Duration(milliseconds: 150));
      setState(() {
        _syncProgress = i / 20;
      });
    }

    if (!mounted) return;

    setState(() {
      _isSyncing = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: AppTheme.pureWhite),
            const SizedBox(width: 12),
            const Text('Vector store synced successfully!'),
          ],
        ),
        backgroundColor: AppTheme.successGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
                            Icons.admin_panel_settings,
                            color: AppTheme.pureWhite,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Admin Control',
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
                        _buildNavItem(Icons.dashboard, 'Dashboard', 0),
                        _buildNavItem(Icons.receipt_long, 'Invoices', 1),
                        _buildNavItem(Icons.approval, 'Approvals', 2),
                        _buildNavItem(Icons.book, 'Master Service List', 3),
                        _buildNavItem(Icons.sync, 'Vector Sync', 4),
                        _buildNavItem(Icons.analytics, 'Analytics', 5),
                        _buildNavItem(Icons.settings, 'Settings', 6),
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
            child: CustomScrollView(
              slivers: [
                // App Bar
                SliverAppBar(
                  floating: true,
                  backgroundColor: isDesktop ? AppTheme.deepNavy : AppTheme.pureWhite,
                  foregroundColor: isDesktop ? AppTheme.pureWhite : AppTheme.deepNavy,
                  elevation: isDesktop ? 0 : 2,
                  title: isDesktop
                      ? null
                      : const Text(
                          'Administrator Dashboard',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                  actions: [
                    if (!isDesktop)
                      IconButton(
                        icon: const Icon(Icons.sync),
                        onPressed: _isSyncing ? null : _syncVectorStore,
                      ),
                    Container(
                      margin: const EdgeInsets.only(right: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isDesktop
                            ? AppTheme.pureWhite.withOpacity(0.15)
                            : AppTheme.softBlue,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.admin_panel_settings,
                            size: 18,
                            color: isDesktop ? AppTheme.pureWhite : AppTheme.deepNavy,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Administrator',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: isDesktop ? AppTheme.pureWhite : AppTheme.deepNavy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                // Content
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header Section
                        if (!isDesktop) ...[
                          const Text(
                            'Admin Control Center',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.darkGray,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Manage service codes and synchronize the AI vector store',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppTheme.mediumGray.withOpacity(0.8),
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                        // Sync Card
                        Container(
                          margin: const EdgeInsets.only(bottom: 24),
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: AppTheme.primaryGradient,
                            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                            boxShadow: AppTheme.elevatedShadow,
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
                                  Icons.auto_awesome,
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
                                      'AI Vector Store',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.pureWhite,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Update the ChromaDB vector index with the latest service codes and learned mappings',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.pureWhite.withOpacity(0.8),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: AppTheme.pureWhite.withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.memory, size: 14, color: AppTheme.pureWhite),
                                              const SizedBox(width: 6),
                                              Text(
                                                '${_serviceCodes.length} codes indexed',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppTheme.pureWhite,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: AppTheme.pureWhite.withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.psychology, size: 14, color: AppTheme.pureWhite),
                                              SizedBox(width: 6),
                                              Text(
                                                '125 learned mappings',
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
                                  ],
                                ),
                              ),
                              const SizedBox(width: 20),
                              // Sync Button
                              Container(
                                decoration: BoxDecoration(
                                  color: AppTheme.pureWhite,
                                  borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: _isSyncing ? null : _syncVectorStore,
                                    borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: _isSyncing ? 24 : 20,
                                        vertical: _isSyncing ? 16 : 14,
                                      ),
                                      child: _isSyncing
                                          ? Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child: CircularProgressIndicator(
                                                    value: _syncProgress,
                                                    strokeWidth: 2.5,
                                                    valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.deepNavy),
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Text(
                                                  'Syncing ${(_syncProgress * 100).toInt()}%',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                    color: AppTheme.deepNavy,
                                                  ),
                                                ),
                                              ],
                                            )
                                          : const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.sync, color: AppTheme.deepNavy, size: 20),
                                                SizedBox(width: 8),
                                                Text(
                                                  'Update Vector Brain',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                    color: AppTheme.deepNavy,
                                                  ),
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Stats Row
                        Row(
                          children: [
                            _buildStatCard(
                              'Total Service Codes',
                              '${_serviceCodes.length}',
                              Icons.list_alt,
                              AppTheme.deepNavy,
                            ),
                            const SizedBox(width: 16),
                            _buildStatCard(
                              'Active Codes',
                              '${_serviceCodes.where((c) => c['status'] == 'Active').length}',
                              Icons.check_circle,
                              AppTheme.successGreen,
                            ),
                            const SizedBox(width: 16),
                            _buildStatCard(
                              'Categories',
                              '${_categories.length - 1}',
                              Icons.category,
                              AppTheme.warningAmber,
                            ),
                            const SizedBox(width: 16),
                            _buildStatCard(
                              'Invoices Processed',
                              '${_invoices.length}',
                              Icons.receipt_long,
                              AppTheme.softBlue,
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        // Approvals Section - Show category requests pending approval
                        if (_categoryRequests.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(bottom: 24),
                            decoration: BoxDecoration(
                              color: AppTheme.pureWhite,
                              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                              boxShadow: AppTheme.cardShadow,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: AppTheme.warningAmber.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: const Icon(
                                          Icons.approval,
                                          color: AppTheme.warningAmber,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      const Text(
                                        'Pending Approvals',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.darkGray,
                                        ),
                                      ),
                                      const Spacer(),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: AppTheme.warningAmber.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          '${_categoryRequests.where((r) => r['status'] == 'Pending').length} pending',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.warningAmber,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Divider(height: 1),
                                if (_isLoadingCategoryRequests)
                                  const Padding(
                                    padding: EdgeInsets.all(40),
                                    child: Center(child: CircularProgressIndicator()),
                                  )
                                else
                                  ListView.separated(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: _categoryRequests.where((r) => r['status'] == 'Pending').length,
                                    separatorBuilder: (_, __) => const Divider(height: 1),
                                    itemBuilder: (context, index) {
                                      final pendingRequests = _categoryRequests.where((r) => r['status'] == 'Pending').toList();
                                      final request = pendingRequests[index];
                                      return ListTile(
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                        leading: Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: AppTheme.softBlue.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Icon(
                                            Icons.category,
                                            color: AppTheme.deepNavy,
                                          ),
                                        ),
                                        title: Text(
                                          request['description'] ?? 'New Category Request',
                                          style: const TextStyle(fontWeight: FontWeight.w600),
                                        ),
                                        subtitle: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            if (request['category'] != null)
                                              Text('Category: ${request['category']}'),
                                            if (request['suggested_code'] != null)
                                              Text('Suggested Code: ${request['suggested_code']}'),
                                            Text(
                                              'Requested: ${request['requested_at'] ?? 'Unknown'}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppTheme.mediumGray.withOpacity(0.7),
                                              ),
                                            ),
                                          ],
                                        ),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(Icons.check_circle, color: AppTheme.successGreen),
                                              tooltip: 'Approve',
                                              onPressed: () => _showApproveDialog(request),
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.cancel, color: AppTheme.errorRed),
                                              tooltip: 'Reject',
                                              onPressed: () => _showRejectDialog(request),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 24),
                        // Invoice Details Section
                        Container(
                          decoration: BoxDecoration(
                            color: AppTheme.pureWhite,
                            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                            boxShadow: AppTheme.cardShadow,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header
                              Padding(
                                padding: const EdgeInsets.all(20),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppTheme.deepNavy.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.receipt_long,
                                        color: AppTheme.deepNavy,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'Invoice Details',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.darkGray,
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: AppTheme.softBlue.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '${_getFilteredInvoices().length} invoices',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.deepNavy,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(height: 1),
                              // Search and Filter Row
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppTheme.lightGray.withOpacity(0.3),
                                  border: Border(
                                    bottom: BorderSide(color: AppTheme.mediumGray.withOpacity(0.1)),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    // Search Box
                                    Expanded(
                                      flex: 3,
                                      child: Container(
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: AppTheme.pureWhite,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppTheme.mediumGray.withOpacity(0.3)),
                                        ),
                                        child: TextField(
                                          controller: _searchController,
                                          onChanged: (value) {
                                            setState(() {}); // Trigger rebuild with filter
                                          },
                                          decoration: const InputDecoration(
                                            hintText: 'Search by service code...',
                                            hintStyle: TextStyle(fontSize: 14, color: AppTheme.mediumGray),
                                            prefixIcon: Icon(Icons.search, size: 20, color: AppTheme.mediumGray),
                                            border: InputBorder.none,
                                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    // Category Filter
                                    Expanded(
                                      flex: 2,
                                      child: Container(
                                        height: 40,
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        decoration: BoxDecoration(
                                          color: AppTheme.pureWhite,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppTheme.mediumGray.withOpacity(0.3)),
                                        ),
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            value: _selectedCategory,
                                            isExpanded: true,
                                            icon: const Icon(Icons.keyboard_arrow_down, size: 20),
                                            style: const TextStyle(fontSize: 14, color: AppTheme.deepNavy),
                                            items: _categories.map((category) {
                                              return DropdownMenuItem(
                                                value: category,
                                                child: Text(category),
                                              );
                                            }).toList(),
                                            onChanged: (value) {
                                              setState(() {
                                                _selectedCategory = value ?? 'All';
                                              });
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    // Gender Filter
                                    Expanded(
                                      flex: 2,
                                      child: Container(
                                        height: 40,
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        decoration: BoxDecoration(
                                          color: AppTheme.pureWhite,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppTheme.mediumGray.withOpacity(0.3)),
                                        ),
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            value: _selectedGender,
                                            isExpanded: true,
                                            icon: const Icon(Icons.keyboard_arrow_down, size: 20),
                                            style: const TextStyle(fontSize: 14, color: AppTheme.deepNavy),
                                            items: _genders.map((gender) {
                                              return DropdownMenuItem(
                                                value: gender,
                                                child: Text(gender == 'All' ? 'All Genders' : gender),
                                              );
                                            }).toList(),
                                            onChanged: (value) {
                                              setState(() {
                                                _selectedGender = value ?? 'All';
                                              });
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Table Header
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                color: AppTheme.softBlue,
                                child: const Row(
                                  children: [
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        'Invoice ID',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: AppTheme.deepNavy,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        'Service Code',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: AppTheme.deepNavy,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        'Category',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: AppTheme.deepNavy,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        'Description',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: AppTheme.deepNavy,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 1,
                                      child: Text(
                                        'Gender',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: AppTheme.deepNavy,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 1,
                                      child: Text(
                                        'Status',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: AppTheme.deepNavy,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 1,
                                      child: Text(
                                        'Actions',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: AppTheme.deepNavy,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Table Rows
                              if (_isLoadingInvoices)
                                const Padding(
                                  padding: EdgeInsets.all(40),
                                  child: Center(child: CircularProgressIndicator()),
                                )
                              else if (_invoices.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.all(40),
                                  child: Center(
                                    child: Column(
                                      children: [
                                        Icon(Icons.inbox, size: 48, color: AppTheme.mediumGray),
                                        SizedBox(height: 16),
                                        Text(
                                          'No invoices found',
                                          style: TextStyle(color: AppTheme.mediumGray),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              else
                                ...List.generate(_getFilteredInvoices().length.clamp(0, 50), (index) {
                                  final invoice = _getFilteredInvoices()[index];
                                  return _buildInvoiceRow(invoice, index);
                                }),
                              // Pagination Info
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Showing ${_getFilteredInvoices().length.clamp(0, 50)} of ${_getFilteredInvoices().length} invoices',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.mediumGray.withOpacity(0.8),
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.chevron_left),
                                          onPressed: () {},
                                          color: AppTheme.mediumGray,
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: AppTheme.deepNavy,
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: const Text(
                                            '1',
                                            style: TextStyle(
                                              color: AppTheme.pureWhite,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.chevron_right),
                                          onPressed: () {},
                                          color: AppTheme.mediumGray,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      // Bottom Navigation for Mobile
      bottomNavigationBar: !isDesktop
          ? BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              currentIndex: _currentNavIndex,
              selectedItemColor: AppTheme.deepNavy,
              unselectedItemColor: AppTheme.mediumGray,
              onTap: (index) {
                setState(() => _currentNavIndex = index);
                if (index == 4) _syncVectorStore();
              },
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
                BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Invoices'),
                BottomNavigationBarItem(icon: Icon(Icons.approval), label: 'Approvals'),
                BottomNavigationBarItem(icon: Icon(Icons.list), label: 'Services'),
                BottomNavigationBarItem(icon: Icon(Icons.sync), label: 'Sync'),
                BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
              ],
            )
          : null,
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _currentNavIndex == index;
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
          setState(() => _currentNavIndex = index);
        },
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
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

  Widget _buildCodeRow(Map<String, dynamic> code, int index) {
    final categoryColor = _getCategoryColor(code['category']);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: index % 2 == 0 ? AppTheme.pureWhite : AppTheme.lightGray,
        border: Border(
          bottom: BorderSide(color: AppTheme.mediumGray.withOpacity(0.1)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              code['code'],
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
                color: AppTheme.deepNavy,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: categoryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                code['category'],
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: categoryColor,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              code['description'],
              style: const TextStyle(color: AppTheme.darkGray),
            ),
          ),
          Expanded(
            flex: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.successGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle, size: 12, color: AppTheme.successGreen),
                  const SizedBox(width: 4),
                  Text(
                    code['status'],
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.successGreen,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceRow(Map<String, dynamic> invoice, int index) {
    final status = invoice['status'] ?? 'Pending';
    final statusColor = _getStatusColor(status);
    
    // Extract service code, category, and description from line_items
    String serviceCode = 'N/A';
    String category = 'N/A';
    String description = 'N/A';
    final lineItems = invoice['line_items'] as List<dynamic>?;
    if (lineItems != null && lineItems.isNotEmpty) {
      final firstItem = lineItems.first as Map<String, dynamic>;
      serviceCode = firstItem['suggested_code'] ?? 'N/A';
      description = firstItem['description'] ?? 'N/A';
      
      // Use detected_category first, then fall back to retrieved_codes
      final detectedCategory = firstItem['detected_category'] as String?;
      if (detectedCategory != null && detectedCategory.isNotEmpty) {
        category = detectedCategory;
      } else {
        final retrievedCodes = firstItem['retrieved_codes'] as List<dynamic>?;
        if (retrievedCodes != null && retrievedCodes.isNotEmpty) {
          final firstCode = retrievedCodes.first as Map<String, dynamic>;
          category = firstCode['category'] ?? 'N/A';
        }
      }
    }
    
    // Get gender from invoice
    final gender = invoice['gender'] as String? ?? 'Unknown';
    final genderColor = gender == 'Male' ? AppTheme.softBlue : (gender == 'Female' ? Colors.pink.shade200 : AppTheme.mediumGray);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: index % 2 == 0 ? AppTheme.pureWhite : AppTheme.lightGray,
        border: Border(
          bottom: BorderSide(color: AppTheme.mediumGray.withOpacity(0.1)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              invoice['invoice_id'] ?? 'N/A',
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
                color: AppTheme.deepNavy,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              serviceCode,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w500,
                color: AppTheme.deepNavy,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.softBlue.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                category,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.deepNavy,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              description,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.darkGray,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: genderColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    gender == 'Male' ? Icons.male : (gender == 'Female' ? Icons.female : Icons.help_outline),
                    size: 14,
                    color: gender == 'Male' ? Colors.blue : (gender == 'Female' ? Colors.pink : AppTheme.mediumGray),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    gender,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: gender == 'Male' ? Colors.blue : (gender == 'Female' ? Colors.pink.shade700 : AppTheme.mediumGray),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    status == 'Approved' ? Icons.check_circle : Icons.hourglass_empty,
                    size: 12,
                    color: statusColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    status,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.visibility, size: 18),
                  onPressed: () {
                    // View invoice details
                  },
                  color: AppTheme.deepNavy,
                  tooltip: 'View Details',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return AppTheme.successGreen;
      case 'pending':
        return AppTheme.warningAmber;
      case 'rejected':
        return AppTheme.errorRed;
      default:
        return AppTheme.mediumGray;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Personal Care':
        return AppTheme.deepNavy;
      case 'Domestic Assistance':
        return AppTheme.successGreen;
      case 'Gardening':
        return const Color(0xFF8B4513);
      case 'Nursing':
        return const Color(0xFFDC143C);
      case 'Meals':
        return const Color(0xFFFF8C00);
      case 'Transport':
        return const Color(0xFF4169E1);
      case 'Allied Health':
        return const Color(0xFF9370DB);
      default:
        return AppTheme.mediumGray;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}