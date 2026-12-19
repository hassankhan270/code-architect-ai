# Changelog

All notable changes to this project are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.1.0] - 2026-12-19

### Added
- Plugin manifest `code-architect` (display name "CodeArchitect AI").
- `/code-architect:analyze`: read-only, evidence-based architecture report. File-editing tools are blocked by `disallowed-tools`.
- `/code-architect:dependency-audit`: read-only dependency and module-relationship audit. It reports outdated packages and vulnerabilities only from real tool output.
- `/code-architect:refactor`: investigate, then plan, then an approval checkpoint, then execution of the approved scope only, then verification with a baseline, then a report with scoped rollback. User-invoked only.
- `/code-architect:cleanup`: dead and redundant code proposal with reachability checks and confidence levels. Changes only the items the user approves by number. User-invoked only.
- Agents `code-architect:architecture-reviewer` and `code-architect:refactoring-planner` (read-only).
- Shared global safety rules inlined into every skill, and framework checklists for React, Next.js, Express, NestJS, and FastAPI (`shared/`, synced by `dev/sync-shared.sh`).
- Dev checks (`dev/check-plugin.sh`), sample-repository generator, and headless acceptance suite (`tests/`).
