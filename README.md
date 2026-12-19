# CodeArchitect AI

**Understand, Analyze, Refactor & Optimize Your Codebase.**

CodeArchitect AI is a Claude Code plugin that helps you understand, audit, and safely improve an existing project. It works on the repository you have open in Claude Code, using Claude Code's own file reading, search, editing, terminal, and test tools. It has no external service, no MCP server, and no runtime dependencies.

It is an architecture assistant, not an autonomous rewriter. It inspects first, explains what it found with file-path evidence, and proposes a plan. It changes code only after you explicitly approve that plan, and then it verifies the result.

## Commands

| Command | What it does | Changes files? |
|---|---|---|
| `/code-architect:analyze [path or focus]` | Architecture report: stack, layers, module boundaries, and findings by severity with evidence | Never. Edit tools are blocked for this skill |
| `/code-architect:dependency-audit [package or focus]` | Declared packages, lockfile consistency, duplicate, conflicting, or unused packages, tool-reported outdated and vulnerable packages, import direction, confirmed cycles | Never. Edit tools are blocked; installs and upgrades are forbidden |
| `/code-architect:refactor <goal>` | Investigates, then presents a plan with the affected files, risks, and verification, then waits for your approval | Only after explicit approval, and only the approved steps |
| `/code-architect:cleanup [path or category]` | Lists candidates for dead, duplicate, obsolete, or accidentally committed code, with evidence and confidence | Only the items you approve by number |

`analyze` and `dependency-audit` can also be triggered automatically when you ask Claude a matching question ("how is this repo structured?"). `refactor` and `cleanup` change files, so they run only when you type the command.

Two read-only helper agents ship with the plugin. Claude Code lists them as `code-architect:architecture-reviewer` (per-package exploration for large repos and monorepos) and `code-architect:refactoring-planner` (a second-opinion refactor plan). Neither can edit files.

## Framework coverage

Every skill first detects the stack from evidence (manifests, lockfiles, config, imports). It then applies extra checks for:

| Stack | Examples of what is checked |
|---|---|
| React | component responsibilities, hooks, state ownership, prop drilling (traced, not guessed), data access placement, routing and lazy loading |
| Next.js | App Router vs Pages Router detection, `"use client"` boundaries, server-only code reaching the client, route handlers and server actions, non-`NEXT_PUBLIC_` env in client code. It never recommends a router migration unless you ask |
| Node.js / Express | route/controller/service layering, middleware and error middleware, Express 4 async error handling, validation, config |
| NestJS | modules and providers, `forwardRef` cycles, DTO validation and `ValidationPipe`, guards, interceptors, filters, logic in controllers |
| Python / FastAPI | router, schema, service, and persistence boundaries, `Depends`, Pydantic v1 vs v2 detection, blocking I/O in `async def`, settings |

Any other language or framework gets a general evidence-based analysis. The report says that no specialized checklist exists for it. The checklists live in [`shared/frameworks.md`](shared/frameworks.md).

## Safety and approval behavior

These rules are written into every skill ([`shared/global-rules.md`](shared/global-rules.md)):

- **Evidence only.** Findings cite file paths, and symbols or lines. Findings are labelled *Confirmed*, *Potential*, or *Recommendation*, and severity is never inflated. Circular dependencies are claimed only with every edge traced. Packages are called outdated or vulnerable only when a real tool reported it.
- **Honest scope.** Each report states what was inspected, what was sampled, and what was skipped (for example `node_modules`, `dist`, or `.venv`).
- **No secret exposure.** `.env` files, credentials, and keys are reported by path only. Their values are never printed.
- **Approval gates.** Asking for a plan is not approval. Refactor and cleanup stop after the plan and wait for an explicit "approve" (or "approve 1,3" for part of a plan). If the work grows beyond the approved scope, they stop and ask again.
- **Your work is protected.** `git status` is checked before any change. With a dirty tree, the plugin warns you and recommends a commit. It never stashes, resets, or discards your changes. Rollback advice never touches files that held your uncommitted work.
- **No silent changes** to runtime versions, package managers, lockfiles, build config, schemas or migrations, CI/CD, infrastructure, or secrets.
- **Nothing is committed, pushed, or published** unless you ask for that specific action.
- **Transparent verification.** Before editing, the plugin runs the relevant tests to record a baseline where practical. Afterwards it reports each command it ran with its real result, separates pre-existing failures from new ones, and lists every file created, modified, moved, or deleted.

Claude Code's normal permission prompts still apply on top of these rules.

## Prerequisites

- Claude Code with plugin support. Developed and tested with Claude Code 2.1.231.
- Git, recommended. The plugin works without it, but warns you that rollback is harder.
- The project's own toolchain (Node, Python, and so on) installed if you want checks to run after changes. The plugin never installs dependencies.

## Install and try it locally

```bash
git clone https://github.com/hassankhan270/code-architect-ai.git
cd /path/to/your-project
claude --plugin-dir /path/to/code-architect-ai
```

Then, inside Claude Code:

```
/code-architect:analyze
/code-architect:analyze apps/api
/code-architect:dependency-audit
/code-architect:cleanup src/components
/code-architect:refactor separate the pricing rules from routes/orders.js into a service
```

Run `/reload-plugins` after editing the plugin's files.

### Marketplace installation

Not available yet. No marketplace has been published for this plugin. This section will list the exact `claude plugin marketplace add` and `claude plugin install` commands once one exists.

## Example sessions

These excerpts come from runs against the sample repositories in [`tests/`](tests/TEST_PLAN.md).

**Analyze (NestJS sample):**

```
> /code-architect:analyze
...
## 6. Findings
| 2 | High | Confirmed | Real circular module/provider dependency between `AuthModule`
  and `UsersModule`, bridged with `forwardRef` on both modules and both constructors
  | Cycle traced: `src/users/users.module.ts:2,5` imports `AuthModule` via `forwardRef`;
  `src/auth/auth.module.ts:2,4` imports `UsersModule` via `forwardRef`;
  `src/auth/auth.service.ts:1,5` injects `UsersService`; `src/users/users.service.ts:1,6`
  injects `AuthService` | ... | Break the cycle: have `UsersService.save` just persist the
  user; let the controller call `AuthService.issue` afterwards ... |
```

**Refactor with approval (sample with a pre-existing failing test):**

```
> /code-architect:refactor move formatMoney out of src/invoice.js into src/format.js
Baseline: `total UK` already fails (pre-existing); 3 other tests pass.
## Proposed refactor: Extract formatMoney into src/format.js
| 1 | Create | src/format.js | ... |
| 2 | Modify | src/invoice.js | import + re-export formatMoney so existing imports keep working |
...
Reply "approve" to apply the whole plan, "approve 1,3" to apply only some steps, ...

> approve
## Refactor result
| Created | src/format.js |  | Modified | src/invoice.js |
| node --test (baseline, before edit) | 3 pass, 1 fail | total UK fails: pre-existing, unrelated |
| node --test (after)                 | 3 pass, 1 fail | matches baseline |
Rollback: git restore -- src/invoice.js && rm src/format.js
Nothing was committed or pushed.
```

**Dirty working tree:** when a file in the plan already holds your uncommitted edits, the plan says so and recommends committing first. Its rollback is manual ("delete the `TAX_MULTIPLIER` line…") rather than a `git restore` that would destroy your work.

## Limitations

- The analysis is performed by Claude reading the code. It is not a static-analysis engine, so on large repositories it samples, and it says so. Results can vary between runs.
- Outdated and vulnerability data appear only when the project's package manager audit tools can run locally (dependencies installed, registry reachable). Otherwise the audit reports them as not assessed.
- Circular-dependency detection relies on traced imports, or on tools such as `madge` that are already in the project. The plugin does not install them.
- Specialized checklists cover React, Next.js, Express, NestJS, and FastAPI only.
- The automated tests run Claude non-interactively. Partial approvals ("approve 1,3") have been designed for, but not yet tested automatically.
- The plugin does not commit, push, open pull requests, or publish anything.

## Repository layout

```
.claude-plugin/plugin.json      plugin manifest (name: code-architect)
skills/<name>/SKILL.md          the four commands (global rules inlined)
skills/<name>/frameworks.md     framework checklists (synced copy)
agents/*.md                     read-only helper agents
shared/                         canonical global rules and framework checklists (edit these)
dev/sync-shared.sh              copies shared/ into the skills
dev/check-plugin.sh             layout, sync, frontmatter checks + `claude plugin validate --strict`
tests/make-fixtures.sh          builds the 10 disposable sample repositories
tests/run-acceptance.sh         headless acceptance suite (claude -p)
tests/TEST_PLAN.md              fixtures, pass criteria, manual review checklist
```

## Contributing

1. Edit the global rules or the framework checklists in `shared/`, not in the copies inside `skills/`. Then run `dev/sync-shared.sh`.
2. Run `dev/check-plugin.sh`. It must pass, including `claude plugin validate --strict`.
3. Run the acceptance suite: `tests/run-acceptance.sh /tmp/ca-acceptance`. Read the transcripts in `/tmp/ca-acceptance/results/` against the checklist in [`tests/TEST_PLAN.md`](tests/TEST_PLAN.md).
4. Add a fixture to `tests/make-fixtures.sh` for any new framework checklist or bug fix.
5. Update `CHANGELOG.md`.

## License

[MIT](LICENSE)
