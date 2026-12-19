---
name: dependency-audit
description: Read-only review of the current repository's dependencies and module relationships. Covers declared packages, lockfile consistency, duplicate, conflicting, or unused packages, outdated and vulnerable packages (only when a real tool reports them), import direction, and confirmed circular dependencies. Use when the user asks about packages, dependency health, vulnerabilities, imports, or module coupling.
argument-hint: "[optional: package path in a monorepo, or focus e.g. 'security' or 'circular imports']"
allowed-tools: Read, Grep, Glob, Bash(git status *), Bash(git ls-files *), Bash(git rev-parse *)
disallowed-tools: Write, Edit, NotebookEdit
---

# CodeArchitect: dependency-audit

Review dependencies and module relationships. **Read-only: change nothing.**

Focus from the user (may be empty): $ARGUMENTS

File-editing tools are disabled for this skill. Never run commands that install, upgrade, remove, dedupe, or fix packages, or that rewrite lockfiles: no `npm install`/`update`/`audit fix`/`dedupe`, `pnpm install`/`update`, `yarn`/`yarn add`/`upgrade`, `pip install`, `poetry add`/`update`/`lock`, `uv add`/`sync`/`lock`, or similar. If a fix is warranted, describe it and the exact command for the user, and leave it to them (or to `/code-architect:refactor` with approval).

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

## Workflow

1. **Locate manifests.** Using `git ls-files`, list every dependency manifest and lockfile, excluding vendored and dependency directories: `package.json`, `package-lock.json`, `pnpm-lock.yaml`, `yarn.lock`, `bun.lock`/`bun.lockb`, `pyproject.toml`, `requirements*.txt`, `Pipfile(.lock)`, `poetry.lock`, `uv.lock`, `setup.py`/`setup.cfg`, `go.mod`/`go.sum`, `Cargo.toml`/`Cargo.lock`, `Gemfile(.lock)`, `composer.json`, `pom.xml`, `build.gradle*`. In a monorepo, audit each package and the workspace root, and note internal workspace dependencies (`workspace:*`, path deps).
2. **Package manager and lockfile consistency.**
   - The `packageManager` field and `engines` versus the lockfiles present. Several different lockfiles in one package is a finding.
   - Whether a manifest has a lockfile at all.
   - Where it is cheap to check, whether declared ranges are reflected in the lockfile. Do not claim that a lockfile is out of sync unless you confirmed a specific mismatch (cite the package, the manifest range, and the locked version).
3. **Declared direct dependencies.** Tabulate them per package: dependencies, devDependencies, peerDependencies, optionalDependencies (or the Python and other equivalents, such as optional/extra groups and dev groups). Flag:
   - packages declared in both runtime and dev;
   - build or test tooling declared as runtime dependencies (and the reverse: runtime imports of packages declared only as dev);
   - multiple packages with the same job (for example `moment` + `dayjs` + `date-fns`, or `axios` + `node-fetch` + `got`). Report the overlap and where each is used; do not say which to remove without evidence;
   - conflicting versions of the same package across workspace packages.
4. **Direct versus transitive.** Treat only manifest-declared packages as direct. When discussing a package that appears only in the lockfile, label it transitive and, if possible, name the direct dependency that pulls it in.
5. **Unused dependency candidates.** For each candidate, search for imports or requires (including subpath imports like `lodash/get`), usage in `scripts`, config files (`babel`, `eslint`, `postcss`, `tailwind`, `jest`, `vite`, `webpack`, `tsconfig` `types`), CLI binaries invoked in scripts or CI, plugins loaded by name, peer dependency requirements of other packages, `@types/*` pairs, and Python entry points or plugins. If any of these use it, it is not unused. Report the candidates with confidence levels and the searches you ran.
6. **Outdated packages (only with a reliable tool).** If the matching package manager is installed **and** dependencies are already installed (`node_modules` or a virtualenv exists), you may run read-only commands such as `npm outdated`, `pnpm outdated`, `yarn outdated`, `pip list --outdated` (inside the project's environment), `poetry show --outdated`, or `uv pip list --outdated`. These contact the configured registry; if that fails (offline, auth), report it as skipped. **Without such output, do not call any package outdated.** You may still note versions that are pinned to an old major only as a fact, e.g. "pins `react@16.14.0`", without claiming support status unless an authoritative source confirms it.
7. **Known vulnerabilities (only with a real audit tool or source).** If available, run read-only audits: `npm audit --json` (never `fix`), `pnpm audit`, `yarn npm audit`/`yarn audit`, `pip-audit` (if already installed), `osv-scanner` (if installed). Report advisories exactly as the tool gives them (package, severity, advisory ID, fixed version, direct or transitive path). **Without such tool output, make no vulnerability claims.** State that the audit was skipped, and how the user can run it.
8. **Import and module dependency direction.** Map which internal modules or packages import which. Flag imports that cross layers (for example domain → UI, a shared package → an app, a server module → a client module) with the exact import line.
9. **Circular dependencies.** Report a cycle as **confirmed** only if you traced every edge (list `a.ts → b.ts → a.ts` with the import line of each edge), or a cycle tool already present in the project (`madge --circular`, `dpdm`, `eslint-plugin-import` `no-cycle`) reported it when run read-only. Otherwise call it "possible" and explain why. For NestJS, `forwardRef` hints at a cycle, but confirm it by reading the imports.
10. **Compatibility and breaking-change risks.** For any upgrade or removal you suggest, explain the risk: major version jumps, peer dependency constraints, runtime or engine requirements, framework coupling (for example `react` and `react-dom` and `@types/react` versions moving together), and the lockfile churn it will cause.
11. **Privacy.** Never print registry tokens or credentials from `.npmrc`, `.yarnrc.yml`, `pip.conf`, `poetry` config, or environment. You may say a private registry is configured; do not reveal its URL if it looks internal. Do not list private package names beyond what is needed for a finding.

## Report format

```
# CodeArchitect dependency audit: <repo or focus>

## 1. Summary
3–6 bullets.

## 2. Scope and tooling
- Manifests/lockfiles inspected: <paths>
- Package managers detected: <with evidence>
- Tools run: <command → ok/failed/skipped + reason>   (e.g. "npm audit: skipped — node_modules absent / offline")
- Not checked: <...>

## 3. Declared dependencies
Per package: counts by type, notable packages, internal workspace deps.

## 4. Findings
| # | Severity | Status | Finding | Evidence | Direct/Transitive | Recommendation | Compatibility risk |
Severity: Critical/High/Medium/Low/Informational (never inflated). Status: Confirmed / Potential / Recommendation.

## 5. Unused dependency candidates
| Package | Declared in | Searches done | Confidence | Notes |

## 6. Outdated / vulnerable packages
Only tool-reported data, quoted faithfully; otherwise "Not assessed — <reason>; run `<command>` to check."

## 7. Module dependency map
Internal module/package graph (text or short list), cross-layer imports, confirmed vs possible cycles with edges.

## 8. Recommended actions
Prioritized. For each, the exact command the user could run themselves, and its risk. Note that this audit changed nothing.
```

End by stating that no files, dependencies, or lockfiles were modified.
