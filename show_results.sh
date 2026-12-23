#!/usr/bin/env bash
# Same as MANUAL_STEPS.txt, but one command. No alias needed.
# From Ubuntu:
#   bash /mnt/c/Users/skander/OneDrive/Desktop/workspace/openwpm_study/show_results.sh

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo ""
echo "=== data/ ==="
ls -la data/ || { echo "No data/ folder."; exit 0; }

if [[ ! -f data/crawl-data.sqlite ]]; then
  echo "No data/crawl-data.sqlite (run a crawl first)."
  exit 0
fi

echo ""
echo "=== tables ==="
sqlite3 data/crawl-data.sqlite "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name;"

echo ""
echo "=== site_visits ==="
sqlite3 data/crawl-data.sqlite "SELECT * FROM site_visits;"

echo ""
echo "=== counts ==="
sqlite3 data/crawl-data.sqlite "SELECT 'http_requests', count(*) FROM http_requests UNION ALL SELECT 'javascript', count(*) FROM javascript UNION ALL SELECT 'site_visits', count(*) FROM site_visits;"

echo ""
echo "Done."
