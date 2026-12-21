class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.bookingId,
    this.readAt,
  });

  final int id;
  final String kind;
  final String title;
  final String body;
  final String? bookingId;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isRead => readAt != null;

  AppNotification copyWith({DateTime? readAt}) => AppNotification(
        id: id,
        kind: kind,
        title: title,
        body: body,
        bookingId: bookingId,
        createdAt: createdAt,
        readAt: readAt ?? this.readAt,
      );

  factory AppNotification.fromMap(Map<String, dynamic> m) => AppNotification(
        id: (m['id'] as num).toInt(),
        kind: m['kind'] as String,
        title: m['title'] as String,
        body: m['body'] as String,
        bookingId: m['booking_id'] as String?,
        readAt: m['read_at'] == null
            ? null
            : DateTime.parse(m['read_at'] as String),
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}
