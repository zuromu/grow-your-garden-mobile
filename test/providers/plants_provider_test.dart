import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/providers/plants_provider.dart';
import 'package:grow_your_garden_mobile/services/plant_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> plant(String slug, String category, String difficulty) =>
    {'id': slug.hashCode, 'name': slug, 'slug': slug, 'category': category, 'difficulty': difficulty};

void main() {
  late List<Uri> requests;
  late PlantsProvider provider;

  setUp(() async {
    requests = [];
    provider = PlantsProvider(PlantService(client: MockClient((request) async {
      requests.add(request.url);
      return http.Response(jsonEncode([
        plant('basil', 'herbs', 'easy'),
        plant('mint', 'herbs', 'medium'),
        plant('tomato', 'vegetables', 'medium'),
        plant('rose', 'flowers', 'hard'),
      ]), 200, headers: {'content-type': 'application/json'});
    })));
    await provider.load();
  });

  test('the server is asked by search text only', () async {
    provider.apply('herbs', {'easy'});
    await provider.setQuery('ba');
    expect(requests.last.queryParameters, {'q': 'ba'});
  });

  test('category and care levels filter in the app and count as filters', () {
    expect(provider.plants, hasLength(4));
    expect(provider.activeCount, 0);

    provider.apply('herbs', {'easy', 'medium'});
    expect(provider.plants.map((p) => p.slug), ['basil', 'mint']);
    expect(provider.activeCount, 3);

    provider.removeLevel('easy');
    expect(provider.plants.map((p) => p.slug), ['mint']);
  });

  test('matching gives the live count for the sheet without applying it', () {
    expect(provider.matching('all', {'medium'}), hasLength(2));
    expect(provider.plants, hasLength(4));
  });

  test('clearFilters resets category and levels', () {
    provider.apply('flowers', {'hard'});
    provider.clearFilters();
    expect(provider.activeCount, 0);
    expect(provider.plants, hasLength(4));
  });
}
