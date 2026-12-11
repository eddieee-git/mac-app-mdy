# Changelog

Details for each version are in [docs/releases](docs/releases) and [GitHub Releases](https://github.com/eddieee-git/mac-app-mdy/releases). 한국어: [CHANGELOG.md](CHANGELOG.md)

## 0.1.5 (2026-12-11)

- Open and save subtitle files (`.srt`, `.vtt`)
- Text files that aren't Markdown show in the preview as they are, line breaks included

## 0.1.4 (2026-12-09)

- F5 to refresh (reload the source from disk and redraw the preview)
- Fixed images next to the document showing as broken in the preview
- Fixed documents opening in separate windows with "open as tabs" turned on
- Fixed reloading a file changed by another app marking it as edited
- Fixed CSS text appearing where diagrams were in Word and RTF export

## 0.1.3 (2026-12-06)

- Dropping `.md` or `.txt` files onto a window opens them in tabs (it used to insert the file path into the editor)

## 0.1.2 (2026-12-03)

- Fixed Mdy showing as "damaged" after installing it with Finder (template file names inside the app are now ASCII)

## 0.1.1 (2026-12-03)

- Fixed Mdy refusing to open as "damaged" after downloading it on another Mac

## 0.1.0 (2026-11-25)

- First public version
- Source and preview side by side, ratio buttons (1:3 · 1:1 · 3:1), position highlight and sync scrolling on both sides
- Double-click the preview to edit in place, tick checklists directly
- Syntax coloring, formatting shortcuts, list and table continuation, auto-closing brackets, folding headings, line numbers, focus mode
- Converts pasted formatted text and Excel cells, copies as rich text, pastes images
- Folder sidebar, Open Quickly, search across a folder, links between documents, templates, start window
- Tables, footnotes, alerts, code coloring, table of contents, math and diagrams (offline)
- Export to HTML, PDF, Word and RTF; Quick Look in Finder
- Changed lines since the last git commit, reloads files changed by other apps
- Scripts in the preview blocked, links to executables blocked, optional remote image blocking
- In-app updates, Korean and English
