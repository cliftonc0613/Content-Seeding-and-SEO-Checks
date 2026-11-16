# shared-scripts

Reusable, zero-dependency Node scripts for Astro local-business sites. Config-driven so you don't edit the scripts themselves per project.

Requires Node 18+ (uses native `fetch`) and no npm install — plain `.mjs`, no dependencies.

## Install into a project

```bash
./install.sh /path/to/astro-project
```

This copies everything into `<project>/scripts/` and drops a starter config next to it (only if one doesn't already exist there). Options:

```bash
./install.sh /path/to/astro-project --county-map-only
./install.sh /path/to/astro-project --seo-checks-only
./install.sh /path/to/astro-project --seed-only
./install.sh /path/to/astro-project --placeholder-audit-only
```

Or copy files by hand — nothing here needs to live in this specific folder.

---

## 1. `generate-county-map.mjs`

Builds an interactive SVG county map + a `countyPaths.ts` data file (for an Astro `CountyMap` component) from US Census county GeoJSON, given a list of counties and city coordinates.

### Setup

1. Edit `scripts/county-map.config.json` (installed for you, or copy `county-map.config.example.json`):
   - `state` — 2-digit state FIPS code (SC = `"45"`; [full list](https://www.census.gov/library/reference/code-lists/ansi/ansi-codes-for-states.html))
   - `counties` — county `NAME` values to include
   - `fills` — optional per-county color map (auto-generated green ramp if omitted)
   - `cities` — per-county array of `{ name, lat, lng }` to plot as dots
   - `labelOverrides` — optional manual `{x, y}` label position for counties whose auto-placed centroid label looks wrong
   - `outSvg` / `outTs` — output paths, relative to wherever you run the script from

2. Run it:

```bash
node scripts/generate-county-map.mjs --config scripts/county-map.config.json
```

`--out-svg` / `--out-ts` / `--state` / `--counties` on the command line override the config file if you want to generate a variant without editing it.

3. Your Astro `CountyMap` component imports `COUNTY_PATHS` and `SVG_VIEWBOX` from the generated `countyPaths.ts` and renders the paths/labels/dots. (This script only generates data — bring or write your own component.)

Re-run any time county/city data changes. The output files are marked generated — don't hand-edit them.

**`/county-map`** (`.claude/commands/county-map.md`) does the setup for you. It reads the site's service areas (name, county, lat, lng), writes `county-map.config.json` from them with the brand colors, runs the generator, checks that every county and city made it onto the map, and offers to create a `CountyMap.astro` component. `install.sh --county-map-only` copies the command into the project.

---

## 2. `seo-checks/` — build-output SEO validators

Four checks that catch issues that show up when a template generates many pages (title/description length, duplicate titles/descriptions across pages, duplicate intro paragraphs on combo pages, thin content). They **replicate your title/description generation logic** rather than importing it, because plain Node can't import `.astro` files or resolve most bundler path aliases — so all of the actual per-project logic (how a title is built, which fields exist, URL structure) lives in **your own config module**, not in these scripts.

| Script | Checks | Needs a build first? |
|---|---|---|
| `check-word-count.mjs` | Minimum word count per page (extracted from `<main>`) | Yes (`dist/`) |
| `check-metadata-lengths.mjs` | Title 50–60 chars / description 70–160 chars (configurable) | No |
| `check-page-uniqueness.mjs` | No two pages share a title or description | No |
| `check-intro-uniqueness.mjs` | Combo-page intros are unique per axis + link to a sibling page | Yes (`dist/`) |

### Setup

1. Copy `seo-checks.config.example.mjs` to `seo-checks.config.mjs` (installed for you) and edit it:
   - Import your own data files (services, areas, business info, etc.)
   - Write `pageGroups()` — returns `[{ pageType, label, title, description }, ...]` for every generated page, using the *same* title/description logic your `.astro` templates use. Feeds `check-metadata-lengths` and `check-page-uniqueness`.
   - Set `distDir` / `minWords` / `expectedCount` for `check-word-count`.
   - Write `combos()` + `introPattern` (+ optional `linkPattern`/`validLink`) for `check-intro-uniqueness`, if you have combo pages with intro paragraphs to validate.
   - `expectedCount` fields make every check fail loudly if your build output shape changes, instead of silently checking zero pages.

2. Run whichever checks apply to your project:

```bash
node scripts/seo-checks/check-metadata-lengths.mjs --config scripts/seo-checks.config.mjs
node scripts/seo-checks/check-page-uniqueness.mjs   --config scripts/seo-checks.config.mjs

npm run build   # word-count and intro-uniqueness read from dist/
node scripts/seo-checks/check-word-count.mjs        --config scripts/seo-checks.config.mjs
node scripts/seo-checks/check-intro-uniqueness.mjs  --config scripts/seo-checks.config.mjs
```

3. Wire into `package.json` if you want them as part of your normal build/CI:

```json
{
  "scripts": {
    "seo:lengths": "node scripts/seo-checks/check-metadata-lengths.mjs --config scripts/seo-checks.config.mjs",
    "seo:unique": "node scripts/seo-checks/check-page-uniqueness.mjs --config scripts/seo-checks.config.mjs",
    "seo:words": "node scripts/seo-checks/check-word-count.mjs --config scripts/seo-checks.config.mjs",
    "seo:intros": "node scripts/seo-checks/check-intro-uniqueness.mjs --config scripts/seo-checks.config.mjs",
    "seo:check": "npm run seo:lengths && npm run seo:unique && npm run build && npm run seo:words && npm run seo:intros"
  }
}
```

### If your project doesn't have combo pages / a `<main>` word-count target

Only wire up the checks that apply — e.g. a project without combo pages skips `check-intro-uniqueness.mjs` and the `combos`/`introPattern` config fields entirely.

Run them from Claude Code with `/seo-check`. It runs the build and all four checks, explains each failure, and offers fixes. It won't change any file until you agree. The command is in `.claude/commands/seo-check.md`, and `install.sh --seo-checks-only` copies it into a project. If a project has no `scripts/seo-checks.config.mjs`, the command writes one from the project's own data files.

---

## 3. `seed/` + `/seed-page`: content seeding

Seeds a site's pages with researched, SEO-focused content. There are two parts.

**`seed/seed-scan.mjs`** reads the site's data files and built pages and reports which pages are empty, thin, use placeholders, or are missing recommended content. It does not change anything.

```bash
node seed/seed-scan.mjs --project /path/to/site              # summary + every page with gaps
node seed/seed-scan.mjs --project . --type city              # one page type
node seed/seed-scan.mjs --project . --page woodruff --all --optional   # every field of one page
node seed/seed-scan.mjs --project . --json                   # also writes seed-drafts/_scan.json
```

- Page types: `home`, `service`, `city`, `highway`, `combo`, `blog`, `static`.
- Page status: ✗ empty, ! required gaps, · recommended gaps only, ✓ complete.
- Run `npm run build` first so it can check the word count of each built page.
- It loads the `.ts` data files with the site's own esbuild (every Astro project has it), so nothing needs installing here.

**`seed/seed.config.mjs`** maps each page type to its data source, the fields it needs, and a research recipe. It works as-is for sites built from the astro-business-builder template. For a site with a different structure, copy it to `<project>/scripts/seed.config.mjs` and edit that copy. The scanner uses the project copy when one exists. Page files that no type claims are listed as "not covered" so new page types don't slip through.

**`/seed-page`** (`.claude/commands/seed-page.md`) is the Claude Code command that does the work:

1. Scan.
2. Read the site's rules: business profile, `claims_to_avoid`, voice and templates.
3. Research with OpenSEO and Firecrawl (WebFetch and WebSearch as the backup if Firecrawl fails), logging every fact with its source in `knowledge/research/`.
4. Write drafts to `seed-drafts/{type}/{id}.md`.
5. After your approval, apply them to the data files.
6. Build, re-scan, run the seo-checks, and commit.

```
/seed-page woodruff-sc
/seed-page --type service --project ~/web-apps/Rank_Rent/Towing/towing-greer-sc
/seed-page home --refresh
```

By default it only fills gaps, stops for review before applying, and does at most 5 pages per run.

---

## 4. `/placeholder-audit`: placeholder contact details

`.claude/commands/placeholder-audit.md` finds the fake values a site is built with (the 555-01xx phone number in every format, unconfirmed legal name, `TODO` and `__TOKEN__` text, empty business fields), lists every location, and replaces them in one pass once you give it the real values. It never invents a value, leaves the `__REVIEWS__` marker alone, and re-checks `dist/` after the rebuild. `install.sh --placeholder-audit-only` copies it into a project.

```
/placeholder-audit --report-only
/placeholder-audit --phone "(864) 555-0199"
```

---

## Provenance

Both tools were extracted and generalized from `PalmettoStateLocksmith/scripts/generate-county-map.mjs` and `PalmettoStateLocksmith/site/scripts/check-*.mjs`. That project's copies are intentionally left as project-specific originals (hardcoded data, no `--config` flag) — this folder is the reusable version for other projects.
