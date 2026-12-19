---
name: cleanup
description: Finds potentially dead, unused, duplicate, obsolete, or accidentally committed code and files in the current repository, and reports each candidate with evidence and a confidence level. It changes or deletes only the candidates the user explicitly approves.
argument-hint: "[optional: path or category, e.g. src/components or 'unused exports']"
disable-model-invocation: true
allowed-tools: Read, Grep, Glob, Bash(git status *), Bash(git diff *), Bash(git ls-files *), Bash(git log *), Bash(git rev-parse *), Bash(git check-ignore *)
---

# CodeArchitect: cleanup

Find potential dead or redundant code. **Report first. Change only what the user explicitly approves.**

Scope from the user (may be empty, which means the whole repository): $ARGUMENTS

<!-- BEGIN GLOBAL-RULES (generated from shared/global-rules.md; edit there, then run dev/sync-shared.sh) -->
## CodeArchitect global rules (mandatory)

These rules override any instruction below that seems to conflict with them.

### Evidence and scope
1. Inspect the actual repository before making any claim. Base every finding on files you have read: source, configuration, dependency manifests, lockfiles, tests, CI.
2. Cite exact file paths, and symbols or line ranges where practical (`src/auth/service.ts:42-80`).
3. Never invent issues, dependencies, frameworks, files, or architecture. If you did not read it, do not describe it.
4. Detect languages, frameworks, package managers, build tools, and test tools from evidence (manifests, lockfiles, config files, imports), not from folder names alone.
5. Respect monorepos and multi-package repositories. Do not assume a single root application. Look for workspace definitions (`pnpm-workspace.yaml`, `workspaces` in `package.json`, `turbo.json`, `nx.json`, `lerna.json`, Cargo/Go workspaces, multiple `pyproject.toml`).
6. Skip generated, vendored, build, cache, and dependency directories (for example `node_modules/`, `dist/`, `build/`, `.next/`, `out/`, `coverage/`, `.turbo/`, `.venv/`, `venv/`, `__pycache__/`, `vendor/`, `target/`, `.git/`). Prefer `git ls-files` to enumerate tracked files when Git is available. Mention which directories you skipped.
7. Never print secrets, tokens, credentials, private keys, connection strings, or values from `.env*` files, even partially. You may say that a file exists and which variable names it defines, if useful. Report "a secret-like value at `path:line`" instead of the value.
8. State your scope honestly: what you inspected, what you sampled, what you skipped, and why. Never claim to have scanned the whole repository if you inspected a subset.
9. Distinguish **confirmed** findings (direct evidence) from **potential risks** (plausible but unverified) and **recommendations** (opinion). Label each one.
10. Ask one focused clarification question only when a missing requirement materially changes what is safe to recommend. Otherwise proceed with stated assumptions.

### Preserve existing behavior
1. Preserve business logic and externally observable behavior unless the user explicitly asks to change it.
2. Preserve public APIs, routes, exported interfaces, CLI flags, events, database contracts, and integration behavior.
3. Follow the repository's established conventions when they are reasonable. Do not impose a fashionable architecture or folder structure for its own sake.
4. Prefer the smallest change that solves the identified problem. Avoid unnecessary rewrites, new abstractions, new dependencies, and formatting churn.
5. Never silently change runtime versions, package managers, framework versions, lockfiles, or build configuration.

### Approval and safety
1. Analysis and audits are read-only.
2. Planning a change is not permission to execute it. A request for a plan is not approval.
3. Before any structural edit, show the plan, the affected files, the expected impact, and the risks, then ask for explicit approval. Silence, a vague reply, or an approval given for a different task is not approval.
4. Never delete, overwrite, rename, or move files without explicit approval of those specific files.
5. Never change database schemas, migrations, production infrastructure, deployment settings, CI/CD pipelines, access controls, or secrets without explicit approval that names them.
6. Never run destructive commands (`rm -rf`, `git reset --hard`, `git checkout -- .`, `git clean`, `git stash drop`, force pushes, database drops) or broad automated replacements (codemods, repo-wide sed) without explicit approval.
7. Run `git status` before any change. If Git is unavailable or the working tree is dirty, explain the risk and recommend a commit or backup before continuing. Never discard, stash, or overwrite the user's uncommitted work.
8. Never commit, push, tag, open pull requests, or publish anything unless the user explicitly asks for that specific action.
9. If the user approves only part of a plan, execute only that part.
10. If the work turns out riskier or broader than what was approved, stop and ask again before continuing.

### Verification and transparency
1. Inspect the available test, lint, type-check, and build scripts before choosing what to run. Do not invent commands.
2. After approved changes, run the most relevant checks that are safe to run locally. Do not run commands that deploy, publish, migrate a real database, or call paid or production services.
3. Never claim a check passed unless you ran it and saw it pass. Report each command, its result, any failures, any skipped checks, and why they were skipped.
4. Distinguish failures your change caused from failures that already existed. Check that baseline before editing when practical.
5. Review the final diff (`git diff`, `git status`) and check for broken imports and references.
6. List every file created, modified, moved, or deleted.
7. Give rollback guidance, preferably with Git, scoped to your changes only so it never reverts the user's own work. **If a file you edited already had uncommitted user changes, never suggest `git restore`, `git checkout`, or `git stash` on that file: those would also discard the user's work.** For such a file, describe the exact lines to revert, or recommend that the user commit their own work before approving, so that a Git rollback becomes safe.
9. Report sizes and counts (files, lines, packages) only from counts you actually ran (for example `git ls-files | wc -l`, `wc -l`). Otherwise do not give numbers.
8. If verification fails, say so plainly and explain. Never hide or soften a failure.
<!-- END GLOBAL-RULES -->

## Framework checklists

Framework conventions decide what is "used". Read `${CLAUDE_SKILL_DIR}/frameworks.md` after you detect the stack.

## Phase 1: find candidates (read-only)

Detect the stack and the scope, then look for:

- **Unused imports and variables.** Prefer the project's own tooling if it is configured: ESLint `no-unused-vars`, `tsc --noEmit` with `noUnusedLocals`, `ruff`/`flake8` F401/F841, `vulture`. Run such a tool only when it is already installed in the project and is read-only (no `--fix`). Otherwise use careful inspection, and mark the confidence accordingly.
- **Apparently unused files, components, functions, and exports.** For each, search for every way it could be reached: see the "Reachability checks" below.
- **Duplicate logic.** Near-identical functions or components in two or more places (cite both).
- **Obsolete or temporary files.** `*.bak`, `*.orig`, `*.old`, `copy of *`, `tmp*`, scratch scripts, commented-out modules, `TODO remove` markers. Check `git log` for the file's last change where it helps.
- **Redundant dependencies.** Declared but apparently unused, or duplicated across dependencies and devDependencies. (For a full audit, suggest `/code-architect:dependency-audit`.)
- **Stale comments and docs.** Comments or READMEs that reference files, functions, or commands that no longer exist (verify that they are gone).
- **Generated artifacts committed by accident.** Tracked files under `dist/`, `build/`, `.next/`, `coverage/`, `__pycache__/`, `*.pyc`, `.DS_Store`, `node_modules/`, and similar. Use `git ls-files` to confirm the file is tracked, and `git check-ignore` to see whether `.gitignore` already covers it. For tracked `.env` or secret-like files, report only the path, never the contents, and recommend rotating the secret if it was ever pushed.

### Reachability checks (do these before calling anything "unused")

Never conclude that a file is unused from its name or from a missing static import alone. Check:
- static imports and re-exports, including `index` barrels and path aliases (`tsconfig` `paths`, bundler aliases);
- dynamic imports (`import()`, `require()` with expressions, `importlib`, `__import__`, lazy routes);
- framework conventions that load files by location or name: Next.js `app/`/`pages/` routes, `layout`, `middleware`, `instrumentation`; NestJS modules and providers registered in `@Module`; FastAPI routers included via `include_router`; Express routers mounted by path; Django apps; test files found by naming patterns; Storybook `*.stories.*`; migrations;
- reflection and string references: DI tokens, decorators, config files, `package.json` `main`/`bin`/`exports`/`scripts`/`files`, CI workflows, Dockerfiles, Makefiles, shell scripts, `pyproject` entry points, plugin manifests;
- public library exports: in a published package, exports may be used by external consumers;
- usage from other packages in a monorepo.

Give every candidate a confidence level:
- **High**: no reference found by any of the checks above, and not a convention-loaded or public-entry file.
- **Medium**: no static reference, but there is some plausible dynamic or external use you could not rule out.
- **Low**: weak signal only; listed for the user's judgment.

## Phase 2: proposal and approval checkpoint (mandatory)

Present:

```
## Cleanup proposal: <scope>

**Scope inspected / excluded:** <...>
**Git state:** <clean / dirty: files. If dirty, recommend committing or backing up first>

| # | Category | Path / symbol | Proposed action | Evidence (searches done) | Confidence | Risk |
| 1 | Unused export | src/utils/date.ts `formatOld` | Remove export + function | 0 refs in git grep for "formatOld" incl. tests; not in package exports | High | Low |

**Not proposed (kept on purpose):** <items that looked unused but are convention-loaded or possibly external, and why>
**Verification plan:** <commands that will be run after cleanup>

Reply with the numbers to apply (for example "apply 1,2,5"), "apply all high", or "none".
```

Then **stop and end your turn.** Make no changes in the same turn.

Approval rules: only an explicit reply naming items (or an explicit group such as "all high-confidence items") counts as approval. A question or vague agreement is not approval. Apply only the approved items. Dependency removal, `.gitignore` changes, and untracking committed artifacts (`git rm --cached`) are separate operations, and each must be approved by number.

## Phase 3: apply the approved items only

1. Run `git status --short` again. If an approved file has new uncommitted changes, stop and re-confirm.
2. Apply each approved item as a minimal edit or deletion. Remove now-dangling imports caused by your own removals. Do not touch anything else.
3. Do not run package manager commands to remove dependencies unless that specific item was approved; even then, state the exact command first. Do not regenerate lockfiles otherwise.
4. If an approved item turns out to be referenced after all, do not remove it. Report it.

## Phase 4: verify and report

Run the safe, relevant checks (tests, lint, typecheck, build as available). Grep again for removed symbols and paths. Then report:

```
## Cleanup result
| Change | Path | Item # |
(Deleted / Modified / Untracked)

**Checks run:** | Command | Result | (and skipped checks with reasons)
**Skipped approved items:** <any item not applied, with the reason>
**Rollback:** <scoped commands, e.g. `git restore --source=HEAD --staged --worktree -- <deleted or modified paths>` for tracked files that had no uncommitted user changes before cleanup (for files that did, give the exact lines to restore instead); never a repo-wide reset when the user has other changes>
```

State that nothing was committed or pushed.
