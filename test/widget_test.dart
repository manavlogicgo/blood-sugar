import 'package:flutter_test/flutter_test.dart';
import 'package:blood_sugar_tracker/data/models/target_range_model.dart';
import 'package:blood_sugar_tracker/data/models/blood_sugar_record_model.dart';

void main() {
  test('TargetRangeModel classifies blood sugar values accurately', () {
    final defaults = TargetRangeModel.defaults();
    final range = defaults[SugarCondition.defaultCondition]!;

    expect(range.classify(65), BloodSugarStatus.low);
    expect(range.classify(85), BloodSugarStatus.normal);
    expect(range.classify(110), BloodSugarStatus.preDiabetes);
    expect(range.classify(140), BloodSugarStatus.diabetes);
  });
}
