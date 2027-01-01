// Native device contact picker (feature: contacts). Stub: template/stubs/contacts.dart.
import 'package:flutter_contacts/flutter_contacts.dart';

const bool contactsAvailable = true;

class PickedContact {
  const PickedContact({required this.name, required this.phone, required this.email});
  final String name;
  final String phone;
  final String email;
}

Future<PickedContact?> pickDeviceContact() async {
  final status = await FlutterContacts.permissions.request(PermissionType.read);
  if (status != PermissionStatus.granted && status != PermissionStatus.limited) {
    throw 'Allow Contacts permission in phone settings.';
  }
  final full = await FlutterContacts.native.showPicker(
    properties: {ContactProperty.name, ContactProperty.phone, ContactProperty.email},
  );
  if (full == null) return null;
  final phone = full.phones.isNotEmpty ? full.phones.first.number : '';
  final email = full.emails.isNotEmpty ? full.emails.first.address : '';
  return PickedContact(name: full.displayName ?? 'Contact', phone: phone, email: email);
}
