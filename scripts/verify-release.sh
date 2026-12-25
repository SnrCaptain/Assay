#!/usr/bin/env bash
# Verify a published Assay release in one step: download it, check its
# checksums, and verify its build provenance. See docs/verifying.md (step 0).
#
# Usage:
#   scripts/verify-release.sh TAG
#
# TAG is a release tag such as v0.1.1. The repository defaults to
# use-assay/assay; override with ASSAY_REPO=owner/repo.
#
# Exit codes: 0 on success; non-zero on any failed check.

set -euo pipefail

TAG="${1:-}"
if [ -z "$TAG" ]; then
    echo "usage: $0 TAG" >&2
    exit 2
fi

REPO="${ASSAY_REPO:-use-assay/assay}"

WORKDIR="${VERIFY_RELEASE_DIR:-}"
CREATED=0
if [ -z "$WORKDIR" ]; then
    WORKDIR="$(mktemp -d)"
    CREATED=1
fi
cleanup() {
    if [ "$CREATED" = "1" ]; then
        rm -rf "$WORKDIR"
    fi
}
trap cleanup EXIT

cd "$WORKDIR"

if [ "$CREATED" = "1" ]; then
    gh release download "$TAG" --repo "$REPO" --dir "$WORKDIR" \
        --pattern 'assay' --pattern 'assay.sha256'
fi

if [ ! -f assay.sha256 ]; then
    echo "verify-release: missing assay.sha256" >&2
    exit 1
fi
if [ ! -f assay ]; then
    echo "verify-release: missing assay binary" >&2
    exit 1
fi

echo "verify-release: checking checksums"
sha256sum -c assay.sha256

echo "verify-release: verifying build provenance"
gh attestation verify assay --repo "$REPO"

echo "verify-release: $TAG verified"
