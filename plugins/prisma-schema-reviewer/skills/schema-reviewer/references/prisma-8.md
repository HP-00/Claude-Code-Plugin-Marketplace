# Prisma ORM 8 Reference

Prisma ORM 8 replaces `schema.prisma` with a **contract** (`contract.prisma`) and changes much of the schema language. Use this file to work out which Prisma version a project uses, and to review a Prisma ORM 8 contract.

> **Status (checked December 2026):** Prisma ORM 8 is a **release candidate** (`@prisma/orm-postgres` `8.0.0-rc.x`), not a final release. Prisma's [release status](https://www.prisma.io/docs/orm/release-status) page says details "may still change", and releases have included breaking changes. Prisma ORM 7 is maintained until 18 months after release 8.0 ([versioning and support](https://www.prisma.io/docs/versioning-and-support)). So:
> - Expect most projects to still be on Prisma 6 or 7. Never suggest migrating to 8 unless the user asks.
> - Before recommending Prisma 8 syntax, confirm it with Context7 (`/prisma/web`). Syntax shown in older RC docs and blog posts is sometimes refused now.

## 1. Which syntax does the project use?

Check before reviewing anything, and tell the user what you found.

| Case | How to recognise it | Review with |
|------|---------------------|-------------|
| **Prisma ORM 8 contract** | The first non-blank line of the `.prisma` file is `// use prisma-8`. No `generator` or `datasource` blocks. Usually at `src/prisma/contract.prisma`, with `contract.json` and `contract.d.ts` next to it. `prisma.config.ts` imports from `@prisma/orm-postgres/config`. `package.json` has `@prisma/orm-postgres` and no `@prisma/client`. Migrations are under `migrations/app/*/migration.ts`. | **This file**, plus the "Prisma 8" parts of the other references |
| **Prisma 7 schema read by Prisma 8** (side-by-side) | `prisma.config.ts` has `contract: prisma7Schema("prisma/schema.prisma", …)`. There may be a `prisma7.config.ts` and an `@prisma/prisma7` dependency. The schema has no `// use prisma-8` line. | **Prisma 7 advice** for the schema. Also flag what Prisma 8 refuses in this mode (§6). |
| **Prisma ORM 7** | `schema.prisma` with `generator client { provider = "prisma-client" }` and `datasource db { provider = "postgresql" }`. `@db.*` attributes, `@updatedAt`, `@default(uuid())`. `@prisma/client` 7.x. Migrations in `prisma/migrations/*/migration.sql`. | The other reference files (Prisma 7 parts) |
| **Prisma ORM 6** | As Prisma 7, but `provider = "prisma-client-js"` and `url`/`directUrl` inside the `datasource` block. `@prisma/client` 6.x. | Prisma 7 advice. Mention that Prisma 6 has been unsupported since 19 November 2026. |

Don't rely on the `prisma` CLI version alone: it is versioned separately from the library, and `npm install prisma` already installs the Prisma 8 CLI. Use the schema's first line and whether `@prisma/orm-postgres` or `@prisma/client` is installed.

A contract can also be written in TypeScript (`contract.ts` using `defineContract`). There is no PSL to review then; say so and review the model definitions with the same rules.

## 2. Prisma 7 → Prisma 8 syntax at a glance

Sources: [Coming from Prisma ORM 7](https://www.prisma.io/docs/orm/coming-from-prisma-orm-7), [PSL syntax](https://www.prisma.io/docs/orm/contract-authoring/psl-syntax).

| Prisma 7 | Prisma 8 | Note |
|----------|----------|------|
| `schema.prisma` | `contract.prisma`, first line `// use prisma-8` | Without the line the file fails to load, or is **silently skipped** when the config uses a glob |
| `generator` / `datasource` blocks | Removed; connection and paths go in the `orm` section of `prisma.config.ts` | `prisma contract emit` writes `contract.json` + `contract.d.ts`; commit both |
| `String @db.VarChar(255)` | `String(storage: varchar, length: 255)` | `String(length: 255)` (no `storage`) is refused; `VarChar(255)` is deprecated |
| `String @db.Char(2)` | `String(storage: char, length: 2)` | |
| `String @db.Text` | `String` | |
| `String @db.Uuid` | `Uuid` | |
| `Int @db.SmallInt` | `Int(storage: int2)` | |
| `Float @db.Real` | `Float(storage: float4)` | |
| `Decimal @db.Decimal(10, 2)` | `Decimal(precision: 10, scale: 2)` | Positional `Decimal(10, 2)` is refused. Values are read and written as strings. |
| `Decimal @db.Money` | `Money` | Still avoid it (see native-types.md) |
| `DateTime` (Prisma 7: `timestamp(3)`) | `DateTime(storage: timestamp)` | A plain `DateTime` in Prisma 8 is a different column |
| `DateTime @db.Timestamptz(3)` | `DateTime` | **`timestamptz(3)` is now the default** |
| `DateTime @db.Timestamptz(6)` | `DateTime(precision: 6)` | Read as a JS `Date`, which drops microseconds. Use `as: temporal` or `as: string` to keep them. |
| `DateTime @db.Date` | `Date` | Read as a string such as `"2024-02-29"` |
| `DateTime @db.Time` | `Time` | |
| `Json` (Prisma 7: already `jsonb`) | `Jsonb` | In Prisma 8, `Json` means PostgreSQL's plain `json`: no equality filter, and PostgreSQL refuses an index or unique constraint on it |
| `@updatedAt` | `temporal.UpdatedAt` | `@updatedAt` is refused |
| `@default(uuid())`, `uuid(7)`, `ulid()`, `nanoid()` | `@onCreate(uuid())`, `@onCreate(uuid(7))`, … | `@default(uuid())` is refused (`PSL_GENERATOR_IN_DEFAULT`) |
| `@default(cuid())` | `@onCreate(cuid(2))` | A bare `cuid()` is refused |
| `@default(dbgenerated("gen_random_uuid()"))` | ``@default(sql`gen_random_uuid()`)`` | `dbgenerated` is refused |
| `Json @default("{}")` | ``Jsonb @default(json`{}`)`` | A quoted string default only works on text columns |
| `@@index([tags], type: Gin)` | `@@index([tags], type: "gin", name: "…")` | Index types are quoted lowercase strings |
| Full-text index: a SQL migration (Prisma 7's `@@fulltext` is MySQL/MongoDB only) | `@@fullTextIndex([title], name: "…")` | Creates a GIN index |
| Implicit many-to-many (`Post.tags Tag[]` + `Tag.posts Post[]` with no join model) | An explicit join model | Implicit m:n is gone (`PSL_ORPHANED_BACKRELATION`) |
| `enum` (a PostgreSQL enum type) | `enum` is **text + a CHECK constraint**; `native_enum` + `pg.enum(X)` keeps a PostgreSQL enum type | `@@map` on an `enum` and `@map` on enum members are refused; members are written `Admin = "admin"` |
| `@@schema("billing")` | `namespace billing { … }` | |
| `view`, `@ignore`/`@@ignore`, `relationMode = "prisma"` | Not available | |

## 3. Reviewing a Prisma ORM 8 contract

### Types

- **Timestamps:** a plain `DateTime` is `timestamptz(3)` and is the right default. Flag `DateTime(storage: timestamp)` on new tables, since it has no time zone. Only suggest `precision: 6` when microseconds matter, and then with `as: temporal` or `as: string`.
- **JSON:** use `Jsonb` (or `Json(storage: jsonb)`). Flag a bare `Json`: it is plain `json`, which can't be indexed or compared by equality. In Prisma 7, a bare `Json` was fine.
- **Money:** Prisma's [money guide](https://www.prisma.io/docs/orm/data-modeling/money) recommends integer minor units (`priceCents Int`) first, `Decimal(precision: 10, scale: 2)` for fixed-decimal amounts, and never `Float`. `Money` depends on the `lc_monetary` setting, and reads fail unless it is `C`, `POSIX` or `en_US`.
- **Arrays:** `String[]` adds a CHECK that rejects NULL elements. A Prisma 7 list column that may contain NULLs needs `String?[]`, or the migration fails.
- **Named types** (`types { Email = String(storage: varchar, length: 255) }`) are a good way to keep one column decision in one place.

### Defaults and generated values

- `@default(...)` is a **database** default: a literal, `now()`, `autoincrement()` or ``sql`…` ``.
- `@onCreate(...)` and `@onUpdate(...)` are generated by **the application**, as are `temporal.CreatedAt` and `temporal.UpdatedAt`. Rows inserted by raw SQL or another service get no value, and `temporal.UpdatedAt` is NOT NULL with no database default. If other writers exist, recommend a database default: ``@default(sql`gen_random_uuid()`)`` or `@default(now())`. A field can have both, e.g. `createdAt DateTime @default(now()) @onCreate(now())`.
- Generated values are checked against the column length: `String(storage: varchar, length: 5) @onCreate(uuid())` is refused.
- Literal defaults must match the column type: ``json`{}` ``, `@default(1.50)` for a decimal, ``timestamptz`2024-01-01T00:00:00Z` ``.

### Indexes

- **Foreign keys are indexed automatically.** On SQL databases, "each relation's foreign key gets an index on its columns" unless a plain index, unique constraint or primary key on exactly those columns already exists ([PSL syntax §Relations](https://www.prisma.io/docs/orm/contract-authoring/psl-syntax)). **Don't ask for `@@index` on every FK in a Prisma 8 contract.** Instead:
  - Flag `index: false` on a relation. It means no FK index, so deletes and updates of the parent have to scan the child table. `contract print` writes it for Prisma 7 foreign keys that had no index.
  - A partial index, or one with a non-default `type`, doesn't count as the FK's index.
  - `@relation(..., index: "<name>")` reuses an index whose first columns are the FK.
- An unnamed `@@index` that duplicates a unique constraint or primary key is dropped from the contract. A **named** duplicate is kept, with a `PN_INDEX_REDUNDANT` warning. Flag it.
- `name:` adds a hash suffix to the database name, and renaming it later renames the index. `map:` sets the exact name and is meant for objects that already exist.
- Partial indexes: ``@@index([dueAt], where: sql`(done = false)`, name: "task_open_due")``. Expression indexes: ``@@index(expression: sql`lower(email)`, unique: true, name: "user_email_lower")``. SQL inside ``sql`…` `` uses **column** names, so camelCase columns need double quotes (``sql`"deletedAt" IS NULL` ``). It isn't checked until the migration runs.
- **Sort order is not supported** in `@@index` (`@@index([createdAt(sort: Desc)])` is refused); create such an index in a SQL migration step.
- **GIN indexes only help raw SQL.** The Prisma 8 client has no `has`/`hasSome`/`hasEvery` list filters and no filtering inside JSON, so a GIN index on an array or `Jsonb` column helps only raw queries (`@>`, `&&`, `?`).
- Check constraints are available: ``@@check(expression: sql`total >= 0`, name: "order_total_positive")``.

### Relations

- One-to-many and one-to-one syntax is unchanged. For one-to-one, put `@unique` on the FK and make the other side optional (`profile Profile?`).
- **The FK field and the relation field must agree on optionality** (`PSL_RELATION_NULLABILITY_MISMATCH`). Prisma 7 tolerated a mismatch.
- Two relations between the same models need the same `@relation("Name")` on both ends.
- **Implicit many-to-many is gone.** Write the join model yourself. For `Post.tags Tag[]` / `Tag.posts Post[]` to navigate through it, its `@@id` must be exactly the two FK fields. A join model with its own surrogate `id` is treated as two ordinary one-to-many relations.
- Self-relations are ordinary relations. There is no `NoAction` requirement.
- There is no `relationMode = "prisma"`: Prisma 8 always uses database foreign keys.

### Referential actions

- The values are `Cascade`, `Restrict`, `NoAction`, `SetNull` and `SetDefault`, written on the FK side only.
- **Defaults changed.** If `onDelete`/`onUpdate` are left out, Prisma 8 writes no clause, so PostgreSQL's `NO ACTION` applies to both ([relational data modeling](https://www.prisma.io/docs/orm/data-modeling/relational-databases)). Prisma 7 defaulted to `Restrict`/`SetNull` on delete and `Cascade` on update. Always write the actions explicitly, and write `onUpdate: Cascade` if the code relied on it.
- `SetNull` on a NOT NULL foreign key is an error at contract validation (`onUpdate: SetNull` too). `SetDefault` needs a column default.

### Enums

- A plain `enum` is stored as text, or an integer, with a generated CHECK constraint, not as a PostgreSQL enum type. Members map names to stored values: `Admin = "admin"`.
- To keep an existing PostgreSQL enum type, as a Prisma 7 database has, use `native_enum Role { ADMIN = "ADMIN" … }` with a field typed `pg.enum(Role)`. Its default is the stored value in quotes: `@default("ADMIN")`.

## 4. Things the Prisma 8 client can't do yet

From [Coming from Prisma ORM 7 §Not available](https://www.prisma.io/docs/orm/coming-from-prisma-orm-7):

- filtering inside JSON columns
- list filters (`has`, `hasSome`, `hasEvery`, `isEmpty`)
- `$extends`
- most nested writes
- `P2002`-style error codes

Raise these when a schema's design depends on them, for example a soft-delete helper or JSON-path queries.

## 5. Moving a Prisma 7 schema to Prisma 8 (only if the user asks)

**Recommend `npx prisma contract print`, not translating by hand.** It writes a contract that "you get the same contract as before … so the database needs no migration" ([contract print](https://www.prisma.io/docs/cli/contract-print)). A naive hand translation silently changes the database:

| Prisma 7 | Naive Prisma 8 | What changes | Faithful Prisma 8 |
|----------|----------------|--------------|-------------------|
| `DateTime` | `DateTime` | `timestamp(3)` → `timestamptz(3)` | `DateTime(storage: timestamp)` |
| `@updatedAt` | `temporal.UpdatedAt` | also becomes `timestamptz(3)` | `DateTime(storage: timestamp) @onCreate(now()) @onUpdate(now())` |
| `Json` | `Json` | `jsonb` → `json` (loses indexing and equality) | `Jsonb` |
| `enum` | `enum` | PostgreSQL enum type → text + CHECK | `native_enum` + `pg.enum(X)` |
| `String[]` | `String[]` | adds a no-NULL-elements CHECK; fails if rows have NULL elements | `String?[]` |
| omitted `onDelete`/`onUpdate` | omitted | `Restrict`/`SetNull` + `onUpdate: Cascade` → `NO ACTION` on new databases | write the actions out |
| FK without `@@index` | relation without `index:` | Prisma 8 plans a new index on every such FK | usually wanted; on large tables plan the locking and build time |

Other requirements: PostgreSQL 15 or newer, and Node.js 22.18+, 24.11+ or 26+.

## 6. Prisma 7 schema in `prisma7Schema` mode

The file is Prisma 7 syntax, so review it with the Prisma 7 rules, including "index every FK": this mode reads Prisma 7 foreign keys as having no index (`index: false`). Also flag what this mode refuses at `contract emit`:

- `view` blocks
- `relationMode = "prisma"`
- `SetNull` on a required FK
- `@db.Citext` without the citext pack (`@prisma/orm-postgres-contrib`)

## 7. Context7 queries

Use `libraryId: /prisma/web` and put "Prisma ORM 8 contract" in the query so you get the Prisma 8 pages rather than the Prisma 7 ones:

| Topic | Query |
|-------|-------|
| Types | `Prisma ORM 8 contract PSL field types storage varchar timestamptz Jsonb` |
| Defaults | `Prisma ORM 8 contract @default @onCreate generated values` |
| Indexes | `Prisma ORM 8 contract @@index type gin where expression foreign key index` |
| Relations | `Prisma ORM 8 contract relations many-to-many join model @@id` |
| Referential actions | `Prisma ORM 8 contract onDelete onUpdate referential actions` |
| Porting from 7 | `Coming from Prisma ORM 7 contract print` |

When the docs don't cover a detail, `libraryId: /prisma/orm` is Prisma ORM 8's source repository (architecture decision records and package READMEs). For example, ADR 161 explains which index backs a foreign key.
