# Codex Multi-Account Optimizer

Multi-account manager for the OpenAI Codex CLI, plus a usage optimizer that
picks the best account for every session so no rate-limit capacity or expiring
reset credit ever goes to waste.

```sh
npm i -g codex-multi-account-optimizer
cdx add        # once per account
cdx optimize   # picks the best account, launches codex
cdx rank       # or: see the ranking and decide yourself
```

See [SETUP.md](./SETUP.md) for the full walkthrough (including a copy-paste
prompt that lets any AI coding agent set it up for you). Unlike account
*switchers*, this decides **which** account to use — one formula: capacity at
risk ÷ hours you can actually burn it in, summed over vanishing weekly
headroom and expiring reset credits, gated by 5h-session reachability.

For one person with multiple accounts of their own — this keeps *your* paid
capacity from expiring unused; it is not an account-sharing tool.

Codex holds one websocket session per launch — you can't switch accounts
mid-session. So all the optimization happens **at launch**: `cdx optimize`
asks the optimizer which account to use for the whole upcoming session,
switches to it, then execs `codex`. Plain `cdx` never switches on its own —
it launches whatever account is active, and `cdx rank` shows you the scored
ranking so you can decide manually.

## What's in here

- `cdx` — bash multi-account manager. Stores one Codex `auth.json` per account
  under `~/.cdx/accounts/<email>/`, tracks the active one in `~/.cdx/active`,
  and copies the right `auth.json` into `~/.codex/` before launching.
- `cdx-optimizer` — single-file Python 3 script (stdlib only, runs on the macOS
  system python3). Refreshes OAuth tokens, fetches usage + reset credits for
  all accounts in parallel, scores them, and picks a winner.
- `install.sh` — copies both into `~/bin` (idempotent; also the sync mechanism
  if you edit the repo copies).

## Install

```sh
git clone <this repo> && cd cdx-optimizer
./install.sh                 # copies cdx + cdx-optimizer to ~/bin
cdx add                      # log in once per ChatGPT/Codex account
```

Requires: `codex` CLI on PATH, python3, bash. No pip installs.

## Commands

| command | what it does |
|---|---|
| `cdx optimize` / `cdx optimize "prompt"` | pick best account, switch, launch codex |
| `cdx rank` (alias `cdx status-all`) | ranked table: windows, % left, reset times, credits |
| `cdx` / `cdx "prompt"` | launch codex with the active account (no switching) |
| `cdx redeem [email]` | list reset credits, confirm, consume the earliest-expiring |
| `cdx add / list / use / remove / relogin / usage` | unchanged account management |

You can also run `cdx-optimizer pick|status|redeem` directly. `pick` prints the
winner's email to stdout and the ranked reasoning to stderr, so it's easy to
script against.

## How scoring works

Goal: maximize total capacity consumed before it evaporates. Accounts get a
score; highest usable score wins.

1. **Hard filters.** Needs-relogin, fetch failure, or timeout → unusable.
   Gating window (least % left) below `min_headroom_percent` with no reset
   credit → exhausted.
2. **One urgency axis: capacity at risk / time left to use it.** Everything
   perishable competes on the same scale.
   - *Weekly headroom* doesn't carry over past a reset: urgency =
     remaining% / hours-until-reset, so 30% left resetting in 5 hours beats
     92% left resetting in 4 days.
   - *Reachability cap*: near the weekly reset, only the headroom the
     remaining 5h windows can physically deliver counts — 80% weekly left
     with one nearly-drained 5h session before the reset is scored as the
     ~4% you can actually burn, not 80%. The exchange rate (weekly points
     per full 5h window, plan-dependent) is the `WEEKLY_PCT_PER_5H`
     constant, default 20.
   - *Expiring reset credits* refill a full window (100% at risk) at their
     `expires_at` deadline, minus a fill buffer (you must fill the window
     before redeeming, default 12h of burn time). So a window resetting
     *today* outranks a credit expiring in 3 days — you can fill+redeem that
     one tomorrow — but a credit inside its final day dominates everything.
4. **5h burst gate.** If the 5h window (plus/pro plans) is nearly empty, the
   account can't absorb a session right now → heavy penalty, unless it resets
   within ~30 minutes (mild penalty). Team plans only have a weekly window.
5. **Tie-breaks.** More total remaining capacity, then more banked credits.

All weights are named constants at the top of `cdx-optimizer` with comments —
tweak them to taste.

Windows are identified by `limit_window_seconds` (18000 ≈ 5h, 604800 = weekly),
never by primary/secondary position, since that ordering varies by plan.

## Config — `~/.cdx/config.json`

Created with defaults on first run:

```json
{
  "expiring_credit_days": 7,
  "auto_redeem": "prompt",
  "min_headroom_percent": 2,
  "cache_seconds": 45,
  "active_hours": "09-24"
}
```

- `expiring_credit_days` — credits expiring within this many days count as
  urgent (drive the big scoring bonus and the "USE SOON" highlight).
- `auto_redeem` — `"prompt" | "always" | "never"`. What to do at launch when
  the best account is rate-limited but holds a credit. `prompt` asks y/N on
  your terminal (treated as `never` when there's no TTY, e.g. in scripts).
- `min_headroom_percent` — below this % left on the gating window an account is
  treated as effectively exhausted.
- `cache_seconds` — usage responses are cached in `~/.cdx/cache.json` so rapid
  relaunches don't hammer the API.
- `active_hours` — `"HH-HH"` local time you actually run codex (default
  `"09-24"`). Urgency is scored against *burnable* hours, not wall-clock: an
  account resetting in 2 days when you'll only be at the keyboard for 3 more
  sessions is far more urgent than the wall clock suggests, and headroom your
  remaining sessions can't physically reach is not scored at all. Set to
  `"00-24"` to disable.

## Troubleshooting

- **"needs `cdx relogin <email>`"** — that account's refresh token is expired,
  reused, or invalidated. Run `cdx relogin <email>` and sign in again. The
  optimizer will never retry a terminally-dead token on its own.
- **Offline / API down** — `cdx optimize` fails loudly and keeps the current
  account; plain `cdx` never needs the network. Launching always works.
- **Optimization feels slow** — it's bounded (~9s worst case, usually <2s, and
  cached for `cache_seconds`). Plain `cdx` skips it entirely.
- **Refresh token safety** — OpenAI rotates the refresh token on every refresh;
  the optimizer writes the new one back atomically, takes a per-account lock,
  reconciles with the live `~/.codex/auth.json`, and staggers API calls so
  multi-account polling doesn't look like automation. Still: avoid running
  other token-refreshing tools against the same accounts at the same instant.

## Shell completion

If you have a zsh completion listing cdx subcommands (a `_cdx` function in
`~/.zshrc`), add the new ones to its `subcmds` array, e.g. change:

```zsh
subcmds=(add list ls use remove rm usage help)
```

to:

```zsh
subcmds=(add list ls use remove rm relogin usage best rank redeem help)
```
