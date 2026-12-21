import '../models/support_request.dart';

abstract interface class SupportRepository {
  Future<String> createRequest({
    required String category,
    required String subject,
    required String message,
  });
  Future<List<SupportRequest>> fetchMyRequests();
  Future<String> requestAccountDeletion(String reason);
  Future<void> cancelAccountDeletion();
}
