# CircleUp

Friends directory built with Flutter, Firebase Authentication (anonymous sign-in), and Cloud Firestore.

## Firebase project

The Android app is connected to Firebase project `circleup-atiq-2026` (display name: CircleUp). Android package ID: `com.example.circleup`.

The app signs each installation in anonymously, then stores that user's contacts at `users/{uid}/friends/{friendId}`. Firestore rules allow each signed-in user to access only their own friends. Small, resized profile photos are saved with their friend document in Firestore.

The default Firestore database is in `asia-south1`. Authentication, Firestore and Storage APIs are enabled. The app does not require a separate Storage bucket: new Firebase Storage buckets require a billing account for this project, so photos use compact Firestore data instead.

Firebase configuration is in `lib/firebase_options.dart`. To add another platform, register that platform in the same Firebase project and add its Firebase options there.

## Backups

Open **Settings** from the Friends screen to import a CSV or Excel `.xlsx` backup, or export the current signed-in user's friend list in either format. Imports merge by Friend ID, add new rows without an ID, and skip rows missing name, work organization, phone number, or birthday. Profile photo data is included in the backup.
