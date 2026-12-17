---
name: flutter-add-integration-test
description: Add or maintain Flutter integration_test flows and verify them on a selected target. Supports existing driver harnesses and optional interactive inspection.
metadata:
  model: models/gemini-3.1-pro-preview
  last_modified: Tue, 21 Apr 2026 18:29:20 GMT
---
# Flutter integration tests

Start from a user-visible outcome. Identify the real entry point, selected flavor, fixture dependencies, supported targets and existing test harness. Use isolated data and the project's SDK launcher.

## Write the test

Use Flutter's `integration_test` and `flutter_test` SDK dev dependencies when needed. Put device flows in `integration_test/*_test.dart` and initialize `IntegrationTestWidgetsFlutterBinding.ensureInitialized()`. Reuse app startup or the existing test bootstrap so dependencies, routing and localization match the behavior under test.

Navigate as the user would. Prefer stable existing finders and add keys only where needed. Assert the initial state, interact and verify the visible outcome and relevant side effects. Use bounded pumps for timers or ongoing animations. Optional MCP inspection can help locate a widget when supported. Keep test hooks out of the production entry point.

## Run and verify

On a supported mobile target use `fvm flutter test integration_test/app_test.dart -d <device>` with the project's actual test file, flavor and defines. Use the project launcher without FVM if appropriate. Reproduce the regression before the fix where possible and check the flow afterward. Distinguish tests authored from device runs completed.

Use `flutter drive` and a host script only for workflows that need them, such as supported web or profiling setups. Keep any required legacy Flutter Driver extension in a dedicated test entry point. External test services and uploads require authorization for that target.

## Examples

### Standard Integration Test (`integration_test/app_test.dart`)

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:my_app/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('End-to-end test', () {
    testWidgets('tap on the floating action button, verify counter', (tester) async {
      // Load app widget.
      await tester.pumpWidget(const MyApp());

      // Verify the counter starts at 0.
      expect(find.text('0'), findsOneWidget);

      // Find the floating action button to tap on.
      final fab = find.byKey(const ValueKey('increment'));

      // Emulate a tap on the floating action button.
      await tester.tap(fab);

      // Trigger a frame and wait for animations.
      await tester.pumpAndSettle();

      // Verify the counter increments by 1.
      expect(find.text('1'), findsOneWidget);
    });
  });
}
```

### Optional Host Driver Script (`test_driver/integration_test.dart`)

```dart
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver();
```

### Optional Performance Profiling Driver Script (`test_driver/perf_driver.dart`)

Use this driver script if you wrap your test actions in `binding.traceAction()` to capture performance metrics.

```dart
import 'package:flutter_driver/flutter_driver.dart' as driver;
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() {
  return integrationDriver(
    responseDataCallback: (data) async {
      if (data != null) {
        final timeline = driver.Timeline.fromJson(
          data['scrolling_timeline'] as Map<String, dynamic>,
        );

        final summary = driver.TimelineSummary.summarize(timeline);

        await summary.writeTimelineToFile(
          'scrolling_timeline',
          pretty: true,
          includeSummary: true,
        );
      }
    },
  );
}
```
