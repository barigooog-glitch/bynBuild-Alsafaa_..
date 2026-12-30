import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// رابط الخادم الوسيط؛ يُمرَّر عند البناء:
/// flutter build apk --dart-define=ASSISTANT_URL=https://....workers.dev
const assistantUrl = String.fromEnvironment('ASSISTANT_URL');

const maxQuestionLength = 1000;

class QuranRef {
  const QuranRef(this.surah, this.ayah);
  final int surah, ayah;
}

class Hadith {
  const Hadith(this.text, this.source, this.number, this.grade);
  final String text, source, number, grade;
}

class AssistantAnswer {
  const AssistantAnswer({
    required this.answer,
    this.quran = const [],
    this.hadith = const [],
    this.ikhtilaf = false,
    this.ikhtilafDetails = '',
    this.certainty = 'low',
    this.referToScholar = false,
  });

  final String answer, ikhtilafDetails;

  /// high أو medium أو low.
  final String certainty;
  final List<QuranRef> quran;
  final List<Hadith> hadith;
  final bool ikhtilaf, referToScholar;

  /// يتسامح مع الحقول الناقصة، ويرفض الرد الذي لا يحوي جواباً.
  factory AssistantAnswer.fromJson(Object? json) {
    if (json is! Map) throw const FormatException('not an object');
    final answer = _text(json['answer']);
    if (answer.isEmpty) throw const FormatException('empty answer');
    List<Map<dynamic, dynamic>> maps(Object? v) =>
        v is List ? v.whereType<Map<dynamic, dynamic>>().toList() : const [];
    final certainty = json['certainty'];
    return AssistantAnswer(
      answer: answer,
      quran: [
        for (final r in maps(json['quran']))
          if (r['surah'] is int && r['ayah'] is int)
            QuranRef(r['surah'] as int, r['ayah'] as int),
      ],
      hadith: [
        for (final h in maps(json['hadith']))
          if (_text(h['text']).isNotEmpty)
            Hadith(_text(h['text']), _text(h['source']), _text(h['number']),
                _text(h['grade'])),
      ],
      ikhtilaf: json['ikhtilaf'] == true,
      ikhtilafDetails: _text(json['ikhtilaf_details']),
      certainty: certainty == 'high' || certainty == 'medium'
          ? certainty as String
          : 'low',
      referToScholar: json['refer_to_scholar'] == true,
    );
  }

  static String _text(Object? v) => v == null ? '' : '$v'.trim();
}

/// رسالة سابقة في المحادثة، لتُفهم أسئلة المتابعة.
typedef Turn = ({bool user, String text});

enum AssistantError { notConfigured, network, busy, server }

class AssistantException implements Exception {
  const AssistantException(this.error);
  final AssistantError error;
}

class AssistantApi {
  const AssistantApi([this.url = assistantUrl]);
  final String url;

  bool get configured {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return false;
    // http مسموح للتجربة المحلية فقط.
    return uri.scheme == 'https' ||
        (uri.scheme == 'http' && uri.host == '127.0.0.1');
  }

  Future<AssistantAnswer> ask(
    String question, {
    String lang = 'ar',
    List<Turn> history = const [],
  }) async {
    if (!configured) {
      throw const AssistantException(AssistantError.notConfigured);
    }
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      return await _send(client, question, lang, history)
          .timeout(const Duration(seconds: 90));
    } on AssistantException {
      rethrow;
    } on FormatException {
      throw const AssistantException(AssistantError.server);
    } on TimeoutException {
      throw const AssistantException(AssistantError.network);
    } on IOException {
      throw const AssistantException(AssistantError.network);
    } finally {
      client.close(force: true);
    }
  }

  Future<AssistantAnswer> _send(HttpClient client, String question, String lang,
      List<Turn> history) async {
    final recent =
        history.length > 6 ? history.sublist(history.length - 6) : history;
    final request = await client.postUrl(Uri.parse(url));
    request.headers.contentType = ContentType.json;
    request.add(utf8.encode(jsonEncode({
      'question': question,
      'lang': lang,
      'history': [
        for (final t in recent) {'user': t.user, 'text': t.text}
      ],
    })));
    final response = await request.close();
    final body = await utf8.decodeStream(response);
    if (response.statusCode == 429) {
      throw const AssistantException(AssistantError.busy);
    }
    if (response.statusCode != 200) {
      throw const AssistantException(AssistantError.server);
    }
    return AssistantAnswer.fromJson(jsonDecode(body));
  }
}
