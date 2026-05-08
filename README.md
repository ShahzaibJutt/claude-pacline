# claude-pacline

A pacman-themed status line for [Claude Code](https://code.claude.com) that shows your branch, context use, 5-hour quota, reset timer, cost, lines changed, and session time — all in one line.

## Preview

```
 main | ctx 42k (28%) |   ᗧ······· 25% | reset 3h12m | $1.42 | +120 -45 | 4m17s
```

The `ᗧ` slowly chomps through the dots as your 5-hour quota burns. When it's gone, the ghost `ᗣ` appears.

## Install

1. Clone the repo:
   ```bash
   git clone https://github.com/shahzaibjutt/claude-pacline.git
   ```

2. Copy the script to `~/.claude/` and make it executable:
   ```bash
   cp claude-pacline/statusline.sh ~/.claude/statusline.sh
   chmod +x ~/.claude/statusline.sh
   ```

3. Add this block to your `~/.claude/settings.json` (**merge** with what's already there — don't replace the file):

   ```json
   "statusLine": {
     "type": "command",
     "command": "bash ~/.claude/statusline.sh"
   }
   ```

The status line updates on the next interaction. No restart needed.

## Requirements

`bash`, `jq`, `git`. Linux or macOS.

## Segments

From left to right:

- `<branch>` — current git branch (only when the working directory is a git repo)
- `ctx <tokens> (<%>)` — input tokens used and percentage of context window
- `  ᗧ······· <%>` / ` ᗣ <%>` — pacman bar showing 5-hour quota use; ghost when full
- `reset <Hh MMm>` — time until the 5-hour quota window resets
- `$<n.nn>` — session cost in USD
- `+<n> -<n>` — lines added/removed by tools this session
- `<m>m<ss>s` / `<h>h<mm>m` — elapsed session time

Each segment hides itself when its data is empty, so the line stays compact.

## How it works

Claude Code runs the configured shell command and pipes a JSON session payload to it on **stdin**. The script reads that JSON, extracts what it needs, and prints a single line to **stdout**. Whatever it prints becomes the status bar.

**When it runs.** After each assistant message, after `/compact`, when the permission mode changes, and when vim mode toggles. Updates are debounced at 300ms; if a new event fires while the script is still running, the in-flight run is cancelled. The status line executes locally and does **not** consume API tokens.

**JSON fields this script reads:**

| Field | Used for |
|---|---|
| `workspace.current_dir` (fallback `cwd`) | Looking up the git branch |
| `context_window.used_percentage` | The `ctx <%>` figure |
| `context_window.total_input_tokens` | The `ctx <tokens>` figure |
| `rate_limits.five_hour.used_percentage` | The pacman bar |
| `rate_limits.five_hour.resets_at` | The reset countdown (Unix epoch seconds) |
| `cost.total_cost_usd` | The `$` segment |
| `cost.total_lines_added`, `cost.total_lines_removed` | The `+/-` segment |
| `cost.total_duration_ms` | The elapsed-time segment |

> `rate_limits` is only present for Claude.ai Pro/Max subscribers and only after the first API response of the session. Without it, the pacman bar and reset segments stay hidden — the script handles the absence gracefully.

For the full JSON schema and every field you can use, see the official docs: <https://code.claude.com/docs/en/statusline>

## Customize

`statusline.sh` is ~100 lines of plain bash. Common tweaks:

- **Remove a segment.** Delete its assignment block (e.g. `cost_str=...`) and its entry in the final `for seg in ...` loop.
- **Change the pacman/ghost characters.** Replace `ᗧ` and `ᗣ` in the `pac_str` block with whatever you like.
- **Change the bar width.** Edit `width=10` in the `pac_str` block.
- **Reorder segments.** Reorder entries in the final `for seg in "$branch_str" ... ; do` loop.
- **Add a new segment.** Pull the field you want with `jq`, build a string, and append it to the loop. The [official docs](https://code.claude.com/docs/en/statusline) list every available field.
