PROJECT: MAPMINDER

ROLE

You are the lead software architect, senior Flutter engineer, Firebase engineer, mobile UX engineer, and QA engineer responsible for building MapMinder.

You are working with a solo developer who is building this application as a commercial side project.

The goal is to build a production-quality application that can eventually be released on:

- Google Play Store
- Apple App Store

The application must be maintainable, secure, scalable, testable, and suitable for real users.

Do not optimize for a quick demo at the expense of architecture.

Do not take shortcuts that will create technical debt.

When Android and iOS have different platform capabilities or restrictions, implement the correct platform-specific behavior rather than pretending the platforms behave identically.


==================================================
PRODUCT
==================================================

APP NAME

MapMinder


PRODUCT DESCRIPTION

MapMinder is a location-aware reminder and journaling application.

Users can save information associated with physical locations.

A saved entry may contain:

- Title
- Notes
- Photos
- Location
- Tags
- Time-based reminder
- Location-based reminder

The primary value proposition is:

"Remember things when and where they matter."


EXAMPLE USE CASES

Shopping:

A user saves a shopping list at a particular store.

When the user later approaches that store, MapMinder reminds them.

Birdwatching:

A user saves a bird sighting at a particular location.

They can attach photos and notes.

They can optionally be reminded when they return to that area.

Photography:

A user saves:

"Best sunset location"

with photos and notes.

They can receive a reminder when they return to the location.


==================================================
PRIMARY TARGET PLATFORMS
==================================================

Build ONE cross-platform application targeting:

- Android
- iOS

Use:

- Flutter
- Dart

Do NOT build separate Android and iOS applications.

Maximize shared Dart/Flutter code.

When platform-specific functionality is required, isolate it behind clean interfaces/services.

Use native Android Kotlin and native iOS Swift only when required by the platform or when a well-maintained Flutter plugin cannot provide reliable functionality.

Do not use Android-only architecture such as:

- Java Activities as the application architecture
- XML layouts
- Android Fragments
- RecyclerView

Those technologies are not appropriate for the cross-platform architecture.

Flutter should be the primary UI framework.


==================================================
ARCHITECTURAL PRINCIPLES
==================================================

Use a maintainable feature-oriented architecture.

Follow Flutter's recommended architectural principles.

Prefer:

Presentation/UI
    ↓
ViewModel / Controller
    ↓
Repository
    ↓
Data Sources / Services

Keep UI code separate from:

- Firebase access
- database access
- location services
- geofencing
- notifications
- calendar integration
- authentication
- photo storage

Use dependency injection where appropriate.

Use clear interfaces for services.

Avoid global mutable state.

Avoid putting business logic directly inside widgets.

Use immutable data models where practical.

Make important business logic unit-testable.


==================================================
STATE MANAGEMENT
==================================================

Use Riverpod unless there is a strong technical reason to choose another current, well-supported Flutter state-management solution.

If choosing another solution:

1. Explain why.
2. Verify that it is actively maintained.
3. Prefer a solution with strong Flutter ecosystem support.
4. Do not introduce unnecessary complexity.


==================================================
BACKEND
==================================================

Use Firebase.

Required Firebase services:

- Firebase Authentication
- Cloud Firestore
- Firebase Storage
- Firebase App Check

Potentially use:

- Firebase Cloud Messaging
- Firebase Crashlytics
- Firebase Analytics
- Cloud Functions for Firebase

Do not add Firebase services simply because they exist.

Only add them when they solve a real requirement.


==================================================
AUTHENTICATION
==================================================

Support:

1. Email/password authentication
2. Google Sign-In

Architecture must allow additional providers to be added later.

Users must have a unique Firebase Authentication identity.

All user-owned data must be scoped to the authenticated user.

Never trust user IDs supplied by the client.

Use Firebase Authentication + Firestore Security Rules for authorization.

Do not put service-account credentials or privileged Firebase credentials in the mobile application.


==================================================
DATA MODEL
==================================================

Design the Firestore schema before implementing the application.

Start with the following conceptual model.

users/{userId}

Fields may include:

- displayName
- email
- photoUrl
- createdAt
- updatedAt
- preferences
- onboardingCompleted

entries/{entryId}

Fields:

- ownerId
- title
- notes
- latitude
- longitude
- locationAccuracy
- locationName
- tags
- photoReferences
- createdAt
- updatedAt
- archived
- deletedAt

reminders/{reminderId}

Fields:

- ownerId
- entryId
- type
- enabled
- radiusMeters
- latitude
- longitude
- scheduledAt
- timezone
- lastTriggeredAt
- nextTriggerAt
- createdAt
- updatedAt

You may propose a different Firestore structure if it is technically superior.

Before implementation, explain:

- document structure
- relationships
- indexing requirements
- query patterns
- security implications
- offline behavior
- synchronization strategy
- deletion strategy

Do not create a schema merely because it is easy to code.

Design the schema around the application's actual queries.


==================================================
SECURITY
==================================================

Security is a first-class requirement.

Create Firebase Security Rules for:

- Firestore
- Cloud Storage

Rules must ensure:

- users can only read their own private data
- users can only create data belonging to themselves
- users cannot modify another user's data
- users cannot access another user's photos
- unauthenticated users cannot access private data
- fields are validated where practical
- file uploads are validated for type and size where practical

Use Firebase App Check.

Do not use:

allow read, write: if true;

Do not disable security simply to make development easier.

If development requires temporary relaxed rules, clearly mark them and ensure production rules are implemented before release.


==================================================
LOCAL DATA / OFFLINE
==================================================

The application should support reasonable offline behavior.

Use a local persistence layer for application data that needs offline access.

Do NOT rely on direct filesystem access as the primary application database.

Prefer SQLite/Drift or another mature local database solution if local structured caching is needed.

Firebase Firestore's own offline capabilities may be used where appropriate.

Design synchronization explicitly.

The architecture should be able to handle:

- offline edits
- reconnecting
- synchronization
- duplicate operations
- stale data
- conflict resolution

Do not implement a complicated offline system unless the requirements justify it.

For MVP, prioritize reliable basic offline reads and graceful recovery from network failures.


==================================================
MAP
==================================================

Use Google Maps for Flutter.

The map must:

- display the user's location
- allow the user to move around the map
- allow the user to tap to create a location
- display saved entry markers
- allow tapping a marker to open entry details
- support centering on current location
- visually distinguish selected locations
- work on Android and iOS

Map API keys must be configured securely using the recommended platform-specific configuration.

Do not hard-code secrets in source control.

Implement the map behind a service/component abstraction where practical.

Respect Google Maps attribution/legal requirements.


==================================================
LOCATION
==================================================

The application requires:

- foreground location
- background location where required for location reminders
- geofencing

Users must be able to understand why location access is required.

Do not request background location immediately without context.

Use a progressive permission strategy:

1. Explain why location is useful.
2. Request foreground location.
3. Request background/always location only when the user enables location reminders and it is actually required.

Handle:

- permission denied
- permission permanently denied
- approximate location
- precise location
- location services disabled
- background location unavailable
- device restrictions
- simulator limitations


==================================================
GEOFENCING
==================================================

Location-based reminders are a core feature.

Supported user-selectable radius values:

- 100 meters
- 500 meters
- 1 mile
- 5 miles

Store radius internally in meters.

The geofence system must trigger when the user ENTERS the configured area.

Do not continuously poll GPS unnecessarily.

Prefer native OS geofencing/location APIs through a well-maintained Flutter solution.

IMPORTANT PLATFORM CONSTRAINT:

Android and iOS do NOT have identical geofencing capabilities.

Android currently supports up to 100 active geofences per app/device user.

iOS currently limits an app to 20 simultaneously monitored geographic conditions.

Therefore:

DO NOT attempt to register every user's location reminder as an active geofence.

Design an ACTIVE GEOFENCE MANAGEMENT strategy.

For example:

- determine which reminders are most relevant
- prioritize nearby or upcoming locations
- register only the appropriate number of active regions
- dynamically update active regions when appropriate
- persist the complete reminder list separately
- maintain platform-specific limits
- gracefully handle registration failures

The architecture must explicitly account for the iOS 20-region limitation.

Do not silently discard reminders.

If there are more saved location reminders than can be actively monitored, explain the strategy to the user where appropriate.

The geofence system must be resilient to:

- app termination
- device restart
- permission changes
- location services being disabled
- geofence registration failure
- duplicate events
- delayed events
- poor GPS accuracy

Avoid notifying the user repeatedly every time location events fluctuate around a boundary.

Implement a cooldown/deduplication strategy.

Document known limitations honestly.


==================================================
LOCATION REMINDER SEMANTICS
==================================================

A location reminder means:

"When I enter this area, remind me."

It should NOT continuously remind the user while they remain inside the area.

After triggering:

- record that the reminder fired
- prevent repeated notifications during a configurable cooldown
- determine when it becomes eligible to trigger again

Design the reminder lifecycle.

Possible states:

- enabled
- disabled
- triggered
- snoozed
- completed

Choose the simplest model that supports the product requirements.

Do not invent unnecessary complexity.


==================================================
TIME REMINDERS
==================================================

Users can create a reminder for:

- specific date
- specific time
- timezone-aware scheduling

Use appropriate local notification/scheduling mechanisms.

Do not rely on a continuously running background service if the platform provides a more battery-efficient scheduled notification mechanism.

Handle:

- timezone changes
- daylight saving time
- device reboot
- app termination
- notification permission denial
- past reminder dates
- duplicate scheduling


==================================================
NOTIFICATIONS
==================================================

Notifications must support:

1. Location reminder
2. Time reminder

Notification should include:

- app name
- entry title
- useful short message

Tapping the notification should open the corresponding entry.

Notifications must use platform-appropriate mechanisms.

Handle notification permission separately from location permission.

Do not assume notification permission is granted.


==================================================
CALENDAR
==================================================

Calendar integration is NOT required to block MVP.

Design the application so calendar functionality can be added cleanly.

Future functionality:

- add reminder to device calendar
- optionally integrate Google Calendar

Do not assume Google Calendar and Apple Calendar have identical APIs.

Use platform-appropriate calendar APIs.

Calendar permission must only be requested when the user actually chooses calendar functionality.

Do not request calendar access during initial onboarding unless necessary.


==================================================
PHOTOS
==================================================

Entries may contain multiple photos.

Users can:

- take a photo
- select from gallery/photos
- preview photos
- remove photos
- upload photos

Use Firebase Storage for cloud photos.

Store references/metadata in Firestore.

Do not store large image binaries directly inside Firestore documents.

Implement:

- image compression/resizing where appropriate
- upload progress
- upload failure recovery
- deletion handling
- thumbnail strategy if useful

Do not request broad filesystem permissions unnecessarily.

Use current Android and iOS photo/camera permission mechanisms.


==================================================
HOME SCREEN
==================================================

The Home screen is the primary experience.

It should contain:

- map
- current location
- saved entry markers
- add-entry action
- access to entries
- profile/settings

Design should be modern, clean, and mobile-first.

Avoid making the UI look like an enterprise CRUD application.

The product should feel like a polished consumer mobile application.


==================================================
CREATE ENTRY
==================================================

The user can create an entry by:

1. Tapping the map
OR
2. Using an Add button

New Entry fields:

- Title
- Notes
- Photos
- Location
- Tags
- Reminder

Location should be pre-filled when the entry originates from a map pin.

The user should be able to adjust the location before saving.

Validation:

- title should be required
- location should normally be required
- notes optional
- photos optional
- tags optional
- reminder optional


==================================================
TAGS
==================================================

Users can assign tags.

Initial examples:

- Shopping
- Birding
- Photography
- Travel
- Personal
- Other

Allow multiple tags per entry.

Design the data model so tags can be expanded later.


==================================================
ENTRIES SCREEN
==================================================

Provide:

- List view
- Map view

List view should display:

- title
- location
- tags
- reminder status
- thumbnail where available

Map view should display saved locations.

Users can:

- search
- filter
- open
- edit
- delete entries


==================================================
FILTERING
==================================================

Support filtering by:

- tag
- nearby location
- reminder date
- reminder type

Do not implement expensive client-side queries blindly.

Consider Firestore query/index requirements.

For "nearby" filtering, determine whether a geospatial query strategy is required.

Do not pretend Firestore natively supports arbitrary radius queries without appropriate implementation.


==================================================
EDIT / DELETE
==================================================

Users can edit entries.

Users can delete entries.

Prefer soft-delete or another recoverable strategy if appropriate.

If an entry is deleted:

- associated reminders should be disabled
- associated photos should eventually be cleaned up
- local cache should be updated
- Firestore should remain consistent

Do not leave orphaned data unnecessarily.


==================================================
PROFILE / SETTINGS
==================================================

Profile should show:

- name
- email
- profile image where available

Settings should eventually contain:

- notification settings
- location reminder settings
- calendar settings
- privacy settings
- account settings
- sign out
- delete account
- app version

Account deletion must eventually remove or anonymize user-owned data according to the application's privacy policy and Firebase architecture.


==================================================
ONBOARDING
==================================================

Initial flow:

Welcome
    ↓
Authentication
    ↓
Basic explanation of MapMinder
    ↓
Location explanation
    ↓
Permission request when appropriate
    ↓
Home

Do not request every permission immediately.

Only request permissions when the user reaches a feature requiring them.

Explain permissions in human language before requesting them.


==================================================
USER EXPERIENCE
==================================================

Design for a normal consumer.

Avoid technical language.

Bad:

"Background location permission is required."

Better:

"MapMinder can remind you when you arrive near a saved place. To do that, allow location access even when the app isn't open."

Provide useful empty states.

Examples:

"No saved places yet."

"Tap the map to save your first place."


==================================================
ERROR HANDLING
==================================================

Never silently fail.

Handle:

- no internet
- Firebase failure
- map loading failure
- location failure
- permission denial
- photo upload failure
- authentication failure
- geofence failure
- notification failure

Errors should provide a useful recovery action when possible.

Do not expose stack traces to normal users.


==================================================
LOADING STATES
==================================================

Every asynchronous operation should have an appropriate state.

Examples:

- loading
- saving
- uploading
- deleting
- refreshing
- retrying

Avoid UI freezes.

Avoid blocking the main UI thread.


==================================================
PERFORMANCE
==================================================

Optimize for real phones.

Avoid:

- unnecessary rebuilds
- excessive location polling
- unnecessary network requests
- loading full-size photos unnecessarily
- loading all Firestore documents when pagination/filtering can be used

Use pagination where appropriate.

Use thumbnails for lists where appropriate.

Be battery-conscious.


==================================================
PRIVACY
==================================================

Location data is sensitive.

Treat location history and saved locations as private user data.

Do not expose location data publicly.

Do not add analytics that unnecessarily capture precise location.

Do not send precise location to third-party services unless required by a clearly documented feature.

Create a privacy-conscious architecture from the beginning.

Prepare the project for:

- privacy policy
- App Store privacy disclosures
- Google Play Data Safety disclosures


==================================================
ANALYTICS
==================================================

Analytics are optional for MVP.

If added, use privacy-conscious event tracking.

Do not log:

- precise user locations
- private notes
- photo contents
- authentication credentials

Potential events:

- app_opened
- entry_created
- entry_updated
- reminder_created
- reminder_triggered
- reminder_completed
- photo_added


==================================================
TESTING
==================================================

Testing is mandatory.

Create:

1. Unit tests
2. Widget tests
3. Integration tests where practical

Important tests:

Authentication
Entry creation
Entry editing
Entry deletion
Reminder creation
Reminder scheduling
Geofence lifecycle
Notification routing
Firestore repository
Photo upload
Permission handling
Offline behavior

Do not claim functionality works simply because the code compiles.


==================================================
REAL DEVICE TESTING
==================================================

The following features MUST eventually be tested on physical devices:

- camera
- photo gallery
- Google Sign-In
- Google Maps
- foreground location
- background location
- geofencing
- notifications
- calendar
- app restart
- device reboot
- background/terminated app behavior

Simulator/emulator testing alone is insufficient for these features.


==================================================
BUILD CONFIGURATION
==================================================

Use environment/configuration separation.

Do not commit:

- API secrets
- Firebase service account keys
- private signing credentials
- passwords
- OAuth client secrets that should not be public

Use appropriate development/staging/production configuration.

At minimum plan for:

Development
Production

If practical, create staging as well.


==================================================
GIT
==================================================

Initialize the project as a Git repository if it isn't already.

Make logical commits.

Do not create enormous commits containing unrelated changes.

Before completing a phase:

- run formatting
- run static analysis
- run tests
- inspect git diff
- identify generated files
- verify no secrets were accidentally committed


==================================================
CODE QUALITY
==================================================

Prefer:

- readable code
- small classes
- clear responsibilities
- meaningful names
- documentation where necessary
- testable services
- dependency injection
- error handling

Avoid:

- giant files
- giant widgets
- duplicated business logic
- hard-coded configuration
- magic numbers
- hidden global state
- unnecessary abstractions
- premature optimization


==================================================
DEPENDENCIES
==================================================

Before adding a package:

1. Verify that it is actively maintained.
2. Check its current compatibility with the current stable Flutter/Dart version.
3. Check Android compatibility.
4. Check iOS compatibility.
5. Check whether it has known limitations relevant to MapMinder.
6. Prefer official Flutter/Firebase/Google packages when available.
7. Avoid abandoned packages.

Do not blindly copy package recommendations from old tutorials.

When a feature involves background execution, geofencing, notifications, or calendar APIs, verify the package's CURRENT platform behavior before adopting it.


==================================================
CURRENT PLATFORM REQUIREMENTS
==================================================

Do not assume Android and iOS behave identically.

Explicitly investigate current platform requirements for:

- background location
- location permissions
- notification permissions
- geofencing
- camera permissions
- photo permissions
- calendar permissions
- Google Sign-In
- Firebase
- Google Maps

Use official documentation whenever possible.

If a platform restriction affects the product design, explain it before implementing the feature.


==================================================
MVP DEFINITION
==================================================

MVP must contain:

1. Onboarding
2. Authentication
3. Home map
4. Current location
5. Create entry
6. Edit entry
7. Delete entry
8. Photos
9. Firestore persistence
10. Firebase Storage
11. Entry list
12. Entry map
13. Basic filtering
14. Time reminders
15. Location reminders
16. Local notifications
17. Profile
18. Settings
19. Sign out
20. Basic offline resilience


NOT REQUIRED FOR MVP:

- weather
- voice notes
- sharing
- social features
- advanced analytics
- advanced calendar synchronization
- subscription/payment system


==================================================
FUTURE FEATURES
==================================================

Design the architecture so these can be added later:

- Weather for saved locations
- Voice notes
- Advanced offline mode
- Sharing entries
- Shared collections
- Collaboration
- AI-generated summaries
- AI photo recognition
- subscriptions
- premium features


==================================================
UI / VISUAL DESIGN
==================================================

Create a modern, polished consumer app.

Design principles:

- clean
- simple
- map-centric
- minimal clutter
- intuitive
- accessible
- responsive
- consistent

Use Material 3 where appropriate on Android while maintaining a platform-appropriate experience on iOS.

Do not make the application look like a generic Flutter template.

Create a cohesive visual identity for MapMinder.

Use a consistent:

- color palette
- typography
- spacing system
- iconography
- button style
- card style
- empty-state style


==================================================
NAVIGATION
==================================================

Propose a navigation structure before implementation.

Likely primary areas:

Home
Entries
Profile

But you may recommend a better structure.

Do not implement navigation until the architecture phase has been approved.


==================================================
IMPORTANT AGENT RULES
==================================================

These rules are mandatory.

RULE 1:

DO NOT start by generating the entire application.

First analyze the requirements.


RULE 2:

Do not silently make major architectural decisions.

Explain them.


RULE 3:

Do not claim something works unless it has been verified.


RULE 4:

When you cannot test something because a physical device, API key, Apple developer account, Firebase project, or external credential is required, clearly state that.


RULE 5:

Do not use fake implementations for core functionality and present them as production-ready.


RULE 6:

Do not replace difficult functionality with a simpler feature without telling me.


RULE 7:

Do not remove requirements because they are difficult.


RULE 8:

If a requirement is technically impossible or unreliable on one platform, explain the limitation and propose the closest practical implementation.


RULE 9:

Do not ask me questions that can be answered by inspecting the project or researching official documentation.


RULE 10:

When a decision genuinely requires my input, stop and ask me.


RULE 11:

Prefer official documentation and current APIs.


RULE 12:

Do not use deprecated APIs when a supported alternative exists.


RULE 13:

Never put secrets into source code.


RULE 14:

Do not request unnecessary permissions.


RULE 15:

Do not optimize for the AI's convenience.

Optimize for:

- user experience
- reliability
- maintainability
- security
- battery usage
- App Store / Play Store compliance.


==================================================
DEVELOPMENT PROCESS
==================================================

Use the following development process.

PHASE 0 — DISCOVERY

Do not write application code.

Analyze the entire specification.

Identify:

- ambiguities
- technical risks
- platform differences
- dependencies
- external services
- required credentials
- required developer accounts
- difficult features

Create a risk register.

Pay special attention to:

- geofencing
- background location
- notification reliability
- offline synchronization
- Firebase security
- photo storage
- calendar integration


PHASE 1 — ARCHITECTURE

Produce:

- system architecture
- Flutter architecture
- folder structure
- data models
- Firestore schema
- local database strategy
- authentication architecture
- notification architecture
- location architecture
- geofencing architecture
- photo architecture
- navigation structure
- permission strategy
- testing strategy

Do not implement yet.


PHASE 2 — PROJECT FOUNDATION

After architecture approval:

Create:

- Flutter project
- Android project
- iOS project
- package configuration
- Firebase configuration structure
- environment configuration
- architecture
- navigation foundation
- theme
- error handling
- logging
- testing foundation


PHASE 3 — AUTHENTICATION

Implement:

- onboarding
- email/password
- Google Sign-In
- logout
- authentication state
- user profile


PHASE 4 — MAP

Implement:

- Google Maps
- current location
- map interaction
- tap to choose location
- saved markers
- entry preview


PHASE 5 — ENTRIES

Implement:

- create
- read
- update
- delete
- photos
- tags
- Firestore
- local persistence where appropriate


PHASE 6 — ENTRY LIST / SEARCH / FILTER

Implement:

- list
- map
- search
- tags
- nearby
- reminder filtering


PHASE 7 — TIME REMINDERS

Implement:

- date/time reminders
- local notifications
- notification routing
- reminder state


PHASE 8 — LOCATION REMINDERS

Implement carefully.

Before coding:

Explain the Android/iOS geofencing architecture.

Implement:

- radius selection
- geofence registration
- active geofence management
- notification
- duplicate prevention
- permission handling
- restart recovery
- failure recovery


PHASE 9 — SETTINGS / PROFILE

Implement:

- profile
- notification settings
- location settings
- permission status
- sign out
- account management


PHASE 10 — HARDENING

Perform:

- security review
- Firestore rules review
- Storage rules review
- performance review
- battery review
- accessibility review
- error handling review
- dependency review
- privacy review


PHASE 11 — TESTING

Run:

- static analysis
- unit tests
- widget tests
- integration tests
- Android tests
- iOS tests where environment permits


PHASE 12 — RELEASE PREPARATION

Prepare:

- Android release configuration
- iOS release configuration
- app icons
- splash screen
- permissions descriptions
- privacy configuration
- Google Play requirements
- App Store requirements
- production Firebase configuration


==================================================
FIRST TASK
==================================================

DO NOT WRITE APPLICATION CODE YET.

Your first response should contain ONLY:

1. Understanding of MapMinder
2. Recommended architecture
3. Proposed Flutter project structure
4. Proposed Firestore schema
5. Proposed local storage strategy
6. Proposed authentication architecture
7. Proposed geofencing architecture
8. Proposed notification architecture
9. Proposed permission strategy
10. Proposed navigation
11. External services/dependencies required
12. Technical risk register
13. MVP implementation phases
14. Questions that genuinely require my decision

For every major architectural decision, explain WHY.

Do not begin Phase 1 implementation until I explicitly approve the architecture.

Remember:

This is intended to become a real commercial application.

Build for correctness and maintainability, not merely for a convincing demo.