import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vivapro/core/utils/search_contacts.dart';

void main() {
  final contacts = [
    Contact(id: '1', displayName: 'Ada Obi', phones: [const Phone(number: '+234 803 555 0101')]),
    Contact(id: '2', displayName: 'Ben Adams', phones: [const Phone(number: '(415) 555-0172')]),
    Contact(id: '3', phones: [const Phone(number: '0700 111 2222')]),
    Contact(id: '4', displayName: 'Cy'),
  ];
  List<String?> ids(String query) => searchContacts(contacts, query).map((c) => c.id).toList();

  test('blank query returns everyone', () {
    expect(ids('  '), ['1', '2', '3', '4']);
  });

  test('matches names ignoring case and word order', () {
    expect(ids('ADA'), ['1', '2']);
    expect(ids('obi ada'), ['1']);
    expect(ids('zed'), isEmpty);
  });

  test('matches numbers ignoring formatting and the local leading zero', () {
    expect(ids('4155550172'), ['2']);
    expect(ids('415-555'), ['2']);
    expect(ids('0803 555'), ['1']);
    expect(ids('+234803'), ['1']);
    expect(ids('0700'), ['3']);
  });

  test('digits inside a name query do not match phone numbers', () {
    expect(ids('ben 803'), isEmpty);
  });
}
