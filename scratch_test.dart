import 'package:flutter_contacts/flutter_contacts.dart';

void main() async {
  Contact? contact = await FlutterContacts.openExternalPick();
}
