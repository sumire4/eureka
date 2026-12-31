import 'dart:convert';
import '../core/lang.dart';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'ai_settings.dart';

class AiSummaryResult {
  final String highlight;
  final String impact;
  final String status;

  AiSummaryResult({
    required this.highlight,
    required this.impact,
    required this.status,
  });
}

enum KeyCheck { valid, invalid, unreachable }

/// Tüm Gemini istekleri buradan, kullanıcının kendi anahtarıyla geçer.
class GeminiService {
  // Model adı zamanla değişebilir; gerekirse yalnızca burayı güncelle.
  static const _model = 'gemini-3.5-flash-lite';
  static const _base =
      'https://generativelanguage.googleapis.com/v1beta/models/$_model';

  /// Anahtarı kaydetmeden önce kota harcamayan bir istekle dener.
  static Future<KeyCheck> verifyKey(String key) async {
    try {
      final res = await http.get(
        Uri.parse(_base),
        headers: {'x-goog-api-key': key},
      ).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) return KeyCheck.valid;
      return const [400, 401, 403].contains(res.statusCode)
          ? KeyCheck.invalid
          : KeyCheck.unreachable;
    } catch (_) {
      return KeyCheck.unreachable;
    }
  }

  /// JSON yanıtı döner; Gemini kapalıysa veya istek başarısızsa null.
  static Future<Map<String, dynamic>?> generateJson(
    String prompt, {
    double temperature = 0.4,
  }) async {
    final ai = AiSettings.instance;
    if (!ai.active) return null;

    try {
      final res = await http
          .post(
            Uri.parse('$_base:generateContent'),
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': ai.apiKey,
            },
            body: json.encode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt}
                  ]
                }
              ],
              'generationConfig': {
                'temperature': temperature,
                'maxOutputTokens': 1000,
                'responseMimeType': 'application/json',
                'thinkingConfig': {'thinkingLevel': 'minimal'},
              },
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (res.statusCode != 200) {
        debugPrint('Gemini hata: ${res.statusCode}');
        return null;
      }
      final data = json.decode(utf8.decode(res.bodyBytes));
      final text = (data['candidates'][0]['content']['parts'][0]['text'] as String)
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      return json.decode(text) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Gemini hatası: $e');
      return null;
    }
  }

  static Future<AiSummaryResult?> summarizeNews({
    required String title,
    required String description,
  }) async {
    final m = await generateJson('''
Sen uzman bir Formula 1 editörüsün. Aşağıdaki haberi oku ve yalnızca haberde yazanlara dayanarak
her biri tek cümlelik, kısa ve net ${tx('Türkçe', 'İngilizce')} bilgiler üret. Haberde olmayan bilgi UYDURMA.

Yalnızca şu anahtarlara sahip geçerli bir JSON döndür:
{"oneCikan": "en önemli gelişme", "etki": "yarışa, takıma veya şampiyonaya etkisi", "sonDurum": "şu anki durum veya sonraki aşama"}

Haber Başlığı: $title
Haber İçeriği: $description
''', temperature: 0.2);
    if (m == null) return null;
    String s(String k) => m[k]?.toString() ?? '—';
    return AiSummaryResult(
        highlight: s('oneCikan'), impact: s('etki'), status: s('sonDurum'));
  }
}
