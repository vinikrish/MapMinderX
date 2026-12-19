# Map Minder – User Guide

Map Minder remembers things for you at the right place and the right time.
Save a place on the map, add a note, and Map Minder reminds you when you get
near it, or at a date and time you choose. Reminders work in the background:
you do not need to open the app.

This guide covers Android and iPhone/iPad. Where they differ, it says so.

---

## 1. Getting started

1. **Install and open Map Minder.** Tap **Get Started** to create an account,
   or **Sign In** if you already have one. You can use an email address and
   password, or **Sign in with Google**.
2. **Allow notifications** when asked. Without them, reminders cannot alert you.
3. **Allow location "All the time"** (Android) or **"Always"** (iPhone/iPad)
   when you turn on your first nearby reminder. This lets Map Minder notice you
   arriving at a place while the app is closed. Map Minder explains each step
   before the phone asks.
4. **Android only:** set battery usage to **Unrestricted**
   (Settings → Reminder readiness → Battery usage → Open app settings →
   App battery usage → Unrestricted). Otherwise Android may hold back
   Map Minder when you have not opened it for a few days.
5. Open **Settings → Reminder readiness** and check that everything is green.

Your places are saved to your account, so they come back if you sign in on
another phone.

---

## 2. Saving a place

- **Search** for a place or address in the bar at the top of the map, or
  **tap anywhere on the map**. Then tap **Save this place**.
- **Title** (required): the name you will see and hear in the reminder.
- **Notes** (optional): what you want to remember there, for example
  "Pick up the prescription". The first **200 characters** are shown in the
  reminder; a counter shows how many you have used.
- **Tags**: pick one or more (Shopping, Birding, Photography, Travel,
  Personal, Other) or tap **ADD YOURS** to create your own tag (up to 20
  characters). Tags color the pins on the map.
- **Reminders**: see the next section.

Your saved places are listed under **My Places**. Tap one to edit it;
press and hold one to delete it (this cannot be undone). The **Map legend**
(in Settings) explains the pin colors and icons.

---

## 3. Reminders

Each place can have two kinds of reminders. Turn them on when you save or
edit the place.

### Nearby reminder ("Remind me when I'm nearby")

- You are reminded when you **arrive** within the chosen **distance** of the
  place. The default distance is set in Settings (½ mile); you can change it
  for each place.
- **Choosing a distance:** phones notice arrival using GPS, Wi-Fi and cell
  towers. Bigger distances are noticed more reliably. For a store you drive
  to, ¼ to ½ mile works well. Very small distances (under about 100 m /
  300 ft) may be noticed late or not at all, especially while driving fast.
- **iPhone/iPad:** for places smaller than about 1 mile, Map Minder uses a
  larger warning area and then switches on precise GPS for a short time, so
  the reminder still fires at your chosen distance.
- **Cooldown:** after a place reminds you, it stays quiet for the
  **Repeat alert cooldown** (Settings, default 30 minutes), so you are not
  reminded again and again while you drive around near it.
- **No false alarms at home:** if the phone's location jumps while you are
  sitting still inside a place, Map Minder ignores it. You will see
  "Ignored…" lines for this in the Activity log.
- **Several places at once** (for example two shops in the same plaza): the
  reminders play one after another, oldest saved place first.

### Date & time reminder ("Remind me at a date & time")

- Pick the date and time. It must be in the future unless it repeats.
- **Repeat:** Does not repeat, Every day, Every week, Every month, Every year,
  or **Custom…** (for example every 2 weeks on Monday and Friday).
- **Ends:** Never, On a date, or After a number of times.
- The **Reminders** tab lists all nearby and time reminders and the next time
  each one is due. Use the switches there to pause a reminder.

---

## 4. Settings explained

### Account
- **Your name / email** and **Sign out**. Signing out removes your reminders
  from this phone until you sign in again.

### Places & distances
- **Distance units:** miles/feet or kilometers/meters.
- **Default reminder distance:** used when you turn on a nearby reminder for a
  new place. Each place can have its own distance.
- **Repeat alert cooldown:** how long a place stays quiet after it reminded
  you (default 30 minutes).

### Notifications
- **Alert style**
  - **Attention (recommended):** Map Minder chime and a strong vibration,
    easy to notice while driving.
  - **Standard:** your phone's normal notification sound and vibration.
- **Sound & vibration** (Android): opens the phone's own settings for the
  chosen style, where you can pick another sound or vibration.
- **Speak reminders aloud**
  - **Off:** only the notification.
  - **Only when connected to car or Bluetooth audio (recommended):** speaks
    through the car with Android Auto, CarPlay, a Bluetooth car stereo or USB.
    Bluetooth headphones count too. Silent otherwise.
  - **Always:** also speaks through the phone's speaker.
- **What to say**
  - **Same as the notification (recommended):** reads the title and your note.
  - **Place name only:** keeps your note private from passengers.
- **When Android Auto is not connected, use car Bluetooth as a phone call**
  (Android only, on by default): the order for spoken reminders is
  1. **Android Auto**, if connected;
  2. otherwise the **car's Bluetooth as a short phone call** (the car pauses
     its radio or music, like Google Maps' "Play voice as phone call");
  3. otherwise normal Bluetooth audio or the phone speaker.
  Turn it off if you prefer the voice to mix in with your music instead.
- **Also speak date/time reminders:** speaks time reminders too.
  On iPhone/iPad the spoken sentence *is* the notification sound, so it is
  spoken whenever "Speak reminders aloud" is not Off.
- **iPhone/iPad – "i" next to Speak reminders aloud:** how to download a
  better (more natural) voice in the iPhone/iPad settings.

Android Auto and CarPlay mute normal notification sounds while connected;
spoken reminders still play through the car speakers.

### Reminders
- **Reminder readiness:** a checklist that confirms reminders will work:
  notifications allowed, location on, location set to "All the time"/"Always",
  Alarms & reminders (Android, for exact time reminders), battery usage
  (Android), the last background check (Android), how many places your phone
  is watching, and (iPhone/iPad) how many spoken recordings are ready.
  Buttons at the bottom:
  - **Send test notification now**
  - **Test spoken reminder**
  - **Car audio test (Android Auto)** (Android): speaks four numbered
    sentences so you can check which ones your car plays.
  - **Test a scheduled notification in 15 seconds** (you can close the app)
  - **Refresh**
- **Reminder activity log:** what Map Minder did and why, for example
  "Entered … notification shown", "Spoke … via Android Auto", "Ignored …"
  (location glitch) or "already notified recently" (cooldown). Keeps the last
  500 entries. Tap **Export** to send it by email or message, which helps
  when reporting a problem.
- **Tags:** tap a tag to change its color, add your own tags, or delete your
  own tags. Places that already use a deleted tag keep it.
- **Map legend:** what the pin colors and icons mean.

---

## 5. How it works in the background

- Your phone watches your saved places for you, even when Map Minder is
  closed, using very little battery.
- **Android:** about every 6 hours (and after a restart or update)
  Map Minder quietly registers your places with the phone again. This
  matters because Google Play services can forget them, for example after it
  updates itself. Readiness shows when this last happened.
- **iPhone/iPad:** iOS keeps the places itself. If iOS closes Map Minder or
  the device restarts, iOS starts it again in the background when you move,
  so precise tracking for small places continues.
- A phone can watch a limited number of places at a time (Android 100,
  iPhone/iPad 20). If you have more, Map Minder watches the ones nearest you
  and updates the list as you move.

---

## 6. Tips and troubleshooting

**I did not get a reminder**
1. Open **Reminder readiness** and fix anything marked "Needs attention".
2. Open the **Activity log**: an "already notified recently" line means the
   cooldown held it back; "Ignored…" means the phone thought you never left.
3. Check the phone's volume, **Do Not Disturb** / Focus, and on Pixel phones
   **Notification cooldown** (Settings → Notifications).
4. Very small distances may be missed while driving; try a larger one.

**I got the notification but did not hear the voice**
- Check **Speak reminders aloud** (with "Only when connected…", nothing is
  spoken without car or Bluetooth audio).
- Android: run **Car audio test** while parked with the car connected.
- iPhone/iPad: the voice uses the **Ringer and Alerts** volume
  (Settings → Sounds), not the media volume. Open the app for a minute with
  the screen on after adding places so the spoken recordings can be made
  (Readiness shows "Spoken recordings: x of y").

**Battery**
- Map Minder does not run GPS all the time. It relies on the phone's built-in
  place watching, and uses GPS only briefly near small places (iPhone/iPad).

**Reporting a problem**
- Tap **Export** in the Activity log and send it along with what happened,
  roughly when, and which place.

---

## 7. Installing the test build (Android, for testers)

The test build is shared as an APK file (not through the Play Store yet).
See "How to install (Android).txt" that comes with the file: allow your
browser or Files app to install unknown apps, open the APK, tap Install. To
update, install the newer APK over the old one; your places are kept.
