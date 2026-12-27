# ClipAI Privacy Policy

Last updated: March 16, 2026

## Overview

ClipAI is a macOS utility that sends clipboard content to the Anthropic Claude API for AI-powered analysis. Your privacy matters to us, and this policy explains how your data is handled.

## Data Collection

**ClipAI does not send any data to its developers.** Your question and answer history is saved only on your Mac (see [Data Storage](#data-storage)).

### What ClipAI accesses

- **Clipboard content**: Only when you explicitly trigger the app via the keyboard shortcut (⌘⌥I). ClipAI never reads your clipboard in the background.
- **API key**: Your Anthropic API key is stored locally on your Mac using UserDefaults and is never shared with anyone other than Anthropic's API servers.

### What is sent externally

- When you trigger ClipAI, the current clipboard text is placed in the input field. Nothing is sent at this point.
- When you press Enter, the text in the input field is sent to **Anthropic's API** (`api.anthropic.com`) to generate a response, together with your API key and, if you turned it on, your system prompt.
- Saved history is never sent anywhere.
- This communication is governed by [Anthropic's Privacy Policy](https://www.anthropic.com/privacy) and [Terms of Service](https://www.anthropic.com/terms).
- Anthropic's API does not use your inputs for model training by default.

### What is NOT collected

- No analytics or telemetry
- No crash reports sent externally
- No user accounts or registration
- No browsing history or app usage tracking
- No clipboard monitoring in the background

## Data Storage

ClipAI saves the following on your Mac:

| Data | Location | Kept until |
|---|---|---|
| History: the text you sent, the answer, and the date and time | `~/Library/Application Support/ClipAI/history.json` (not encrypted) | You delete it, or it passes the retention period you chose. The default is no time limit. Only the latest 100 entries are kept. |
| API key, model, system prompt, and retention period | Local app preferences (UserDefaults, not encrypted) | You change or delete them |

- If you copied something confidential and sent it, that text is also in the history.
- These files may be included in your own backups, such as Time Machine.
- No log files are written.
- Version 1.0.0 does not save history.

### How to delete your history

- **Delete everything**: menu bar icon → **History** → trash icon. All entries are deleted immediately, without confirmation.
- **Delete automatically**: menu bar icon → **Settings…** → **History**, then choose 7, 30, or 90 days. Expired entries are deleted when you start ClipAI, open the History window, receive a new answer, or change this setting.
- **When you uninstall**: deleting the app does not delete the history. Delete the `~/Library/Application Support/ClipAI` folder as well.
- Files you exported from the History window, and backups, are not deleted by these steps.

## Third-Party Services

ClipAI communicates only with:
- **Anthropic API** (`api.anthropic.com`) — to process your queries

## Changes to This Policy

We may update this policy from time to time. Changes will be posted in the app's GitHub repository.

## Contact

If you have questions about this privacy policy, please open an issue on our GitHub repository.
