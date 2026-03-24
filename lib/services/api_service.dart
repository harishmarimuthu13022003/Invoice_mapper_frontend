import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ApiService {
  final String baseUrl = 'http://localhost:8001';
  
  // Current user role - can be set from the UI
  String _currentUserRole = 'Supplier'; // Default role
  
  void setUserRole(String role) {
    _currentUserRole = role;
  }

  // Upload invoice - calls RAG engine for processing
  // Supports both File (mobile/desktop) and Uint8List (web)
  Future<Map<String, dynamic>> uploadInvoice(dynamic fileData, {String? fileName}) async {
    var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/invoices/upload'));
    
    // Add role header for authentication
    request.headers['x-role'] = _currentUserRole;
    
    if (fileData is File) {
      // Mobile/Desktop: Use file path
      request.files.add(await http.MultipartFile.fromPath('file', fileData.path));
    } else if (fileData is List<int>) {
      // Web: Use file bytes
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        fileData,
        filename: fileName ?? 'invoice.pdf',
      ));
    } else {
      throw Exception('Invalid file data type');
    }
    
    var streamedResponse = await request.send();
    var response = await http.Response.fromStream(streamedResponse);
    
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to upload invoice: ${response.body}');
    }
  }

  Future<List<dynamic>> getInvoices({String? gender}) async {
    String url = '$baseUrl/invoices';
    if (gender != null && gender.isNotEmpty && gender != 'All') {
      url = '$baseUrl/invoices?gender=$gender';
    }
    final response = await http.get(
      Uri.parse(url),
      headers: {'x-role': _currentUserRole},
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load invoices');
    }
  }

  Future<void> updateLineItem(String invoiceId, int index, String code) async {
    final response = await http.put(
      Uri.parse('$baseUrl/update_line_item/$invoiceId/$index'),
      headers: {
        'Content-Type': 'application/json',
        'x-role': _currentUserRole,
      },
      body: json.encode({'final_code': code}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update');
    }
  }

  // Category Requests APIs
  Future<List<dynamic>> getCategoryRequests({String? status}) async {
    String url = '$baseUrl/category-requests';
    if (status != null && status.isNotEmpty && status != 'All') {
      url = '$baseUrl/category-requests?status=$status';
    }
    final response = await http.get(
      Uri.parse(url),
      headers: {'x-role': _currentUserRole},
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load category requests');
    }
  }

  Future<Map<String, dynamic>> getCategoryRequest(String requestId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/category-requests/$requestId'),
      headers: {'x-role': _currentUserRole},
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load category request');
    }
  }

  Future<void> approveCategoryRequest(String requestId) async {
    final response = await http.put(
      Uri.parse('$baseUrl/category-requests/$requestId/approve'),
      headers: {
        'Content-Type': 'application/json',
        'x-role': _currentUserRole,
      },
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to approve category request');
    }
  }

  Future<void> rejectCategoryRequest(String requestId, {String? notes}) async {
    final response = await http.put(
      Uri.parse('$baseUrl/category-requests/$requestId/reject'),
      headers: {
        'Content-Type': 'application/json',
        'x-role': _currentUserRole,
      },
      body: json.encode({'notes': notes}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to reject category request');
    }
  }

  // Get all service codes
  Future<List<dynamic>> getServiceCodes({String? category}) async {
    String url = '$baseUrl/service-codes';
    if (category != null && category.isNotEmpty && category != 'All') {
      url += '?category=$category';
    }
    final response = await http.get(
      Uri.parse(url),
      headers: {'x-role': _currentUserRole},
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load service codes');
    }
  }

  // Supplier confirmation
  Future<void> confirmInvoice(String invoiceId, bool confirmed, {String? notes}) async {
    final response = await http.put(
      Uri.parse('$baseUrl/invoices/$invoiceId/confirm'),
      headers: {
        'Content-Type': 'application/json',
        'x-role': _currentUserRole,
      },
      body: json.encode({'confirmed': confirmed, 'notes': notes}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to confirm invoice');
    }
  }

  // Finance approval
  Future<void> approveInvoice(String invoiceId, bool approved, {String? notes}) async {
    final endpoint = approved ? 'finance-approve' : 'finance-reject';
    final response = await http.put(
      Uri.parse('$baseUrl/invoices/$invoiceId/$endpoint'),
      headers: {
        'Content-Type': 'application/json',
        'x-role': _currentUserRole,
      },
      body: json.encode({'notes': notes}),
    );
    if (response.statusCode != 200) {
      throw Exception(approved ? 'Failed to approve invoice' : 'Failed to reject invoice');
    }
  }

  // Add other API calls
}