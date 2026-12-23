# OpenWPM — Interface & Agent-Integration Findings

Fill this in as you run the crawl. The headings match the matrix axes from
your project literature notes; once both halves (this file and the WebREC
counterpart) are filled, the side-by-side comparison writes itself.

---

## A. Interface (programmer-facing)

### A.1 Browser engine actually used
- Engine + version observed:
- How was it determined (log line, `webdriver.capabilities`, etc.):

### A.2 Driver protocol
- Protocol used to talk to the browser:
- Where in the code is that protocol called:

### A.3 Configuration surface
- All `ManagerParams` fields you actually used (and what they do):
- All `BrowserParams` fields you actually used (and what they do):
- Any field you wanted to set but couldn't:

### A.4 Unit of work
- How is a "site visit" represented in code:
- How are commands composed inside a visit:
- What happens if one command in a sequence fails:

### A.5 Output / data model
- **Instrumentation philosophy (architectural).** OpenWPM is built around a
  Firefox **WebExtension** plus optional external proxies. The instruments
  it ships with are:
    * `http_instrument` — network traffic (requests, responses, redirects)
    * `js_instrument` — JavaScript-API usage via injected hooks
      (preconfigured for fingerprinting-relevant APIs: Canvas, WebGL,
      audio, navigator properties, Storage APIs, …)
    * `navigation_instrument` — page loads / transitions
    * `dns_instrument` — DNS lookups
    * `cookie_instrument` — cookie set/get events with attribution
- **Two output channels.** Structured data goes into per-instrument tables
  in **SQLite or Parquet** (one row per event, FK-joined on `visit_id` and
  `browser_id`). Unstructured blobs (screenshots, page sources, response
  bodies) go into **LevelDB** or directly into files.
- **Cross-event linkage.** Logs include site URL, timestamps, and identifiers
  that link e.g. a request → its response → any redirects, enabling
  per-resource provenance analysis.
- Tables actually present in `crawl-data.sqlite` after our crawl:
- What is in `data/screenshots/` and `data/sources/`:
- What `data/agent_log.jsonl` contains (only present if the agent step is wired in):
- Was anything saved that you did not explicitly ask for:

### A.6 Extensibility
- Steps required to add a new browser-side command (concrete: file, base
  class, methods to override, registration mechanism):
- Steps required to add a new instrument (extension-side):

### A.7 Reproducibility surface
- What does OpenWPM log automatically about its own configuration:
- What would you still need to record yourself to reproduce a run later:

---

## B. Agent-Integration

### B.1 Where does the agent code live
- Process / module:
- API it receives:

### B.2 Action expressiveness
- Which user actions can the agent perform via WebDriver in an
  `execute()` body:
- Which actions are awkward or missing (multi-tab, file upload, drag-and-drop, …):

### B.3 Observation channel
- What information about the page is available to the agent at decision time:
- What information from OpenWPM's own instruments is *not* available to the
  agent until after the crawl:

### B.4 Compatibility with off-the-shelf LLM-agent libraries
- Did any of these work without modification (browser-use, Agent-E, Skyvern,
  Playwright-based stacks)? Why / why not:

### B.5 Logging the agent's own actions
- Where are agent decisions stored:
- How to correlate them with OpenWPM's instrument tables (join key):

### B.6 Detectability inherited by the agent's session
- WebExtension-based hooks present (yes/no):
- Any visible markers (`navigator.webdriver`, fingerprint anomalies):
- Cross-reference: this is the failure mode the CoNEXT'22 paper documents.

---

## C. Pain points worth flagging in the project meeting

- (one bullet per painful surprise; keep it short)

## D. Questions that need answering by reading source code

- (Use this list to drive a follow-up read of `openwpm/commands/`,
  `openwpm/storage/`, the `Extension/` folder, etc.)
