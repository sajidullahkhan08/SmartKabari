import 'dart:async';
import 'dart:typed_data';

import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/inputs/create_booking_input.dart';
import 'package:smartkabari/domain/models/admin_models.dart';
import 'package:smartkabari/domain/models/app_notification.dart';
import 'package:smartkabari/domain/models/app_settings.dart';
import 'package:smartkabari/domain/models/booking.dart';
import 'package:smartkabari/domain/models/collector_earnings.dart';
import 'package:smartkabari/domain/models/material.dart';
import 'package:smartkabari/domain/models/open_job.dart';
import 'package:smartkabari/domain/models/profile.dart';
import 'package:smartkabari/domain/models/receipt.dart';
import 'package:smartkabari/domain/models/saved_address.dart';
import 'package:smartkabari/domain/models/support_request.dart';
import 'package:smartkabari/domain/repositories/admin_repository.dart';
import 'package:smartkabari/domain/repositories/auth_repository.dart';
import 'package:smartkabari/domain/repositories/catalog_repository.dart';
import 'package:smartkabari/domain/repositories/collector_repository.dart';
import 'package:smartkabari/domain/repositories/customer_booking_repository.dart';
import 'package:smartkabari/domain/repositories/notification_repository.dart';
import 'package:smartkabari/domain/repositories/profile_repository.dart';
import 'package:smartkabari/domain/repositories/saved_address_repository.dart';
import 'package:smartkabari/domain/repositories/settings_repository.dart';
import 'package:smartkabari/domain/repositories/support_repository.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.userId,
    this.signUpHasSession = true,
    this.email = 'ayesha@example.com',
    this.verifyEmitsSession = true,
  });
  String? userId;
  String email;
  bool signUpHasSession;
  bool verifyEmitsSession;
  AppFailure? failure;
  final calls = <String>[];
  final _changes = StreamController<String?>.broadcast();
  final _recovery = StreamController<void>.broadcast();

  void _fail() {
    if (failure != null) throw failure!;
  }

  void emitUser(String? value) {
    userId = value;
    _changes.add(value);
  }

  void emitPasswordRecovery() => _recovery.add(null);

  @override
  String? get currentUserId => userId;

  @override
  String? get currentEmail => email;

  @override
  Stream<String?> get userIdChanges => _changes.stream;

  @override
  Stream<void> get passwordRecoveryEvents => _recovery.stream;

  @override
  Future<void> signIn({required String email, required String password}) async {
    calls.add('signIn:$email');
    _fail();
    emitUser('user-1');
  }

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required Map<String, dynamic> metadata,
  }) async {
    calls.add('signUp:$email');
    _fail();
    if (signUpHasSession) emitUser('user-1');
    return signUpHasSession;
  }

  @override
  Future<void> verifySignupOtp({
    required String email,
    required String code,
  }) async {
    calls.add('verifySignupOtp:$email:$code');
    _fail();
    if (verifyEmitsSession) emitUser('user-1');
  }

  @override
  Future<void> resendSignupEmail({required String email}) async {
    calls.add('resendSignupEmail:$email');
    _fail();
  }

  @override
  Future<void> requestPasswordReset({required String email}) async {
    calls.add('requestPasswordReset:$email');
    _fail();
  }

  @override
  Future<void> verifyRecoveryOtp({
    required String email,
    required String code,
  }) async {
    calls.add('verifyRecoveryOtp:$email:$code');
    _fail();
    if (verifyEmitsSession) emitUser('user-1');
  }

  @override
  Future<void> updatePassword({required String password}) async {
    calls.add('updatePassword');
    _fail();
  }

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    _fail();
    emitUser(null);
  }
}

class FakeAdminRepository implements AdminRepository {
  FakeAdminRepository({
    this.isAdminValue = false,
    this.collectors = const [],
    this.audit = const [],
  });
  bool isAdminValue;
  List<AdminCollector> collectors;
  List<AdminAuditEntry> audit;
  AppFailure? failure;
  final calls = <String>[];

  void _fail() {
    if (failure != null) throw failure!;
  }

  @override
  Future<bool> isAdmin() async {
    calls.add('isAdmin');
    _fail();
    return isAdminValue;
  }

  @override
  Future<List<AdminCollector>> listCollectors({
    AccountStatus? status,
  }) async {
    calls.add('listCollectors:${status?.name}');
    _fail();
    return [
      for (final collector in collectors)
        if (status == null || collector.accountStatus == status) collector,
    ];
  }

  @override
  Future<void> reviewCollector({
    required String collectorId,
    required AdminReviewAction action,
    required String reason,
  }) async {
    calls.add('reviewCollector:$collectorId:${action.wire}:$reason');
    _fail();
  }

  @override
  Future<List<AdminAuditEntry>> fetchAuditLog({int limit = 50}) async {
    calls.add('fetchAuditLog');
    _fail();
    return audit;
  }
}

class FakeCatalogRepository implements CatalogRepository {
  FakeCatalogRepository({this.materials = const []});
  List<Material> materials;
  AppFailure? failure;
  final calls = <String>[];
  void _fail() {
    if (failure != null) throw failure!;
  }

  @override
  Future<List<Material>> fetchMaterials() async {
    calls.add('fetchMaterials');
    _fail();
    return materials;
  }

  @override
  Future<Material> fetchMaterial(String id) async {
    calls.add('fetchMaterial:$id');
    _fail();
    return materials.firstWhere((e) => e.id == id);
  }
}

class FakeCustomerBookingRepository implements CustomerBookingRepository {
  FakeCustomerBookingRepository(
      {this.bookings = const [], this.receipts = const {}});
  List<Booking> bookings;
  Map<String, Receipt> receipts;
  AppFailure? failure;
  final calls = <String>[];
  final _streams = <String, StreamController<Booking>>{};
  void _fail() {
    if (failure != null) throw failure!;
  }

  void pushBooking(Booking b) {
    bookings = [
      for (final x in bookings)
        if (x.id != b.id) x,
      b
    ];
    _streams[b.id]?.add(b);
  }

  @override
  Future<String> createBooking(CreateBookingInput i) async {
    calls.add('createBooking');
    _fail();
    return 'fake-booking';
  }

  @override
  Future<List<Booking>> fetchMyBookings() async {
    calls.add('fetchMyBookings');
    _fail();
    return bookings;
  }

  @override
  Future<Booking> fetchBooking(String id) async {
    calls.add('fetchBooking:$id');
    _fail();
    return bookings.firstWhere((e) => e.id == id);
  }

  @override
  Stream<Booking> watchBooking(String id) async* {
    calls.add('watchBooking:$id');
    final existing = bookings.where((e) => e.id == id).firstOrNull;
    if (existing != null) yield existing;
    yield* (_streams[id] ??= StreamController<Booking>.broadcast()).stream;
  }

  @override
  Future<void> cancelBooking(String id) async {
    calls.add('cancelBooking:$id');
    _fail();
  }

  @override
  Future<void> confirmBooking(String id) async {
    calls.add('confirmBooking:$id');
    _fail();
  }

  @override
  Future<Receipt> fetchReceipt(String id) async {
    calls.add('fetchReceipt:$id');
    _fail();
    return receipts[id]!;
  }
}

class FakeCollectorRepository implements CollectorRepository {
  FakeCollectorRepository(
      {this.openJobs = const [],
      this.jobs = const [],
      this.earnings = const CollectorEarnings(totalPaisa: 0, entries: [])});
  List<OpenJob> openJobs;
  List<Booking> jobs;
  CollectorEarnings earnings;
  AppFailure? failure;
  final calls = <String>[];
  void _fail() {
    if (failure != null) throw failure!;
  }

  @override
  Future<List<OpenJob>> fetchOpenJobs() async {
    calls.add('fetchOpenJobs');
    _fail();
    return openJobs;
  }

  @override
  Future<OpenJob?> fetchOpenJob(String id) async {
    calls.add('fetchOpenJob:$id');
    _fail();
    return openJobs.where((e) => e.id == id).cast<OpenJob?>().firstOrNull;
  }

  @override
  Future<List<Booking>> fetchMyCollectorJobs() async {
    calls.add('fetchMyCollectorJobs');
    _fail();
    return jobs;
  }

  @override
  Future<void> acceptBooking(String id) async {
    calls.add('acceptBooking:$id');
    _fail();
  }

  @override
  Future<void> startBooking(String id) async {
    calls.add('startBooking:$id');
    _fail();
  }

  @override
  Future<int> submitWeights(String id, Map<String, int> g) async {
    calls.add('submitWeights:$id');
    _fail();
    return 0;
  }

  @override
  Future<CollectorEarnings> fetchMyEarnings() async {
    calls.add('fetchMyEarnings');
    _fail();
    return earnings;
  }
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository(this.profile);
  Profile? profile;
  AppFailure? failure;
  AppFailure? avatarFailure;
  String? avatarUrlValue;
  final calls = <String>[];
  final _controller = StreamController<Profile?>.broadcast();
  void _fail() {
    if (failure != null) throw failure!;
  }

  void pushProfile(Profile? value) {
    profile = value;
    _controller.add(value);
  }

  @override
  Future<Profile> fetchMyProfile() async {
    calls.add('fetchMyProfile');
    _fail();
    return profile!;
  }

  @override
  Future<Profile> updateMyProfile(
      {required String fullName,
      required String phone,
      required String city,
      String? area}) async {
    calls.add('updateMyProfile');
    _fail();
    return profile!;
  }

  @override
  Future<void> uploadAvatar({
    required Uint8List bytes,
    required String contentType,
  }) async {
    calls.add('uploadAvatar');
    if (avatarFailure != null) throw avatarFailure!;
    final current = profile;
    if (current != null) {
      profile = current.copyWith(
        avatarPath: '${current.id}/avatar-1.jpg',
        avatarUpdatedAt: DateTime.now(),
      );
    }
  }

  @override
  Future<void> removeAvatar() async {
    calls.add('removeAvatar');
    if (avatarFailure != null) throw avatarFailure!;
    final current = profile;
    if (current != null) {
      profile = current.copyWith(avatarPath: null, avatarUpdatedAt: null);
    }
  }

  @override
  Future<String?> avatarUrl(String path) async => avatarUrlValue;

  @override
  Stream<Profile?> watchMyProfile() => _controller.stream;
  @override
  Future<void> signOut() async {
    calls.add('signOut');
    _fail();
  }
}

class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository({this.initial = const AppSettings()});
  AppSettings initial;
  AppSettings? saved;
  AppFailure? loadFailure;
  AppFailure? saveFailure;
  final calls = <String>[];

  @override
  Future<AppSettings> load() async {
    calls.add('load');
    if (loadFailure != null) throw loadFailure!;
    return initial;
  }

  @override
  Future<void> save(AppSettings settings) async {
    calls.add('save');
    if (saveFailure != null) throw saveFailure!;
    saved = settings;
  }
}

class FakeNotificationRepository implements NotificationRepository {
  FakeNotificationRepository({List<AppNotification> notifications = const []})
      : _notifications = [...notifications];
  List<AppNotification> _notifications;
  final _controller = StreamController<List<AppNotification>>.broadcast();
  AppFailure? failure;
  AppFailure? markFailure;
  final calls = <String>[];

  List<AppNotification> get notifications => List.unmodifiable(_notifications);

  /// Pushes a new snapshot to live listeners (simulates Realtime).
  void emit(List<AppNotification> next) {
    _notifications = [...next];
    _controller.add(List.of(_notifications));
  }

  @override
  Future<List<AppNotification>> fetchMyNotifications() async {
    calls.add('fetchMyNotifications');
    if (failure != null) throw failure!;
    return List.of(_notifications);
  }

  @override
  Stream<List<AppNotification>> watchMyNotifications() async* {
    calls.add('watchMyNotifications');
    if (failure != null) throw failure!;
    yield List.of(_notifications);
    yield* _controller.stream;
  }

  @override
  Future<void> markRead(int notificationId) async {
    calls.add('markRead:$notificationId');
    if (markFailure != null) throw markFailure!;
    final now = DateTime(2026, 12, 21, 12);
    _notifications = [
      for (final note in _notifications)
        if (note.id == notificationId)
          AppNotification(
            id: note.id,
            kind: note.kind,
            title: note.title,
            body: note.body,
            bookingId: note.bookingId,
            createdAt: note.createdAt,
            readAt: now,
          )
        else
          note,
    ];
    _controller.add(List.of(_notifications));
  }

  @override
  Future<void> markAllRead() async {
    calls.add('markAllRead');
    if (markFailure != null) throw markFailure!;
    final now = DateTime(2026, 12, 21, 12);
    _notifications = [
      for (final note in _notifications)
        AppNotification(
          id: note.id,
          kind: note.kind,
          title: note.title,
          body: note.body,
          bookingId: note.bookingId,
          createdAt: note.createdAt,
          readAt: now,
        ),
    ];
    _controller.add(List.of(_notifications));
  }
}

class FakeSavedAddressRepository implements SavedAddressRepository {
  FakeSavedAddressRepository({List<SavedAddress> addresses = const []})
      : _addresses = [...addresses];
  List<SavedAddress> _addresses;
  AppFailure? failure;
  AppFailure? saveFailure;
  AppFailure? deleteFailure;
  final calls = <String>[];
  int _nextId = 100;

  List<SavedAddress> get addresses => List.unmodifiable(_addresses);

  @override
  Future<List<SavedAddress>> fetchMyAddresses() async {
    calls.add('fetchMyAddresses');
    if (failure != null) throw failure!;
    return List.of(_addresses);
  }

  @override
  Future<String> saveAddress({
    String? id,
    required String label,
    required String addressLine,
    required String area,
    String city = 'Islamabad',
  }) async {
    calls.add('saveAddress:${id ?? 'new'}:$label:$area');
    if (saveFailure != null) throw saveFailure!;
    final addressId = id ?? 'addr-new-${_nextId++}';
    final address = SavedAddress(
      id: addressId,
      label: label,
      addressLine: addressLine,
      area: area,
      city: city,
    );
    final index = _addresses.indexWhere((a) => a.id == addressId);
    if (index >= 0) {
      _addresses = [..._addresses]..[index] = address;
    } else {
      _addresses = [address, ..._addresses];
    }
    return addressId;
  }

  @override
  Future<void> deleteAddress(String id) async {
    calls.add('deleteAddress:$id');
    if (deleteFailure != null) throw deleteFailure!;
    _addresses = [
      for (final address in _addresses)
        if (address.id != id) address,
    ];
  }
}

class FakeSupportRepository implements SupportRepository {
  FakeSupportRepository({
    List<SupportRequest> requests = const [],
    this.onDeletionRequested,
    this.onDeletionCancelled,
  }) : _requests = [...requests];
  List<SupportRequest> _requests;

  /// Test hooks so the fake can mirror the server updating the profile.
  void Function(String reason)? onDeletionRequested;
  void Function()? onDeletionCancelled;
  AppFailure? failure;
  AppFailure? createFailure;
  AppFailure? deletionFailure;
  final calls = <String>[];
  int _nextId = 1;

  List<SupportRequest> get requests => List.unmodifiable(_requests);

  @override
  Future<String> createRequest({
    required String category,
    required String subject,
    required String message,
  }) async {
    calls.add('createRequest:$category:$subject');
    if (createFailure != null) throw createFailure!;
    final id = 'sr-${_nextId++}';
    _requests = [
      SupportRequest(
        id: id,
        category: category,
        subject: subject,
        message: message,
        status: 'open',
        createdAt: DateTime(2026, 12, 21, 10),
      ),
      ..._requests,
    ];
    return id;
  }

  @override
  Future<List<SupportRequest>> fetchMyRequests() async {
    calls.add('fetchMyRequests');
    if (failure != null) throw failure!;
    return List.of(_requests);
  }

  @override
  Future<String> requestAccountDeletion(String reason) async {
    calls.add('requestAccountDeletion:$reason');
    if (deletionFailure != null) throw deletionFailure!;
    onDeletionRequested?.call(reason);
    return 'del-1';
  }

  @override
  Future<void> cancelAccountDeletion() async {
    calls.add('cancelAccountDeletion');
    if (deletionFailure != null) throw deletionFailure!;
    onDeletionCancelled?.call();
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
