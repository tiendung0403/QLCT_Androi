import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  final response = await http.get(Uri.parse('https://open.er-api.com/v6/latest/VND'));
  print(response.statusCode);
  print(response.body);
}
