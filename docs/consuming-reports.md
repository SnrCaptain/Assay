# Consuming Assay reports

This guide tells a client how to decide what to do with an Assay report. It is
the single place that collects the rules that are otherwise spread across
[docs/fail-closed.md](fail-closed.md) and [docs/integrating.md](integrating.md).

## Which fields to branch on

Branch on these fields only:

- `verdict` / `severity` (and `base_severity`)
- `reason_code` style machine fields: `undetermined`, `stale`, `state`
- `target` / `asset`
- the structured `checks` and `mechanics` arrays

Never branch on display-only fields: `reason`, `error_detail`, `target_name`,
`duration_ms`, `request_id`, `version`, `generated_at`, or any prose text.
Those fields exist for humans and may change wording without a schema change.

## The default is fail-closed

The default answer for any report Assay did not fully and currently verify is
**refuse**. A clear severity is not a clean bill of health when the scan was
partial or stale. Severity measures only what the issuer can do to a holder's
balance; it does not promise that every axis was read. Treating an
undetermined or stale result as safe is the failure mode this guide prevents.

## Decision table

Columns: `undetermined`, `stale`, `severity`, `mechanics`. `U` = undetermined,
`S` = stale. Severity `unevaluated` means the issuer flags were never read.
Mechanics `empty` means no capability bits fired; `non-empty` means at least
one fired.

| U | S | severity | mechanics | Decision | Why |
|---|---|----------|-----------|----------|-----|
| false | false | clear..critical | any | Use severity and mechanics as measured | Complete, current scan |
| false | false | unevaluated | any | Refuse (fail-closed) | Flags were never read; not a permissive answer |
| true | false | any | any | Refuse (fail-closed) | Partial scan: treat severity as a floor, not an answer |
| false | true | any | any | Refuse or re-scan | Attestation/report is stale; issuer may have changed flags |
| true | true | any | any | Refuse (fail-closed) | Partial and stale: worst of both |
| any | any | unevaluated | any | Refuse (fail-closed) | Unevaluated always wins over a clean-looking severity |

Rule of thumb: if `undetermined` is true, or `stale` is true, or
`severity == "unevaluated"`, refuse. Only when all three are clear may you
trust `severity` and `mechanics`.

## JavaScript sample

```js
// Returns true when the asset may be admitted.
function admit(report, maxSeverity) {
  // Fail closed on anything that is not a complete, current, evaluated scan.
  if (report.undetermined) return false;
  if (report.stale) return false;
  if (report.severity === "unevaluated") return false;
  if (report.state !== "valid") return false;

  const rank = { clear: 0, low: 1, medium: 2, high: 3, critical: 4 };
  if ((rank[report.severity] ?? 4) > maxSeverity) return false;

  // Branch on mechanics, not on prose.
  if (report.mechanics.includes("auth_clawback_enabled")) return false;
  return true;
}
```

## Go sample

```go
package main

import "fmt"

type Report struct {
	State         string   `json:"state"`
	Severity      string   `json:"severity"`
	Undetermined  bool     `json:"undetermined"`
	Stale         bool     `json:"stale"`
	Mechanics     []string `json:"mechanics"`
}

func severityRank(s string) int {
	switch s {
	case "clear":
		return 0
	case "low":
		return 1
	case "medium":
		return 2
	case "high":
		return 3
	case "critical":
		return 4
	default:
		return 4 // unevaluated and unknown both fail closed
	}
}

// Admit returns true only for a complete, current, evaluated scan within
// the caller's severity ceiling.
func Admit(r Report, maxSeverity int) bool {
	if r.Undetermined {
		return false
	}
	if r.Stale {
		return false
	}
	if r.Severity == "unevaluated" {
		return false
	}
	if r.State != "valid" {
		return false
	}
	if severityRank(r.Severity) > maxSeverity {
		return false
	}
	for _, m := range r.Mechanics {
		if m == "auth_clawback_enabled" {
			return false
		}
	}
	return true
}

func main() {
	r := Report{State: "valid", Severity: "clear", Mechanics: []string{}}
	fmt.Println(Admit(r, 2))
}
```

## Why fail-closed

An undetermined verdict means a dependency did not answer, so the reported
severity is a floor, not a complete answer. A stale verdict may describe an
issuer that has since changed its flags. An `unevaluated` severity means the
issuer flags were never read at all. In all three cases, assuming safety would
let an unmeasured asset through the gate. Defaulting to refuse keeps the
failure visible instead of silent.