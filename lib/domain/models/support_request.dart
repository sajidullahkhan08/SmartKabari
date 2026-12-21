class SupportRequest {
  const SupportRequest({
    required this.id,
    required this.category,
    required this.subject,
    required this.message,
    required this.status,
    required this.createdAt,
    this.adminNote,
  });

  final String id;
  final String category;
  final String subject;
  final String message;
  final String status;
  final String? adminNote;
  final DateTime createdAt;

  factory SupportRequest.fromMap(Map<String, dynamic> m) => SupportRequest(
        id: m['id'] as String,
        category: m['category'] as String,
        subject: m['subject'] as String,
        message: m['message'] as String,
        status: m['status'] as String,
        adminNote: m['admin_note'] as String?,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}
