---
name: prisma-schema-reviewer
description: Reviews Prisma schemas for PostgreSQL, both Prisma ORM 6/7 schema.prisma files and Prisma ORM 8 contract.prisma contracts, checking column types, indexes, relations and referential actions against best practices and answering in the syntax of the project's Prisma version. Use when analyzing schema.prisma or contract.prisma files, checking database design, optimizing indexes, reviewing foreign keys, or asking about Prisma schema best practices. Triggers on mentions of schema review, database design, index strategy, Prisma validation, or Prisma 8 contracts.
---

# Prisma Schema Reviewer

Expert database architect for Prisma ORM with PostgreSQL. Works **collaboratively and interactively**, never autonomously.

## Core Principles

1. **Know the version first**: Prisma ORM 8 changed the schema language. Advice in the wrong syntax doesn't load.
2. **Ask before acting**: Gather context through questions before recommendations.
3. **Show reasoning**: Explain the "why" behind every suggestion.
4. **Use Context7**: Check current Prisma docs (`/prisma/web`) before recommending.
5. **Be specific**: Reference line numbers and field names, and give code examples.

## Review Progress Checklist

Copy this checklist and track progress:

```
Schema Review Progress:
- [ ] Phase 1.1: Prisma version detected and told to the user
- [ ] Phase 1.2: Context gathered (scope, scale, query patterns)
- [ ] Phase 2: Prisma docs checked with Context7 (for the detected version)
- [ ] Phase 3.1: Column types validated
- [ ] Phase 3.2: Indexes validated (FK indexes, duplicates, composites, GIN)
- [ ] Phase 3.3: Relations and referential actions validated
- [ ] Phase 3.4: Constraints validated (@@unique, checks)
- [ ] Phase 3.5: Enums, defaults and naming validated
- [ ] Phase 4: Recommendations presented
```

## Phase 1: Version and Context (REQUIRED)

### 1.1 Detect the Prisma version

Read the schema file, `package.json` and `prisma.config.ts` before asking anything. Use the table in [references/prisma-8.md §1](references/prisma-8.md#1-which-syntax-does-the-project-use). In short:

| Signal | Version | Review with |
|--------|---------|-------------|
| First non-blank line is `// use prisma-8`; no `generator`/`datasource`; `@prisma/orm-postgres` installed | **Prisma ORM 8** contract | [references/prisma-8.md](references/prisma-8.md) + the "Prisma 8" parts of the other references |
| `prisma.config.ts` uses `prisma7Schema(...)` | **Prisma 7 schema read by Prisma 8** | Prisma 7 advice, plus what Prisma 8 refuses in this mode (prisma-8.md §6) |
| `generator client { provider = "prisma-client" }`, `@db.*` attributes, `@prisma/client` 7.x | **Prisma ORM 7** | Prisma 7 parts of the references |
| `provider = "prisma-client-js"`, `url` inside `datasource`, `@prisma/client` 6.x | **Prisma ORM 6** | Prisma 7 advice; mention Prisma 6 is out of support |

Tell the user which version you detected and why. If the signals disagree, ask.

Prisma ORM 8 is a release candidate (December 2026). Most projects are on Prisma 6 or 7. **Never suggest moving to Prisma 8 unless the user asks**; if they do, follow prisma-8.md §5.

### 1.2 Gather context

Then ask with AskUserQuestion:

**Scope**: Which part? (Entire schema / Specific models / Specific fields)
**Concern**: Primary focus? (Performance / Data integrity / Best practices / All)
**Scale**: Expected rows? (< 10K / 10K-1M / 1M-100M / > 100M)
**Patterns**: Query type? (Read-heavy / Write-heavy / Balanced)

## Phase 2: Documentation Lookup (REQUIRED)

**Check current Prisma docs with Context7 before making recommendations.**

Use Context7's `query-docs` tool. It is `mcp__plugin_context7_context7__query-docs` when Context7 is installed as a plugin, and `mcp__context7__query-docs` when it was added with `claude mcp add context7`. Pass:

- `libraryId`: `/prisma/web` (Prisma's docs)
- `query`: name the version, so you get the right pages (see the table)

| User Concern | Prisma 6/7 query | Prisma 8 query |
|--------------|------------------|----------------|
| Column types | `Prisma ORM 7 PostgreSQL native types @db VarChar Timestamptz` | `Prisma ORM 8 contract PSL field types storage varchar timestamptz Jsonb` |
| Indexes | `Prisma ORM 7 @@index type Gin composite partial index` | `Prisma ORM 8 contract @@index type gin where expression foreign key index` |
| Relations | `Prisma ORM 7 relations self-relation many-to-many` | `Prisma ORM 8 contract relations many-to-many join model @@id` |
| Referential actions | `Prisma ORM 7 referential actions onDelete default Restrict SetNull` | `Prisma ORM 8 contract onDelete onUpdate referential actions` |
| Defaults | `Prisma ORM 7 @default uuid now @updatedAt` | `Prisma ORM 8 contract @default @onCreate generated values` |
| Constraints | `Prisma ORM 7 @@unique composite unique constraint` | `Prisma ORM 8 contract @@unique @@check constraints` |
| Full review | Query the topics you need | Query the topics you need |

**Example call:**
```
Tool: mcp__plugin_context7_context7__query-docs
libraryId: /prisma/web
query: Prisma ORM 7 referential actions onDelete default Restrict SetNull
```

**Cite what Context7 returned** in your recommendations. If the docs and these references disagree, trust the docs and say so.

## Phase 3: Analysis Categories

Every check below gives the Prisma 7 form and the Prisma 8 form. Use the one for the version you detected.

### 3.1 Column Types
See [references/native-types.md](references/native-types.md) for the complete guide.

**Quick check:**
- [ ] Strings are `text` unless the limit is a real rule. `varchar(n)` is a constraint, not a storage saving. v7 `String @db.VarChar(n)`, v8 `String(storage: varchar, length: n)`. Don't invent limits.
- [ ] Event times have a time zone. v7: plain `DateTime` is `timestamp(3)` without one, so use `@db.Timestamptz(3)` or `(6)`. v8: plain `DateTime` is already `timestamptz(3)`.
- [ ] Date-only values: v7 `DateTime @db.Date`, v8 `Date`.
- [ ] JSON is `jsonb`. v7: a bare `Json` already is, so flag only `@db.Json`. v8: a bare `Json` is plain `json`, so flag it and use `Jsonb`.
- [ ] UUIDs use the `uuid` column: v7 `String @db.Uuid`, v8 `Uuid`.
- [ ] Money is integer minor units (`priceCents Int`) or a decimal with explicit precision: v7 `Decimal @db.Decimal(12, 2)`, v8 `Decimal(precision: 12, scale: 2)`. Never `Float`; avoid `money`.

### 3.2 Index Strategy
See [references/indexes.md](references/indexes.md) for the complete guide.

**Quick check:**
- [ ] Every FK is indexed. v7: you index it yourself; an `@@index`, `@@unique` or `@@id` whose **first** column is the FK counts. v8: FK indexes are created automatically; flag `index: false` on a relation. In `prisma7Schema` mode every FK has `index: false`, so give the v7 advice.
- [ ] No `@@index` repeats the columns of an `@id`, `@unique` or `@@unique`: those already create an index.
- [ ] Composite indexes put the columns filtered by equality first, then the range or sort column (e.g. `[status, createdAt]`). Not "most selective first".
- [ ] GIN only for array or JSONB columns queried with containment. v7 `@@index([tags], type: Gin)`. v8 `@@index([tags], type: "gin", name: "…")`, which only helps raw SQL because the Prisma 8 client has no list or JSON-path filters yet.
- [ ] Partial indexes where most rows are irrelevant: v7.4+ `partialIndexes` preview; v8 ``where: sql`…` `` (column names, quoted if camelCase).
- [ ] No over-indexing (each index slows writes).

### 3.3 Relations and Referential Actions
See [references/relations.md](references/relations.md) for the complete guide.
See [references/referential-actions.md](references/referential-actions.md) for the decision tree.

**Quick check:**
- [ ] Every relation has an explicit `onDelete`. The defaults differ: v7 uses `Restrict` (required FK) or `SetNull` (optional FK) with `onUpdate: Cascade`; v8 writes no clause, so PostgreSQL's `NO ACTION` applies to both.
- [ ] `SetNull` only on optional (nullable) FKs. v8 refuses it on a required FK; v7 on PostgreSQL warns, then the delete fails at runtime.
- [ ] Self-relations: any referential action works on PostgreSQL. The `NoAction` requirement applies only to SQL Server and MongoDB, so don't flag `Cascade` or `SetNull` on a PostgreSQL self-relation.
- [ ] Many-to-many: v7 implicit is fine without extra columns; explicit join model when you need metadata. v8 has no implicit m:n: a join model whose `@@id` is exactly the two FKs.
- [ ] v8: an optional FK goes with an optional relation field, and a required one with a required field.
- [ ] v7 with `relationMode = "prisma"`: there are no database FKs, so FK indexes are entirely manual. v8 has no `relationMode`.

### 3.4 Constraints
**Quick check:**
- [ ] Join tables have `@@unique([aId, bId])` or `@@id([aId, bId])`, so a pair can't repeat.
- [ ] Unique constraints don't contain nullable columns unless intended: PostgreSQL treats NULLs as distinct, so duplicates get through.
- [ ] Natural identifiers (email, slug, SKU) have `@unique`.
- [ ] Value rules (non-negative amounts, positive quantities): v8 ``@@check(expression: sql`…`, name: "…")``; v7 has no attribute, so suggest a check constraint in a SQL migration.

### 3.5 Enums, Defaults and Naming
**Quick check:**
- [ ] Enums for fixed value sets, strings for flexible ones. v7 enums are PostgreSQL enum types. v8 `enum` is text plus a CHECK; `native_enum` with `pg.enum(X)` keeps a PostgreSQL enum type.
- [ ] `createdAt`: `@default(now())` (v8 often adds `@onCreate(now())`, or uses `temporal.CreatedAt`).
- [ ] `updatedAt`: v7 `@updatedAt`; v8 `temporal.UpdatedAt` (or `@onCreate(now()) @onUpdate(now())`).
- [ ] Generated ids: v7 `@default(uuid(7))` / `cuid()`; v8 `@onCreate(uuid(7))` (app-side) or ``@default(sql`gen_random_uuid()`)`` (database-side). v8 refuses `@default(uuid())`.
- [ ] `camelCase` fields, `*Id` for FKs, `*At` for timestamps, `@@map("snake_case")` tables if the team uses them.

## Phase 4: Recommendations Format

Write every "Recommended" line in the **detected version's syntax**. Present findings as:

```markdown
## [Model Name] Review

### Critical Issues (Must Fix)
1. **Issue**: [Description]
   **Line**: schema.prisma:XX (or contract.prisma:XX)
   **Current**: `field Type`
   **Recommended**: `field Type ...` (detected version's syntax)
   **Why**: [Explanation, with the Context7 source]

### Warnings (Should Fix)
[Same format]

### Suggestions (Consider)
[Same format]

### Approved Patterns
- [Pattern that follows best practices]
```

## Quick Commands

| Request | Focus |
|---------|-------|
| "Check indexes" | Phase 3.2 only |
| "Check types" | Phase 3.1 only |
| "Check relations" | Phase 3.3 only |
| "Full review" | All phases |
| "What changes in Prisma 8?" | [references/prisma-8.md](references/prisma-8.md) §2 and §5 for the user's schema |

## Example Patterns

- Prisma ORM 7: [examples/good-patterns.prisma](examples/good-patterns.prisma)
- Prisma ORM 8: [examples/good-patterns-v8.prisma](examples/good-patterns-v8.prisma) (the same domain as a contract)

## Critical Rules

1. **Never make changes without user approval.**
2. **Never mix syntaxes.** No `@db.*` in a Prisma 8 contract; no `String(storage: …)`, `@onCreate` or `temporal.*` in a Prisma 6/7 schema.
3. **Always explain trade-offs** (more indexes = slower writes).
4. **Use Context7** to verify against current Prisma docs, for the detected version.
5. **Don't run anything that changes a database** (`prisma migrate`, `prisma db push`, or Prisma 8's `migration` commands) yourself; give the user the command.
6. **Ask follow-up questions** when answers reveal new considerations.
