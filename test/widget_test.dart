import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passpoint/core/constants/enums.dart';
import 'package:passpoint/core/theme/app_theme.dart';
import 'package:passpoint/core/widgets/widgets.dart';
import 'package:passpoint/features/school/models/school_models.dart';

void main() {
  test('SchoolService manages classes and supports bulk class additions', () {
    final schoolService = SchoolService.instance;
    final initialClasses = schoolService.classes;

    // Default seeded classes for Apex Academy (Primary 1-6, JSS 1-3)
    expect(initialClasses.length, greaterThanOrEqualTo(9));
    expect(initialClasses.any((c) => c.name == 'Primary 1'), isTrue);
    expect(initialClasses.any((c) => c.name == 'JSS 3'), isTrue);

    // Test bulk addition
    final countBefore = schoolService.classes.length;
    schoolService.addClassesBulk(['SSS 1 Test', 'SSS 2 Test'], level: 'Senior Secondary');
    expect(schoolService.classes.length, equals(countBefore + 2));
    expect(schoolService.classes.any((c) => c.name == 'SSS 1 Test'), isTrue);
    expect(schoolService.classes.any((c) => c.name == 'SSS 2 Test'), isTrue);

    // Clean up
    final sss1 = schoolService.classes.firstWhere((c) => c.name == 'SSS 1 Test');
    final sss2 = schoolService.classes.firstWhere((c) => c.name == 'SSS 2 Test');
    schoolService.deleteClass(sss1.id);
    schoolService.deleteClass(sss2.id);
  });


}
