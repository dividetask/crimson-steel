# Session Summary

At the end of a sitting the DM files what was played under a **Session** ([chronicle_design.md](../common/chronicle/chronicle_design.md) → Sessions) and writes its **Session Summary** note, all on one page.

## Starting one

The web **Notes** page has a **Session Summary** button to the right of the Chapter tabs. It asks *Start a Session Summary?* and then opens `/notes/session-summary`. Nothing is saved until the page is submitted.

## The page

1. **Session date** — the real-world day the Session was played. A dropdown of today (picked) and the 7 days either side, written *Friday November 3rd*; **Other date…** shows a date field for any other day.
2. **Notes**, then **Scenes** ([scenes.md](scenes.md)) — every **active** DM Note and Scene, in Notes order. Characters of Interest and notes a player wrote are left out. Each row has:
   - a checkbox beside the title that selects it for the Session (**Select all** / **Select none** above the list);
   - a **Public** checkbox (`shared`);
   - the **Public** and **DM only** texts, in large boxes.
3. **Summary note** — the Public and DM only texts of the new Session Summary.
4. **Submit Session Summary**, and **Cancel** (back to Notes, nothing saved).

## Submitting

One save does all of it:

1. every row's Public checkbox and texts are saved, selected or not;
2. the selected rows are filed under the new Session and made **inactive**;
3. a Note titled *Session Summary Friday November 3rd* (the year is left out) is added to the Current Chapter: **public**, inactive, with the two summary texts.

The DM is then back on the Notes page. There, each filed Entry and the Session Summary carry a **Session: Friday November 3rd** tag.

A Scene made inactive this way while it is the current Scene stays the current Scene ([scenes.md](scenes.md)).

## Data

- Chronicle state: `sessions` — `[{ id, date, entry_ids, summary_entry_id }]`, `date` as `YYYY-MM-DD` — and `next_session_id`.
- `GET /notes/session-summary` — the page.
- `POST /chronicle/session-summary` — `date` (`YYYY-MM-DD`, or `other` with `other_date`), `entries[<id>][selected|shared|public_description|dm_description]`, `summary_public`, `summary_dm`. 400 without a readable date. Rows that are not a DM Note or a Scene are ignored.
