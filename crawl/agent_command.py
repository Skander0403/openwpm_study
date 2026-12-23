"""
agent_command.py — the "agent integration" hook in OpenWPM.

This file exists to answer a single research question:
    Where, exactly, would an LLM-driven agent step live inside OpenWPM,
    and what does its API look like?

Answer: you subclass openwpm.commands.types.BaseCommand and override
.execute(). OpenWPM hands you a Selenium WebDriver instance plus the
BrowserParams/ManagerParams of the current run. Whatever the agent decides
becomes WebDriver calls (.click(), .send_keys(), .find_element(...), ...).

You wire it into the crawl with:
    cs.append_command(ObserveAndDecideCommand(sink_dir="/opt/OpenWPM/work/data"))

For the comparison with WebREC the relevant findings are:
  - The driver protocol is WebDriver (Selenium), not CDP.
  - The agent code runs in the BrowserManager process, *next to* the
    instrumentation, so observations from instruments are not visible
    to the agent at decision time — only after the run, in the SQLite db.
  - There is no built-in mechanism to feed the agent the WebExtension's
    structured logs in real time; you would have to plumb that yourself.
"""

from __future__ import annotations

import json
import time
from pathlib import Path

from openwpm.commands.types import BaseCommand
from openwpm.config import BrowserParams, ManagerParams
from openwpm.socket_interface import ClientSocket


class ObserveAndDecideCommand(BaseCommand):
    """Tiny stand-in for an LLM-driven agent step.

    Captures the minimum a real agent would need (URL, title, a DOM excerpt,
    the visible viewport), writes it as JSONL, and stops. Replace the
    `_decide` method with an actual LLM call when you are ready.
    """

    def __init__(self, sink_dir: str, dom_excerpt_chars: int = 4000) -> None:
        self.sink_dir = sink_dir
        self.dom_excerpt_chars = dom_excerpt_chars

    def __repr__(self) -> str:  # OpenWPM uses repr for log lines
        return f"ObserveAndDecideCommand(sink_dir={self.sink_dir!r})"

    def execute(
        self,
        webdriver,
        browser_params: BrowserParams,
        manager_params: ManagerParams,
        extension_socket: ClientSocket,
    ) -> None:
        observation = {
            "ts": time.time(),
            "browser_id": browser_params.browser_id,
            "url": webdriver.current_url,
            "title": webdriver.title,
            "viewport": webdriver.execute_script(
                "return {w: window.innerWidth, h: window.innerHeight};"
            ),
            "dom_excerpt": (webdriver.page_source or "")[: self.dom_excerpt_chars],
        }

        decision = self._decide(observation)
        observation["decision"] = decision

        sink = Path(self.sink_dir) / "agent_log.jsonl"
        sink.parent.mkdir(parents=True, exist_ok=True)
        with sink.open("a", encoding="utf-8") as f:
            f.write(json.dumps(observation, ensure_ascii=False) + "\n")

        # Apply the decision via WebDriver. This is the only place a real
        # agent step would touch the browser.
        if decision["action"] == "noop":
            return
        if decision["action"] == "scroll":
            webdriver.execute_script(f"window.scrollBy(0, {decision['pixels']});")
            return
        # extend with: click, send_keys, switch_frame, ...
        raise NotImplementedError(decision["action"])

    @staticmethod
    def _decide(observation: dict) -> dict:
        """Replace this with a real LLM call.

        Contract: take an observation dict, return an action dict like
        {"action": "scroll", "pixels": 800} or {"action": "noop"}.
        """
        # For the consent-banner study we deliberately do NOT interact:
        # the goal of this run is to observe what an automated first visit
        # looks like (banner visible, no action). When you're ready to wire
        # in an LLM, return e.g. {"action": "scroll", "pixels": 800} or a
        # click descriptor here.
        return {"action": "noop"}
