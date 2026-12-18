enum Audience { all, players }

class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.author,
    required this.createdAt,
    this.audience = Audience.all,
    this.authorId,
  });

  final String id;
  final String title;
  final String body;
  final String author;
  final DateTime createdAt;
  final Audience audience;
  final String? authorId;
}
