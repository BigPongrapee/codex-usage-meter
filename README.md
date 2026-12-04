![Codex Usage Meter](assets/cover.png)

# Codex Usage Meter

**Two numbers. Nothing hidden.**

A tiny, privacy-first macOS menu bar utility for OpenAI Codex. See your remaining five-hour and weekly usage allowances at a glance, with color warnings as either limit approaches.

## Security by design

- Small, auditable Swift source file using native macOS frameworks.
- No third-party libraries, telemetry, or analytics.
- No direct reading of API keys, OAuth tokens, or authentication files.
- No extra remote service operated by this utility.
- Build from source without administrator privileges.

The utility launches the locally installed Codex CLI and requests `account/rateLimits/read` through its App Server over standard input/output. Codex itself handles authentication and communicates with OpenAI as usual. This is not an offline utility or an independent security audit.

## How it works

```mermaid
flowchart LR
  A[macOS menu bar: 5H and 7D] --- B[Swift utility]
  B <-->|Local JSON-RPC via stdio| C[Codex App Server]
  C <-->|Normal authenticated connection| D[OpenAI]
```

The meter refreshes every 60 seconds and displays remaining quota percentages, not raw token counts. Orange indicates 16–35% remaining; red indicates 0–15%. Values may differ temporarily from the Codex interface due to refresh timing or rounding.

## Run from source

Requires macOS, Swift compiler (Xcode Command Line Tools), and a signed-in Codex CLI available on PATH.

```sh
swiftc CodexMeter.swift -o CodexMeter
./CodexMeter
```

If the launcher is included, use `bash run-codex-meter.sh` to rebuild and launch in the background.

## Security notes

Review the Swift source and launcher before running. A trusted Codex executable on PATH is required. This early prototype should be checked for request timeouts, process cleanup, and error handling before a public release. The design minimizes unnecessary access; it does not guarantee absolute security.

Independent community project; not affiliated with or endorsed by OpenAI.
