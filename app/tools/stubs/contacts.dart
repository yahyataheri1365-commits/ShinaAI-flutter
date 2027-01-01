// Stub used when the app has no Contact picker. Real code: lib/features/contacts.dart.
const bool contactsAvailable = false;

class PickedContact {
  const PickedContact({required this.name, required this.phone, required this.email});
  final String name;
  final String phone;
  final String email;
}

Future<PickedContact?> pickDeviceContact() async => null;
