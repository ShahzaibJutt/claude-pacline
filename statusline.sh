#!/usr/bin/env bash
# Claude Code status line
# Segments: branch | ctx | pacman | reset | cost | +/- lines | time
# Stdin schema: https://code.claude.com/docs/en/statusline

input=$(cat)
now=$(date +%s)

mapfile -t F < <(jq -r '
    .workspace.current_dir // .cwd // "",
    .context_window.used_percentage // "",
    .context_window.total_input_tokens // "",
    (.rate_limits.five_hour.used_percentage // .context_window.used_percentage // ""),
    .rate_limits.five_hour.resets_at // "",
    .cost.total_cost_usd // 0,
    .cost.total_lines_added // 0,
    .cost.total_lines_removed // 0,
    .cost.total_duration_ms // 0
' <<<"$input")
cwd=${F[0]}
used_pct=${F[1]}
total_input=${F[2]}
session_pct=${F[3]}
resets_at=${F[4]}
cost_usd=${F[5]}
la=${F[6]}
lr=${F[7]}
dur_ms=${F[8]}

branch_str=""
if [ -n "$cwd" ]; then
    b=$(git -C "$cwd" branch --show-current 2>/dev/null)
    [ -n "$b" ] && branch_str=" $b"
fi

ctx_str=""
if [ -n "$used_pct" ]; then
    pct=$(printf '%.0f' "$used_pct")
    if [ -n "$total_input" ] && [ "$total_input" -gt 0 ]; then
        if   [ "$total_input" -ge 1000000 ]; then tok=$(awk "BEGIN {printf \"%.1fM\", $total_input/1000000}")
        elif [ "$total_input" -ge 1000    ]; then tok=$(awk "BEGIN {printf \"%.0fk\", $total_input/1000}")
        else                                       tok=$total_input
        fi
        ctx_str="ctx ${tok} (${pct}%)"
    else
        ctx_str="ctx ${pct}%"
    fi
fi

pac_str=""
if [ -n "$session_pct" ]; then
    pct=$(printf '%.0f' "$session_pct")
    [ "$pct" -gt 100 ] && pct=100
    width=10
    pos=$(( pct * width / 100 ))
    trail=""
    [ "$pos" -gt 0 ] && printf -v trail "%${pos}s" ""
    if [ "$pos" -ge "$width" ]; then
        pac_str="${trail}ᗣ ${pct}%"
    else
        remain=$(( width - pos - 1 ))
        pellets=""
        [ "$remain" -gt 0 ] && printf -v p "%${remain}s" "" && pellets="${p// /·}"
        pac_str="${trail}ᗧ${pellets} ${pct}%"
    fi
fi

reset_str=""
if [ -n "$resets_at" ]; then
    s=$(( resets_at - now ))
    if [ "$s" -gt 0 ]; then
        reset_str=$(printf "reset %dh%02dm" $((s/3600)) $((s%3600/60)))
    else
        reset_str="reset soon"
    fi
fi

cost_str=""
awk "BEGIN {exit !($cost_usd > 0)}" && cost_str=$(printf '$%.2f' "$cost_usd")

diff_str=""
if [ "$la" -gt 0 ] || [ "$lr" -gt 0 ]; then
    diff_str="+${la} -${lr}"
fi

time_str=""
if [ "$dur_ms" -gt 0 ]; then
    secs=$(( dur_ms / 1000 ))
    if [ "$secs" -ge 3600 ]; then
        time_str=$(printf "%dh%02dm" $((secs/3600)) $((secs%3600/60)))
    else
        time_str=$(printf "%dm%02ds" $((secs/60)) $((secs%60)))
    fi
fi

out=""
for seg in "$branch_str" "$ctx_str" "$pac_str" "$reset_str" "$cost_str" "$diff_str" "$time_str"; do
    [ -z "$seg" ] && continue
    [ -n "$out" ] && out="$out | "
    out="$out$seg"
done
printf '%s\n' "$out"
