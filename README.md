# OpenWPM Study — Interface & Agent-Integration

Goal of this folder: run OpenWPM end-to-end on a small site list, so we can
study its **programmer-facing interface** and **agent-integration surface**
in concrete terms (not just from papers/docs). This is the OpenWPM half of the
"OpenWPM vs. WebREC" comparison task.

OpenWPM is officially Linux-only, so we install it in **WSL2 + Ubuntu** on
your Windows machine and run the Python crawler natively from there.

---

## For teammates — clone, branch, share results

### Clone the repo (replace with your real remote URL)

```bash
git clone https://github.com/YOUR_ORG/openwpm_study.git
cd openwpm_study
```

### What *is* in Git (safe to pull)

- `crawl/` — crawler + agent stub
- `notes/` — comparison matrix (`interface_findings.md`)
- `data/README.md`, `data/.gitkeep` — explains local output only
- `run.sh`, `.editorconfig`, `.gitignore`
- `OpenWPM_Setup_Runbook.tex`, `OpenWPM_WorkingGuide.tex` — documentation

### What is *not* in Git (each person generates locally)

- `data/crawl-data.sqlite`, screenshots, logs — **large**; see `data/README.md`
- `~/OpenWPM/` and `~/miniconda3/` — each developer runs OpenWPM’s `install.sh` once on their machine

Never `git add` a `.sqlite` from a crawl. If someone accidentally commits one, remove it from history or rotate the repo—those files can contain browsing data.

### Suggested workflow

1. **Branch per task:** `git checkout -b feature/consent-metrics`
2. **Edit** `crawl/demo_crawl.py` / `crawl/agent_command.py` / `notes/interface_findings.md`
3. **Commit** only source + notes: `git add crawl/ notes/ && git commit -m "Describe change"`
4. **Push** and open a PR/MR for review
5. **Share measurement numbers** with the team using:
   - exported CSV from DB Browser, or
   - a short table pasted into `notes/` or your wiki—not the raw DB in Git

### SQL: metrics per website (for reports)

See `OpenWPM_WorkingGuide.tex` §4 and ask the maintainer for the latest “per site_url” query if the schema changed.

---

## Inspect crawl results (after a run)

**Important:** In the shell, paths must be **one token** — no spaces:
`/mnt/c/Users/skander/.../crawl-data.sqlite`, **not** `data / crawl - data . sqlite`.

### Option A — copy-paste (Ubuntu / WSL)

Open `MANUAL_STEPS.txt` in this repo and run each line **exactly** (straight quotes `'`, not Word-style `'`).

### Option B — one bash command (Ubuntu / WSL)

```bash
bash /mnt/c/Users/skander/OneDrive/Desktop/workspace/openwpm_study/show_results.sh
```

(No `cd` required; the script jumps to the repo folder.)

### Option C — PowerShell (optional)

```powershell
& "$env:USERPROFILE\OneDrive\Desktop\workspace\openwpm_study\inspect.ps1"
```

---

## Folder layout

```
openwpm_study/
├── README.md
├── MANUAL_STEPS.txt              ← exact cd + sqlite lines (copy into WSL one by one)
├── show_results.sh               ← same as MANUAL_STEPS, one: bash show_results.sh
├── inspect.ps1                   ← optional: same output from Windows PowerShell
├── run.sh
├── docker-run.ps1                ← optional Docker path
├── crawl/
│   ├── demo_crawl.py             ← minimal crawl: visits 2 sites, exercises CommandSequence
│   └── agent_command.py          ← custom BaseCommand subclass — the "agent integration" hook
├── notes/
│   └── interface_findings.md     ← matrix you fill in as you observe the tool
└── data/                         ← (created on first run) SQLite + screenshots + logs
```

The Python scripts use `OPENWPM_STUDY_DIR` (env var) to find the data folder.
`run.sh` sets it for you; if you launch `python crawl/demo_crawl.py` by hand,
data goes next to the script.

---

## Phase A — Install WSL2 + Ubuntu (one-time)

Open **PowerShell as Administrator** (Start → type `PowerShell` →
right-click → "Run as administrator") and run:

```powershell
wsl --install -d Ubuntu
```

This single command does several things:

- enables the Windows Subsystem for Linux + Virtual Machine Platform features;
- downloads and installs the WSL2 kernel;
- pulls the latest Ubuntu image and registers it as the default distro.

**Reboot when it asks.** After reboot, an Ubuntu terminal opens automatically
and prompts you to create a Linux username and password. Pick anything; you
will use them often. From this point onward, "open Ubuntu" means: Start →
type `Ubuntu` → Enter (or run `wsl` in any terminal).

Sanity check inside Ubuntu:

```bash
uname -a
cat /etc/os-release
```

You should see a recent Ubuntu release (24.04 LTS at time of writing).

---

## Phase B — Install OpenWPM inside Ubuntu (one-time, ~10 min)

Inside the Ubuntu shell:

```bash
sudo apt update
sudo apt install -y git curl ca-certificates

git clone https://github.com/openwpm/OpenWPM.git ~/OpenWPM
cd ~/OpenWPM
./install.sh
```

`install.sh` does three things you should know about (each one is itself a
finding for your interface comparison):

1. installs **Miniconda** to `~/miniconda3/` if you don't have conda yet;
2. creates a conda environment named `openwpm` with all Python deps;
3. downloads OpenWPM's **custom Firefox build** and installs the platform's
   **WebExtension** alongside it.

When it finishes, verify:

```bash
source ~/miniconda3/etc/profile.d/conda.sh
conda activate openwpm
python -c "import openwpm; print(openwpm.__version__)"
```

You should see a version number (e.g. `0.30.x`) without errors.

---

## Phase C — Run the demo crawl

Your Windows folder is reachable from WSL at `/mnt/c/...`. The simplest path
is to run the crawl directly from there:

```bash
cd /mnt/c/Users/skander/OneDrive/Desktop/workspace/openwpm_study
chmod +x run.sh
bash run.sh
```

`run.sh` activates the `openwpm` conda env, sets `OPENWPM_STUDY_DIR` to this
folder, and runs `crawl/demo_crawl.py`. When it finishes, `data/` will
contain:

- `crawl-data.sqlite` — structured database (one table per instrument);
- `screenshots/` — PNG screenshots from `cs.save_screenshot(...)`;
- `sources/` — saved page sources from `cs.dump_page_source(...)`;
- `openwpm.log` — task-manager + browser-manager logs.

> **Performance tip.** WSL2 file I/O on `/mnt/c` is significantly slower than
> on the Linux filesystem. For the 2-site demo it doesn't matter, but if you
> later scale to hundreds of sites, copy this folder into your WSL home:
>
> ```bash
> cp -r /mnt/c/Users/skander/OneDrive/Desktop/workspace/openwpm_study ~/openwpm_study
> cd ~/openwpm_study && bash run.sh
> ```

---

## What to look at in the data (this is the actual study)

Open `data/crawl-data.sqlite` (e.g. with DB Browser for SQLite on Windows, or
`sqlite3 data/crawl-data.sqlite` inside WSL). Skim these tables — each one
is a measurement *instrument*, and the *fact that they are separate tables*
is itself a finding for your interface comparison.

| Table | Instrument | Use it to ask… |
|---|---|---|
| `site_visits` | TaskManager | one row per visit; the join key for everything else |
| `http_requests` / `http_responses` / `http_redirects` | `http_instrument` | network behaviour |
| `javascript` | `js_instrument` | per-call JS-API observations (the table CoNEXT'22 attacks) |
| `navigations` | `navigation_instrument` | top-frame and sub-frame navigations |
| `incite_cookies` | `cookie_instrument` | cookie set/get events with attribution |
| `crawl_history` | TaskManager | status of every CommandSequence (success / fail / timeout) |

Compare what's *in* these tables against what `agent_command.py` writes to
`data/agent_log.jsonl`. The gap between them is exactly the
**agent-integration surface** axis of your comparison.

---

## Iterating on the crawl

Edit `crawl/demo_crawl.py` to:

- add or remove sites in `SITES`;
- toggle individual instruments (`http_instrument`, `js_instrument`, …);
- swap `display_mode="headless"` for `"native"` if you want a visible browser
  (needs WSLg or an X server; headless is fine for the comparison study).

After every change just re-run `bash run.sh`.

---

## Adding the "agent" step

`crawl/agent_command.py` defines `ObserveAndDecideCommand`, a subclass of
`openwpm.commands.types.BaseCommand`. It runs *inside* the BrowserManager,
gets a Selenium `webdriver` handle, and is the natural place to put an
LLM-driven decision step. Right now it just records `(url, title, viewport,
DOM excerpt)` to `data/agent_log.jsonl` so you can see the wiring works,
plus a placeholder scroll action.

To wire it into the crawl, in `demo_crawl.py` extend the loop:

```python
from agent_command import ObserveAndDecideCommand   # noqa: E402

cs = CommandSequence(url, site_rank=idx)
cs.get(sleep=3, timeout=60)
cs.append_command(ObserveAndDecideCommand(sink_dir=str(DATA_DIR)))
cs.save_screenshot(suffix=f"site_{idx}")
manager.execute_command_sequence(cs)
```

For your comparison report, the questions to answer with this experiment:

1. *Where does the agent code live in OpenWPM?* (Inside the BrowserManager
   process, getting a Selenium handle.)
2. *What protocol is used to drive the browser?* (WebDriver, not CDP.)
3. *Which off-the-shelf LLM-agent libraries can plug in here?* (Almost none
   directly — modern agent libraries target Playwright/Puppeteer.)
4. *How does OpenWPM's own logging interact with what the agent does?*
   (The agent's clicks become normal page events; the WebExtension records
   them like any other interaction.)

Write your answers in `notes/interface_findings.md`.

---

## Common gotchas

- **`./install.sh: Permission denied`** — run `chmod +x install.sh` first.
- **`conda: command not found`** — open a fresh Ubuntu shell after
  `install.sh` finishes (it modifies your `.bashrc`), or `source
  ~/miniconda3/etc/profile.d/conda.sh`.
- **Headless display errors** in the log — you don't have a display in WSL
  by default; that's fine, leave `display_mode="headless"`.
- **OneDrive sync churn.** When you scale up, the constant SQLite writes
  will trigger heavy OneDrive sync. Either work in `~/openwpm_study/` (WSL
  home, not synced) or pause OneDrive while running.
- **Selenium ≠ CDP.** Inside `agent_command.py.execute()` you get a Selenium
  `webdriver`, not a Puppeteer/CDP handle. That single fact is the
  most important asymmetry vs. WebREC; flag it in your notes.

---

## Optional: Docker fallback

`docker-run.ps1` is a one-shot Docker bootstrap (build OpenWPM image, mount
this folder, run the crawl). It works but is harder to debug and slower to
iterate on than the WSL2 path above. Use it only if WSL2 is somehow
unavailable on your machine.
# openwpmrepo
