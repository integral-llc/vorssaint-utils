# PRD-0002: Clipboard History parity with Linkhiv - Decision Log

Running log of decisions, scope changes, and clarifications made after the PRD was created.

| Date       | Decision | Context / Reason |
|------------|----------|------------------|
| 2026-12-08 | Initial PRD created as a gap analysis, not a new feature | Vorssaint already ships Clipboard History; the PRD covers only what Linkhiv has and Vorssaint lacks |
| 2026-12-08 | Scope: library and organizing, capture gaps, paste power tools | User choice. Apple Intelligence and the local MCP server are out |
| 2026-12-08 | Extend the existing quick window with a sidebar instead of adding a Library window | User choice. One surface to learn |
| 2026-12-08 | Screenshots: only captures taken with Vorssaint's tool join history | User choice. No watching of the system screenshots folder |
| 2026-12-08 | Rich text pastes with formatting by default; ⇧ variants paste plain | User choice. Matches a normal ⌘V |
| 2026-12-08 | Paste queue is filled from a multi-selection, in click order | User choice |
| 2026-12-08 | Per-clip shortcuts are global hotkeys, pinned clips only | User choice |
| 2026-12-08 | Many tags per clip; tagged clips are kept like pinned ones | User choice. Tagging never silently loses a clip |
| 2026-12-08 | Paste Next defaults to ⌃⌥⌘G | ⌃⌥⌘N belongs to Scratchpad; G is free on the ⌃⌥⌘ layer (free now: A, F, G, J, X, Y) |
| 2026-12-08 | Implementation runs phase by phase; this run covers Phases 1-2 only, then stops for review | User choice. Foundation (model, query, tags, titles) reviewed before UI work |
| 2026-12-08 | ClipboardHistory.json stays a plain JSON array; the schema version and the tags live in a new ClipboardLibrary.json beside it | An envelope would make an older build fail to decode, load empty and overwrite the file on its next save, wiping history on rollback |
| 2026-12-08 | One local commit per finished, green phase; no push | User choice |
| 2026-12-08 | Clip fields land with the phase that writes them; Phase 1 adds title, tags, use count, first copied | A decode-if-present field costs nothing to add later, and an unwritten field is dead code |
| 2026-12-08 | Tagged clips keep their place in the list; kept clips only get first claim on the limit, retention and the 96 MiB file budget | Moving tagged clips above recent ones would reorder the history on every save and relaunch |
| 2026-12-08 | Untagging one clip by hand moves it to the top of the recent clips, counted as used now, like unpinning. Deleting a tag moves no clip; its confirmation states how many clips the limit and retention then remove | Refreshing every clip of a deleted tag would push the newest recent clips out instead, silently |
| 2026-12-08 | Launch never takes tag ids off clips. An id the library lacks comes back as a gray "Recovered N" tag | Pruning released every tagged clip to the item limit at launch, so a missing or damaged library file deleted clips (review finding) |
| 2026-12-08 | "Clear unpinned" spares tagged clips, like pinned ones; the confirmation says so in all languages | User decision: tagged means kept everywhere, one rule |
| 2026-12-08 | Tag names are unique case-insensitively, at most 32 characters; titles one line, at most 80 | PRD caps; 32 keeps chips and menus readable |
| 2026-12-08 | Tag management (rename, recolor, reorder, delete) lives in each clip's Tags > Edit Tags menu until the Phase 3 sidebar | No Settings rows needed; every surface with a clip menu reaches it |
| 2026-12-08 | A library file from a newer schema, or one that exists but cannot be read, is read-only for the launch. An undecodable file is set aside under a unique ClipboardLibrary.unreadable-*.json name | A downgrade or I/O error never destroys tags; a damaged file never blocks tagging |
| 2026-12-08 | Malformed library fields on a clip decode as absent | One bad value would otherwise fail the whole history decode and the next save would empty it |
| 2026-12-08 | A downgrade keeps every clip readable but an older build drops titles, tags, use counts and first copy dates on its next save, and trims tagged clips as recent | Accepted cost of keeping the plain array; stated in release notes for the fork |
| 2026-12-08 | Title edits go through a prompt (context menu and the preview header button), not an inline field | The quick window's key monitor claims Return from field editors, so an inline field would paste the clip |
| 2026-12-08 | Command Bar is not routed through the query; it shares the search index, which reads titles | Same results with no change to CommandBarService |
| 2026-12-08 | The sidebar filter resets to All on every opening; sidebar, density and sort are remembered | The window's main job is pasting the latest copy; a remembered filter would hide it and make ⌘1 paste something else |
| 2026-12-08 | Sidebar, sort and density apply to the list layout only; the card shelf keeps the history's order | PRD: the shelf layout is unchanged |
| 2026-12-08 | Library state lives in a new ClipboardQuickLibrary; the service's `filteredQuickEntries` reads its listing | Selection, arrow keys, ⌘1-9, shift-click and select all already go through `filteredQuickEntries`, so one hook keeps all of them in the shown order |
| 2026-12-08 | The grid keeps Pinned and Recent as separate blocks; up and down move by visual row across them | PRD: pinned stays a section in every view; a flat index step would land on the wrong tile after a short pinned row |
| 2026-12-08 | In the grid the side arrows move tiles only while the search field is empty | Otherwise they belong to the field's caret, as in the rows |
| 2026-12-08 | The sidebar adds 180 pt beside the list instead of taking it from the list | The footer's batch actions need the list's existing minimum width |
| 2026-12-08 | Move Up and Move Down are disabled while filtered or sorted | They swap neighbors in the history's own order, which a filtered or sorted list does not show |
| 2026-12-08 | A filter whose sidebar row disappears (deleted tag, app with no clips left) falls back to All | An empty list with no highlighted row gives no way back |
| 2026-12-09 | Plain paste uses Option: ⌥Return, ⌥click, ⌥⌘1-9 and a "Paste as Plain Text" menu item; every Shift gesture keeps its meaning | User choice. ⇧Return already copies without pasting and ⇧click extends the selection |
| 2026-12-09 | Saving a text edit drops the clip's formatting and its sidecar | User choice. The formatting belongs to the old words |
| 2026-12-09 | One sidecar per formatted clip, a binary plist of RTF and HTML, at most 8 MiB together | Formatting stays out of the history file, so it never competes with kept clips for the 96 MiB budget |
| 2026-12-09 | The latest copy decides how a clip pastes: copied again without formatting, it pastes plain | Matches what the person just copied |
| 2026-12-09 | Batches paste as before (rich join of the parts), without per-clip sidecars | Merging several RTF/HTML documents is out of Phase 4 scope |
| 2026-12-09 | Image text is stored on the clip, at most 20,000 characters; a longer read is search-only and Copy Text reads the picture again | Bounds the history file; Copy Text never copies part of a picture's text |
| 2026-12-09 | A pinned or tagged picture whose text would push kept clips out of the file stores only a "read" mark | Same rule as reuse records: kept clips are never lost to metadata |
| 2026-12-09 | The index keeps no queue: each turn takes the newest unread picture from the history as it is | Deleted clips are skipped and new copies jump the backfill without bookkeeping |
| 2026-12-09 | A picture that fails to read is retried next launch, not in the same session | A moved file would otherwise loop |
| 2026-12-09 | Only saved, not copied, Vorssaint captures are added by the hook; trashing a capture from its preview removes its clip unless it was pinned or tagged since | A copied capture already arrives through the pasteboard |
| 2026-12-09 | While the Shelf takes island drops (Files module and Shelf on), the island clipboard page registers no drop target; the quick window still takes drops | The Shelf canvas accepts files, text, links and images; a SwiftUI target on the page would answer every drag first. Routing by the page under the pointer is a follow-up (Codex review 2026-12-09) |
