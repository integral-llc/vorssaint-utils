# PRD-0002: Clipboard History parity with Linkhiv - Tasks

Derived from [prd.md](./prd.md). Update as implementation progresses. Phases are ordered so each one ships on its own.

## Tasks

### Phase 1: data model and query
- [x] Versioned history store; optional clip fields (title, tag ids, use count, first copied); old files load unchanged (clip model, store). Rich sidecar ref, image text, QR payloads, shortcut and kind land with their phases
- [x] Migration test: today's history file loads with every clip, pin and description intact (tests)
- [x] ClipboardLibraryQuery: type/tag/app/pinned filters, search combined, sort orders, pinned first, sidebar counts (new module). Shortcuts filter lands with Phase 5
- [x] Route quick window, island page and menu bar module listing through ClipboardLibraryQuery (surfaces). Command Bar keeps the shared search index, which now reads titles

### Phase 2: tags and titles
- [x] ClipboardTags: create, rename, recolor, reorder, multi-tag assignment; delete in place behind a confirmation counting the clips the limits then remove, cancel changes nothing (new module)
- [x] "Is kept" rule (pinned or tagged) replaces pinned-only in limit, retention and 96 MiB trimming (retention logic)
- [x] Clip title: edit in preview, shown on rows/tiles/island, searched, Title A-Z sort (clip editing, surfaces)
- [x] Tag context menu and tag chips on rows, tiles and island entries (surfaces)

### Phase 3: library UI in the quick window
- [x] Collapsible sidebar: Types, Tags, Apps, with counts (quick window). Rich text type lands with Phase 4, Shortcuts with Phase 5
- [x] Sort menu: Recently copied, First copied, Most used, Title A-Z (quick window)
- [x] Rows / grid density toggle (quick window)
- [x] Remember sidebar, density and sort across launches; registered defaults; backup coverage (defaults)
- [x] Settings rows plus Settings search directory entries (settings)

### Phase 4: capture gaps
- [x] ClipboardRichText: RTF/HTML capture to sidecar, 8 MiB cap, orphan cleanup (new module, store)
- [x] Formatted paste by default, ⌥ variants paste plain (decision: Option, not Shift), formatted writes include plain string (paste path)
- [x] Rich text preview with plain toggle; "Rich text" kind label (preview)
- [x] ClipboardImageTextIndex: Vision text and QR once per image, stored, searched, lazy newest-first backfill (new module)
- [x] "Copy Text" reuses stored text; QR link "Open link" action (preview)
- [x] Vorssaint screenshot hook: saved captures join history as Screenshot clips (screenshot feature, history)

### Phase 5: paste power tools
- [x] ClipboardPasteQueue: start from multi-selection in click order, Paste Next (⌃⌥⌘G), skip deleted, end on last/Esc/new queue/lock (new module)
- [x] Queue counter on the island, HUD fallback when the island is off (island, HUD)
- [x] ClipboardClipShortcuts: global hotkey per pinned clip, conflict check against the shortcut catalog, release on unpin/delete (new module)
- [x] Shortcut recorder in clip preview; "Shortcuts" sidebar row (quick window)
- [x] ClipboardDragBridge: drag out from quick window and island with the paste payload; drop in through capture rules (new module, surfaces)

### Phase 6: finish
- [x] Strings for all 15 languages; VoiceOver labels on sidebar, tags, sort, counter, drag sources (strings, accessibility)
- [x] Release build with no warnings, full test suite, selftest (verification)

## Discovered During Implementation

- [x] Phase 3: move quick-window selection (`filteredQuickEntries`, ⌘1-9) onto ClipboardLibraryQuery together with the filter and sort state, so keys and the visible list stay one order once non-default filters exist
- [x] Phase 3: a Tags management place in the sidebar: + creates a tag, each tag row's menu renames, recolors, reorders and deletes
