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
5. Tell me the daily workflow in two lines: `cdx` to launch codex on the best
   account, `cdx rank` to see why.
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

```sh
cdx                 # picks the best account, launches codex
cdx "fix the bug"   # same, with a prompt
```

That's the whole workflow. Before every launch the optimizer refreshes tokens,
pulls live usage for all accounts in parallel (~2s, cached 45s), scores them,
and starts codex on the winner. You'll see one line telling you which account
it chose and why, e.g.:

```
cdx: using work@example.com (credit expires in 2d → burn soon; weekly 84% left, resets 3d (2d burnable))
```

Useful extras:

```sh
cdx rank            # ranked table: every window, every credit + expiry, per account
cdx best            # switch to the best account without launching codex
cdx redeem          # redeem the earliest-expiring rate-limit reset credit
cdx use <email>     # manual override, sticky until the next optimized launch
cdx --no-opt        # skip optimization for one launch (or CDX_NO_OPT=1)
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
    local -a subcmds=(add list ls use remove rm relogin usage best rank redeem help)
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
- **Launch shows no "cdx: using …" line** — the optimizer timed out or you're
  offline; cdx silently fell back to the current active account. Run
  `cdx rank` to see errors per account.
- **Windows** — use WSL; native Windows isn't supported.

## Uninstall

```sh
npm rm -g codex-multi-account-optimizer
rm -rf ~/.cdx        # only if you also want to delete stored account tokens
```
