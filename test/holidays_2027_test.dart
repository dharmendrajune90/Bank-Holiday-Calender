import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('2027 holiday data stays city-scoped and date-valid', () async {
    final source = await rootBundle.loadString('assets/holidays_2027.json');
    final data = jsonDecode(source) as Map<String, dynamic>;
    final cities = (data['cities'] as List).cast<Map<String, dynamic>>();
    final holidays = (data['holidays'] as List).cast<Map<String, dynamic>>();
    final cityNames = cities.map((city) => city['name'] as String).toSet();

    expect(data['year'], 2027);
    expect(cities.where((city) => city['status'] == 'listed').length, 30);
    expect(cities.where((city) => city['status'] == 'awaiting').length, 4);
    expect(holidays, hasLength(97));

    for (final holiday in holidays) {
      final date = DateTime.parse(holiday['date'] as String);
      final applicableCities = (holiday['cities'] as List).cast<String>();
      expect(date.year, 2027, reason: holiday['name'] as String);
      expect(applicableCities, isNotEmpty, reason: holiday['name'] as String);
      expect(applicableCities.toSet().difference(cityNames), isEmpty,
          reason: holiday['name'] as String);
    }
  });
}

