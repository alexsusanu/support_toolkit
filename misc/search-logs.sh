#!/bin/bash
#
# Unified log search - handles both W3C IIS logs and .NET logs
#
# Usage:
#   search-logs --code "403"
#   search-logs --path "/SearchExample" --time "14:00:00-15:00:00"
#   search-logs --code "403" --path "/api/order"
#
# Options:
#   --path    : URL/path pattern to match
#   --time    : Time range (e.g. "14:00:00-15:00:00")
#   --code    : HTTP status/error code
#
# Output: Opens fzf with preview, press Enter to open in editor

path_pattern=""
time_start=""
time_end=""
error_code=""

while [[ $# -gt 0 ]]; do
    case $1 in
        --path) path_pattern="$2"; shift 2;;
        --time) 
            time_start=$(echo "$2" | cut -d'-' -f1)
            time_end=$(echo "$2" | cut -d'-' -f2)
            shift 2;;
        --code) error_code="$2"; shift 2;;
        *) shift;;
    esac
done

temp_results=$(mktemp)

find . -type f | while read file; do
    # Check if file has W3C #Fields header
    if grep -q "^#Fields:" "$file" 2>/dev/null; then
        # W3C IIS log - parse field positions
        fields=$(grep "^#Fields:" "$file" | head -1)
        time_col=$(echo "$fields" | awk '{for(i=1;i<=NF;i++) if($i=="time") print i-1}')
        uri_col=$(echo "$fields" | awk '{for(i=1;i<=NF;i++) if($i=="cs-uri-stem") print i-1}')
        status_col=$(echo "$fields" | awk '{for(i=1;i<=NF;i++) if($i=="sc-status") print i-1}')
        
        awk -v path="$path_pattern" -v tstart="$time_start" -v tend="$time_end" \
            -v code="$error_code" -v tc="$time_col" -v uc="$uri_col" -v sc="$status_col" \
            -v fname="$file" '
        !/^#/ {
            if ((tstart == "" || $tc >= tstart) && (tend == "" || $tc <= tend) &&
                (path == "" || $uc ~ path) &&
                (code == "" || $sc == code)) {
                print fname ":" NR ":" $0
            }
        }' "$file"
    else
        # .NET or other log - simple pattern matching
        pattern=""
        [[ -n "$path_pattern" ]] && pattern="${pattern:+$pattern|}$path_pattern"
        [[ -n "$time_start" ]] && pattern="${pattern:+$pattern|}$time_start"
        [[ -n "$time_end" ]] && pattern="${pattern:+$pattern|}$time_end"
        [[ -n "$error_code" ]] && pattern="${pattern:+$pattern|}\b$error_code\b"
        
        if [[ -n "$pattern" ]]; then
            grep -nE "${pattern}" "$file" 2>/dev/null | sed "s|^|$file:|"
        fi
    fi
done > "$temp_results"

if [[ ! -s "$temp_results" ]]; then
    echo "No matches found."
    rm "$temp_results"
    exit 1
fi

cat "$temp_results" | fzf --ansi \
    --delimiter=: \
    --preview 'line={2}; batcat --color=always --highlight-line $line -r $((line-5)):$((line+5)) {1} 2>/dev/null || sed -n "$((line-5)),$((line+5))p" {1}' \
    --preview-window='right:70%' \
    --bind 'enter:execute(${EDITOR:-vim} +{2} {1})' \
    --bind 'shift-up:preview-up,shift-down:preview-down' \
    --bind 'shift-left:preview-page-up,shift-right:preview-page-down'

rm "$temp_results"
