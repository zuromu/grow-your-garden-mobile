import 'package:json_annotation/json_annotation.dart';

part 'plant.g.dart';

/// A plant returned by the Django encyclopedia API.
@JsonSerializable(fieldRename: FieldRename.snake)
class Plant {
  const Plant({
    required this.id,
    required this.name,
    required this.slug,
    this.scientificName = '',
    this.family = '',
    this.category = '',
    this.categoryLabel = 'Plant',
    this.difficulty = '',
    this.sunlight = '',
    this.watering = '',
    this.wateringEvery = '',
    this.cycle = '',
    this.careEstimated = false,
    this.description = '',
    this.descriptionUrl = '',
    this.imageUrl = '',
    this.cardImageUrl = '',
    this.thumbImageUrl = '',
    this.imageCredit = '',
    this.imageCreditUrl = '',
    this.trefleId,
    this.infoSource = '',
  });

  final int id;
  final String name;
  final String slug;
  final String scientificName;
  final String family;
  final String category;
  final String categoryLabel;
  final String difficulty;
  final String sunlight;
  final String watering;
  final String wateringEvery;
  final String cycle;
  final bool careEstimated;
  final String description;
  final String descriptionUrl;
  final String imageUrl;
  final String cardImageUrl;
  final String thumbImageUrl;
  final String imageCredit;
  final String imageCreditUrl;
  final int? trefleId;
  final String infoSource;

  factory Plant.fromJson(Map<String, dynamic> json) => _$PlantFromJson(json);
  Map<String, dynamic> toJson() => _$PlantToJson(this);
}
