import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_bodybuilding_program/app/app.dart';

/// v1.0.7: the app is locked in portrait, in Flutter and on the activity.
void main() {
  test('Flutter allows portrait up only', () {
    expect(App.orientations, [DeviceOrientation.portraitUp]);
    expect(
      File('lib/main.dart').readAsStringSync(),
      contains('SystemChrome.setPreferredOrientations(App.orientations)'),
    );
  });

  test('the Android activity is locked in portrait', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    final activity = RegExp('<activity[^>]*android:name=".MainActivity"[^>]*>')
        .firstMatch(manifest)!
        .group(0)!;
    expect(activity, contains('android:screenOrientation="portrait"'));
  });
}
