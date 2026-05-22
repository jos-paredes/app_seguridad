class Guard {
  final String? guardiaId;
  final String name;
  final int age;
  final String city;
  final String country;
  final String imageUrl;
  final List<String> interests;
  final double rating;
  final bool isVip;
  final String about;
  final String experience;
  final String phone;
  final int height;
  final List<String> languages;
  final List<String> certifications;
  final int matchPercentage;
  final String distance;

  Guard({
    this.guardiaId,

    required this.name,
    required this.age,
    required this.city,
    required this.country,
    required this.imageUrl,
    required this.interests,
    required this.rating,
    this.isVip = false,
    required this.about,
    required this.experience,
    required this.phone,
    required this.height,
    required this.languages,
    required this.certifications,
    required this.matchPercentage,
    required this.distance,
  });
}