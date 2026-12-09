# PRD-0002: Clipboard History parity with Linkhiv

**Status:** draft
**Created:** 2026-12-08
**Author:** Eugene Rata

---

## Problem Statement

Vorssaint already ships Clipboard History. It is a good picker: a ⌃⌥⌘V quick window with list and card layouts, search, pins, a one-line description per clip, preview with JSON pretty-printing, OCR on demand, ⌘1-9 paste, multi-select batch paste, an island page, a menu bar panel module and Command Bar results. Storage is local, and concealed and transient clipboard content are skipped.

Linkhiv (linkhiv.com, "Clipboard History for Mac, One shortcut") goes further. It treats history as a library you organize and work out of, not just a list you pick from. Measured against its feature page, FAQ and tutorials, a Vorssaint user today cannot:

0. **Organize clips.** There are no tags or collections. The only grouping is pinned vs recent. Linkhiv has colored custom tags ("Personal", "Project", "Release 2"), and a clip can sit in a project space.
1. **Narrow the history down.** There is no filter by content type (text, link, image, file, color), by source app or by tag. The only order is most-recent-first, and the only view filter is "pinned only" on the island page. Linkhiv has a sidebar of types, tags and apps, "Filter by app, sort any way", and "Switch between rows and grid".
2. **Find words inside images.** OCR exists, but only as a one-off "Copy Text" button. The recognized text is never stored, so search cannot find a screenshot by what it shows. Linkhiv indexes "words inside eligible images" and QR codes, locally, with Apple Vision.
3. **Keep formatting.** Text is stored as plain text only. Copying a formatted paragraph from a web page or Word and pasting it back from history loses bold, links and fonts. A normal ⌘V would have kept them.
4. **Get Vorssaint screenshots into history automatically.** Only screenshots Vorssaint copies to the clipboard land in history. A capture saved to a file, the default for many users, never shows up. Linkhiv: "Take a screenshot and Linkhiv picks it up instantly."
5. **Paste a sequence.** Filling a form from several copied values means opening history once per field. Linkhiv: "Select several clips, then paste the next one with a shortcut, useful for forms, lists, and repetitive work."
6. **Paste a favourite clip without opening anything.** There is no way to bind a key combination to a clip. Linkhiv lets you "assign shortcuts" and offers "custom paste shortcuts".
7. **Drag clips in and out.** No history surface is a drag source, and nothing can be dropped in. Linkhiv: "Move files, folders, screenshots, and images between Linkhiv and the apps you use with drag and drop."
8. **Name a clip.** The 60-character description sits above the content, but the clip itself has no title. A long snippet still shows as its first line. Linkhiv's "Edit a clip" lets you "fix the text, rename it, leave yourself a reminder".

## Solution

Bring Clipboard History up to Linkhiv's library experience inside the surfaces Vorssaint already has. There is no new standalone window: the existing quick window grows a sidebar. The work falls into three groups, all local and off the network as history is today.

**Library and organizing**
- A collapsible sidebar in the quick window lists:
  - **Types**: All, Text, Rich text, Links, Images, Files, Colors.
  - **Tags**: each tag with its color dot and count.
  - **Apps**: each source app with its icon and count, sorted by count.
- Picking a sidebar row filters the list, and the filter combines with the search field. Pinned stays a section at the top of any filtered view.
- **Sort menu**: Recently copied (default), First copied, Most used, Title A-Z.
- **Rows or grid density toggle** inside the quick window. The grid uses square tiles, good for spotting images. Rows stay best for reading text.
- **Custom tags**: named and colored, created from a clip's context menu or the sidebar. A clip can carry several. Tagged clips are kept like pinned clips: they don't count toward the item limit and never expire. Renaming a tag or changing its color updates everywhere. Deleting a tag takes it off its clips and leaves them where they are. A clip only that tag kept becomes an ordinary clip again, so it is subject to the item limit and retention period like any other: the confirmation says how many clips that removes before anything changes, and cancelling changes nothing.
- **Clip titles**: an optional title (up to 80 characters) shows in place of the content's first line. Search matches it, and so does the Title A-Z sort. The existing description stays as the reminder line.

**Capture gaps**
- **Rich text**: formatted copies keep their RTF and HTML alongside the plain text. Picking the clip pastes with formatting, as ⌘V would. The ⇧ variant of each paste action (⇧Return, ⇧click, ⇧⌘1-9) pastes plain text. Rich-text clips get a "Rich text" kind label. The preview renders them formatted, with a toggle to show the plain text.
- **Words inside images**: every image clip, and every single copied image file, is read once in the background with Apple Vision, for text and QR codes. The result is stored with the clip and searchable. QR payloads that are links show as an "Open link" action in the preview. "Copy Text" reuses the stored text, so it no longer reruns OCR.
- **Vorssaint screenshots**: a capture taken with Vorssaint's own screenshot tool joins history as an image clip even when it is saved to a file instead of copied. Source is Vorssaint, kind is Screenshot. Folder watching for system screenshots is out of scope.

**Paste power tools**
- **Paste queue**:
  - **Start**: multi-select clips, then choose "Paste as Queue". The order is the order you clicked them. The history window closes.
  - **Paste next**: a global "Paste Next" shortcut (default ⌃⌥⌘G, can be rebound; ⌃⌥⌘N already belongs to Scratchpad) pastes the next clip into the front app and advances.
  - **Counter**: a small island notice, or a HUD when the island is off, shows "2 of 5" after each paste.
  - **End**: the queue ends after the last clip, on Esc pressed while the counter shows, or when "Paste as Queue" starts a new one. A clip deleted from history while queued is skipped.
- **Per-clip global shortcuts**:
  - A pinned clip can be given a global key combination that pastes it into the front app without opening history.
  - Combinations that clash with any Vorssaint shortcut, or that the system refuses, are rejected with the same warning shortcut fields show today.
  - Unpinning or deleting the clip releases its shortcut.
  - The sidebar has a "Shortcuts" row listing clips that have one.
- **Drag and drop**:
  - **Out**: clips drag out of the quick window (rows and grid) and the island page, as rich text, plain text, image or file URLs, matching what pasting would produce.
  - **In**: files, images, links and text dropped onto the quick window or the island clipboard page become history clips, with source "Dropped".

## User Stories

1. As a writer, I want to tag clips with colored tags like "Personal" and "Project", so that clips from one project stay together across days.
2. As a user, I want a clip to carry more than one tag, so that a value used in two projects shows up under both.
3. As a user, I want tagged clips to survive the item limit and the retention period, so that tagging a clip is enough to keep it.
4. As a user, I want to rename or recolor a tag in one place, so that every clip under it updates at once.
5. As a user, I want deleting a tag to tell me how many clips it would let go before it changes anything, so that tidying tags never loses content I didn't agree to.
6. As a user, I want a sidebar listing types, tags and source apps with counts, so that I can see at a glance what is in my history.
7. As a user, I want to filter history to images only, so that I can find a screenshot without scrolling past text.
8. As a user, I want to filter history to the clips that came from one app, like Chrome or Xcode, so that I can find something by where I copied it.
9. As a user, I want the sidebar filter to combine with search, so that I can search only within links, or only within one tag.
10. As a user, I want pinned clips to stay at the top of any filtered view, so that my favorites never disappear behind a filter.
11. As a user, I want to sort history by first copied, most used or title, so that I can find long-lived or frequently reused clips.
12. As a user, I want to switch the quick window between rows and a grid, so that I can read text in rows and spot images in a grid.
13. As a user, I want the sidebar to collapse, so that the quick window stays compact when I just want to pick and paste.
14. As a user, I want the window to remember the sidebar state, the density and the sort order, so that it opens the way I left it.
15. As a user, I want to give a clip a title, so that a long snippet shows as "Weekly report template" instead of its first line.
16. As a user, I want search to match clip titles, so that I can find a clip by the name I gave it.
17. As a user, I want formatted text I copy to paste back with its formatting from history, so that history behaves like ⌘V.
18. As a user, I want a quick way to paste a formatted clip as plain text, so that I can drop it into a chat box or code editor cleanly.
19. As a user, I want the preview to show a rich-text clip formatted, with a toggle for its plain text, so that I know what will paste.
20. As a user, I want to search for words that appear inside screenshots and copied images, so that I can find an image by its content.
21. As a user, I want QR codes in copied images read automatically, so that I can open a QR link from history without my phone.
22. As a user, I want "Copy Text" on an image to be instant, so that I don't wait for OCR to run again.
23. As a user, I want screenshots I take with Vorssaint to appear in history even when saved to a file, so that every capture is one shortcut away.
24. As a user filling a form, I want to select several clips and paste them one after another with a single shortcut, so that I don't reopen history for each field.
25. As a user, I want the paste queue to follow the order I clicked the clips in, so that the values land in the fields I planned.
26. As a user, I want a counter showing my place in the queue, so that I know how many values are left.
27. As a user, I want to stop a paste queue with Esc, so that a mistake doesn't keep pasting.
28. As a user, I want a queue to skip a clip I deleted, so that the queue never pastes something stale or errors out.
29. As a user, I want to bind a global shortcut to a pinned clip, so that my email signature or address pastes in any app without opening history.
30. As a user, I want a shortcut that clashes with another Vorssaint shortcut to be refused with a clear message, so that I never break an existing shortcut.
31. As a user, I want a clip's shortcut released when I unpin or delete it, so that no dead shortcut keeps eating keystrokes.
32. As a user, I want a list of clips that have shortcuts, so that I can review and change them.
33. As a user, I want to drag a clip from history into any app, so that I can place it exactly where I want without the clipboard.
34. As a user, I want to drag an image or file clip into Finder or Mail, so that it lands as a real image or file.
35. As a user, I want to drop files, images or text onto the history window or the island page, so that I can save things into history without copying them.
36. As a user, I want everything above to stay on my Mac, so that nothing about my clipboard leaves the machine.
37. As a user, I want concealed and transient clipboard content still never read, so that new features never weaken password-manager privacy.
38. As a user upgrading Vorssaint, I want my existing history, pins and descriptions kept as they are, so that new features never cost me data.
39. As a user of the island, I want the island clipboard page to support dragging clips out and dropping items in, so that it stays a first-class history surface.
40. As a user of the Command Bar, I want clipboard results to match titles and words inside images, so that Command Bar search finds the same clips as the history window.
41. As a non-English user, I want every new label in my language, so that the feature feels native in all 15 supported languages.
42. As a VoiceOver user, I want the sidebar, tags, sort menu, queue counter and drag sources to have accessible labels, so that I can use the library without sight.

## Implementation Decisions

**Data model and storage**
- The clip model gains optional fields:
  - title
  - tag ids
  - rich text payload, stored as RTF and/or HTML in a sidecar file per clip next to the existing image store, not inline in the history JSON
  - recognized image text and QR payloads
  - use count
  - first copied date
  - assigned shortcut
  - kind marker for screenshot and dropped clips
- All new fields decode as absent from old files, so existing history loads unchanged. The store format gets a version number for future migrations. The 96 MiB JSON cap and its pinned-first trimming keep applying, and tagged clips rank with pinned clips there.
- Tags are their own small collection: id, name, color, order. They are stored next to the history. Tag names are unique, compared case-insensitively.
- Rich sidecars are capped at 8 MiB per clip. Over the cap, the clip is kept as plain text only. Orphaned sidecars are cleaned up the same way orphaned images are today.
- Settings backups carry the new preferences (sidebar visibility, density, sort, queue shortcut) but still never the clips or their tags, matching today's rule that clipboard content stays on the Mac it was copied on.

**Modules**
- **ClipboardLibraryQuery** (deep, pure): takes the clip list, an active filter (type, tag, app or shortcuts), a search query and a sort order, and returns the ordered sections (pinned, then the rest). It also returns the sidebar counts. Every surface that lists clips goes through it: quick window, island page, menu bar module, Command Bar. That keeps one source of truth for filtering and ranking, and existing search ranking is reused.
- **ClipboardTags** (deep): create, rename, recolor, reorder and delete tags; assign and unassign tags on clips. It also answers "is this clip kept" (pinned or tagged), which replaces the pinned-only check in the limit and retention logic.
- **ClipboardRichText**:
  - Capture: reads RTF/HTML off the pasteboard when present and writes the sidecar.
  - Paste: decides formatted or plain from the modifier and writes the matching pasteboard types. Formatted writes include the plain string too, so apps that only take plain text still work.
  - Search keeps using the plain text.
- **ClipboardImageTextIndex**:
  - A serial background queue that runs Vision text recognition and barcode detection once per image clip, stores the result and re-indexes search.
  - Bounded: one image at a time, and images over 24 MP are scaled down as OCR does today.
  - Skips clips deleted while queued. Recognition is never sent anywhere.
  - Backfills existing image clips lazily, newest first.
- **ClipboardPasteQueue** (deep state machine): start with an ordered list of clip ids, then paste next, skip missing clips, and end. It emits progress for the counter. It owns the global Paste Next shortcut registration only while a queue is active, so the shortcut doesn't block other uses when idle.
- **ClipboardClipShortcuts**: registers global hotkeys for clips that have a shortcut. It validates combinations against the existing shortcut catalog and the system, and releases a hotkey on unpin or delete. Pasting goes through the same paste-into-front-app path as history today, with the same Accessibility and remote-desktop rules.
- **ClipboardDragBridge**:
  - Builds the drag item for a clip from the same pasteboard payload the paste path writes, so a drag and a paste never disagree.
  - Takes dropped items and runs them through the normal capture rules: size caps, images/files toggle, sensitive filter, concealed types.
- **Screenshot hook**: the screenshot feature posts the saved file of a finished capture. History adds it as an image clip when history and "save images and files" are on.
- **Quick window**: gains the collapsible sidebar (list layout and grid density), the sort menu and the density toggle. The full-width card shelf layout is unchanged apart from drag-out and rich text. Clips that have a title or tags show them on rows and tiles.
- **Island clipboard page**: gains drag-out, drop-in and the queue counter notice. The sidebar is not shown there, but its pinned-only filter goes through ClipboardLibraryQuery.

**Interaction details**
- Sidebar, density and sort state are remembered across launches.
- Sorting by Most used counts pastes and copies from history.
- The paste queue ends when the front app changes to Vorssaint or when the Mac locks, like other paste flows.
- New preferences get registered defaults:
  - sidebar shown
  - density rows
  - sort recent
  - image text indexing on
  - rich text capture on
  - Vorssaint screenshot capture on
  - Paste Next shortcut ⌃⌥⌘G
- Each new Settings row is listed in the Settings search directory, as the settings search coverage test requires.

**Fork policy**
- New behavior lives in new files. Shared upstream clipboard files only get the small hooks the new modules need, to keep upstream merges cheap. CHANGELOG and README are left untouched.

## Testing Decisions

- Good tests check external behavior: given clips, a filter and a sort, this is the order that comes out. Given a queue and a deleted clip, the next paste is that one. They never check internal state or view structure.
- **ClipboardLibraryQuery**:
  - every type filter, tag, app and shortcuts filter
  - filter plus search combinations
  - each sort order
  - pinned always first
  - sidebar counts
  - empty and huge lists
- **ClipboardTags**:
  - create and duplicate-name rejection
  - rename, recolor
  - delete: the tag leaves every clip, clips keep their place, and the confirmation counts exactly the clips the limit and retention then remove, checked against a relaunch
  - delete cancelled: an expired clip whose last tag it was stays tagged
  - multi-tag clips
  - tagged clips exempt from the limit and retention
- **ClipboardRichText**:
  - RTF and HTML capture
  - formatted vs plain paste payloads
  - the size cap falling back to plain
  - plain text always present in formatted writes
- **ClipboardImageTextIndex**:
  - stored text becomes searchable
  - QR link detected
  - a deleted clip skipped mid-queue
  - backfill order newest first; Vision is injected
- **ClipboardPasteQueue**:
  - click order kept
  - advance and end after the last clip
  - Esc ends it
  - a deleted clip is skipped
  - a new queue replaces the old one
  - the shortcut is registered only while active
- **ClipboardClipShortcuts**:
  - conflict rejection against the shortcut catalog
  - release on unpin and delete
  - only pinned clips can hold one
- **ClipboardDragBridge**: the drag payload equals the paste payload for each kind, and dropped content passes the capture rules.
- **Migration**: a history file from today's format loads with every clip, pin and description intact, and saves back in the new format.
- **Settings and defaults**: registered defaults for every new key, backup export coverage, settings search coverage, and strings filled for all 15 languages.
- **Prior art**: the existing clipboard history, notch clipboard page, transient paste and paste plain tests, the layout change sound tests for defaults and strings coverage, and the settings search coverage test. New suites register in the clipboard test group so `--test-suite=clipboard` runs them.

## Out of Scope

- On-device Apple Intelligence titles, summaries and search terms.
- A local MCP server for AI tools.
- Watching the system screenshots folder for captures made with ⌘⇧3/4/5 or the Screenshot app.
- A separate standalone Library window.
- Dropping a file on the island to AirDrop or message it. Vorssaint's Shelf already covers holding and sharing dropped files.
- Sync across devices, encryption at rest, and export or import of history.
- Fuzzy or regex search, and text transforms (case changes, trimming).
- Changes to Text Snippets. Linkhiv's inline text expansion already exists in Vorssaint as Text Snippets.

## Further Notes

- Source of the comparison: linkhiv.com feature page, FAQ and tutorials index, read 2026-12-08. The page is client-rendered, so it was read through a headless browser render.
- Pricing tiers on Linkhiv (Standard Weekly US$2.99/week, Pro Lifetime US$79) gate nothing that matters here. Every feature in this PRD is free in Vorssaint like the rest of the app.
- Universal Clipboard copies already reach history today, as they do in Linkhiv, because both read the Mac pasteboard.
- Vorssaint keeps features it has and Linkhiv does not mention:
  - colors with swatches, JSON pretty-print and spreadsheet cells
  - the sensitive-text filter and auto clear
  - remote desktop safe paste
  - the card shelf, the menu bar latest copy and Command Bar integration
