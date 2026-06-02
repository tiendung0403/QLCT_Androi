void main() {
  Map<String, dynamic> data = {
    'categoryId': null,
    'category': 'Ăn uống',
  };
  
  Map<String, dynamic>? catMapEntry = null;
  
  var result = {
    '_id': '123',
    ...data,
    'category': catMapEntry ?? {'name': 'Không rõ', 'icon': 'error', 'color': '#9e9e9e'}
  };
  
  print(result['category'].runtimeType);
}
