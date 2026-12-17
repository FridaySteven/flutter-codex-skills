---
name: flutter-build-responsive-layout
description: Adapt Flutter layouts across window sizes, safe areas, foldable postures and text scales while preserving the approved design and existing interactions.
metadata:
  model: models/gemini-3.1-pro-preview
  last_modified: Tue, 21 Apr 2026 20:17:40 GMT
---
# Responsive Flutter layouts

Start with the approved design, neighboring screens, shared sizing helpers and relevant tests. Identify which container owns each inset and which regions must line up. Resolve design units once. Keep measured constraints, safe areas and keyboard geometry in their existing units.

## Choose the layout

Use local constraints for a component and window metrics for the app shell. Apply the project's breakpoints and device-specific hinge, dock or orientation policies. A wide window alone does not justify changing navigation, turning rows into a grid or capping a form's width.

- For full-width designs, fill the usable width with the intended margins. Preserve single-column order and shared header/body edges. Avoid applying the same safe inset twice.
- Use a grid, sidebar or readable-width limit only where the design or existing component calls for it. Keep shared scrolling, refresh, selection and keyboard behavior. Prefer lazy builders for long collections.
- Let text wrap or flex where necessary. Preserve tap targets, visible content, focus order and existing horizontal gestures. Check loading, populated, empty and error layouts when affected.

## Verify

Exercise the affected screen at relevant compact and expanded sizes. Resize or rotate the same route and check state, margins, scroll positions, keyboard clearance, clipping and interactions. Test both sides of any breakpoint. Report which sizes and states were actually checked.

Use the project’s dimensions and components. The layouts below illustrate optional variants for designs that specify two panes or a width limit.

## Examples

### Adaptive Layout using LayoutBuilder
Demonstrates switching between a mobile and desktop layout based on available width.

```dart
import 'package:flutter/material.dart';

const double largeScreenMinWidth = 600.0;

class AdaptiveLayout extends StatelessWidget {
  const AdaptiveLayout({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > largeScreenMinWidth) {
          return _buildLargeScreenLayout();
        } else {
          return _buildSmallScreenLayout();
        }
      },
    );
  }

  Widget _buildLargeScreenLayout() {
    return Row(
      children: [
        const SizedBox(width: 250, child: Placeholder(color: Colors.blue)),
        const VerticalDivider(width: 1),
        Expanded(child: const Placeholder(color: Colors.green)),
      ],
    );
  }

  Widget _buildSmallScreenLayout() {
    return const Placeholder(color: Colors.green);
  }
}
```

### Constraining Width on Large Screens
Demonstrates preventing a widget from consuming all horizontal space.

```dart
import 'package:flutter/material.dart';

class ConstrainedContent extends StatelessWidget {
  const ConstrainedContent({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 800.0, // Maximum width for readability
          ),
          child: ListView.builder(
            itemCount: 50,
            itemBuilder: (context, index) {
              return ListTile(
                title: Text('Item $index'),
              );
            },
          ),
        ),
      ),
    );
  }
}
```
