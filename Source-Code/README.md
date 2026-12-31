# HOMEBASE Flutter App

HOMEBASE is a lightweight home organizer built with Flutter and Dart. Track
everyday household tasks, assign them to a room, and see a simple overview of
your home. Task changes are stored locally on the device, so the app works
offline and does not require an account or backend.

## Run

Run these commands from this folder:

```shell
flutter pub get
flutter run
```

For Android:

```shell
flutter build apk --release
```

On first launch, choose My Home, Aging Parent, or Client. The app starts with
example household tasks. The dashboard welcomes you with an audit summary of
completed and open tasks. Open a room from Audit for its own progress and task
details. Use Fix List to manage tasks and Reports for overall completion
progress. Five rooms are available by default: Bedroom, Bathroom, Kitchen,
Stairs, and Living Rooms. You can also create custom rooms from Audit.

Room audits include fall-hazard checklists with practical solutions, risk
ratings, notes, and room details. Room details and audit progress are saved
locally per room. The Fix List has a Hazards view for unchecked room-audit
items, with suggested fixes, text search, room and risk filters, and a
mark-repair-complete action. On Android, attach hazard photos from the gallery
or camera; attachments are stored locally on the device. Android users can opt
in to a daily safety-improvement reminder from
Fix List > Hazards and choose its local time (9:00 AM by default). Reminders are
cancelled when no unchecked hazards remain. Each unchecked hazard can also have
its own one-time re-check notification, scheduled for a chosen date and time;
scheduled re-checks appear on the hazard and are cancelled when the repair is
marked complete. Reports summarize completed and pending room audits, checklist
progress, follow-up items, and risk ratings alongside household task completion.

