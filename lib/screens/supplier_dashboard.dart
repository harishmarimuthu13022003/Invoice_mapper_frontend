import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';

class SupplierDashboard extends StatefulWidget {
  const SupplierDashboard({super.key});

  @override
  State<SupplierDashboard> createState() => _SupplierDashboardState();
}

class _SupplierDashboardState extends State<SupplierDashboard> {
  bool _isUploading = false;
  double _uploadProgress = 0.0;
  PlatformFile? _selectedFile;
  final ApiService _apiService = ApiService();
  
  List<Map<String, dynamic>> _invoices = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Set supplier role for API calls (must match backend role name)
    _apiService.setUserRole('Supplier');
    _loadInvoices();
  }

  Future<void> _loadInvoices() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final invoices = await _apiService.getInvoices();
      setState(() {
        _invoices = invoices.map((inv) => _formatInvoice(inv)).toList();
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
    return {
      'id': inv['invoice_id'] ?? inv['_id'] ?? '',
      'invoice_id': inv['invoice_id'] ?? '',
      'supplier': inv['supplier_name'] ?? 'Unknown',
      'date': inv['invoice_date'] ?? 'Unknown',
      'amount': amount.toStringAsFixed(2),
      'status': inv['status'] ?? 'Unknown',
      'status_display': AppTheme.getSimplifiedStatus(inv['status'] ?? 'Unknown'),
      'items': (inv['line_items'] as List<dynamic>? ?? []).length,
      'original_status': inv['status'] ?? '',
      'original': inv,
    };
  }

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() {
          _selectedFile = result.files.first;
        });
      }
    } catch (e) {
      debugPrint('Error picking file: $e');
    }
  }

  Future<void> _uploadInvoice() async {
    if (_selectedFile == null) return;

    setState(() {
      _isUploading = true;
      _uploadProgress = 0.0;
    });

    try {
      dynamic fileData;
      String? fileName;

      // For web, path is always null and we must use bytes
      // For mobile/desktop, path is available
      if (_selectedFile!.bytes != null) {
        // Web: Use file bytes directly
        fileData = _selectedFile!.bytes;
        fileName = _selectedFile!.name;
      } else if (_selectedFile!.path != null) {
        // Mobile/Desktop: Use file path
        fileData = File(_selectedFile!.path!);
        fileName = _selectedFile!.name;
      } else {
        throw Exception('Unable to get file data: both path and bytes are null');
      }

      for (int i = 0; i <= 10; i++) {
        await Future.delayed(const Duration(milliseconds: 200));
        setState(() {
          _uploadProgress = i / 10;
        });
      }

      await _apiService.uploadInvoice(fileData, fileName: fileName);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invoice uploaded successfully!'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
        
        setState(() {
          _selectedFile = null;
          _isUploading = false;
          _uploadProgress = 0.0;
        });
        
        await _loadInvoices();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error uploading invoice: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
        setState(() {
          _isUploading = false;
          _uploadProgress = 0.0;
        });
      }
    }
  }

  Future<void> _confirmInvoice(String invoiceId, bool confirmed, {String? notes}) async {
    try {
      await _apiService.confirmInvoice(invoiceId, confirmed, notes: notes);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(confirmed ? 'Invoice confirmed!' : 'Invoice rejected'),
            backgroundColor: confirmed ? AppTheme.successGreen : AppTheme.warningAmber,
          ),
        );
        await _loadInvoices();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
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
          if (isDesktop)
            Container(
              width: 260,
              decoration: const BoxDecoration(
                gradient: AppTheme.primaryGradient,
              ),
              child: Column(
                children: [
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
                            Icons.store,
                            color: AppTheme.pureWhite,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Supplier Portal',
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
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      children: [
                        _buildNavItem(Icons.dashboard, 'Dashboard', 0),
                        _buildNavItem(Icons.upload_file, 'Upload Invoice', 1),
                        _buildNavItem(Icons.receipt_long, 'My Invoices', 2),
                      ],
                    ),
                  ),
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
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  floating: true,
                  backgroundColor: isDesktop ? AppTheme.deepNavy : AppTheme.pureWhite,
                  foregroundColor: isDesktop ? AppTheme.pureWhite : AppTheme.deepNavy,
                  elevation: isDesktop ? 0 : 2,
                  title: isDesktop
                      ? null
                      : const Text(
                          'Supplier Portal',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                  actions: [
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
                            Icons.store,
                            size: 18,
                            color: isDesktop ? AppTheme.pureWhite : AppTheme.deepNavy,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Supplier',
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
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!isDesktop) ...[
                          const Text(
                            'Supplier Portal',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.darkGray,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Upload and manage your invoices',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppTheme.mediumGray.withOpacity(0.8),
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                        Container(
                          padding: const EdgeInsets.all(24),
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
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppTheme.deepNavy.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(
                                      Icons.upload_file,
                                      color: AppTheme.deepNavy,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Upload New Invoice',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.darkGray,
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'Upload a PDF invoice to process with AI',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: AppTheme.mediumGray,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              GestureDetector(
                                onTap: _isUploading ? null : _pickFile,
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(32),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: _selectedFile != null 
                                          ? AppTheme.successGreen 
                                          : AppTheme.mediumGray.withOpacity(0.3),
                                      width: _selectedFile != null ? 2 : 1,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    color: _selectedFile != null
                                        ? AppTheme.successGreen.withOpacity(0.05)
                                        : AppTheme.lightGray.withOpacity(0.3),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        _selectedFile != null
                                            ? Icons.check_circle
                                            : Icons.cloud_upload_outlined,
                                        size: 48,
                                        color: _selectedFile != null
                                            ? AppTheme.successGreen
                                            : AppTheme.deepNavy.withOpacity(0.5),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        _selectedFile != null
                                            ? _selectedFile!.name
                                            : 'Click to browse files',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w500,
                                          color: _selectedFile != null
                                              ? AppTheme.successGreen
                                              : AppTheme.deepNavy.withOpacity(0.7),
                                        ),
                                      ),
                                      if (_selectedFile != null) ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          'Ready to upload',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.mediumGray.withOpacity(0.7),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _selectedFile != null && !_isUploading
                                      ? _uploadInvoice
                                      : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.deepNavy,
                                    foregroundColor: AppTheme.pureWhite,
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: _isUploading
                                      ? Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                valueColor: AlwaysStoppedAnimation<Color>(
                                                  AppTheme.pureWhite,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Text(
                                              'Uploading ' + (_uploadProgress * 100).toInt().toString() + '%',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        )
                                      : const Text(
                                          'Upload Invoice',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Container(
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
                                    const Icon(
                                      Icons.receipt_long,
                                      color: AppTheme.deepNavy,
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'My Invoices',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.darkGray,
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      icon: const Icon(Icons.refresh),
                                      onPressed: _isLoading ? null : _loadInvoices,
                                      color: AppTheme.mediumGray,
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(height: 1),
                              if (_isLoading)
                                const Padding(
                                  padding: EdgeInsets.all(40),
                                  child: Center(child: CircularProgressIndicator()),
                                )
                              else if (_invoices.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.all(40),
                                  child: Center(
                                    child: Column(
                                      children: [
                                        Icon(
                                          Icons.receipt_long,
                                          size: 48,
                                          color: AppTheme.mediumGray.withOpacity(0.5),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'No invoices yet',
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: AppTheme.mediumGray.withOpacity(0.7),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Upload your first invoice to get started',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: AppTheme.mediumGray.withOpacity(0.5),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              else
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: _invoices.length,
                                  separatorBuilder: (_, __) => const Divider(height: 1),
                                  itemBuilder: (context, index) {
                                    final invoice = _invoices[index];
                                    final status = invoice['original_status'] ?? '';
                                    
                                    return ListTile(
                                      contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 12,
                                      ),
                                      leading: Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: _getStatusColor(status).withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Icon(
                                          Icons.receipt,
                                          color: _getStatusColor(status),
                                        ),
                                      ),
                                      title: Text(
                                        invoice['invoice_id'] ?? 'Unknown',
                                        style: const TextStyle(fontWeight: FontWeight.w600),
                                      ),
                                      subtitle: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(invoice['supplier'] ?? 'Unknown'),
                                          Text(
                                            invoice['date'] ?? 'Unknown date',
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
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                '\$' + invoice['amount'],
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: _getStatusColor(status).withOpacity(0.1),
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  invoice['status_display'] ?? status,
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w500,
                                                    color: _getStatusColor(status),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(width: 8),
                                          if (status == 'Pending Supplier Confirmation')
                                            IconButton(
                                              icon: const Icon(
                                                Icons.check_circle,
                                                color: AppTheme.successGreen,
                                              ),
                                              onPressed: () => _confirmInvoice(
                                                invoice['id'],
                                                true,
                                              ),
                                              tooltip: 'Confirm',
                                            ),
                                        ],
                                      ),
                                    );
                                  },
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
      bottomNavigationBar: !isDesktop
          ? BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              currentIndex: 0,
              selectedItemColor: AppTheme.deepNavy,
              unselectedItemColor: AppTheme.mediumGray,
              onTap: (index) {},
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Home'),
                BottomNavigationBarItem(icon: Icon(Icons.upload_file), label: 'Upload'),
                BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Invoices'),
              ],
            )
          : null,
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: index == 0 ? AppTheme.pureWhite.withOpacity(0.15) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: index == 0 ? AppTheme.pureWhite : AppTheme.pureWhite.withOpacity(0.7),
        ),
        title: Text(
          label,
          style: TextStyle(
            color: index == 0 ? AppTheme.pureWhite : AppTheme.pureWhite.withOpacity(0.7),
            fontWeight: index == 0 ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        onTap: () {},
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return AppTheme.successGreen;
      case 'rejected':
        return AppTheme.errorRed;
      case 'pending finance approval':
      case 'pending supplier confirmation':
        return AppTheme.warningAmber;
      case 'pending admin approval':
        return AppTheme.softBlue;
      default:
        return AppTheme.mediumGray;
    }
  }
}
