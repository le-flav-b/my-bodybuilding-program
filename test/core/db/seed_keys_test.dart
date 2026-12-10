import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Seed keys are permanent from seed version 2 on (Notion > Technical >
/// "Seed keys"): the import matches rows by key, so a key that disappears
/// or changes would orphan the user's rows and duplicate the exercise.
///
/// `tools/seed/shipped_keys.json` lists every key that has ever shipped
/// (append-only, written by `tools/seed/build_seed.py`).
void main() {
  const kinds = ['muscles', 'equipment', 'movements', 'exercises'];
  final seed = jsonDecode(
    File('assets/seed/catalogue.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final shipped = jsonDecode(
    File('tools/seed/shipped_keys.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  Set<String> seedKeys(String kind) => {
    for (final entry in seed[kind] as List<dynamic>)
      (entry as Map<String, dynamic>)['key'] as String,
  };

  Set<String> shippedKeys(String kind) => {
    for (final key in shipped[kind] as List<dynamic>) key as String,
  };

  for (final kind in kinds) {
    test('every shipped $kind key is still in the seed', () {
      final missing = shippedKeys(kind).difference(seedKeys(kind));
      expect(
        missing,
        isEmpty,
        reason:
            'Shipped keys are permanent: restore them in '
            'assets/seed/catalogue.json.',
      );
    });

    test('every $kind key of the seed is registered as shipped', () {
      final unregistered = seedKeys(kind).difference(shippedKeys(kind));
      expect(
        unregistered,
        isEmpty,
        reason:
            'Run tools/seed/build_seed.py so new keys are added to '
            'tools/seed/shipped_keys.json.',
      );
    });
  }

  test('the registry is append-only in shape: sorted, no duplicates', () {
    for (final kind in kinds) {
      final list = [
        for (final k in shipped[kind] as List<dynamic>) k as String,
      ];
      expect(list, [...list.toSet()]..sort(), reason: kind);
    }
  });

  test('keys are snake_case and images are named after their key', () {
    final key = RegExp(r'^[a-z][a-z0-9]*(_[a-z0-9]+)*$');
    for (final kind in kinds) {
      for (final k in seedKeys(kind)) {
        expect(key.hasMatch(k), isTrue, reason: '$kind $k');
      }
    }
    for (final entry in seed['exercises'] as List<dynamic>) {
      final e = entry as Map<String, dynamic>;
      final images = e['images'] as Map<String, dynamic>?;
      if (images == null) continue;
      expect(images['start'], '${e['key']}_start.webp');
      if (images['end'] != null) {
        expect(images['end'], '${e['key']}_end.webp');
      }
    }
  });

  test('an exercise key starts with its movement and main equipment', () {
    // True when a key is assigned; a later rename doesn't change the key,
    // so this only holds while no seeded movement or main equipment has
    // been changed. Update the expectation list if one ever is.
    for (final entry in seed['exercises'] as List<dynamic>) {
      final e = entry as Map<String, dynamic>;
      final equipment = (e['equipment'] as List<dynamic>).first as String;
      final prefix = '${e['movement']}_$equipment';
      final k = e['key'] as String;
      expect(k == prefix || k.startsWith('${prefix}_'), isTrue, reason: k);
    }
  });
}
