# Setup

Get from zero to optimized Codex sessions in about five minutes.

> **What this is for:** one person with multiple ChatGPT accounts of their
> own, making sure none of *their* paid capacity expires unused. It is not an
> account-sharing or quota-pooling tool.

## Fastest path: let your coding agent set it up

Using Claude Code, Codex, Cursor, or any coding agent? Paste this prompt and
you're done:

```text
Set up codex-multi-account-optimizer for me:
1. Run `npm i -g codex-multi-account-optimizer` (needs macOS/Linux, python3,
   and the Codex CLI `@openai/codex` already installed).
2. Run `cdx add` once for EACH of my ChatGPT accounts — each run opens a
   browser login; pause and let me complete each login, then continue.
3. Run `cdx list` and `cdx rank` and show me the output so I can confirm all
   accounts are stored and scored.
4. Ask me for the local hours I usually code and set "active_hours" in
   ~/.cdx/config.json to that range (format "HH-HH", e.g. "09-23").
5. Tell me the daily workflow in two lines: `cdx optimize` to launch codex on
   the best account, `cdx rank` to see the ranking and decide myself.
Reference: https://github.com/Aryan-Saini/codex-multi-account-optimizer
(SETUP.md has the full manual steps and config table.)
```

Prefer to do it by hand? Continue below.

## Prerequisites

- **macOS or Linux** (the tools are bash + Python; Windows works via WSL)
- **python3** on your PATH (the system Python on macOS is fine — no packages
  to install, the optimizer is stdlib-only)
- **The Codex CLI** installed and working: `npm i -g @openai/codex`
- **Two or more ChatGPT accounts** with Codex access (Plus, Pro, or Team)

## 1. Install

```sh
npm i -g codex-multi-account-optimizer
```

This puts two commands on your PATH:

- `cdx` — the account manager + launcher you'll actually use
- `cdx-optimizer` — the scoring engine (called by `cdx`; you rarely run it directly)

## 2. Add your accounts

For each account, run:

```sh
cdx add
```

Each run opens the normal Codex browser login. Log in with the account you
want to add — it's saved under `~/.cdx/accounts/<email>/` and the email is
detected automatically. Repeat once per account.

Check they're all there:

```sh
cdx list
```

## 3. Use it

Two commands:

```sh
cdx rank                     # scored ranking of all accounts — see who to burn and why
cdx optimize                 # switch to the top-ranked account and launch codex
cdx optimize "fix the bug"   # same, with a prompt
```

`cdx optimize` refreshes tokens, pulls live usage for all accounts (~2s,
cached 45s), scores them, switches to the winner, and starts codex. `cdx rank`
shows the same scoring as a table so you can decide yourself, e.g. which
account has a reset credit about to expire or weekly headroom about to vanish.

Plain `cdx` (or `cdx "prompt"`) just launches codex with whatever account is
active — it never switches on its own.

Useful extras:

```sh
cdx redeem          # redeem the earliest-expiring rate-limit reset credit
cdx use <email>     # switch accounts manually
cdx list            # list stored accounts
```

## 4. Tune it (optional)

Edit `~/.cdx/config.json` (created with defaults on first run):

| key | default | meaning |
|---|---|---|
| `active_hours` | `"09-24"` | Local hours you actually code. Urgency is computed against burnable hours, not wall-clock. Set `"00-24"` to disable. |
| `expiring_credit_days` | `7` | Reset credits expiring within this many days count as urgent. |
| `auto_redeem` | `"prompt"` | `prompt` / `always` / `never` — redeem a credit at launch when the best account is rate-limited. |
| `min_headroom_percent` | `2` | Below this % left, an account counts as exhausted. |
| `cache_seconds` | `45` | Usage-response cache TTL. |

Scoring weights (how much a dying credit outranks vanishing weekly headroom,
the 5h-window-to-weekly exchange rate, etc.) are named constants at the top of
the `cdx-optimizer` script with comments — see "How scoring works" in the
README before touching them.

## Shell completion (optional, zsh)

```zsh
_cdx() {
  if (( CURRENT == 2 )); then
    local -a subcmds=(add list ls use remove rm relogin usage optimize rank redeem help)
    _describe 'cdx command' subcmds
  elif [[ ${words[2]} == (use|remove|rm|relogin|redeem) ]]; then
    local -a accounts=("${(@f)$(ls "$HOME/.cdx/accounts/" 2>/dev/null)}")
    _describe 'account' accounts
  fi
}
compdef _cdx cdx
```

## Troubleshooting

- **`✗ account — needs cdx relogin`** — the refresh token was invalidated
  server-side (commonly caused by using the same account from two machines).
  Run `cdx relogin <email>`.
- **`cdx optimize` fails or hangs** — you're likely offline or the API is
  down; run plain `cdx` to launch with the current account (no network
  needed), and `cdx rank` to see per-account errors.
- **Windows** — use WSL; native Windows isn't supported.

## Uninstall

```sh
npm rm -g codex-multi-account-optimizer
rm -rf ~/.cdx        # only if you also want to delete stored account tokens
```
