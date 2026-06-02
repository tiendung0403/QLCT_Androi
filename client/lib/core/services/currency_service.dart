import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class CurrencyService {
  final String _baseUrl = dotenv.env['EXCHANGE_API_URL'] ?? 'https://open.er-api.com/v6/latest';

  Future<Map<String, dynamic>> fetchExchangeRates(String baseCurrency) async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/$baseCurrency'));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['result'] == 'success') {
          return data['rates'] as Map<String, dynamic>;
        } else {
          throw Exception('Lỗi từ API: ${data['error-type']}');
        }
      } else {
        throw Exception('Không thể kết nối đến máy chủ tỷ giá (Mã lỗi: ${response.statusCode})');
      }
    } catch (e) {
      throw Exception('Lỗi kết nối mạng: $e');
    }
  }
}
