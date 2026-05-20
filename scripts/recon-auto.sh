#!/bin/bash
# recon-auto.sh - Automation Recon Script
# Usage: ./scripts/recon-auto.sh
# Author: Cybersecurity Bootcamp - ibimbing

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(dirname "$SCRIPT_DIR")"
INPUT_FILE="$BASE_DIR/input/domains.txt"
ALL_SUBS="$BASE_DIR/output/all-subdomains.txt"
LIVE_FILE="$BASE_DIR/output/live.txt"
PROGRESS_LOG="$BASE_DIR/logs/progress.log"
ERROR_LOG="$BASE_DIR/logs/errors.log"

ts() { date '+%Y-%m-%d %H:%M:%S'; }

echo "================================================="
echo "   AUTOMATION RECON SCRIPT - PIPELINE"
echo "   Started : $(ts)"
echo "================================================="

# Cek tools
for tool in subfinder httpx anew; do
    if ! command -v $tool &>/dev/null; then
        echo "[!] Tool tidak ditemukan: $tool"
        exit 1
    fi
done

# Cek input file
if [ ! -f "$INPUT_FILE" ]; then
    echo "[!] Input file tidak ditemukan: $INPUT_FILE"
    exit 1
fi

DOMAIN_COUNT=$(grep -cve '^\s*$' "$INPUT_FILE")
echo "[*] Memproses $DOMAIN_COUNT domain dari $INPUT_FILE"
echo "$(ts) [START] Pipeline dimulai" >> "$PROGRESS_LOG"

# STEP 1: Subfinder + anew
echo ""
echo "================================================="
echo "   STEP 1 - Subdomain Enumeration (subfinder)"
echo "================================================="

while IFS= read -r domain || [[ -n "$domain" ]]; do
    [[ -z "$domain" || "$domain" == \#* ]] && continue

    echo "$(ts) [*] Enumerating: $domain" | tee -a "$PROGRESS_LOG"
    subfinder -d "$domain" -silent 2>>"$ERROR_LOG" | anew "$ALL_SUBS"
    COUNT=$(wc -l < "$ALL_SUBS")
    echo "$(ts) [+] Total unique subdomains: $COUNT" | tee -a "$PROGRESS_LOG"

done < "$INPUT_FILE"

TOTAL=$(wc -l < "$ALL_SUBS")
echo ""
echo "[+] Total unique subdomains (deduplicated by anew): $TOTAL"

# STEP 2: httpx probing
echo ""
echo "================================================="
echo "   STEP 2 - Live Host Probing (httpx)"
echo "================================================="
echo "$(ts) [*] Probing live hosts..." | tee -a "$PROGRESS_LOG"

httpx -l "$ALL_SUBS" \
      -title \
      -status-code \
      -silent \
      -threads 50 \
      2>>"$ERROR_LOG" | anew "$LIVE_FILE"

LIVE_COUNT=$(wc -l < "$LIVE_FILE")
echo "$(ts) [+] Live hosts ditemukan: $LIVE_COUNT" | tee -a "$PROGRESS_LOG"

# STEP 3: Summary
echo ""
echo "================================================="
echo "   RECON COMPLETE - $(ts)"
echo "================================================="
echo "   Domains scanned  : $DOMAIN_COUNT"
echo "   Unique subdomains: $TOTAL"
echo "   Live hosts       : $LIVE_COUNT"
echo "   Output file      : $LIVE_FILE"
echo "   Log file         : $PROGRESS_LOG"
echo "================================================="
