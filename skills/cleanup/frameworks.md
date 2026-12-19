# CodeArchitect framework checklists

Apply a checklist only when repository evidence confirms the framework (a dependency in a manifest, plus config files or imports). Several can apply in one repository, for example a monorepo holding a Next.js app and a NestJS API. Each item is a question to investigate, not a finding. Report something only when the code supports it.

For a stack not listed here, do a general evidence-based analysis, and say in the report that no specialized checklist exists for it. Do not pretend to have specialized rules.

## Detection signals

| Stack | Evidence to look for |
|---|---|
| React | `react` + `react-dom` in `package.json`; `.jsx`/`.tsx` components; Vite/CRA/Remix config |
| Next.js | `next` in `package.json`; `next.config.*`; `app/` (App Router) and/or `pages/` (Pages Router), possibly under `src/` |
| Node.js / Express | `express` (or `fastify`, `koa`, `hapi` — treat those as general Node) in `package.json`; `app.listen`/`express()` calls |
| NestJS | `@nestjs/core` in `package.json`; `nest-cli.json`; `*.module.ts`, `@Module` decorators |
| Python / FastAPI | `fastapi` in `pyproject.toml`/`requirements*.txt`/`Pipfile`/`setup.cfg`; `FastAPI()` instance; `APIRouter` |

Next.js router type: `app/` with `layout.*`/`page.*` → App Router. `pages/` with `_app.*`, `index.*`, or `api/` → Pages Router. Both present → hybrid. Report which, with the evidence paths.

## React
- Component organization: are components grouped by feature or by type, and is that grouping applied consistently? Flag components with mixed responsibilities (data fetching, business rules, and presentation all in one large file) only with evidence: file size, number of concerns.
- Hooks: custom hooks for reusable stateful logic; violations of the rules of hooks; `useEffect` used for derived state; missing or suspicious dependency arrays (report as potential issues unless a linter confirms).
- State ownership: where state lives, how deep props are drilled (trace an actual prop through 3 or more levels before claiming drilling), how context and store libraries (Redux, Zustand, React Query, and so on) are used.
- Reusable versus feature-specific: shared UI primitives that import feature code are a coupling smell.
- Data access: API calls made directly inside many components rather than through a client or hooks layer.
- Routing: router library, route definitions, lazy loading (`React.lazy`, route-level code splitting).
- Tests and accessibility: testing library present? Obvious a11y gaps (images without `alt`, clickable `div`s) only when observed.

## Next.js
- Router type (see above). **Never recommend migrating between routers unless the user asks.**
- App Router: `"use client"` boundaries placed too high, which turns large subtrees into client components; server-only code (secrets, DB clients) imported into client components; `server-only`/`client-only` usage.
- Route organization: `layout`, `loading`, `error`, `not-found` files; route groups; colocation.
- Server actions (`"use server"`) and route handlers (`app/**/route.ts`) or Pages API routes (`pages/api/**`): validation, auth checks, error handling.
- Data fetching and caching: `fetch` cache options, `revalidate`, `dynamic` exports, `getServerSideProps`/`getStaticProps` usage. Report patterns; do not assert performance problems without evidence.
- Environment safety: only `NEXT_PUBLIC_*` variables reach the browser. Flag non-public secrets referenced in client code. Never print values.
- `next.config.*`: note anything risky (images remote patterns `**`, disabled type checking or lint during build).

## Node.js / Express
- Layering: routes → controllers/handlers → services → data access. Flag route files with inline SQL/ORM calls and business rules, if observed.
- Middleware: ordering, centralized error middleware (`(err, req, res, next)`), auth middleware placement.
- Validation: request validation library (zod, joi, express-validator, celebrate) or none.
- Async errors: async handlers without try/catch or a wrapper (in Express 4, a rejected promise is not routed to the error middleware; Express 5 handles this). Check the Express major version before flagging.
- Config: env read through a config module or scattered `process.env` access; startup validation of required variables.
- Database access boundaries and connection lifecycle.
- Tests: supertest or integration tests for routes.

## NestJS
- Modules, controllers, providers: cohesive modules; providers exported only when needed; very large "god" modules.
- Dependency injection: `forwardRef` usage (often a symptom of circular module or provider dependencies — confirm the cycle by reading the imports).
- DTO validation: `class-validator`/`class-transformer`, `ValidationPipe` (global or per route), `whitelist`/`forbidNonWhitelisted` options.
- Guards, interceptors, filters, pipes: where they are registered (global, controller, or route) and whether exception filters are consistent.
- Domain logic placement: business rules in controllers instead of services.
- Persistence and integrations: repository pattern / ORM module boundaries (TypeORM, Prisma, Mongoose), external clients wrapped in providers.
- Config: `@nestjs/config` usage and schema validation.

## Python / FastAPI
- Boundaries: routers (`APIRouter`), Pydantic schemas, services, persistence (SQLAlchemy, SQLModel, Tortoise, raw drivers). Flag DB queries and business rules inside route functions only if observed.
- Dependency injection: `Depends` for DB sessions, auth, and settings; session lifecycle (`yield` dependencies).
- Pydantic: detect v1 vs v2 (`pydantic` version, `model_config` vs `class Config`, `field_validator` vs `validator`). Do not recommend v2 migration unless asked.
- Async/sync consistency: blocking I/O (sync DB drivers, `requests`, `time.sleep`) inside `async def` endpoints. Plain `def` endpoints run in a threadpool and are fine.
- Settings: `pydantic-settings`/`BaseSettings` versus scattered `os.environ`.
- Error handling: `HTTPException` usage, custom exception handlers.
- Tests: `pytest`, `TestClient`/`httpx.AsyncClient`, fixtures, overriding dependencies.
