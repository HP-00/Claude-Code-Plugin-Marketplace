#!/usr/bin/env bash
# scripts/dependency-gate.sh
# PreToolUse hook: blocks dependency installs and external downloads at the
# harness layer. Triggered for every Bash tool call; pass-through for non-
# install commands. Output protocol per Claude Code hooks spec:
#   - stdout: structured JSON with hookSpecificOutput.permissionDecision="deny"
#   - stderr: human-readable block message (visible to model + user)
#   - exit 2: belt-and-suspenders block signal for older Claude Code versions
#
# Pairs with the dependency-security-gate skill (the instructional layer that
# defines the 11-item review structure + the research-delegation rule). Two
# optional companion layers documented in the plugin README:
#   - permissions.deny on manifests/lockfiles in .claude/settings.json
#   - autoMode.soft_deny on install/download attempts in .claude/settings.local.json

set -uo pipefail

# Read tool-call event JSON from stdin and extract the proposed command.
# Prefer jq; fall back to python3 so the gate doesn't silently switch itself
# off on machines without jq.
INPUT=$(cat)
if command -v jq >/dev/null 2>&1; then
  COMMAND=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null)
elif command -v python3 >/dev/null 2>&1; then
  COMMAND=$(printf '%s' "$INPUT" | python3 -c 'import json, sys; print((json.load(sys.stdin).get("tool_input") or {}).get("command") or "")' 2>/dev/null)
else
  echo "dependency-security-gate: neither jq nor python3 found; the install gate is NOT active." >&2
  exit 0
fi

# Empty / unparseable command: pass through (let Claude Code surface real errors).
[ -z "$COMMAND" ] && exit 0

# ---------------------------------------------------------------------------
# Inspection allowlist. These are the read-only commands the
# dependency-security-gate skill itself requires Claude (and the
# dependency-research subagent) to run as part of the security analysis.
# Without this allowlist, the install regex below would block e.g.
# `curl -I <release-tarball-url>` before the analysis could complete.
#
# The allowlist only applies to a single, unchained command: one line, with
# no ; & | (so no &&, || or pipes), no backticks and no $( ). Anything
# chained — e.g. `npm view lodash && npm install lodash` — falls through to
# the install check below, so the install half is still caught.
# ---------------------------------------------------------------------------
INSPECTION_REGEX='^[[:space:]]*('\
'npm[[:space:]]+(view|search|outdated|audit|ls|list|info)\b|'\
'(pip|pip3)[[:space:]]+(index|show|list|search)\b|'\
'cargo[[:space:]]+(search|info)\b|'\
'gem[[:space:]]+info[[:space:]]+.*--remote\b|'\
'curl[[:space:]]+-I\b'\
')'
CHAIN_REGEX='[;&|`]|\$\('

if [[ "$COMMAND" != *$'\n'* ]] \
  && ! grep -qE "$CHAIN_REGEX" <<<"$COMMAND" \
  && grep -qE "$INSPECTION_REGEX" <<<"$COMMAND"; then
  exit 0
fi

# ---------------------------------------------------------------------------
# Install / download trigger regex. A match is built from five parts, in
# order:
#
#   1. BOUNDARY: the start of a line (grep checks each line of a multi-line
#      command on its own), or one of ; & | ( { ` — which covers &&, ||,
#      pipes, a background &, $( ), <( ) and subshells. So chained commands
#      like `cd app && npm install foo` are caught.
#   2. KEYWORD (optional): a shell keyword that starts a command — then, do,
#      else, elif, ! — so `if …; then npm install x; fi` is caught.
#   3. WRAPPER (optional): a "transparent prefix" that runs its arguments as
#      a command. One word from a closed list (sudo, doas, nice, nohup,
#      timeout, time, env, command, exec, xargs, stdbuf, ionice) or the
#      two-word `bundle exec` / `bundler exec`, then 0-3 argument tokens.
#      Catches `sudo apt install`, `nice -n 19 npm install`,
#      `echo x | xargs npm install`, `bundle exec pod install`.
#   4. SHELL_STRING (optional): a shell handed a command string —
#      `bash -c "npm install x"`, `sh -lc '…'`, `eval "…"`.
#   5. The install or download command itself, optionally called by path
#      (`/usr/bin/pip install`, `./node_modules/.bin/npm i`).
#
# Requiring a boundary keeps echoed or quoted text such as
# `echo "sudo apt install"` from matching.
#
# This is a guardrail against accidental installs, not a sandbox: a command
# built at runtime (`$(echo npm) install x`, base64-decoded scripts, a
# Python or Node one-liner that shells out) will not be recognised.
# ---------------------------------------------------------------------------
BOUNDARY='(^|[;&|({`])[[:space:]]*'
KEYWORD='((then|do|else|elif|!)[[:space:]]+)?'
WRAPPER='(((sudo|doas|nice|nohup|timeout|time|env|command|exec|xargs|stdbuf|ionice)|((bundle|bundler)[[:space:]]+exec))([[:space:]]+[^[:space:]]+){0,3}[[:space:]]+)?'
CMD_PATH='([[:alnum:]_.~+-]*/)*'
SHELL_STRING="((${CMD_PATH}(bash|sh|zsh|dash|ksh)[[:space:]]+(-[[:alnum:]-]+[[:space:]]+)*-[[:alnum:]]*c|eval)[[:space:]]+[\"']?)?"

COMMANDS='('\
'(npm|yarn|pnpm|bun)[[:space:]]+(install|i|add|ci|update|upgrade|up)\b|'\
'npm[[:space:]]+exec\b|'\
'yarn[[:space:]]*($|[;&|)])|'\
'(npx|bunx)[[:space:]]+|'\
'bun[[:space:]]+x\b|'\
'(pnpm|yarn)[[:space:]]+dlx[[:space:]]+|'\
'(pip|pip3)[[:space:]]+install\b|'\
'(python[0-9.]*|py)[[:space:]]+(-[[:alnum:]]+[[:space:]]+)*-m[[:space:]]+pip3?[[:space:]]+install\b|'\
'(uv|poetry)[[:space:]]+(add|sync|install|update)\b|'\
'uv[[:space:]]+(pip|tool)[[:space:]]+install\b|'\
'(uvx|pipx)[[:space:]]+|'\
'(conda|mamba|micromamba)[[:space:]]+(install|create|update)\b|'\
'cargo[[:space:]]+(add|install|update)\b|'\
'gem[[:space:]]+(install|update)\b|'\
'bundle[[:space:]]+(add|install|update)\b|'\
'(brew|apt|apt-get|dnf|yum|pacman|port)[[:space:]]+(install|upgrade|-S)\b|'\
'go[[:space:]]+(get|install|mod[[:space:]]+download)\b|'\
'pod[[:space:]]+(install|update|add)\b|'\
'(curl|wget|aria2c)[[:space:]]+[^|]*(\.tar\.|\.tgz|\.zip|\.7z|\.dmg|\.pkg|\.deb|\.rpm|\.iso|\.bin|\.exe|\.msi|\.run|\.ttf|\.otf|\.woff2?|releases?/download|raw\.githubusercontent\.com|gist\.githubusercontent\.com|github\.com/[^/]+/[^/]+/raw/|\.safetensors|\.gguf|\.onnx|\.mlpackage)|'\
'(curl|wget)[[:space:]]+[^;]*\|[[:space:]]*(sudo([[:space:]]+-[^[:space:]]+)*[[:space:]]+)?'"${CMD_PATH}"'(bash|sh|zsh)\b|'\
'(bash|sh|zsh|source|\.)[[:space:]]+[^;&|]*(<\(|\$\()[[:space:]]*(curl|wget)\b|'\
'huggingface-cli[[:space:]]+download\b|'\
'git([[:space:]]+-[cC][[:space:]]+[^[:space:]]+)*[[:space:]]+(clone\b|submodule[[:space:]]+(add|update))'\
')'

INSTALL_REGEX="${BOUNDARY}${KEYWORD}${WRAPPER}${SHELL_STRING}${CMD_PATH}${COMMANDS}"

# Non-triggering command: pass through.
if ! grep -qE "$INSTALL_REGEX" <<<"$COMMAND"; then
  exit 0
fi

# ---------------------------------------------------------------------------
# We've matched a triggering command. Block.
# ---------------------------------------------------------------------------
# Describe the part of the command that matched (not just the first words of
# the whole command, which for `cd app && npm i foo` would be `&&`).
MATCH=$(grep -oE "$INSTALL_REGEX" <<<"$COMMAND" | head -1)
PM=$(grep -oE '\b(npm|npx|yarn|pnpm|bun|bunx|pip3?|uvx?|poetry|pipx|conda|mamba|micromamba|cargo|gem|bundle|brew|apt-get|apt|dnf|yum|pacman|port|go|pod|curl|wget|aria2c|huggingface-cli|git)\b' <<<"$MATCH" | head -1)
if [[ "$MATCH" == *://* ]]; then
  # Downloads: the URL is the target.
  PKG=$(grep -oE '[[:alpha:]][[:alnum:]+.-]*://[^[:space:]"'\''()`]+' <<<"$MATCH" | head -1)
else
  # Installs: the first non-flag word after the matched command.
  REST=${COMMAND#*"$MATCH"}
  PKG=$(printf '%s\n' "$REST" | head -1 | sed -E 's/[;&|].*//' | grep -oE '[^[:space:]"'\''()`]+' | grep -v '^-' | head -1)
fi
REASON="Dependency-security-gate: ${PM:-unknown} ${PKG:-(no target parsed)} requires review per the dependency-security-gate skill."

# Stdout: structured JSON deny (canonical, version-stable signal).
# Build via jq so any special chars in $REASON are properly JSON-escaped.
jq -n --arg reason "$REASON" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: $reason
  }
}'

# Stderr: human-readable block message for both Claude and the user.
SKILL_PATH="${CLAUDE_PLUGIN_ROOT:-<plugin install location>}/skills/dependency-gate/SKILL.md"

cat >&2 <<EOF

╔══════════════════════════════════════════════════════════════════╗
║  DEPENDENCY-SECURITY-GATE — install blocked for review          ║
╚══════════════════════════════════════════════════════════════════╝

Detected command:  $COMMAND
Package manager:   ${PM:-unknown}
Target:            ${PKG:-(none parsed)}

Before this can proceed, Claude must surface a full security review
(11 items) per the dependency-security-gate skill's analysis structure.
Invoke the skill or read its SKILL.md if you haven't yet.

  Skill location:  $SKILL_PATH
  Required flow:   items 1-2 + 11 in main chat;
                   items 3-10 delegated to the dependency-research subagent.

Then wait for explicit "approve <pkg>@<version>" from the user.

To proceed after approval: user runs the command with the ! prefix in
chat. The ! prefix bypasses Claude's Bash tool, executing in the user's
shell with full environment + Ctrl-C visibility — postinstall scripts
run under the user's real env, not under Claude's tool sandbox.

This plugin's enforcement layer is the hook (this script). Optional
companion layers documented in the plugin README:
  Layer 1 (opt-in)  permissions.deny       blocks Edit/Write to manifests + lockfiles
  Layer 2 (active)  this hook              blocks install/download Bash invocations
  Layer 3 (opt-in)  autoMode.soft_deny     classifier prompt for any auto-mode escape

Reference: 2025-2026 supply-chain attacks (Shai-Hulud worm, DevTap
typosquats, slopsquatting against AI coding agents).

EOF

exit 2
