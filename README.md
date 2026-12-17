# Flutter Codex Skills

Reusable Codex skills for Flutter project setup, architecture, screen implementation, release builds, and testing.

## Skills

| Skill | Use it to |
| --- | --- |
| [`flutter-setup-new-project`](skills/flutter-setup-new-project/SKILL.md) | Create a new Flutter app from the base with CodeGraph, a removable demo, and a project-specific theme. |
| [`flutter-setup-declarative-routing`](skills/flutter-setup-declarative-routing/SKILL.md) | Set up AutoRoute for typed routes, nested tabs, guards, deep links and Back navigation. |
| [`flutter-setup-api-networking`](skills/flutter-setup-api-networking/SKILL.md) | Build typed Retrofit endpoints on Dio with Freezed, `json_serializable` and secure session handling. |
| [`flutter-bloc-clean-architecture`](skills/flutter-bloc-clean-architecture/SKILL.md) | Organize features and state with BLoC and Clean Architecture. |
| [`flutter-implement-ui`](skills/flutter-implement-ui/SKILL.md) | Build screens and reusable widgets from designs or briefs. |
| [`flutter-app-icons`](skills/flutter-app-icons/SKILL.md) | Set up launcher icons and Android notification icons from a logo. |
| [`flutter-build-scripts`](skills/flutter-build-scripts/SKILL.md) | Set up staging and production release builds for iOS and Android. |
| [`flutter-app-logging`](skills/flutter-app-logging/SKILL.md) | Add config-gated debug logs for HTTP, notifications, and internet connectivity. |
| [`flutter-iphone-duo-dock`](skills/flutter-iphone-duo-dock/SKILL.md) | Diagnose misplaced Back and Close controls in iPhone Duo layouts. |
| [`flutter-build-responsive-layout`](skills/flutter-build-responsive-layout/SKILL.md) | Adapt Flutter layouts to different screen sizes. |
| [`flutter-fix-layout-issues`](skills/flutter-fix-layout-issues/SKILL.md) | Diagnose overflows and unbounded constraints. |
| [`flutter-add-widget-test`](skills/flutter-add-widget-test/SKILL.md) | Test Flutter widget rendering and interactions. |
| [`flutter-add-integration-test`](skills/flutter-add-integration-test/SKILL.md) | Test complete Flutter app flows. |
| [`dart-add-unit-test`](skills/dart-add-unit-test/SKILL.md) | Test Dart logic with package:test. |

## Install in Codex

Clone the collection next to your Flutter project. From the Flutter project root, copy the skill folders you want into `.agents/skills/`. Keep each folder intact so its references, templates, and other supporting files are available.

```sh
git clone https://github.com/FridaySteven/flutter-codex-skills.git ../flutter-codex-skills
mkdir -p .agents/skills
cp -R ../flutter-codex-skills/skills/flutter-implement-ui .agents/skills/
```

Keep this collection as the source for shared skills. Where a project needs a portable copy, sync the whole skill folder including references, assets and notices. Review local differences before replacing files. Prefer the project's copy when both are installed. Avoid a second installation for the same scope. To check a copied skill from this collection’s root, compare the two folders before syncing.

```sh
diff -ru -x .DS_Store skills/flutter-setup-api-networking /path/to/installed/skills/flutter-setup-api-networking
```

Use `~/.agents/skills/` for skills you want in all projects. Start a new Codex session and ask it to use the skill by name, for example `Use $flutter-implement-ui to build the attached design.` [Codex skill installation paths](https://developers.openai.com/api/reference/cli#use-the-cli-from-a-coding-agent)

Use the Flutter and Dart SDK versions required by your project. Interactive layout debugging and integration testing can use the Dart and Flutter MCP server with a running app and an available device or simulator. The Figma design-to-code workflow uses the Figma plugin when available.

## Reuse

You may copy and use the original Flutter skill folders in your own projects. The AutoRoute, responsive layout, layout debugging, widget test, integration test, and Dart unit test skills include upstream Flutter and Dart notices. [Third-party notices](THIRD_PARTY_NOTICES.md)
