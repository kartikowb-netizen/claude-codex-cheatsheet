# Wiki Index

Master catalog of distilled wiki pages. Claude and Codex read this to decide which pages are relevant to a question before drilling deeper.

## Concepts
_(none yet — will populate as sources are ingested)_

## Entities
_(none yet)_

## Sources
_(none yet — drop files into `.raw/` and tell Claude to ingest them)_

## How to use this vault

1. Drop sources into `.raw/` (articles, PDFs, screenshots, meeting notes, decision docs).
2. Ask Claude: `ingest <filename>` — or `ingest all of these` for a batch. Claude reads the raw file, creates distilled wiki pages, and updates this index.
3. Ask any question — Claude reads this index, loads 2-3 relevant pages, and synthesizes an answer. Never re-reads raw unless necessary.
4. Every 10-15 ingests, run `lint the wiki` to catch orphans and dead links.
5. Session memory lives in `hot.md`, auto-updated at session end.
