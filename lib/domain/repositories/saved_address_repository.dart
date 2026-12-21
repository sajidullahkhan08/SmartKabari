import '../models/saved_address.dart';

abstract interface class SavedAddressRepository {
  Future<List<SavedAddress>> fetchMyAddresses();
  Future<String> saveAddress({
    String? id,
    required String label,
    required String addressLine,
    required String area,
    String city = 'Islamabad',
  });
  Future<void> deleteAddress(String id);
}
