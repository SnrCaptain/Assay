# Release tag message format

A release is an annotated semver tag on `main`. The tag's message carries two
lines that `.github/workflows/release.yml` reads and publishes in the release
notes, and that the release job refuses a tag without:

```
Preimage: assay-evidence-vN
ABI: ...
```

## The exact lines

- `Preimage: assay-evidence-vN` — names the evidence preimage encoding the
  scanner currently emits (see [contract-interface.md](contract-interface.md)).
  `N` is a non-negative integer matching the `vN` in `assay attestation`.
- `ABI: ...` — one or more characters stating whether the contract interface
  changed, and if so which interface and why. Use `ABI: unchanged (...)` when
  nothing changed.

Both lines must start at column 0 (no leading whitespace). The workflow
matches them with:

```
^Preimage: assay-evidence-v[0-9]+$
^ABI: .+$
```

## Valid tag message

```sh
git tag -a v0.2.0 -m 'assay v0.2.0' \
    -m 'Preimage: assay-evidence-v4' \
    -m 'ABI: unchanged (no contract entrypoint or storage change)'
git push origin v0.2.0
```

## Invalid tag messages

Missing the Preimage line:

```sh
# INVALID: no Preimage line
git tag -a v0.2.0 -m 'assay v0.2.0' -m 'ABI: unchanged'
```

Empty ABI description:

```sh
# INVALID: ABI line has no description
git tag -a v0.2.0 -m 'assay v0.2.0' \
    -m 'Preimage: assay-evidence-v4' \
    -m 'ABI:'
```

Lightweight tag (not annotated) is also refused, as is a tag that does not
point into `main`.

## Validation before pushing

Run the check locally before pushing the tag:

```sh
scripts/check-tag-message.sh v0.2.0
```

The script exits 0 when the tag is annotated, on `main`, and carries both
required lines; it prints the failing check and exits 1 otherwise. The same
checks run in `.github/workflows/release.yml` under "validate the tag".