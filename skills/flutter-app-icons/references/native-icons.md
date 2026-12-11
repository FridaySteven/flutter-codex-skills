# Native launcher and notification assets

## Android launcher

- Follow the resolved `android:icon` and, when present, `android:roundIcon` from the merged manifest. Launcher resources belong in `mipmap`. For legacy launcher and notification raster icons, standard canvases of 48 dp and 24 dp yield these sizes in pixels.

  | Density | Launcher PNG | Notification small-icon PNG |
  | --- | ---: | ---: |
  | mdpi | 48 × 48 | 24 × 24 |
  | hdpi | 72 × 72 | 36 × 36 |
  | xhdpi | 96 × 96 | 48 × 48 |
  | xxhdpi | 144 × 144 | 72 × 72 |
  | xxxhdpi | 192 × 192 | 96 × 96 |

- For API 26 and newer, use adaptive icon XML in `mipmap-anydpi-v26` with independent foreground and background layers on 108 × 108 dp canvases. Use a transparent foreground and a full-bleed background. Keep essential details within a centered circle 66 dp in diameter and preview different masks. Preserve the fallback `mipmap-<density>` entries needed by supported older devices.
- If providing an Android 13+ themed launcher icon, use a `monochrome` layer with adaptive-icon geometry. Use the same brand motif as the notification glyph if it works for both, and export it separately for each canvas.

[Android adaptive icon design](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive) · [Android Studio Image Asset Studio](https://developer.android.com/studio/write/create-app-icons)

## Android notification small icon

- Use a stable lowercase drawable name such as `ic_stat_app`. Prepare a simplified solid white silhouette with transparent background and interior holes. Partial alpha at smooth edges is fine. Check the mask before exporting. An opaque grayscale version of the launcher tile still has a solid alpha channel and can render as a square.
- Use Image Asset Studio's **Notification Icons** mode with the prepared mask, or export the PNG sizes above into `drawable-<density>`. The 24 dp canvas includes transparent padding around the mark. A compatible vector drawable is also an option when it works on the supported Android versions and with the project's notification provider and plugin. Check either representation against the oldest supported version.
- For FCM-displayed notifications, set the fallback inside `<application>` in the applicable Android manifest. An explicit payload icon overrides this fallback. Match its resource name to the drawable that actually ships for that variant. Preserve resource names used by deployed senders unless their payloads are updated as part of the same change.

  ```xml
  <meta-data
      android:name="com.google.firebase.messaging.default_notification_icon"
      android:resource="@drawable/ic_stat_app" />
  ```

- For notifications the app posts, set the actual local or native small icon. With `flutter_local_notifications`, check both the Android initialization default and per-notification Android details. With native Android, follow `setSmallIcon`. An app that displays foreground or data-only FCM messages through its own notification service needs the local icon configuration as well.
- Resources referenced by name may need a targeted `tools:keep` rule when release resource shrinking is enabled. Follow the existing keep-file convention and inspect the packaged release asset. A color `largeIcon` or a rich notification image can be added separately if the project uses one.

[Android notification API](https://developer.android.com/develop/ui/compose/notifications/create-notification) · [Firebase Android notification defaults](https://firebase.google.com/docs/cloud-messaging/android/receive-messages) · [Flutter local notifications](https://pub.dev/packages/flutter_local_notifications) · [Android resource keep rules](https://developer.android.com/topic/performance/app-optimization/customize-which-resources-to-keep)

## iOS app icon and notification identity

- Find the active target's app icon source. In a typical Flutter project this is `ios/Runner/Assets.xcassets/AppIcon.appiconset`. Check `ASSETCATALOG_COMPILER_APPICON_NAME` for flavor- or build-specific sets.
- For a modern single-size asset catalog, supply a 1024 × 1024 square, full-bleed RGB PNG without an alpha channel for the default appearance. Keep corners unmasked and let iOS round them. For an existing multi-size catalog, generate every required slot using its point size and scale in `Contents.json`, including any notification, Settings, and marketing entries. For an existing Icon Composer setup, update its active `.icon` source and verify the result with the project's Xcode. Follow Apple's appearance-specific guidance for explicit dark, clear, or tinted variants.
- iOS supplies the app identity shown in system notifications from its app icon. A rich notification attachment is a separate content image when the app needs one.

[Apple app icon design](https://developer.apple.com/design/human-interface-guidelines/app-icons/) · [Xcode app icon asset catalogs](https://developer.apple.com/documentation/xcode/configuring-your-app-icon) · [Icon Composer](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer) · [App icon in system notifications](https://developer.apple.com/help/app-store-connect/manage-app-information/add-an-app-icon/)
