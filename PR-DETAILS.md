# Tutorial Engagement Contracts

This pull request introduces two playful Clarity contracts that model how learners interact with coding course materials, focusing on tutorial tabs and copy–paste behavior.

## Overview

- **tutorial-tab-graveyard-janitor**
  - Tracks tutorial "tabs" (sessions) with open, ping, close, and burial flows.
  - Allows anyone to "bury" clearly abandoned sessions after a configurable inactivity threshold.
  - Records eulogies for closed sessions along with metadata such as owner and closure block height.

- **copy-paste-confidence-calibrator**
  - Maintains a confidence score per learner based on copy and paste events.
  - Applies decay over time, bonuses for healthy spacing, and penalties for bursty copy-paste streaks.
  - Supports short reflective notes that learners can attach to their profile.

## Development Notes

- No cross-contract calls or traits are used; each contract is self-contained.
- Contracts are wired into `Clarinet.toml` and backed by generated test harness files under `tests/`.
- Line endings for `.clar` sources are normalized to `LF` to keep Clarinet happy across environments.

## How to Check Locally

1. Ensure Clarinet is installed and available on your PATH.
2. Run basic checks from the project root:
   - `clarinet check`
3. (Optional) Install JS tooling and run tests once extended:
   - `npm install`
   - `npm test`

## Files Touched

- `Clarinet.toml` – registers the new contracts for analysis.
- `contracts/tutorial-tab-graveyard-janitor.clar` – implementation of the tutorial tab lifecycle and graveyard.
- `contracts/copy-paste-confidence-calibrator.clar` – implementation of the confidence scoring model.
- `tests/` – scaffolded test entry points for each contract.
