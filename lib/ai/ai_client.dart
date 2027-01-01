import 'dart:async';
import 'dart:convert';
import 'dart:io';

class AiException implements Exception {
  const AiException(this.code, [this.status]);
  final String code;
  final int? status;
}

/// يرسل POST /chat إلى Cloudflare Worker. لا يحمل التطبيق أي مفتاح.
class AiClient {
  static const baseUrl = 'https://fragrant-bread-519d.abdbari20016.workers.dev';

  Future<String> send({
    required String message,
    required String language,
    required List<Map<String, String>> history,
    required List<Map<String, String>> sources,
  }) async {
    final client = HttpClient();
    try {
      return await () async {
        final request = await client.postUrl(Uri.parse('$baseUrl/chat'));
        request.headers.contentType = ContentType.json;
        request.add(utf8.encode(jsonEncode({
          'message': message,
          'language': language,
          'history': history,
          'sources': sources,
        })));
        final response = await request.close();
        final body = await utf8.decodeStream(response);
        return parseReply(response.statusCode, body);
      }()
          .timeout(const Duration(seconds: 30));
    } finally {
      client.close(force: true);
    }
  }
}

/// يرمي [AiException] إذا لم يكن الرد ناجحاً وفيه نص.
String parseReply(int status, String body) {
  Object? data;
  try {
    data = jsonDecode(body);
  } on FormatException {
    data = null;
  }
  final map = data is Map ? data : const <String, Object?>{};
  final reply = '${map['reply'] ?? ''}'.trim();
  if (status != 200 || map['ok'] != true || reply.isEmpty) {
    throw AiException('${map['error'] ?? 'HTTP_$status'}', status);
  }
  return reply;
}
