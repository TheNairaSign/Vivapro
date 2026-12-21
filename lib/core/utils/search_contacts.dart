import 'package:flutter_contacts/flutter_contacts.dart';

final _nonDigits = RegExp(r'\D');
final _phoneQuery = RegExp(r'^[\d\s()+.\-]+$');
final _whitespace = RegExp(r'\s+');

/// Contacts whose name contains every word of [query] (any order, ignoring
/// case), or, when [query] looks like a phone number, whose number contains its
/// digits regardless of spacing and punctuation. A blank query returns all.
List<Contact> searchContacts(List<Contact> contacts, String query) {
  final trimmed = query.trim().toLowerCase();
  if (trimmed.isEmpty) return contacts;

  final words = trimmed.split(_whitespace);
  final digits = _phoneQuery.hasMatch(trimmed) ? trimmed.replaceAll(_nonDigits, '') : '';
  // "0803…" and "+234 803…" are the same line: also try without the leading 0.
  final localDigits = digits.length > 3 && digits.startsWith('0') ? digits.substring(1) : digits;

  return contacts.where((contact) {
    final name = (contact.displayName ?? '').toLowerCase();
    if (words.every(name.contains)) return true;
    if (digits.isEmpty) return false;
    return contact.phones.any(
      (phone) => phone.number.replaceAll(_nonDigits, '').contains(localDigits),
    );
  }).toList();
}
