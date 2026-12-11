# Other logo placements

## Native splash or launch screen

- Use the project's existing splash generator or native launch resources. On Android 12+, the launch icon defaults to the launcher icon unless the splash theme overrides it. If providing custom splash art, compose for the Android splash mask, inspect the older Android launch theme and night resources, and check the window background through the first Flutter frame. [Android splash screen](https://developer.android.com/develop/ui/views/launch/splash-screen)
- On iOS, inspect the target's launch screen configuration and its referenced assets. If it uses a storyboard, use a static image set scoped to the intended target or flavor. Check contrast and background continuity through the app's first screen. [Xcode launch screen](https://developer.apple.com/documentation/xcode/specifying-your-apps-launch-screen)

## Store and in-app assets

- Export a separate Google Play listing icon when needed. Use a 512 × 512 sRGB 32-bit PNG up to 1024 KB, without baked corner rounding or an outer drop shadow. For iOS, supply the marketing icon through the selected Xcode app icon source. [Google Play icon specifications](https://developer.android.com/distribute/google-play/resources/icon-design-specifications) · [App Store Connect app icon](https://developer.apple.com/help/app-store-connect/manage-app-information/add-an-app-icon/)
- For Flutter UI surfaces, find the widgets and existing brand asset declarations. Use a transparent mark or wordmark at the dimensions each layout needs. Match the app's supported vector format or use Flutter's resolution-aware raster asset layout. Keep generated store files outside the Flutter runtime asset bundle unless used by the UI. [Flutter assets and images](https://docs.flutter.dev/ui/assets/assets-and-images)
