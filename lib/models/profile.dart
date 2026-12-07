/// The growing styles the website offers, in the same words the API accepts.
const growingStyles = [
  'Balcony garden',
  'Backyard garden',
  'Rooftop garden',
  'Indoor plants',
  'Community garden',
  'Hydroponics',
];

/// A plant picked as the favorite, like {"id": 3, "name": "Cherry Tomato", "slug": "cherry-tomato"}.
class PlantRef {
  const PlantRef({required this.id, required this.name, required this.slug});

  factory PlantRef.fromJson(Map<String, dynamic> json) => PlantRef(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        slug: json['slug'] as String? ?? '',
      );

  final int id;
  final String name;
  final String slug;
}

/// The numbers under the name. The API has no streak yet, so the app shows
/// posts, badges and appreciations.
class ProfileStats {
  const ProfileStats({this.posts = 0, this.appreciations = 0, this.badges = 0});

  factory ProfileStats.fromJson(Map<String, dynamic>? json) => ProfileStats(
        posts: (json?['garden_posts'] as num?)?.toInt() ?? 0,
        appreciations: (json?['appreciations'] as num?)?.toInt() ?? 0,
        badges: (json?['achievements'] as num?)?.toInt() ?? 0,
      );

  final int posts;
  final int appreciations;
  final int badges;
}

/// A gardener's profile, from GET /api/profile/ and GET /api/profile/<username>/.
class Profile {
  const Profile({
    required this.username,
    required this.displayName,
    this.email,
    this.initials = '',
    this.bio = '',
    this.location = '',
    this.growingStyle = '',
    this.avatarColor = 'green',
    this.profilePicture = '',
    this.coverImage = '',
    this.favoritePlant,
    this.isOwner = false,
    this.stats = const ProfileStats(),
    this.createdAt,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    final plant = json['favorite_plant_detail'];
    return Profile(
      username: json['username'] as String? ?? '',
      displayName: json['display_name'] as String? ?? json['username'] as String? ?? '',
      email: json['email'] as String?,
      initials: json['initials'] as String? ?? '',
      bio: json['bio'] as String? ?? '',
      location: json['location'] as String? ?? '',
      growingStyle: json['growing_style'] as String? ?? '',
      avatarColor: json['avatar_color'] as String? ?? 'green',
      profilePicture: json['profile_picture'] as String? ?? '',
      coverImage: json['cover_image'] as String? ?? '',
      favoritePlant: plant is Map<String, dynamic> ? PlantRef.fromJson(plant) : null,
      isOwner: json['is_owner'] as bool? ?? false,
      stats: ProfileStats.fromJson(json['stats'] as Map<String, dynamic>?),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final String username;
  // The display name, or the username when it is empty (the API already does this).
  final String displayName;
  // Only the owner gets an email.
  final String? email;
  final String initials;
  final String bio;
  final String location;
  final String growingStyle;
  // green, pink, lilac or yellow: the color of the initials avatar.
  final String avatarColor;
  final String profilePicture;
  final String coverImage;
  final PlantRef? favoritePlant;
  final bool isOwner;
  final ProfileStats stats;
  final DateTime? createdAt;

  /// "Joined March 2026", or an empty string when the date is unknown.
  String get joinedLabel {
    final date = createdAt;
    if (date == null) return '';
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return 'Joined ${months[date.month - 1]} ${date.year}';
  }
}
