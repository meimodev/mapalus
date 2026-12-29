# Courier ID photos are kept only until the decision

A courier holds customers' goods and money, but the admin who approved one saw only what they had typed. Decided by the
owner on 2026-12-29: a courier sends a photo of their KTP and a selfie with it when signing up.

## Decision

- **Both photos are required to sign up**, from the camera or the gallery. They are uploaded before the courier record is made, so
  nobody waits for approval without them. A partner app from before this sends none, and the console says so.
- **They go to a private bucket, `courier-ids`**, as `<courier>/ktp.jpg` and `<courier>/selfie.jpg`. Only that courier and admins
  can open them. There is no URL: the console downloads them.
- **They are deleted at the decision, approved or rejected.** The console deletes them first and then records the decision. If
  the deletion fails, the courier stays in the queue and the admin tries again. After a decision nothing can be uploaded.
- **Deleting an account deletes them too**, for a courier who is still waiting.

The database cannot delete them itself: that would remove the row and leave the file.

## Consequences

- **There is no proof of identity later.** If goods or money go missing, Mapalus has the name, phone, vehicle and plate, and who
  approved the courier, but no KTP. Keeping the photos longer was offered and not chosen.
- Someone who uploads and never finishes signing up leaves the photos behind until they finish or delete their account. No admin
  sees them in the queue.
