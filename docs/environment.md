# Environment variables

Every `ASSAY_*` variable the code reads, in one place. A flag always beats
its variable, and the variable beats the built-in default.
`internal/docindex/environment_test.go` fails when Go code reads an
`ASSAY_*` name that this page does not list.

| Variable | Read by | Default | Meaning |
|---|---|---|---|
| `ASSAY_HORIZON_URL` | `scan`, `verify`, `serve`, `doctor`, `internal/scan` | the selected network's Horizon (`https://horizon.stellar.org` on pubnet) | Horizon base URL for the live scan. Flag: `-horizon`. |
| `ASSAY_RPC_URL` | `verify`, `serve`, `registry-history`, `doctor`, SAC reads in `internal/scan` | `https://soroban-testnet.stellar.org` for the registry; the network's public RPC for SAC reads | Soroban RPC endpoint. Flags: `-registry-rpc`, `-rpc`. |
| `ASSAY_STELLAREXPERT_URL` | `internal/scan`, `internal/stellarexpert`, `doctor`, `scripts/directorychurn` | `https://api.stellar.expert` | stellar.expert API base for directory and holder evidence. |
| `ASSAY_SAC_ADMIN_RPC_URL` | `internal/scan` | unset (SAC admin read skipped) | Soroban RPC used to read a Stellar Asset Contract's admin. |
| `ASSAY_ARCHIVE_URL` | `verify` | the SDF testnet history archive | History archive read by `verify -at-ledger`. Flag: `-archive-url`. |
| `ASSAY_CONTRACT_ID` | `verify`, `registry-history` | the deployed registry (`CBK4FBIH…XQ73`) | Registry contract id. Flag: `-contract`. |
| `ASSAY_REGISTRY_NETWORK` | `verify`, `registry-history` | `testnet` | Network the registry's SAC ids are derived for. Flags: `-registry-network` (or the legacy `-network`). |
| `ASSAY_SCAN_NETWORK` | `serve`, `verify` | `pubnet` | Network of the live Horizon scan. Flags: `-network` on `serve`, `-scan-network` on `verify`. |
| `ASSAY_NETWORK` | `serve`, `verify`, `registry-history`, `doctor` | unset | **Deprecated, two meanings**: see below. |
| `ASSAY_VERIFIER_DIR` | `serve` | unset (`/verify` is served without the module) | Directory holding `assay.wasm` and `wasm_exec.js` for the in-browser bundle verifier. Flag: `-verifier-dir`. |
| `ASSAY_SCAN_RATE` | `serve` | `0` (no limit) | Per-client `/api/v1/scan` refill rate, requests/second. Flag: `-scan-rate`. |
| `ASSAY_SCAN_BURST` | `serve` | `10` | Per-client `/api/v1/scan` burst when the rate is on. Flag: `-scan-burst`. |
| `ASSAY_EXPOSURE_RATE` | `serve` | `1` | Per-client `/api/v1/exposure` refill rate. Flag: `-exposure-rate`. |
| `ASSAY_EXPOSURE_BURST` | `serve` | `5` | Per-client `/api/v1/exposure` burst. Flag: `-exposure-burst`. |
| `ASSAY_CORS_ORIGIN` | `serve` | `*` | Allowed browser origin for `/api/` paths; empty disables CORS headers. Flag: `-cors-origin`. |
| `ASSAY_LIVE_DIFF` | `internal/differential` tests | unset | Set to `1` to run the live pubnet differential test; CI leaves it off. |
| `ASSAY_MODEL_SEED` | `internal/history`, `internal/api` model tests | unset (a fresh seed per run) | Replays one model-based test sequence exactly; a failure prints the seed. See [testing.md](testing.md#model-based-tests). |
| `ASSAY_WASM_SIZE` | `cmd/assay-wasm` size test | unset | Set to `1` to run the WebAssembly verifier's size-budget test, which builds the module. |

Scripts also read `ASSAY_RPC_TIMEOUT` (`scripts/check-deployment.sh`,
default 15 seconds per request).

## `ASSAY_NETWORK` means two different things

`ASSAY_NETWORK` predates the split between the network you scan and the
network the registry lives on, and is still honoured for one release with a
deprecation warning on stderr:

- For **`serve`** it is a fallback for `ASSAY_SCAN_NETWORK`: the network
  whose assets are scanned.
- For **`verify` and `registry-history`** it is a fallback for
  `ASSAY_REGISTRY_NETWORK`: the network the registry's SAC ids are derived
  for. It does **not** change the scan network there.
- **`doctor`** reads it as the network to check endpoints for.

So `ASSAY_NETWORK=pubnet` scans pubnet under `serve` but points `verify`'s
registry reads at pubnet SAC ids. Set the specific variable instead; see
[networks.md](networks.md).
