# Local crawl output (not in Git)

After you run `bash run.sh` or `python crawl/demo_crawl.py`, this folder fills with:

- `crawl-data.sqlite` — structured measurement DB (can be **tens–hundreds of MB**)
- `screenshots/`, `sources/` — page snapshots
- `openwpm.log` — platform log
- `agent_log.jsonl` — optional agent observations

**Do not commit these files.** Share results with your team via exports (CSV from DB Browser), a cloud drive link, or a separate “artifacts” channel—not the main repo.

The folder is created automatically on first run (`mkdir -p data`).
