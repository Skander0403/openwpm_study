"""
demo_crawl.py — minimal OpenWPM crawl used to *study* the platform.

It exercises the public interface every OpenWPM user touches:
  - ManagerParams / BrowserParams: configuration surface
  - TaskManager: orchestration + watchdogs
  - CommandSequence: the unit of work, queued per browser
  - Built-in instruments: HTTP, JS, navigations, cookies

This file is intentionally short. Read it top-to-bottom; everything you see
here is something you would write differently under a CDP/Puppeteer-based
tool like WebREC, and that delta is the comparison.

Run inside the OpenWPM Docker container, with this folder mounted at
/opt/OpenWPM/work (docker-run.ps1 takes care of that):

    conda run --no-capture-output -n openwpm \
        python /opt/OpenWPM/work/crawl/demo_crawl.py
"""

from __future__ import annotations

import os
from pathlib import Path

from openwpm.command_sequence import CommandSequence
from openwpm.config import BrowserParams, ManagerParams
from openwpm.storage.sql_provider import SQLiteStorageProvider
from openwpm.task_manager import TaskManager

# Local import: see crawl/agent_command.py. The directory of this script is
# automatically on sys.path when Python is invoked as `python crawl/demo_crawl.py`.
import sys as _sys
_sys.path.insert(0, str(Path(__file__).resolve().parent))
from agent_command import ObserveAndDecideCommand  # noqa: E402


# Theme: GDPR consent-banner sites. The point is to study how OpenWPM
# captures the *first* visit (banner shown, no action taken yet) — which is
# also the most realistic "what does a real first-time user see" measurement
# and the natural place an LLM agent would later have to act.
SITES = [
    "https://example.com",          # clean baseline (no tracking complexity)
    "https://www.economist.com",   # often shows consent banner in EU
    "https://www.nytimes.com",     # heavy tracking + consent
    "https://www.amazon.com",      # e-commerce tracking
    "https://www.wikipedia.org",   # minimal tracking (control case)
]

NUM_BROWSERS = 1

# Path layout. Override OPENWPM_STUDY_DIR if you want data/ written somewhere
# else (e.g. inside WSL home for fast I/O while the source lives on /mnt/c).
SCRIPT_DIR = Path(__file__).resolve().parent
DEFAULT_WORK_DIR = SCRIPT_DIR.parent  # the openwpm_study folder
WORK_DIR = Path(os.environ.get("OPENWPM_STUDY_DIR", DEFAULT_WORK_DIR))
DATA_DIR = WORK_DIR / "data"
DATA_DIR.mkdir(parents=True, exist_ok=True)


def build_params() -> tuple[ManagerParams, list[BrowserParams]]:
    """Return ManagerParams + per-browser BrowserParams.

    Every flag we set here is something the comparison report should mention:
    these are *exactly* the tunables OpenWPM exposes to the researcher.
    """
    manager_params = ManagerParams(num_browsers=NUM_BROWSERS)
    # OpenWPM's validator expects pathlib.Path here, not str.
    manager_params.data_directory = DATA_DIR
    manager_params.log_path = DATA_DIR / "openwpm.log"

    browser_params = [BrowserParams(display_mode="headless") for _ in range(NUM_BROWSERS)]
    for bp in browser_params:
        # Network-level instrumentation: HTTP requests / responses / redirects.
        bp.http_instrument = True
        # Navigations across frames + history.
        bp.navigation_instrument = True
        # Cookie set/get events with attribution.
        bp.cookie_instrument = True
        # JavaScript-API observations (this is the table the CoNEXT'22 paper
        # shows can be attacked; useful to keep on so you can see the schema).
        bp.js_instrument = True
        bp.js_instrument_settings = ["collection_fingerprinting"]
        # Save the bodies of main-frame documents and scripts.
        bp.save_content = "main_frame,script"

    return manager_params, browser_params


def main() -> None:
    manager_params, browser_params = build_params()
    db_path = DATA_DIR / "crawl-data.sqlite"

    with TaskManager(
        manager_params,
        browser_params,
        SQLiteStorageProvider(db_path),
        None,
    ) as manager:
        for idx, url in enumerate(SITES):
            cs = CommandSequence(
                url,
                site_rank=idx,
                callback=lambda success, val=url: print(
                    f"[done] {val}: success={success}"
                ),
            )
            # The five lines below ARE the OpenWPM interface in miniature:
            cs.get(sleep=5, timeout=90)
            # The "agent" step. Right now it just records (url, title,
            # viewport, DOM excerpt) to data/agent_log.jsonl as a noop.
            # Replace the _decide method in agent_command.py with an LLM
            # call when you are ready to drive interaction.
            cs.append_command(
                ObserveAndDecideCommand(sink_dir=str(DATA_DIR)),
                timeout=30,
            )
            cs.save_screenshot(suffix=f"site_{idx}")
            cs.dump_page_source(suffix=f"site_{idx}")

            manager.execute_command_sequence(cs)

    print(f"\nCrawl finished. Open {db_path} to inspect the structured data.")


if __name__ == "__main__":
    main()
