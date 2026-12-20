# LessonMaker

A SwiftUI iOS app for creating lecture notes, sharing courses with colleagues and reviewing student edits.

## iOS setup

1. Open `frontend/LessonMaker.xcodeproj` in Xcode 15 or later and let Swift Package Manager resolve dependencies.
2. Set the API host in `frontend/LessonMaker/Services/NetworkLayer.swift` and check `ApiConfig.swift` for legacy routes. Use a server reachable from your simulator or device.
3. Select the LessonMaker scheme and an iOS 17.2 or later simulator, then run the app.

Use test accounts for development. The current login API passes credentials in query parameters. Avoid using production credentials or sharing request logs.

## Backend setup

1. On Windows, open `backend/LessonMakerApi.slnx` with a compatible Visual Studio installation and the .NET Framework 4.7.2 targeting pack. Restore NuGet packages.
2. Use a SQL Server database matching the database-first model in `Models/LessonMakerMode1.edmx`. The repository excludes database records, backups and uploaded lesson images.
3. The sample `LessonMakerEntities` connection in Web.config uses local SQL Express and Windows authentication. Configure your database locally and keep credentials out of source control.
4. Run the API under IIS or IIS Express. Allow the app pool to write to the LessonImages directory. Match the API base URL in the iOS client to your deployment.
