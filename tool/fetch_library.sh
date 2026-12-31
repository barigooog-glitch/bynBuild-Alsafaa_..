#!/usr/bin/env bash
# ينزّل كتب الأحاديث (fawazahmed0/hadith-api) إلى أصول التطبيق.
set -euo pipefail
cd "$(dirname "$0")/.."
base="https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions"
for book in nawawi qudsi bukhari muslim; do
  curl -fsSL --retry 3 "$base/ara-$book.json" -o "assets/library/$book.json"
  python3 -c "import json,sys; d=json.load(open(sys.argv[1],encoding='utf-8')); n=sum(1 for h in d['hadiths'] if h['text'].strip()); print(sys.argv[1], n); sys.exit(0 if n>=30 else 1)" "assets/library/$book.json"
done
