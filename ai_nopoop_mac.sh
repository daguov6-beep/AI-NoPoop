#!/usr/bin/env bash
# ==============================================================================
# AI-NoPoop (🚫💩 AI 禁止拉屎) v1.1.0 - macOS Edition
# Pure Bash 3.2+ / BSD compatible (zero external dependencies, Intel & Apple Silicon)
#
# Usage:
#   ./ai_nopoop_mac.sh                  # Interactive menu
#   ./ai_nopoop_mac.sh audit            # Read-only AI storage radar + 48h writer detector
#   ./ai_nopoop_mac.sh clean --dry-run  # Preview safe green-tier caches
#   ./ai_nopoop_mac.sh autowipe 2048    # Auto-wipe if green cache >= 2048 MB
#   ./ai_nopoop_mac.sh hub              # Show / configure official env vars (~/.zshrc)
#   ./ai_nopoop_mac.sh report           # Generate visual HTML report
# ==============================================================================

set -u

APP_VERSION="1.1.1"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SCRIPT_PATH="$SCRIPT_DIR/$(basename "$0")"
USER_HOME="$HOME"
LIB_APP="$USER_HOME/Library/Application Support"
LIB_CACHE="$USER_HOME/Library/Caches"
LIB_LOGS="$USER_HOME/Library/Logs"
LIB_CONT="$USER_HOME/Library/Containers"
PLIST_PATH="$USER_HOME/Library/LaunchAgents/com.ainopoop.autowipe.plist"

# ANSI Colors
C_CYAN='\033[0;36m'
C_GREEN='\033[0;32m'
C_YELLOW='\033[0;33m'
C_RED='\033[0;31m'
C_MAGENTA='\033[0;35m'
C_RESET='\033[0m'

# Hard safety guard: refuse root, $HOME, ~/Library, ~/Library/Application Support, /System, /Applications
is_safe_to_clean() {
    local target="${1%/}"
    [ -z "$target" ] && return 1
    case "$target" in
        "/"|"/System"*|"/Applications"|"/Users"|"$USER_HOME"|"$USER_HOME/Library"|"$LIB_APP"|"$LIB_CACHE"|"$LIB_CONT")
            return 1 ;;
    esac
    # Require at least 4 slash-separated components (e.g. /Users/name/Library/Caches/xxx)
    local depth
    depth="$(printf '%s' "$target" | awk -F'/' '{print NF}')"
    [ "$depth" -lt 4 ] && return 1
    return 0
}

# BSD-compatible folder size in KB
dir_kb() {
    local p="$1"
    [ -d "$p" ] || { echo 0; return; }
    du -sk "$p" 2>/dev/null | awk '{print $1+0}'
}

# BSD-compatible file count
dir_files() {
    local p="$1"
    [ -d "$p" ] || { echo 0; return; }
    find "$p" -type f 2>/dev/null | wc -l | tr -d ' '
}

# BSD-compatible files modified in last 48 hours (-mtime -2)
dir_mod48_count() {
    local p="$1"
    [ -d "$p" ] || { echo 0; return; }
    find "$p" -type f -mtime -2 2>/dev/null | wc -l | tr -d ' '
}

kb_to_mb() {
    awk -v k="$1" 'BEGIN { printf "%.1f", k / 1024.0 }'
}

kb_to_gb() {
    awk -v k="$1" 'BEGIN { printf "%.2f", k / 1048576.0 }'
}

html_escape() {
    printf '%s' "$1" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g'
}

# Parallel arrays for Bash 3.2 compatibility (App Name | Pipe-separated paths)
init_app_ledger() {
    APP_NAMES=(
        "Antigravity"
        "Cursor"
        "Windsurf"
        "Trae"
        "VS Code & Copilot"
        "OpenAI ChatGPT / Codex"
        "Claude Desktop / Code"
        "Google & Gemini"
        "Ollama Local LLMs"
        "LM Studio / Jan / AnythingLLM"
        "HuggingFace & PyTorch Cache"
        "Cherry Studio / Chatbox"
        "Doubao / Kimi / Qwen / DeepSeek"
        "WorkBuddy / CodeBuddy / ima"
        "Playwright AI Browsers"
        "Other AI (Continue / Aider / Agents)"
    )

    local ollama_extra="${OLLAMA_MODELS:-}"
    local hf_extra="${HF_HOME:-}"
    local pw_extra="${PLAYWRIGHT_BROWSERS_PATH:-}"

    APP_PATHS=(
        "$USER_HOME/.gemini|$LIB_APP/Antigravity|$LIB_CACHE/Antigravity"
        "$USER_HOME/.cursor|$LIB_APP/Cursor|$LIB_CACHE/Cursor"
        "$USER_HOME/.codeium|$LIB_APP/Windsurf|$LIB_CACHE/Windsurf"
        "$USER_HOME/.trae|$LIB_APP/Trae|$LIB_CACHE/Trae"
        "$USER_HOME/.vscode|$LIB_APP/Code|$LIB_CACHE/com.microsoft.VSCode|$USER_HOME/.aitk"
        "$USER_HOME/.codex|$LIB_APP/com.openai.chat|$LIB_CACHE/com.openai.chat|$LIB_CONT/com.openai.chat"
        "$USER_HOME/.claude|$LIB_APP/Claude|$LIB_CACHE/com.anthropic.claudefordesktop"
        "$LIB_APP/Google|$LIB_APP/Gemini|$LIB_CACHE/Google"
        "$USER_HOME/.ollama|$LIB_APP/Ollama|$ollama_extra"
        "$USER_HOME/.lmstudio|$USER_HOME/.cache/lm-studio|$LIB_APP/LM Studio|$USER_HOME/jan|$LIB_APP/Jan|$LIB_APP/anythingllm-desktop"
        "$USER_HOME/.cache/huggingface|$USER_HOME/.cache/torch|$hf_extra"
        "$LIB_APP/CherryStudio|$LIB_APP/xyz.chatboxapp.app"
        "$LIB_APP/Doubao|$LIB_APP/Kimi|$LIB_APP/Qwen|$USER_HOME/.dsh|$LIB_APP/@deepseek-ai"
        "$USER_HOME/.workbuddy|$USER_HOME/.codebuddy|$LIB_APP/WorkBuddy|$LIB_APP/ima.copilot"
        "$LIB_CACHE/ms-playwright|$pw_extra"
        "$USER_HOME/.continue|$USER_HOME/.aider|$USER_HOME/.agents|$USER_HOME/.speechify"
    )
}

# Strict allowlist of pure cache / log directories ONLY (never Application Support roots!)
init_green_caches() {
    GREEN_NAMES=(
        "Chrome Cache"
        "Chrome Code Cache"
        "Edge Cache"
        "Antigravity Cache"
        "Antigravity Code Cache"
        "Cursor Cache"
        "Cursor Code Cache"
        "Windsurf Cache"
        "Trae Cache"
        "VS Code Cache"
        "VS Code CachedData"
        "Claude Cache"
        "ChatGPT Cache"
        "WorkBuddy Logs"
        "WorkBuddy Cache"
        "pip Cache"
        "uv Cache"
        "npm Cache"
    )
    GREEN_PATHS=(
        "$LIB_CACHE/Google/Chrome/Default/Cache"
        "$LIB_CACHE/Google/Chrome/Default/Code Cache"
        "$LIB_CACHE/Microsoft Edge/Default/Cache"
        "$LIB_APP/Antigravity/Cache"
        "$LIB_APP/Antigravity/Code Cache"
        "$LIB_APP/Cursor/Cache"
        "$LIB_APP/Cursor/Code Cache"
        "$LIB_APP/Windsurf/Cache"
        "$LIB_APP/Trae/Cache"
        "$LIB_APP/Code/Cache"
        "$LIB_APP/Code/CachedData"
        "$LIB_APP/Claude/Cache"
        "$LIB_CACHE/com.openai.chat"
        "$USER_HOME/.workbuddy/logs"
        "$USER_HOME/.workbuddy/cache"
        "${PIP_CACHE_DIR:-$LIB_CACHE/pip}"
        "${UV_CACHE_DIR:-$LIB_CACHE/uv}"
        "${NPM_CONFIG_CACHE:-$USER_HOME/.npm}"
    )
}

show_audit() {
    init_app_ledger
    init_green_caches
    printf "\n${C_CYAN}================================================================${C_RESET}\n"
    printf "${C_CYAN}  AI-NoPoop v%s (macOS) | AI 藏屎地图（只读扫描，不改文件）${C_RESET}\n" "$APP_VERSION"
    printf "${C_CYAN}================================================================${C_RESET}\n\n"

    local grand_kb=0
    local found_apps=0
    local hot_apps=0
    local i=0

    while [ "$i" -lt "${#APP_NAMES[@]}" ]; do
        local name="${APP_NAMES[$i]}"
        local plist="${APP_PATHS[$i]}"
        local app_kb=0
        local app_files=0
        local app_mod48=0
        local details=""

        local old_ifs="$IFS"
        IFS='|'
        for p in $plist; do
            IFS="$old_ifs"
            [ -z "$p" ] && continue
            [ -d "$p" ] || continue
            local kb fl m48
            kb="$(dir_kb "$p")"
            fl="$(dir_files "$p")"
            if [ "$kb" -gt 0 ] || [ "$fl" -gt 0 ]; then
                m48="$(dir_mod48_count "$p")"
                app_kb=$((app_kb + kb))
                app_files=$((app_files + fl))
                app_mod48=$((app_mod48 + m48))
                details="${details}    - ${p} ($(kb_to_mb "$kb") MB, ${fl} files, 48h mod: ${m48})\n"
            fi
        done
        IFS="$old_ifs"

        if [ "$app_kb" -gt 0 ] || [ "$app_files" -gt 0 ]; then
            found_apps=$((found_apps + 1))
            grand_kb=$((grand_kb + app_kb))
            if [ "$app_mod48" -ge 50 ]; then
                hot_apps=$((hot_apps + 1))
                printf "${C_YELLOW}[%s] %s GB (%s MB, %s files) | 🔥 48h Active Writer (%s files)${C_RESET}\n" \
                    "$name" "$(kb_to_gb "$app_kb")" "$(kb_to_mb "$app_kb")" "$app_files" "$app_mod48"
            else
                printf "${C_GREEN}[%s] %s GB (%s MB, %s files) | Static/Low${C_RESET}\n" \
                    "$name" "$(kb_to_gb "$app_kb")" "$(kb_to_mb "$app_kb")" "$app_files"
            fi
            printf "%b" "$details"
        fi
        i=$((i + 1))
    done

    printf "\n${C_YELLOW}Detected %s AI categories (%s active in 48h) | Total: %s GB${C_RESET}\n" \
        "$found_apps" "$hot_apps" "$(kb_to_gb "$grand_kb")"

    printf "\n${C_CYAN}--- Green-Tier Safe Cleanable Caches ---${C_RESET}\n"
    local clean_kb=0
    i=0
    while [ "$i" -lt "${#GREEN_NAMES[@]}" ]; do
        local gp="${GREEN_PATHS[$i]}"
        if [ -d "$gp" ] && is_safe_to_clean "$gp"; then
            local ckb
            ckb="$(dir_kb "$gp")"
            if [ "$ckb" -gt 0 ]; then
                clean_kb=$((clean_kb + ckb))
                printf "  - %-24s %8s MB  (%s)\n" "${GREEN_NAMES[$i]}" "$(kb_to_mb "$ckb")" "$gp"
            fi
        fi
        i=$((i + 1))
    done
    printf "${C_GREEN}Total Green-Tier Cleanable: %s MB (%s GB)${C_RESET}\n" "$(kb_to_mb "$clean_kb")" "$(kb_to_gb "$clean_kb")"
}

invoke_green_clean() {
    local dry_run="${1:-0}"
    init_green_caches
    printf "\n${C_GREEN}================================================================${C_RESET}\n"
    printf "${C_GREEN}  AI-NoPoop (macOS) | 🧻 一键擦屁股（严格白名单，绝不碰登录与对话）${C_RESET}\n"
    printf "${C_GREEN}================================================================${C_RESET}\n\n"

    local total_kb=0
    local i=0
    while [ "$i" -lt "${#GREEN_NAMES[@]}" ]; do
        local gp="${GREEN_PATHS[$i]}"
        if [ -d "$gp" ] && is_safe_to_clean "$gp"; then
            local kb
            kb="$(dir_kb "$gp")"
            if [ "$kb" -gt 0 ]; then
                total_kb=$((total_kb + kb))
                printf "  - %-24s %8s MB  (%s)\n" "${GREEN_NAMES[$i]}" "$(kb_to_mb "$kb")" "$gp"
            fi
        fi
        i=$((i + 1))
    done

    if [ "$total_kb" -eq 0 ]; then
        printf "${C_GREEN}All green-tier caches are already clean!${C_RESET}\n"
        return 0
    fi

    printf "\n${C_YELLOW}Estimated cleanable: %s MB (SSD Tip: clean once every 1-2 months, not daily!)${C_RESET}\n" "$(kb_to_mb "$total_kb")"
    if [ "$dry_run" -eq 1 ]; then
        printf "${C_CYAN}[Dry-Run] Preview only. No files deleted.${C_RESET}\n"
        return 0
    fi

    printf "Confirm wiping the green-tier caches above? Type Y to proceed: "
    read -r ans
    if [ "$ans" != "Y" ] && [ "$ans" != "y" ]; then
        echo "Cancelled. No files deleted."
        return 0
    fi

    local freed_kb=0
    i=0
    while [ "$i" -lt "${#GREEN_NAMES[@]}" ]; do
        local gp="${GREEN_PATHS[$i]}"
        if [ -d "$gp" ] && is_safe_to_clean "$gp"; then
            local before after diff
            before="$(dir_kb "$gp")"
            if [ "$before" -gt 0 ]; then
                find "$gp" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null || true
                after="$(dir_kb "$gp")"
                diff=$((before - after))
                [ "$diff" -lt 0 ] && diff=0
                freed_kb=$((freed_kb + diff))
                printf "  [OK] %-22s Freed %s MB\n" "${GREEN_NAMES[$i]}" "$(kb_to_mb "$diff")"
            fi
        fi
        i=$((i + 1))
    done
    printf "\n${C_GREEN}Done! Total freed: %s MB (%s GB)${C_RESET}\n" "$(kb_to_mb "$freed_kb")" "$(kb_to_gb "$freed_kb")"
}

invoke_autowipe() {
    local limit_mb="${1:-2048}"
    local dry_run="${2:-0}"
    init_green_caches

    local total_kb=0
    local i=0
    while [ "$i" -lt "${#GREEN_PATHS[@]}" ]; do
        local gp="${GREEN_PATHS[$i]}"
        if [ -d "$gp" ] && is_safe_to_clean "$gp"; then
            total_kb=$((total_kb + $(dir_kb "$gp")))
        fi
        i=$((i + 1))
    done

    local total_mb
    total_mb="$(awk -v k="$total_kb" 'BEGIN { printf "%d", k / 1024 }')"
    local log_dir="$SCRIPT_DIR/local_backups"
    mkdir -p "$log_dir"
    local log_file="$log_dir/autowipe.log"
    local ts
    ts="$(date '+%Y-%m-%d %H:%M:%S')"

    if [ "$total_mb" -lt "$limit_mb" ]; then
        local msg="[$ts] [AutoWipe] Green cache ${total_mb} MB < threshold ${limit_mb} MB. Skipped (SSD-friendly)."
        echo "$msg" >> "$log_file"
        printf "${C_GREEN}%s${C_RESET}\n" "$msg"
        return 0
    fi

    if [ "$dry_run" -eq 1 ]; then
        printf "${C_CYAN}[%s] [AutoWipe-DryRun] Green cache %s MB >= %s MB. Dry-run: nothing deleted.${C_RESET}\n" "$ts" "$total_mb" "$limit_mb"
        return 0
    fi

    local freed_kb=0
    i=0
    while [ "$i" -lt "${#GREEN_PATHS[@]}" ]; do
        local gp="${GREEN_PATHS[$i]}"
        if [ -d "$gp" ] && is_safe_to_clean "$gp"; then
            local before after diff
            before="$(dir_kb "$gp")"
            if [ "$before" -gt 0 ]; then
                find "$gp" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null || true
                after="$(dir_kb "$gp")"
                diff=$((before - after))
                [ "$diff" -lt 0 ] && diff=0
                freed_kb=$((freed_kb + diff))
            fi
        fi
        i=$((i + 1))
    done

    local msg="[$ts] [AutoWipe] Triggered (${total_mb} MB >= ${limit_mb} MB). Freed $(kb_to_mb "$freed_kb") MB."
    echo "$msg" >> "$log_file"
    printf "${C_GREEN}%s${C_RESET}\n" "$msg"
}

invoke_schedule_manager() {
    printf "\n${C_MAGENTA}================================================================${C_RESET}\n"
    printf "${C_MAGENTA}  AI-NoPoop (macOS) | 🤖 自动擦屁股 (Native launchd LaunchAgent)${C_RESET}\n"
    printf "${C_MAGENTA}================================================================${C_RESET}\n\n"

    if [ -f "$PLIST_PATH" ]; then
        printf "${C_GREEN}Status: ENABLED (%s)${C_RESET}\n" "$PLIST_PATH"
    else
        printf "${C_YELLOW}Status: DISABLED (default off, 0 background RAM)${C_RESET}\n"
    fi

    echo "  [1] Enable / Update Auto-Wipe (custom interval days + threshold MB)"
    echo "  [2] Dry-run test Auto-Wipe logic now (no deletion)"
    echo "  [3] Disable & remove launchd LaunchAgent"
    echo "  [0] Back"
    printf "Choose: "
    read -r sub
    case "$sub" in
        1)
            printf "Check every how many days? (default 30): "
            read -r days_in
            local days="${days_in:-30}"
            case "$days" in ''|*[!0-9]*) days=30 ;; esac
            [ "$days" -lt 1 ] && days=30

            printf "Trigger wipe only when green cache >= MB? (default 2048): "
            read -r mb_in
            local limit="${mb_in:-2048}"
            case "$limit" in ''|*[!0-9]*) limit=2048 ;; esac
            [ "$limit" -lt 100 ] && limit=2048

            local secs=$((days * 86400))
            mkdir -p "$USER_HOME/Library/LaunchAgents"
            cat > "$PLIST_PATH" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.ainopoop.autowipe</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>${SCRIPT_PATH}</string>
        <string>autowipe</string>
        <string>${limit}</string>
    </array>
    <key>StartInterval</key>
    <integer>${secs}</integer>
    <key>RunAtLoad</key>
    <false/>
</dict>
</plist>
EOF
            launchctl unload "$PLIST_PATH" 2>/dev/null || true
            launchctl load "$PLIST_PATH" 2>/dev/null || true
            printf "${C_GREEN}[OK] Auto-Wipe enabled! Checks every %s days; cleans only when green cache >= %s MB.${C_RESET}\n" "$days" "$limit"
            ;;
        2)
            invoke_autowipe 2048 1
            ;;
        3)
            if [ -f "$PLIST_PATH" ]; then
                launchctl unload "$PLIST_PATH" 2>/dev/null || true
                rm -f "$PLIST_PATH"
                printf "${C_GREEN}[OK] Auto-Wipe LaunchAgent removed.${C_RESET}\n"
            else
                echo "Auto-Wipe is already disabled."
            fi
            ;;
    esac
}

invoke_hub_wizard() {
    local interactive="${1:-1}"
    printf "\n${C_CYAN}================================================================${C_RESET}\n"
    printf "${C_CYAN}  AI-NoPoop (macOS) | 📦 Official Env Var Hub (~/.zshrc)${C_RESET}\n"
    printf "${C_CYAN}================================================================${C_RESET}\n\n"

    printf "  OLLAMA_MODELS            = %s\n" "${OLLAMA_MODELS:-(default ~/.ollama/models)}"
    printf "  HF_HOME                  = %s\n" "${HF_HOME:-(default ~/.cache/huggingface)}"
    printf "  PIP_CACHE_DIR            = %s\n" "${PIP_CACHE_DIR:-(default ~/Library/Caches/pip)}"
    printf "  UV_CACHE_DIR             = %s\n" "${UV_CACHE_DIR:-(default ~/Library/Caches/uv)}"
    printf "  NPM_CONFIG_CACHE         = %s\n" "${NPM_CONFIG_CACHE:-(default ~/.npm)}"
    printf "  PLAYWRIGHT_BROWSERS_PATH = %s\n\n" "${PLAYWRIGHT_BROWSERS_PATH:-(default ~/Library/Caches/ms-playwright)}"

    [ "$interactive" -eq 0 ] && return 0

    printf "Configure unified AI_Hub directory (supports external SSD like /Volumes/SSD/AI_Hub)? Type Y to proceed: "
    read -r ans
    if [ "$ans" != "Y" ] && [ "$ans" != "y" ]; then return 0; fi

    printf "Enter target AI_Hub path (press Enter for %s/AI_Hub): " "$USER_HOME"
    read -r hub_root
    [ -z "$hub_root" ] && hub_root="$USER_HOME/AI_Hub"
    hub_root="${hub_root%/}"

    mkdir -p "$hub_root/Models/ollama" "$hub_root/Models/huggingface" \
             "$hub_root/Caches/pip" "$hub_root/Caches/uv" "$hub_root/Caches/npm" "$hub_root/Caches/ms-playwright"

    local rc_file="$USER_HOME/.zshrc"
    touch "$rc_file"
    local bak_dir="$SCRIPT_DIR/local_backups"
    mkdir -p "$bak_dir"
    local ts
    ts="$(date '+%Y%m%d_%H%M%S')"
    cp "$rc_file" "$bak_dir/zshrc_backup_${ts}.bak"
    printf "${C_GREEN}Backed up ~/.zshrc to %s/zshrc_backup_%s.bak${C_RESET}\n" "$bak_dir" "$ts"

    # Idempotent block replacement (never duplicates lines)
    local tmp_rc="$bak_dir/.zshrc.tmp"
    awk '
        /# >>> AI-NoPoop Hub >>>/ { skip=1; next }
        /# <<< AI-NoPoop Hub <<</ { skip=0; next }
        !skip { print }
    ' "$rc_file" > "$tmp_rc"

    local ollama_target="${OLLAMA_MODELS:-$hub_root/Models/ollama}"
    cat >> "$tmp_rc" <<EOF
# >>> AI-NoPoop Hub >>>
export OLLAMA_MODELS="$ollama_target"
export HF_HOME="$hub_root/Models/huggingface"
export PIP_CACHE_DIR="$hub_root/Caches/pip"
export UV_CACHE_DIR="$hub_root/Caches/uv"
export NPM_CONFIG_CACHE="$hub_root/Caches/npm"
export PLAYWRIGHT_BROWSERS_PATH="$hub_root/Caches/ms-playwright"
# <<< AI-NoPoop Hub <<<
EOF
    mv "$tmp_rc" "$rc_file"
    printf "${C_GREEN}[OK] Updated ~/.zshrc cleanly! Run 'source ~/.zshrc' or reopen Terminal to activate.${C_RESET}\n"
}

invoke_surveillance_camera() {
    local max_secs="${1:-0}"
    printf "\n${C_RED}================================================================${C_RESET}\n"
    printf "${C_RED}  AI-NoPoop (macOS) | 📹 Surveillance Camera ON (Live Disk Watcher)${C_RESET}\n"
    printf "  Press Ctrl+C to stop (100%% read-only)\n"
    printf "${C_RED}================================================================${C_RESET}\n\n"

    local watch_names=("Antigravity" "Cursor" "Claude" "ChatGPT" "WorkBuddy" "Google" "ChromeCache" "Ollama")
    local watch_paths=(
        "$LIB_APP/Antigravity"
        "$LIB_APP/Cursor"
        "$LIB_APP/Claude"
        "$LIB_APP/com.openai.chat"
        "$USER_HOME/.workbuddy"
        "$LIB_APP/Google"
        "$LIB_CACHE/Google/Chrome/Default/Cache"
        "$USER_HOME/.ollama"
    )

    local marker="/tmp/ainopoop_cam_marker_$$"
    touch "$marker"
    trap 'rm -f "$marker"' EXIT INT TERM

    local elapsed=0
    local interval=5
    printf "${C_CYAN}Watching AI directories every %ss...${C_RESET}\n" "$interval"

    while true; do
        sleep "$interval"
        elapsed=$((elapsed + interval))
        local ts caught="" i=0
        ts="$(date '+%H:%M:%S')"
        while [ "$i" -lt "${#watch_names[@]}" ]; do
            local wp="${watch_paths[$i]}"
            if [ -d "$wp" ]; then
                local cnt
                cnt="$(find "$wp" -type f -newer "$marker" 2>/dev/null | wc -l | tr -d ' ')"
                if [ "$cnt" -gt 0 ]; then
                    caught="${caught}${watch_names[$i]} (+${cnt} files); "
                fi
            fi
            i=$((i + 1))
        done
        touch "$marker"
        if [ -n "$caught" ]; then
            printf "${C_YELLOW}[%s] [CAUGHT!] Active writes -> %s${C_RESET}\n" "$ts" "$caught"
        else
            printf "[%s] [Quiet] No new writes in watched AI directories.\n" "$ts"
        fi
        if [ "$max_secs" -gt 0 ] && [ "$elapsed" -ge "$max_secs" ]; then break; fi
    done
    rm -f "$marker"
}

export_html_report() {
    init_app_ledger
    init_green_caches
    printf "\n${C_CYAN}Scanning and generating visual HTML report...${C_RESET}\n"

    local logo_svg=""
    [ -f "$SCRIPT_DIR/assets/logo.svg" ] && logo_svg="$(cat "$SCRIPT_DIR/assets/logo.svg")"

    local grand_kb=0 found_apps=0 hot_apps=0 max_kb=1
    local i=0
    local app_kbs=() app_fls=() app_m48s=() app_htmls=()

    while [ "$i" -lt "${#APP_NAMES[@]}" ]; do
        local plist="${APP_PATHS[$i]}"
        local akb=0 afl=0 am48=0
        local lis=""
        local old_ifs="$IFS"
        IFS='|'
        for p in $plist; do
            IFS="$old_ifs"
            [ -z "$p" ] && continue
            [ -d "$p" ] || continue
            local kb fl m48
            kb="$(dir_kb "$p")"
            fl="$(dir_files "$p")"
            if [ "$kb" -gt 0 ] || [ "$fl" -gt 0 ]; then
                m48="$(dir_mod48_count "$p")"
                akb=$((akb + kb))
                afl=$((afl + fl))
                am48=$((am48 + m48))
                lis="${lis}<li><code>$(html_escape "$p")</code> <span>$(kb_to_mb "$kb") MB · ${fl} files</span></li>"
            fi
        done
        IFS="$old_ifs"
        app_kbs[$i]="$akb"
        app_fls[$i]="$afl"
        app_m48s[$i]="$am48"
        app_htmls[$i]="$lis"
        if [ "$akb" -gt 0 ] || [ "$afl" -gt 0 ]; then
            found_apps=$((found_apps + 1))
            grand_kb=$((grand_kb + akb))
            [ "$akb" -gt "$max_kb" ] && max_kb="$akb"
            [ "$am48" -ge 50 ] && hot_apps=$((hot_apps + 1))
        fi
        i=$((i + 1))
    done

    local cards=""
    i=0
    while [ "$i" -lt "${#APP_NAMES[@]}" ]; do
        local akb="${app_kbs[$i]}"
        local afl="${app_fls[$i]}"
        if [ "$akb" -gt 0 ] || [ "$afl" -gt 0 ]; then
            local am48="${app_m48s[$i]}"
            local pct
            pct="$(awk -v a="$akb" -v m="$max_kb" 'BEGIN { p=(a/m)*100; if(p>100) p=100; printf "%.1f", p }')"
            local status="cool" badge="<span class='badge cool'>Static / Low</span>"
            if [ "$am48" -ge 50 ]; then
                status="hot"
                badge="<span class='badge hot'>48h Active (${am48} files)</span>"
            fi
            local safe_name
            safe_name="$(html_escape "${APP_NAMES[$i]}")"
            cards="${cards}<details class='app-card' data-status='${status}' data-name='${safe_name}'><summary><div class='row-top'><div class='app-title'>${safe_name} ${badge}</div><div class='app-size'>$(kb_to_gb "$akb") GB <small>($(kb_to_mb "$akb") MB · ${afl} files)</small></div></div><div class='bar-bg'><div class='bar-fill ${status}' style='width:${pct}%'></div></div></summary><ul class='path-list'>${app_htmls[$i]}</ul></details>"
        fi
        i=$((i + 1))
    done

    local clean_kb=0 cache_lis=""
    i=0
    while [ "$i" -lt "${#GREEN_NAMES[@]}" ]; do
        local gp="${GREEN_PATHS[$i]}"
        if [ -d "$gp" ] && is_safe_to_clean "$gp"; then
            local ckb
            ckb="$(dir_kb "$gp")"
            if [ "$ckb" -gt 0 ]; then
                clean_kb=$((clean_kb + ckb))
                cache_lis="${cache_lis}<li><div><strong>$(html_escape "${GREEN_NAMES[$i]}")</strong><br><code>$(html_escape "$gp")</code></div><span class='cache-mb'>$(kb_to_mb "$ckb") MB</span></li>"
            fi
        fi
        i=$((i + 1))
    done

    local scanned_at out_path
    scanned_at="$(date '+%Y-%m-%d %H:%M:%S')"
    out_path="$SCRIPT_DIR/AI-NoPoop-Report.html"

    cat > "$out_path" <<EOF
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>AI-NoPoop v${APP_VERSION} (macOS) · AI Storage Radar Report</title>
<style>
  :root { --bg:#0b1120; --surface:#111a2e; --card:#17223b; --border:#263554; --text:#f8fafc; --muted:#94a3b8; --accent:#38bdf8; --danger:#f43f5e; --ok:#22c55e; --code-bg:#090f1d; }
  body.light { --bg:#f1f5f9; --surface:#ffffff; --card:#ffffff; --border:#cbd5e1; --text:#0f172a; --muted:#475569; --accent:#0284c7; --danger:#e11d48; --ok:#16a34a; --code-bg:#f8fafc; }
  * { box-sizing:border-box; }
  body { margin:0; padding:28px 16px 48px; background:var(--bg); color:var(--text); font-family:-apple-system,BlinkMacSystemFont,"SF Pro Display","PingFang SC",sans-serif; }
  .wrap { max-width:960px; margin:0 auto; }
  .hero { display:flex; align-items:center; justify-content:space-between; gap:18px; flex-wrap:wrap; background:var(--surface); border:1px solid var(--border); border-radius:20px; padding:22px 24px; margin-bottom:18px; }
  .hero-left { display:flex; align-items:center; gap:18px; }
  .hero svg { width:72px; height:72px; flex-shrink:0; }
  .hero h1 { margin:0 0 6px; font-size:23px; }
  .hero p { margin:0; color:var(--muted); font-size:13px; }
  .btn { border:1px solid var(--border); background:var(--card); color:var(--text); padding:9px 14px; border-radius:10px; cursor:pointer; font-size:13px; font-weight:600; }
  .stats { display:grid; grid-template-columns:repeat(auto-fit,minmax(200px,1fr)); gap:14px; margin-bottom:20px; }
  .stat { background:var(--surface); border:1px solid var(--border); border-radius:16px; padding:18px 20px; }
  .stat .label { color:var(--muted); font-size:12px; margin-bottom:6px; text-transform:uppercase; }
  .stat .val { font-size:28px; font-weight:800; color:var(--accent); }
  .stat .val.hot { color:var(--danger); }
  .stat .val.ok { color:var(--ok); }
  .app-card { background:var(--card); border:1px solid var(--border); border-radius:14px; padding:14px 18px; margin-bottom:11px; }
  .app-card summary { cursor:pointer; list-style:none; }
  .row-top { display:flex; justify-content:space-between; align-items:center; gap:12px; flex-wrap:wrap; margin-bottom:10px; }
  .app-title { font-weight:700; font-size:15px; display:flex; align-items:center; gap:8px; }
  .badge { font-size:11px; padding:2px 9px; border-radius:999px; font-weight:600; }
  .badge.hot { background:rgba(244,63,94,.16); color:#fb7185; border:1px solid rgba(244,63,94,.38); }
  .badge.cool { background:rgba(34,197,94,.14); color:#4ade80; border:1px solid rgba(34,197,94,.32); }
  .bar-bg { height:8px; background:var(--code-bg); border-radius:999px; overflow:hidden; }
  .bar-fill { height:100%; background:linear-gradient(90deg,#38bdf8,#6366f1); border-radius:999px; }
  .bar-fill.hot { background:linear-gradient(90deg,#fb923c,#f43f5e); }
  .path-list { margin:12px 0 0; padding:12px 0 0; border-top:1px dashed var(--border); list-style:none; }
  .path-list li { display:flex; justify-content:space-between; gap:12px; padding:5px 0; font-size:12.5px; color:var(--muted); flex-wrap:wrap; }
  .path-list code { background:var(--code-bg); padding:2px 7px; border-radius:6px; color:var(--accent); word-break:break-all; }
  .cache-box { background:var(--card); border:1px solid var(--border); border-radius:14px; padding:16px 20px; margin-top:20px; }
  .cache-list { list-style:none; margin:0; padding:0; }
  .cache-list li { display:flex; justify-content:space-between; align-items:center; gap:12px; padding:9px 0; border-bottom:1px dashed var(--border); }
  .cache-mb { font-weight:800; color:var(--ok); }
  .footer { text-align:center; color:var(--muted); font-size:12px; margin-top:28px; }
</style>
</head>
<body>
<div class="wrap">
  <div class="hero">
    <div class="hero-left">
      ${logo_svg}
      <div>
        <h1>AI-NoPoop (macOS) · AI Storage Radar Report</h1>
        <p>v${APP_VERSION} · Scanned at ${scanned_at} · 100% local &amp; offline</p>
      </div>
    </div>
    <button class="btn" onclick="document.body.classList.toggle('light')">Toggle Light / Dark</button>
  </div>
  <div class="stats">
    <div class="stat"><div class="label">AI Categories</div><div class="val">${found_apps}</div></div>
    <div class="stat"><div class="label">Total Footprint</div><div class="val">$(kb_to_gb "$grand_kb") GB</div></div>
    <div class="stat"><div class="label">48h Active Writers</div><div class="val hot">${hot_apps}</div></div>
    <div class="stat"><div class="label">Green Cleanable</div><div class="val ok">$(kb_to_mb "$clean_kb") MB</div></div>
  </div>
  ${cards}
  <div class="cache-box">
    <h3 style="margin:0 0 10px;font-size:15px;">Green-Tier Safe Cleanable Caches</h3>
    <ul class="cache-list">${cache_lis}</ul>
  </div>
  <div class="footer">Generated by AI-NoPoop v${APP_VERSION} · https://github.com/daguov6-beep/AI-NoPoop</div>
</div>
</body>
</html>
EOF

    printf "${C_GREEN}Report generated: %s${C_RESET}\n" "$out_path"
    command -v open >/dev/null 2>&1 && open "$out_path" 2>/dev/null || true
}

# CLI entry dispatch
CMD="${1:-menu}"
ARG2="${2:-}"

case "$CMD" in
    audit)    show_audit; exit 0 ;;
    clean)    [ "$ARG2" = "--dry-run" ] && invoke_green_clean 1 || invoke_green_clean 0; exit 0 ;;
    autowipe) invoke_autowipe "${ARG2:-2048}" "$([ "${3:-}" = "--dry-run" ] && echo 1 || echo 0)"; exit 0 ;;
    schedule) invoke_schedule_manager; exit 0 ;;
    hub)      invoke_hub_wizard 0; exit 0 ;;
    watch)    invoke_surveillance_camera "${ARG2:-0}"; exit 0 ;;
    report)   export_html_report; exit 0 ;;
esac

while true; do
    printf "\n${C_CYAN}================ AI-NoPoop v%s (macOS · 🚫💩 AI 禁止拉屎) ================${C_RESET}\n" "$APP_VERSION"
    echo "  [1] 🗺️  扫描 AI 藏屎地图 (Read-only Radar + 48h Active Writers)"
    echo "  [2] 🧻 一键擦屁股 (Green-Tier Safe Cache Wipe)"
    echo "  [3] 💩➡️📦 去别处拉 (Redirect Models/Caches to AI_Hub or External SSD)"
    echo "  [4] 📹 按个监控摄像头 (Live Surveillance: Catch Real-Time SSD Writers)"
    echo "  [5] 🤖 自动擦屁股 (Native macOS launchd Auto-Wipe)"
    echo "  [6] 📊 导出可视化 HTML 体检报告 (Visual HTML Report)"
    echo "  [0] 退出 (Exit)"
    printf "请选择 (Choose 0-6): "
    read -r choice
    case "$choice" in
        1) show_audit ;;
        2) invoke_green_clean 0 ;;
        3) invoke_hub_wizard 1 ;;
        4) invoke_surveillance_camera 0 ;;
        5) invoke_schedule_manager ;;
        6) export_html_report ;;
        0) exit 0 ;;
        *) printf "${C_RED}Invalid option. Please enter 0-6.${C_RESET}\n" ;;
    esac
done
