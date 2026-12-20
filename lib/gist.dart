import 'dart:convert';
import 'package:http/http.dart' as http;

/// Optional, manual backup/sync through a private GitHub Gist.
/// Nothing here runs unless the user presses "Sync now".
class GistApi {
  static const fileName = 'recall-garden.json';

  static Map<String, String> _h(String token) => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
        'Content-Type': 'application/json',
      };

  static Future<String?> pull(String token, String id) async {
    final r = await http.get(Uri.parse('https://api.github.com/gists/$id'),
        headers: _h(token));
    if (r.statusCode != 200) throw Exception(_err(r));
    final m = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    final files = (m['files'] as Map<String, dynamic>?) ?? {};
    final f = files[fileName] as Map<String, dynamic>?;
    if (f == null) return null;
    if (f['truncated'] == true && f['raw_url'] != null) {
      final raw =
          await http.get(Uri.parse(f['raw_url'] as String), headers: _h(token));
      if (raw.statusCode != 200) throw Exception(_err(raw));
      return utf8.decode(raw.bodyBytes);
    }
    return f['content'] as String?;
  }

  static Future<String> push(String token, String? id, String content) async {
    final body = jsonEncode({
      'description': 'Recall Garden backup',
      'public': false,
      'files': {
        fileName: {'content': content}
      },
    });
    final r = id == null
        ? await http.post(Uri.parse('https://api.github.com/gists'),
            headers: _h(token), body: body)
        : await http.patch(Uri.parse('https://api.github.com/gists/$id'),
            headers: _h(token), body: body);
    if (r.statusCode != 200 && r.statusCode != 201) throw Exception(_err(r));
    return (jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>)['id']
        as String;
  }

  static String _err(http.Response r) {
    try {
      return 'GitHub said ${r.statusCode}: ${(jsonDecode(r.body) as Map)['message']}';
    } catch (_) {
      return 'GitHub said ${r.statusCode}';
    }
  }
}
