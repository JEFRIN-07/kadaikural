
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://192.168.23.3:8000';
  static const Duration timeout = Duration(seconds: 15);

  static Future<List<dynamic>> getProducts() async {
    final response = await http
        .get(Uri.parse('$baseUrl/api/products'))
        .timeout(timeout);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    }

    throw Exception('Failed to load products: ${response.body}');
  }

  static Future<Map<String, dynamic>> createProduct({
    required String name,
    required double price,
    required int stock,
    int lowStockAt = 5,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/products'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'price': price,
        'stock': stock,
        'low_stock_at': lowStockAt,
      }),
    ).timeout(timeout);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception('Failed to create product: ${response.body}');
  }

  static Future<Map<String, dynamic>> updateProduct({
    required String productId,
    required String name,
    required double price,
    required int stock,
    required int lowStockAt,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/products/$productId'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'price': price,
        'stock': stock,
        'low_stock_at': lowStockAt,
      }),
    ).timeout(timeout);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception('Failed to update product: ${response.body}');
  }

  static Future<Map<String, dynamic>> updateStock({
    required String productId,
    required int quantity,
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/api/products/$productId/stock'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'quantity': quantity}),
    ).timeout(timeout);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception('Failed to update stock: ${response.body}');
  }

  static Future<Map<String, dynamic>> createSale({
    required String productId,
    required int quantity,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/sales'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'items': [
          {
            'product_id': productId,
            'quantity': quantity,
          }
        ]
      }),
    ).timeout(timeout);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception('Failed to record sale: ${response.body}');
  }

  static Future<List<dynamic>> getSales() async {
    final response = await http
        .get(Uri.parse('$baseUrl/api/sales'))
        .timeout(timeout);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    }

    throw Exception('Failed to load sales history: ${response.body}');
  }

  static Future<Map<String, dynamic>> getTodayReport() async {
    final response = await http
        .get(Uri.parse('$baseUrl/api/reports/today'))
        .timeout(timeout);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception('Failed to load report: ${response.body}');
  }
}
