#!/bin/bash
# translate_script.sh - Manage and auto-translate locale JSON files
#
# Usage:
#   ./translate_script.sh                # interactive mode (add single or batch)
#   ./translate_script.sh "key value"    # CLI mode: comma-separated pairs: "key1 value1,key2 value2"
#
# Examples:
#   ./translate_script.sh
#   ./translate_script.sh "login Login,signup Sign up"
#
# Requirements:
#   - jq (https://stedolan.github.io/jq/)
#   - curl
#
# Notes:
#   - SOURCE_FILE defaults to `en.json`; LOCALE_DIR defaults to `./packages/config-locale`.
#   - Language mapping for files is defined in the `get_lang_code()` function.
#   - The script edits JSON files in-place; consider backing up files before running.
#   - CLI mode expects comma-separated "key value" pairs. Keys should not contain spaces.
#
# Exit codes: 0 = success; 1 = error (missing deps, invalid input, missing locale dir)

SOURCE_FILE="en.json"
LOCALE_DIR="./packages/config-locale"

check_command() {
  if ! command -v "$1" &> /dev/null; then
    echo "Error: $1 is required but not installed. Please install it."
    exit 1
  fi
}

get_lang_code() {
  case "$1" in
    "bn_BD.json") echo "bn" ;;
    "cn_MY.json") echo "ms" ;;
    "de_DE.json") echo "de" ;;
    "es_ES.json") echo "es" ;;
    "fr_FR.json") echo "fr" ;;
    "ht_HT.json") echo "ht" ;;
    "id_ID.json") echo "id" ;;
    "ja_JP.json") echo "ja" ;;
    "km_KH.json") echo "km" ;;
    "ko_KR.json") echo "ko" ;;
    "my_MM.json") echo "my" ;;
    "ne_NP.json") echo "ne" ;;
    "pt_BR.json") echo "pt" ;;
    "ru_RU.json") echo "ru" ;;
    "sw_TZ.json") echo "sw" ;;
    "th_TH.json") echo "th" ;;
    "tr_TR.json") echo "tr" ;;
    "vi_VN.json") echo "vi" ;;
    "zh_CN.json") echo "zh" ;;
    "zh_TW.json") echo "zh" ;;
    *) echo "" ;;
  esac
}

urlencode() {
  local string="$1"
  local encoded=""
  local i
  for (( i=0; i<${#string}; i++ )); do
    local c="${string:$i:1}"
    case "$c" in
      [a-zA-Z0-9.~_-]) encoded="$encoded$c" ;;
      *) printf -v encoded '%s%%%02X' "$encoded" "'$c" ;;
    esac
  done
  echo "$encoded"
}

translate_text() {
  local text="$1"
  local target_lang="$2"
  local encoded_text
  encoded_text=$(urlencode "$text")
  local response
  response=$(curl -sSL "https://translate.googleapis.com/translate_a/single?client=gtx&sl=en&tl=${target_lang}&dt=t&q=${encoded_text}")
  local translated
  translated=$(echo "$response" | jq -r '.[0][0][0]' 2>/dev/null)
  if [ -n "$translated" ] && [ "$translated" != "null" ]; then
    echo "$translated"
    return 0
  fi
  echo "$text"
  return 0
}

add_single_key() {
  local new_key="$1"
  local new_value="$2"

  if [ -z "$new_key" ] || [ -z "$new_value" ]; then
    echo "Error: Key and value cannot be empty. Skipping."
    return 1
  fi

  echo "Adding key '$new_key' with value '$new_value'..."

  local tmp_source
  tmp_source=$(mktemp)
  jq --arg k "$new_key" --arg v "$new_value" '. + {($k): $v}' "$SOURCE_FILE" > "$tmp_source" && mv "$tmp_source" "$SOURCE_FILE"
  echo "  -> Added to $SOURCE_FILE"

  for lang_file in *.json; do
    if [ "$lang_file" = "$SOURCE_FILE" ] || [ "$lang_file" = "package.json" ]; then
      continue
    fi

    target_lang=$(get_lang_code "$lang_file")
    if [ -z "$target_lang" ]; then
      echo "  -> Skipping $lang_file: Unsupported language code."
      continue
    fi

    if jq -e --arg k "$new_key" 'has($k)' "$lang_file" &>/dev/null; then
      echo "  -> Key '$new_key' already exists in $lang_file. Skipping."
      continue
    fi

    echo "  -> Translating for $lang_file (lang: $target_lang)..."
    translated_value=$(translate_text "$new_value" "$target_lang")
  local tmp_target
  tmp_target=$(mktemp)
  jq --arg k "$new_key" --arg v "$translated_value" '. + {($k): $v}' "$lang_file" > "$tmp_target" && mv "$tmp_target" "$lang_file"
    echo "  -> Added to $lang_file"
    sleep 0.01
  done
}

add_new_key_from_input() {
  echo "--- Add Single New Translation Key ---"
  read -p "Enter the new key (e.g., 'login'): " new_key
  read -p "Enter the English value for '$new_key': " new_value
  add_single_key "$new_key" "$new_value"
  echo "Done adding and translating new key."
}

batch_translate_from_raw_input() {
  echo "--- Batch Translate from Raw Input ---"
  echo "Paste your 'key: value' pairs below. Press Enter on an empty line when done."
  local input_lines=()
  while IFS= read -r line; do
    [[ -z "$line" ]] && break
    input_lines+=("$line")
  done

  if [ ${#input_lines[@]} -eq 0 ]; then
    echo "No input provided. Aborting."
    return 1
  fi

  for entry in "${input_lines[@]}"; do
    _key="${entry%%:*}"
    _value="${entry#*:}"
    _key=$(echo "$_key" | xargs)
    _value=$(echo "$_value" | xargs)
    if [ -n "$_key" ] && [ -n "$_value" ]; then
      echo ""
      add_single_key "$_key" "$_value"
    else
      echo "Warning: Invalid format: '$entry'. Skipping."
    fi
  done

  echo "Done batch translations."
}

check_command jq
check_command curl

if [ ! -d "$LOCALE_DIR" ]; then
  echo "Error: Locale directory not found at $LOCALE_DIR"
  exit 1
fi

cd "$LOCALE_DIR" || { echo "Error: Could not navigate to locale directory '$LOCALE_DIR'"; exit 1; }

if [ $# -ge 1 ]; then
  echo "--- CLI Mode: Batch translation via arguments ---"
  all_args="$*"
  IFS=',' read -ra pairs <<< "$all_args"
  for pair in "${pairs[@]}"; do
    trimmed=$(echo "$pair" | xargs)
    key="${trimmed%% *}"
    value="${trimmed#* }"
    if [ -n "$key" ] && [ -n "$value" ] && [ "$key" != "$value" ]; then
      add_single_key "$key" "$value"
    else
      echo "  -> Skipping invalid pair: $pair"
    fi
  done
  echo "Done (CLI mode)."
  exit 0
fi

echo "--- Locale Translation Management ---"
echo "Select an option:"
echo "1) Add a single translate"
echo "2) Batch translate"
read -p "Enter your choice (1 or 2): " choice
case "$choice" in
  1) add_new_key_from_input ;;
  2) batch_translate_from_raw_input ;;
  *) echo "Invalid choice. Exiting." ; exit 1 ;;
esac

echo "Script finished."
