import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/models/profile.dart';

void main() {
  test('a bare profile falls back to the username and empty fields', () {
    final profile = Profile.fromJson({'username': 'ben'});
    expect(profile.displayName, 'ben');
    expect(profile.bio, '');
    expect(profile.favoritePlant, isNull);
    expect(profile.stats.posts, 0);
    expect(profile.joinedLabel, '');
    expect(profile.isOwner, false);
  });

  test('stats and the favorite plant are read', () {
    final profile = Profile.fromJson({
      'username': 'ben',
      'favorite_plant_detail': {'id': 3, 'name': 'Mint', 'slug': 'mint'},
      'stats': {'garden_posts': 2, 'appreciations': 5, 'achievements': 1},
      'created_at': '2026-11-02T08:00:00Z',
    });
    expect(profile.favoritePlant?.id, 3);
    expect(profile.stats.appreciations, 5);
    expect(profile.joinedLabel, 'Joined November 2026');
  });
}
