import 'dart:async';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/domain/inputs/create_booking_input.dart';
import 'package:smartkabari/domain/models/booking.dart';
import 'package:smartkabari/domain/models/collector_earnings.dart';
import 'package:smartkabari/domain/models/material.dart';
import 'package:smartkabari/domain/models/open_job.dart';
import 'package:smartkabari/domain/models/profile.dart';
import 'package:smartkabari/domain/models/receipt.dart';
import 'package:smartkabari/domain/repositories/catalog_repository.dart';
import 'package:smartkabari/domain/repositories/collector_repository.dart';
import 'package:smartkabari/domain/repositories/customer_booking_repository.dart';
import 'package:smartkabari/domain/repositories/profile_repository.dart';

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
  Stream<Booking> watchBooking(String id) {
    calls.add('watchBooking:$id');
    return (_streams[id] ??= StreamController<Booking>.broadcast()).stream;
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
  Stream<Profile?> watchMyProfile() => _controller.stream;
  @override
  Future<void> signOut() async {
    calls.add('signOut');
    _fail();
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
