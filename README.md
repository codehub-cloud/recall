# Recall Garden

Anki-style flashcards on the forgetting curve. Flutter for Android + Windows.

## Build
Push this folder to a GitHub repo. The Actions workflow (`.github/workflows/build.yml`)
generates the platform folders, makes the icons, and builds:
- `recall-garden-android` -> app-release.apk
- `recall-garden-windows` -> Release folder (run recall_garden.exe)

## CSV
Columns: `deck, front, back` (header optional; plain `front,back[,deck]` also works).
Exports add `stability, due, last_review, reps, lapses` so progress restores on import.

## Gist sync (optional)
Settings -> Gist sync. Token with the gist scope. Only runs when you press Sync now.
