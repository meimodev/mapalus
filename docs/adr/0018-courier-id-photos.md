# Courier ID photos are kept until the courier asks to delete them

A courier holds customers' goods and money, but the admin who approved one saw only what they had typed. Decided by the
owner on 2026-12-29: a courier sends a photo of their KTP and a selfie with it when signing up.
Changed by the owner on 2026-12-30: the photos are kept after the decision. Before that, the decision deleted them.

## Decision

- **Both photos are required to sign up**, from the camera or the gallery. They are uploaded before the courier record is made, so
  nobody waits for approval without them. A partner app from before this sends none, and the console says so.
- **They go to a private bucket, `courier-ids`**, as `<courier>/ktp.jpg` and `<courier>/selfie.jpg`. Only that courier and admins
  can open them. There is no URL: the console downloads them.
- **They are kept after the decision, approved or rejected, until the courier asks to delete them.** The courier asks Mapalus, and an
  admin deletes both on the console's Kurir page, where they are also shown. The courier stays registered. After a decision the
  courier can no longer open, replace or upload them.
- **Deleting the account in the app deletes them too.**

The database cannot delete them itself: that would remove the row and leave the file.

## Consequences

- **If goods or money go missing, Mapalus can prove who the courier is**, unless they had the photos deleted.
- **Mapalus now holds a growing set of KTP photos.** Anyone who gets into an admin's login can open them all. The privacy policy says
  how long they are kept, and there is no time limit yet for a courier who was rejected or stopped working.
- Someone who uploads and never finishes signing up leaves the photos behind until they finish or delete their account. No admin
  sees them in the queue.
