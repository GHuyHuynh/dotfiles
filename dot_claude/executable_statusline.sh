#!/bin/bash
# Without Bedrock (last section = Claude 5-hour limit used):
#   my-repo | main | Opus 5.6 200k high | ctx 46% (92.3k) | cache r:95% w:4% | 5h limit 23%
# With Bedrock (last section = session cost):
#   my-repo | main | Opus 5.6 200k high | ctx 46% (92.3k) | cache r:95% w:4% | Bedrock $1.27

input=$(cat)

DIR=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // "."')
MODEL=$(echo "$input" | jq -r '.model.display_name // empty')
FAST=$(echo "$input" | jq -r 'if .fast_mode then "fast" else empty end')
EFFORT=$(echo "$input" | jq -r '.effort.level // empty')
WINDOW=$(echo "$input" | jq -r '
  (.context_window.context_window_size // 0) as $s
  | if $s <= 0 then empty
    elif $s >= 1000000 then "\(($s / 1000000) | floor)M"
    else "\(($s / 1000) | floor)k" end')
[ -n "$MODEL" ] && [ -n "$WINDOW" ] && MODEL="${MODEL} ${WINDOW}"
[ -n "$MODEL" ] && [ -n "$FAST" ] && MODEL="${MODEL} ${FAST}"
[ -n "$MODEL" ] && [ -n "$EFFORT" ] && MODEL="${MODEL} ${EFFORT}"
REPO=$(echo "$input" | jq -r '.workspace.repo.name // empty')
[ -z "$REPO" ] && REPO="${DIR##*/}"

PCT=$(echo "$input" | jq -r '.context_window.used_percentage // 0' | cut -d. -f1)

read -r CACHE_READ_PCT CACHE_WRITE_PCT <<<"$(echo "$input" | jq -r '
  (.context_window.current_usage // {}) as $u
  | (($u.input_tokens // 0) + ($u.cache_creation_input_tokens // 0) + ($u.cache_read_input_tokens // 0)) as $total
  | if $total > 0
    then "\((($u.cache_read_input_tokens // 0) * 100 / $total) | floor) \((($u.cache_creation_input_tokens // 0) * 100 / $total) | floor)"
    else "0 0" end')"

FIVE_HR=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty | floor')

CTX_TOKENS=$(echo "$input" | jq -r '
  (.context_window.current_usage // {}) as $u
  | (($u.input_tokens // 0) + ($u.cache_creation_input_tokens // 0) + ($u.cache_read_input_tokens // 0)) as $t
  | if $t <= 0 then empty
    elif $t >= 1000000 then "\((($t / 100000) | floor) / 10)M"
    elif $t >= 1000 then "\((($t / 100) | floor) / 10)k"
    else "\($t)" end')

BRANCH=$(git -C "$DIR" branch --show-current 2>/dev/null)

MODEL_ID=$(echo "$input" | jq -r '.model.id // empty')
BEDROCK=0
case "${CLAUDE_CODE_USE_BEDROCK:-0}" in 0 | false | "") ;; *) BEDROCK=1 ;; esac
case "$MODEL_ID" in arn:aws:bedrock:* | *anthropic.claude*) BEDROCK=1 ;; esac

COST=""
if [ "$BEDROCK" = 1 ]; then
    COST_FMT=$(echo "$input" | jq -r 'if (.cost.total_cost_usd // 0) >= 1 then "%.2f" else "%.3f" end')
    COST=$(printf "\$$COST_FMT" "$(echo "$input" | jq -r '.cost.total_cost_usd // 0')")
fi

LINE="$REPO"
[ -n "$BRANCH" ] && LINE="${LINE} | ${BRANCH}"
[ -n "$MODEL" ] && LINE="${LINE} | ${MODEL}"
LINE="${LINE} | ctx ${PCT}%"
[ -n "$CTX_TOKENS" ] && LINE="${LINE} (${CTX_TOKENS})"
LINE="${LINE} | cache r:${CACHE_READ_PCT}% w:${CACHE_WRITE_PCT}%"
[ -n "$FIVE_HR" ] && LINE="${LINE} | 5h limit ${FIVE_HR}%"
[ -n "$COST" ] && LINE="${LINE} | Bedrock ${COST}"

printf '%s\n' "$LINE"
