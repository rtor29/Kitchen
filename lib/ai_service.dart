import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class AIService {
  static const String _apiKey = 'YOUR_GROQ_API_KEY_HERE';
  static const String _apiUrl =
      'https://api.groq.com/openai/v1/chat/completions';

  static const String _visionModel =
      'meta-llama/llama-4-scout-17b-16e-instruct';
  static const String _chatModel = 'llama-3.3-70b-versatile';

  Future<String> detectIngredients(String imagePath) async {
    final bytes = await File(imagePath).readAsBytes();
    final base64Image = base64Encode(bytes);

    final response = await http.post(
      Uri.parse(_apiUrl),
      headers: {
        'Authorization': 'Bearer $_apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': _visionModel,
        'messages': [
          {
            'role': 'user',
            'content': [
              {
                'type': 'text',
                'text':
                    'أنت خبير في المطبخ العراقي. انظر إلى هذه الصورة وحدد جميع المكونات الغذائية والبهارات العراقية المرئية. اكتبها كقائمة باللغة العربية مع رموز تعبيرية.',
              },
              {
                'type': 'image_url',
                'image_url': {'url': 'data:image/jpeg;base64,$base64Image'},
              },
            ],
          },
        ],
        'temperature': 0.5,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return data['choices'][0]['message']['content'];
    } else {
      throw Exception('Failed to detect ingredients: ${response.body}');
    }
  }

  Future<String> getIraqiRecipe(String ingredients, bool isDiet) async {
    final mode = isDiet ? 'دايت وصحية مع حساب السعرات' : 'عراقية تقليدية أصيلة';

    final response = await http.post(
      Uri.parse(_apiUrl),
      headers: {
        'Authorization': 'Bearer $_apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': _chatModel,
        'messages': [
          {
            'role': 'system',
            'content':
                'أنت طاه عراقي محترف. قدم وصفات عراقية أصيلة باللغة العربية.',
          },
          {
            'role': 'user',
            'content':
                'بناءً على هذه المكونات: $ingredients، اقترح أكلة $mode. اذكر اسم الوصفة، المكونات، الطريقة، والسعرات الحرارية إذا كان الوضع دايت.',
          },
        ],
        'temperature': 0.7,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return data['choices'][0]['message']['content'];
    } else {
      throw Exception('Failed to get recipe: ${response.body}');
    }
  }
}
