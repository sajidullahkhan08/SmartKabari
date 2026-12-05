import '../../domain/models/booking.dart';
import '../../domain/models/material.dart';
import '../../domain/models/open_job.dart';
import '../../domain/models/profile.dart';
import '../../domain/models/receipt.dart';

Map<String, dynamic> asMap(dynamic value) =>
    Map<String, dynamic>.from(value as Map);
List<Map<String, dynamic>> asMaps(dynamic value) =>
    (value as List).map(asMap).toList();
Material materialFromRow(dynamic row) => Material.fromMap(asMap(row));
Profile profileFromRow(dynamic row) => Profile.fromMap(asMap(row));
Booking bookingFromRow(dynamic row) => Booking.fromMap(asMap(row));
OpenJob openJobFromRow(dynamic row) => OpenJob.fromMap(asMap(row));
Receipt receiptFromRow(dynamic row) => Receipt.fromMap(asMap(row));
