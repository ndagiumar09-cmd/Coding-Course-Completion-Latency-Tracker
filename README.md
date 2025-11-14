# Coding-Course-Completion-Latency-Tracker

This Clarinet project is designed to explore engagement patterns in coding courses by tracking how long it takes learners to reach key milestones.

The project currently defines the development workflow and testing setup. Smart contracts implementing the core functionality are developed on the `development` branch, while `main` is reserved for project scaffolding and documentation.

## Project Idea

The overall concept is **"Coding Course Completion Latency"**:

- Measure time between a learner’s first interaction (e.g. starting a "Getting Started" video) and their capstone project completion.
- Capture signals that reflect consistency and engagement patterns across the learning journey.
- Provide transparent, on-chain records that can be analyzed or extended by other tools.

This repository will host multiple Clarity contracts on the `development` branch that playfully model learner behaviors around tutorials and copy-paste usage.

## Branching Strategy

- **main**
  - Contains only project initialization files (Clarinet scaffolding, configuration, and documentation such as this `README.md`).
  - Represents a stable baseline for the project structure.
- **development**
  - Contains the actual smart contracts and their tests.
  - Used for day-to-day work on contract logic and gameplay rules.

## Tooling

- **Clarinet** for Clarity contract development, checking, and local testing.
- **Vitest** and `vitest-environment-clarinet` for TypeScript-based unit tests.
- **@hirosystems/clarinet-sdk** and **@stacks/transactions** to support rich testing and integration scenarios.

## Getting Started

1. Install Clarinet and prerequisites as described in the official documentation.
2. Clone this repository and switch to the `development` branch:
   - `git checkout development`
3. Run a syntax and safety check on all contracts:
   - `clarinet check`
4. Run tests (once they are added):
   - `npm install`
   - `npm test`

## Future Contracts

On the `development` branch, the following contracts will be implemented:

- `tutorial-tab-graveyard-janitor` – closes "abandoned" tutorial sessions after long inactivity, tracking how often learners let tabs go stale.
- `copy-paste-confidence-calibrator` – adjusts a learner’s "confidence score" based on copy-paste frequency and context.

These contracts will avoid cross-contract calls and traits, keeping each module self-contained and easy to reason about.

## License

This project is currently provided as-is for experimentation and learning with Clarity and Clarinet.
