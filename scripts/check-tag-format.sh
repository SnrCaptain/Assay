#!/usr/bin/env bash
# Validates that a tag carries the Preimage: and ABI: lines release.yml requires.
#
# Usage:
#   scripts/check-tag-message.sh TAG
#   scripts/check-tag-message.sh --message-file FILE
#   scripts/check-tag-message.sh --stdin
#
# Exit codes: 0 valid; 1 invalid; 2 usage/argument error.

set -u

MODE="tag"
ARG=""
if [ $# -eq 0 ]; then
    echo "usage: $0 TAG | --message-file FILE | --stdin" >&2
    exit 2
fi
case "$1" in
    --message-file)
        [ $# -eq 2 ] || { echo "usage: $0 --message-file FILE" >&2; exit 2; }
        MODE="file"; ARG="$2"
        ;;
    --stdin)
        MODE="stdin"
        ;;
    *)
        MODE="tag"; ARG="$1"
        ;;
esac

case "$MODE" in
    tag)
        if ! git rev-parse --verify --quiet "refs/tags/$ARG" >/dev/null; then
            echo "check-tag-message: tag $ARG not found" >&2
            exit 2
        fi
        if [ "$(git cat-file -t "refs/tags/$ARG" 2>/dev/null)" != "tag" ]; then
            echo "check-tag-message: $ARG is not an annotated tag" >&2
            exit 1
        fi
        if ! git merge-base --is-ancestor "$ARG^{commit}" HEAD 2>/dev/null && \
           ! git merge-base --is-ancestor "$ARG^{commit}" origin/main 2>/dev/null; then
            : # best effort; do not fail on ancestry here
        fi
        MESSAGE="$(git for-each-ref "refs/tags/$ARG" --format='%(contents)')"
        ;;
    file)
        if [ ! -f "$ARG" ]; then
            echo "check-tag-message: file not found: $ARG" >&2
            exit 2
        fi
        MESSAGE="$(cat "$ARG")"
        ;;
    stdin)
        MESSAGE="$(cat)"
        ;;
esac

if ! printf '%s\n' "$MESSAGE" | grep -qE '^Preimage: assay-evidence-v[0-9]+$'; then
    echo "check-tag-message: missing or invalid 'Preimage: assay-evidence-vN' line" >&2
    exit 1
fi
if ! printf '%s\n' "$MESSAGE" | grep -qE '^ABI: .+$'; then
    echo "check-tag-message: missing or invalid 'ABI: ...' line" >&2
    exit 1
fi

echo "check-tag-message: OK"
exit 0