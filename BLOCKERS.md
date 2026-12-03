# BLOCKERS

## Screen Recording permission for computer use (needs you)
`request_access` for the computer-use tool reported macOS Screen Recording is not granted to the Claude desktop app.
Fix: System Settings > Privacy & Security > Screen & System Audio Recording > enable Claude, then re-run visual checks.
Until then, visual verification falls back to `screencapture` from the CLI (if allowed) or is skipped.
