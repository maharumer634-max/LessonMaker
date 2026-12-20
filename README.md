# LessonMaker

A SwiftUI iOS app for creating lecture notes, sharing courses with colleagues and reviewing student edits.

## iOS setup

1. Open `frontend/LessonMaker.xcodeproj` in Xcode 15 or later and let Swift Package Manager resolve dependencies.
2. Set the API host in `frontend/LessonMaker/Services/NetworkLayer.swift` and check `ApiConfig.swift` for legacy routes. Use a server reachable from your simulator or device.
3. Select the LessonMaker scheme and an iOS 17.2 or later simulator, then run the app.

Use test accounts for development. The current login API passes credentials in query parameters. Avoid using production credentials or sharing request logs.
