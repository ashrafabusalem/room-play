import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/data/moment_repository.dart';

void main() {
  test('publishing sends each selected photo and reads the gallery', () async {
    var uploads = 0;
    final api = ApiClient(httpClient: MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/moments');
      expect(request.headers['content-type'], contains('multipart/form-data'));
      final body = utf8.decode(request.bodyBytes, allowMalformed: true);
      uploads = RegExp('name="images\\[\\]"').allMatches(body).length;
      expect(body, contains('one.png'));
      expect(body, contains('two.png'));
      return http.Response(jsonEncode({
        'post': {
          'id': 1,
          'author': {'id': '123456', 'name': 'Ashraf'},
          'caption': 'Gallery',
          'image_url': 'https://example.com/one.png',
          'image_urls': [
            'https://example.com/one.png',
            'https://example.com/two.png',
          ],
          'created_at': '2026-09-26T10:00:00Z',
          'is_mine': true,
          'liked': false,
          'likes_count': 0,
          'comments_count': 0,
        },
      }), 201);
    }));
    addTearDown(api.close);
    final post = await MomentRepository(api).publish(
      'Gallery', MomentRepository.requestId(),
      photos: const [
        MultipartUpload(bytes: [1, 2], filename: 'one.png'),
        MultipartUpload(bytes: [3, 4], filename: 'two.png'),
      ],
    );
    expect(uploads, 2);
    expect(post.imageUrls, hasLength(2));
  });
}
