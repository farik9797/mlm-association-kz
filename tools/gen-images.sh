#!/usr/bin/env bash
# Генерация тематических изображений для сайта Ассоциации через Gemini Image API.
#
# Ключ берётся (в порядке приоритета):
#   1) переменная окружения GEMINI_API_KEY
#   2) строка вида GEMINI_API_KEY=... в password.md (файл в .gitignore)
# Значение ключа нигде не печатается.
#
# Запуск:  bash tools/gen-images.sh
# Результат: assets/photo-*.jpg

set -euo pipefail
cd "$(dirname "$0")/.."

KEY="${GEMINI_API_KEY:-}"
if [ -z "$KEY" ] && [ -f password.md ]; then
  # || true — иначе set -e обрывает скрипт до понятного сообщения ниже
  KEY=$(python3 tools/read_key.py) || true
fi

if [ -z "$KEY" ]; then
  echo "Ключ не найден. Добавьте GEMINI_API_KEY в окружение или строкой в password.md" >&2
  exit 1
fi

MODEL="${GEMINI_IMAGE_MODEL:-gemini-3-pro-image-preview}"
API="https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent"

# Общий стиль: фирменная палитра Ассоциации, документальная деловая съёмка, без текста в кадре.
STYLE='Photorealistic corporate documentary photograph, Kazakhstan business setting, Central Asian and mixed professionals in formal business attire, natural window light, deep navy blue (#082860) and teal (#0898C0) tones with warm golden (#E89808) accents, calm institutional mood, shallow depth of field, no text, no lettering, no logos, no watermarks, 16:9 editorial composition.'

gen () {
  local out="$1"; shift
  local prompt="$1"; shift
  echo "→ $out"
  local body
  body=$(python3 -c '
import json,sys
print(json.dumps({
  "contents":[{"parts":[{"text": sys.argv[1] + " " + sys.argv[2]}]}],
  "generationConfig":{"responseModalities":["IMAGE"]}
}))' "$prompt" "$STYLE")

  local resp_file
  resp_file=$(mktemp)
  curl -sS -X POST "$API" \
    -H "x-goog-api-key: ${KEY}" \
    -H "Content-Type: application/json" \
    -d "$body" -o "$resp_file"

  if python3 tools/extract_image.py "$resp_file" "$out"; then
    echo "  ✓ $out"
    rm -f "$resp_file"
  else
    echo "  ✗ $out — не получено" >&2
    rm -f "$resp_file"
    FAILED=$((FAILED + 1))
  fi
}

FAILED=0
mkdir -p assets

gen assets/photo-news-1.jpg \
  'Two business leaders shaking hands after signing a partnership agreement at a conference table, documents and folders on the table, modern office meeting room.'

gen assets/photo-news-2.jpg \
  'Wide view of an industry conference hall with a seated audience facing a speaker at a lectern, professional convention lighting, rows of delegates.'

gen assets/photo-news-3.jpg \
  'Close-up of a printed standards document and a pen on a polished meeting table, blurred professionals discussing in the background.'

gen assets/photo-way.jpg \
  'Round-table working session of an industry association: eight professionals in discussion around a large oval table, notebooks and water glasses, bright conference room.'

echo
if [ "$FAILED" -gt 0 ]; then
  echo "Не сгенерировано файлов: $FAILED (см. сообщения выше)" >&2
  exit 1
fi
echo "Готово. Проверьте assets/photo-*.jpg"
