import 'package:blood_sugar_tracker/services/firebase_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('analytics never receives blood sugar data', () {
    expect(
      FirebaseService.analyticsParams({
        'value': 140.0,
        'status': 'diabetes',
        'condition': 'fasting',
        'unit': 'mg/dL',
      }),
      {'unit': 'mg/dL'},
    );
    expect(FirebaseService.analyticsParams({'id': '1', 'status': 'low'}), null);
  });

  test('analytics params are strings or numbers', () {
    expect(
      FirebaseService.analyticsParams({'enabled': true, 'count': 3, 'x': null}),
      {'enabled': 'true', 'count': 3},
    );
  });

  test('trace still runs the action when Firebase is not started', () async {
    expect(await FirebaseService.trace('t', () async => 7), 7);
  });
}
