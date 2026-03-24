import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';

class FinanceDashboard extends StatefulWidget {
  const FinanceDashboard({super.key});

  @override
  State<FinanceDashboard> createState() => _FinanceDashboardState();
}

class _FinanceDashboardState extends State<FinanceDashboard> {
  final ApiService _apiService = ApiService();
  
  _FinanceDashboardState() {
    // Set the user role to Finance for authorization
    _apiService.setUserRole('Finance');
  }
  
  int _selectedNavIndex = 0;
  
  // Dynamic invoice list - loaded from backend
  List<Map<String, dynamic>> _invoices = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInvoices();
  }

  Future<void> _loadInvoices() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final invoices = await _apiService.getInvoices();
      
      // Filter invoices based on selected nav
      List<Map<String, dynamic>> filteredInvoices = [];
      
      for (var inv in invoices) {
        final status = inv['status'] ?? '';
        
        if (_selectedNavIndex == 0) {
          // Reconciliation - show Pending Finance Approval
          if (status == 'Pending Finance Approval') {
            filteredInvoices.add(_formatInvoice(inv));
          }
        } else if (_selectedNavIndex == 1) {
          // Pending Items - show Pending Finance Approval
          if (status == 'Pending Finance Approval') {
            filteredInvoices.add(_formatInvoice(inv));
          }
        } else if (_selectedNavIndex == 2) {
          // Approved - show Approved
          if (status == 'Approved') {
            filteredInvoices.add(_formatInvoice(inv));
          }
        } else if (_selectedNavIndex == 3) {
          // Analytics - show all
          filteredInvoices.add(_formatInvoice(inv));
        }
      }
      
      setState(() {
        _invoices = filteredInvoices;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      debugPrint('Error loading invoices: $e');
    }
  }

  Map<String, dynamic> _formatInvoice(Map<String, dynamic> inv) {
    final amount = (inv['total_amount'] ?? 0).toDouble();
    final date = inv['created_at']?.toString() ?? DateTime.now().toString();
    return {
      'id': inv['invoice_id'] ?? inv['_id'] ?? 'N/A',
      'supplier': inv['supplier_name'] ?? 'Unknown Supplier',
      'date': date.split(' ')[0],
      'amount': '\$' + amount.toStringAsFixed(2),
      'status': inv['status'] ?? 'Unknown',
      'status_display': AppTheme.getSimplifiedStatus(inv['status'] ?? 'Unknown'),
      'line_items': inv['line_items'] ?? [],
    };
  }

  void _onNavItemTapped(int index) {
    setState(() {
      _selectedNavIndex = index;
    });
    _loadInvoices();
  }

  Future<void> _approveInvoice(String invoiceId, bool approved) async {
    try {
      await _apiService.approveInvoice(invoiceId, approved);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(approved 
            ? 'Invoice approved successfully!' 
            : 'Invoice rejected.'),
          backgroundColor: approved ? AppTheme.successGreen : Colors.red,
        ),
      );
      
      // Refresh the list
      _loadInvoices();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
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
                    child: const Row(
                      children: [
                        Icon(
                          Icons.account_balance,
                          color: AppTheme.pureWhite,
                          size: 24,
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Finance Station',
                          style: TextStyle(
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
                        _buildNavItem(Icons.dashboard, 'Reconciliation', 0),
                        _buildNavItem(Icons.pending_actions, 'Pending Items', 1),
                        _buildNavItem(Icons.check_circle_outline, 'Approved', 2),
                        _buildNavItem(Icons.analytics, 'Analytics', 3),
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
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Row(
                    children: [
                      if (!isDesktop)
                        IconButton(
                          icon: const Icon(Icons.menu),
                          onPressed: () {},
                        ),
                      Expanded(
                        child: Text(
                          _getTitle(),
                          style: TextStyle(
                            fontSize: isDesktop ? 24 : 20,
                            fontWeight: FontWeight.bold,
                            color: isDesktop ? AppTheme.pureWhite : AppTheme.deepNavy,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: isDesktop 
                            ? AppTheme.pureWhite.withOpacity(0.1) 
                            : AppTheme.softBlue,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.account_balance_wallet,
                              size: 18,
                              color: isDesktop ? AppTheme.pureWhite : AppTheme.deepNavy,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Finance Officer',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: isDesktop ? AppTheme.pureWhite : AppTheme.deepNavy,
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
                  child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _invoices.isEmpty
                      ? _buildEmptyState()
                      : _buildInvoiceList(),
                ),
              ],
            ),
          ),
        ],
      ),
      // Bottom Navigation for Mobile
      bottomNavigationBar: !isDesktop
        ? BottomNavigationBar(
            currentIndex: _selectedNavIndex,
            onTap: _onNavItemTapped,
            selectedItemColor: AppTheme.deepNavy,
            unselectedItemColor: AppTheme.mediumGray,
            type: BottomNavigationBarType.fixed,
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Reconciliation'),
              BottomNavigationBarItem(icon: Icon(Icons.pending_actions), label: 'Pending'),
              BottomNavigationBarItem(icon: Icon(Icons.check_circle), label: 'Approved'),
              BottomNavigationBarItem(icon: Icon(Icons.analytics), label: 'Analytics'),
            ],
          )
        : null,
    );
  }

  String _getTitle() {
    switch (_selectedNavIndex) {
      case 0:
        return 'Reconciliation';
      case 1:
        return 'Pending Approvals';
      case 2:
        return 'Approved Invoices';
      case 3:
        return 'Analytics';
      default:
        return 'Finance Dashboard';
    }
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _selectedNavIndex == index;
    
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
        onTap: () => _onNavItemTapped(index),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 80,
            color: AppTheme.mediumGray.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          const Text(
            'No invoices to review',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppTheme.mediumGray,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _selectedNavIndex == 0 || _selectedNavIndex == 1
              ? 'Suppliers will send invoices for approval after confirmation'
              : 'Invoices will appear here after approval',
            style: TextStyle(
              color: AppTheme.mediumGray.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceList() {
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _invoices.length,
      itemBuilder: (context, index) {
        final invoice = _invoices[index];
        return _buildInvoiceCard(invoice);
      },
    );
  }

  Widget _buildInvoiceCard(Map<String, dynamic> invoice) {
    final status = invoice['status'] ?? 'Unknown';
    final statusDisplay = invoice['status_display'] ?? status;
    final statusColor = AppTheme.getStatusColor(status);
    final lineItems = invoice['line_items'] as List<dynamic>? ?? [];
    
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
              color: AppTheme.softBlue.withOpacity(0.3),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppTheme.cardRadius),
                topRight: Radius.circular(AppTheme.cardRadius),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.receipt_long, color: AppTheme.deepNavy),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        invoice['id'] ?? 'N/A',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppTheme.deepNavy,
                        ),
                      ),
                      Text(
                        invoice['supplier'] ?? 'Unknown',
                        style: TextStyle(
                          color: AppTheme.darkGray.withOpacity(0.7),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      invoice['amount'] ?? '\$0.00',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: AppTheme.deepNavy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        statusDisplay,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Line Items
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${lineItems.length} line items',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.darkGray,
                  ),
                ),
                const SizedBox(height: 12),
                ...lineItems.take(3).map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item['description'] ?? 'No description',
                          style: const TextStyle(color: AppTheme.darkGray),
                        ),
                      ),
                      Text(
                        item['suggested_code'] ?? 'N/A',
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          color: AppTheme.deepNavy,
                        ),
                      ),
                    ],
                  ),
                )),
                if (lineItems.length > 3)
                  Text(
                    '+ ${lineItems.length - 3} more items',
                    style: TextStyle(
                      color: AppTheme.mediumGray.withOpacity(0.7),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
          ),
          // Actions
          if (status == 'Pending Finance Approval')
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppTheme.mediumGray.withOpacity(0.1)),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => _approveInvoice(invoice['id'], false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                    child: const Text('Reject'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () => _approveInvoice(invoice['id'], true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successGreen,
                    ),
                    child: const Text('Approve'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
