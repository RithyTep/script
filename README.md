# translate_script.sh

A small helper script to manage and auto-translate locale JSON files based on an English source (`en.json`). The script uses `curl` against the Google Translate public translate endpoint and `jq` for JSON manipulation.

Files

- `translate_script.sh` — main script

Prerequisites

- macOS / Linux with bash
- `jq` ([https://stedolan.github.io/jq/](https://stedolan.github.io/jq/))
- `curl`

Quick usage

Interactive mode (recommended for occasional edits):

```bash
# Runs the script in interactive mode; you'll be prompted to add a single key or a batch
./translate_script.sh
```

CLI mode (good for automation):

```bash
# Provide comma-separated pairs: "key value". Keys should not contain spaces.
./translate_script.sh "login Login,signup Sign up"
```

Behavior

- Default `SOURCE_FILE` is `en.json`. Default `LOCALE_DIR` is `./packages/config-locale` (relative to the script).
- When adding a new key the script:
  - Adds the key/value to `en.json`.
  - Detects other `*.json` files in `LOCALE_DIR` and maps filenames to language codes via `get_lang_code()`.
  - For supported languages, it translates the English value and appends the translated key/value to that language file.
- The script edits JSON files in-place.

Notes & recommendations

- Back up your locale files before running the script in bulk (for example, `cp -r ./packages/config-locale ./packages/config-locale.bak`).
- The script assumes simple flat JSON key/value files (no nested objects). If your locale format is nested, test carefully.
- Language mapping is implemented in the `get_lang_code()` function inside the script. Edit that mapping if you use different filenames or locales.
- CLI mode expects each pair as `key value` and pairs separated by commas. Keys should not contain spaces; values may contain spaces.

Troubleshooting

- "Error: jq is required but not installed" — install `jq` via Homebrew: `brew install jq`.
- "Error: Locale directory not found" — ensure `LOCALE_DIR` exists or edit the script variables at the top.

Possible improvements

- Add automatic backups before modifying files.
- Add a `--help` or `--backup` flag.
