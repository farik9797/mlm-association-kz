#!/usr/bin/env python3
"""Достаёт изображение из ответа Gemini Image API и сохраняет в файл.

Использование: extract_image.py <response.json> <output.jpg>
Код выхода 0 — файл записан, 1 — изображения нет (причина в stderr).
"""
import base64
import json
import sys


def main() -> int:
    resp_path, out_path = sys.argv[1], sys.argv[2]

    try:
        with open(resp_path, encoding="utf-8") as fh:
            data = json.load(fh)
    except json.JSONDecodeError as exc:
        head = open(resp_path, encoding="utf-8", errors="replace").read(300)
        print(f"  ответ не является JSON ({exc}): {head}", file=sys.stderr)
        return 1

    if "error" in data:
        err = data["error"]
        print(f"  API {err.get('code', '?')}: {err.get('message', '')[:300]}", file=sys.stderr)
        return 1

    for cand in data.get("candidates", []):
        for part in cand.get("content", {}).get("parts", []):
            inline = part.get("inlineData") or part.get("inline_data")
            if inline and inline.get("data"):
                with open(out_path, "wb") as fh:
                    fh.write(base64.b64decode(inline["data"]))
                return 0
        # изображения нет — покажем, почему модель его не вернула
        if cand.get("finishReason") not in (None, "STOP"):
            print(f"  finishReason={cand['finishReason']}", file=sys.stderr)
        for part in cand.get("content", {}).get("parts", []):
            if part.get("text"):
                print(f"  модель ответила текстом: {part['text'][:300]}", file=sys.stderr)

    if not data.get("candidates"):
        print(f"  пустой ответ: {json.dumps(data)[:300]}", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
