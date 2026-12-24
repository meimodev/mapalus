/goal Every item in section A of docs/REMAINING_WORK.md is either ticked as done or marked "Blocked:" with a reason, on one branch with one open, unmerged pull request, and the final report described below is in the conversation. Or stop after 40 turns and report what is left.

START
- Read CLAUDE.md, CONTEXT.md and docs/REMAINING_WORK.md. The items there say what "done" means.
- If the "hide intercity driver" and plan changes are still uncommitted here, commit them first. If this branch's pull request was already merged, start a new branch from origin/main.
- Check each item against the code before you change it. If it is already done, tick it and show why.

ORDER
A1 melos, A2 format, A3 image tests, A8 unused code, A4 CI, A5 dashboard cards, A6 console order page, A7 iPhone push. One commit per item, with its tick in REMAINING_WORK.md.

RULES
- Make the smallest change that fully works. Reuse the repos, widgets and patterns already here. No new packages.
- App text is in Bahasa Indonesia. Follow docs/Mapalus_UI_UX_Architecture.md; the console uses its own admin widgets.
- A6 is read-only. The console never changes an order.
- A5 and A6 each get a test that fails without the change.
- For A3, prove that a real layout change still fails, then undo that change.
- Never weaken, skip or delete a test to make it pass. No image test may allow more than a 0.5% difference.
- A4: run the image tests on a macOS runner, because the images were made on a Mac. If they still differ by more than 0.5% there, leave only the image tests out of CI, keep them in the local run, and say so in the workflow and the report.
- Use only the local Supabase database.

DO NOT
- Merge, force-push or push to main.
- Change anything hosted: no migrations, function deploys or settings in Supabase, Firebase, Google, Apple or activid.id.
- Start sections B, C or D, or bring intercity rides back.
- Put keys, passwords, test phone numbers or codes in code, commits, logs or the pull request. The repository is public.

IF BLOCKED
Try two different fixes. If the item still needs a decision, a paid account or a device you do not have, leave it unticked, write "Blocked:" and the reason under it in REMAINING_WORK.md, and go on. New problems you find go into REMAINING_WORK.md; do not fix them here.

CHECK AT THE END, on the final commit, and show the output of each:
1. `fvm dart run melos run analyze`, `format` and `test`: all exit 0.
2. Local database tests (`supabase test db`): all pass.
3. `fvm dart run melos run it:order` on an Android emulator: passes, or show why it cannot run here.
4. Android debug builds of both phone apps, the console's web build, and unsigned iOS builds of both phone apps: all succeed.
5. `gh pr checks`: all green, including the new workflow. If GitHub refuses to run or accept it, show the message and mark A4 blocked.
6. `git status`: clean.

FINAL REPORT
A table with one row per item A1 to A8: result, commit, and the check that proves it. Then the exit code of each check above, the pull request link, what was not checked, and what the owner must do next from section B.
