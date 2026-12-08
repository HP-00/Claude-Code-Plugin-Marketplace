# PostgreSQL Native Types Reference

Pick the column type that matches the data. **Use the syntax for the project's Prisma version** (see [prisma-8.md](prisma-8.md#1-which-syntax-does-the-project-use)):

- **Prisma 6/7** (`schema.prisma`): a Prisma type plus a `@db.*` attribute, e.g. `String @db.VarChar(255)`.
- **Prisma 8** (`contract.prisma`): arguments on the type, or the database type as the field type, e.g. `String(storage: varchar, length: 255)`. `@db.*` is refused there.

## String Types

| Column | Prisma 7 | Prisma 8 | Use case |
|--------|----------|----------|----------|
| `varchar(n)` | `String @db.VarChar(150)` | `String(storage: varchar, length: 150)` | Values with a real maximum length (slugs, codes, usernames) |
| `char(n)` | `String @db.Char(2)` | `String(storage: char, length: 2)` | Fixed-length codes (ISO country) |
| `text` | `String` or `String @db.Text` | `String` | Names, descriptions, content, URLs |

**`varchar(n)` is a constraint, not a storage saving.** PostgreSQL stores `text` and `varchar(n)` the same way, with no performance difference ([PostgreSQL docs: character types](https://www.postgresql.org/docs/current/datatype-character.html)). Use `varchar(n)` when the limit is a rule the data must follow. Don't flag a plain `String` just for having no length, and don't invent limits for names or URLs, which can be long.

## Numeric Types

| Column | Prisma 7 | Prisma 8 | Use case |
|--------|----------|----------|----------|
| `int2` | `Int @db.SmallInt` | `Int(storage: int2)` | Small counters, ordering |
| `int4` | `Int` | `Int` | Standard IDs, counts |
| `int8` | `BigInt` | `BigInt` (read as `bigint`) or `BigInt(as: number)` | Large sequences, counters that can pass 2 billion |
| `numeric(p,s)` | `Decimal @db.Decimal(10, 2)` | `Decimal(precision: 10, scale: 2)` | Money with fixed decimals, exact quantities |
| `float8` | `Float` | `Float` | Scientific values, coordinates |
| `money` | `Decimal @db.Money` | `Money` | **Avoid** |

**Money:** never use `Float`, and avoid PostgreSQL `money`. Its formatting depends on the `lc_monetary` setting, and in Prisma 8 reads fail unless that is `C`, `POSIX` or `en_US`. Use one of:

- integer minor units, e.g. `priceCents Int`, which Prisma 8's [money guide](https://www.prisma.io/docs/orm/data-modeling/money) lists first;
- or a decimal with an explicit precision and scale: `@db.Decimal(10, 2)` in Prisma 7, `Decimal(precision: 10, scale: 2)` in Prisma 8.

In Prisma 8, `Decimal` values are read and written as strings.

## Date and Time Types

| Column | Prisma 7 | Prisma 8 | Use case |
|--------|----------|----------|----------|
| `timestamptz` | `DateTime @db.Timestamptz(6)` | `DateTime` (= `timestamptz(3)`) or `DateTime(precision: 6)` | Events, audit columns |
| `timestamp` | `DateTime` (Prisma 7's default is `timestamp(3)`) | `DateTime(storage: timestamp)` | Rarely right for new columns: no time zone |
| `date` | `DateTime @db.Date` | `Date` (read as a string, e.g. `"2024-02-29"`) | Birthdays, due dates |
| `time` | `DateTime @db.Time` | `Time` | Daily schedules |
| `interval` | `Unsupported("interval")` | `Duration` | Durations |

- **Prisma 7:** a plain `DateTime` is `timestamp(3)` with **no time zone**. Recommend `@db.Timestamptz(6)` (or `(3)`) for event times.
- **Prisma 8:** a plain `DateTime` is already `timestamptz(3)`, so it is the right default. `DateTime(precision: 6)` is still read as a JS `Date`, which drops the microseconds; ask for `as: temporal` or `as: string` only if microseconds matter.

## JSON Types

| Column | Prisma 7 | Prisma 8 |
|--------|----------|----------|
| `jsonb` (indexable, supports equality) | `Json` (**already `jsonb` on PostgreSQL**; `@db.JsonB` is optional) | `Jsonb` or `Json(storage: jsonb)` |
| `json` (plain text JSON) | `Json @db.Json` | `Json` |

Always store JSON as `jsonb`. The trap differs by version:

- **Prisma 7:** a bare `Json` is fine, because it is already `jsonb`. Flag only `@db.Json`.
- **Prisma 8:** a bare `Json` is the plain `json` type, which can't be indexed or compared by equality. Flag it and recommend `Jsonb`. Source: [Coming from Prisma ORM 7](https://www.prisma.io/docs/orm/coming-from-prisma-orm-7): "Prisma ORM 7's `Json` stored a PostgreSQL `jsonb` column".

```prisma
// Prisma 7: both lines are jsonb
metadata Json?
metadata Json? @db.JsonB

// Prisma 8
metadata Jsonb?   // GOOD
metadata Json?    // BAD: plain json
```

## Arrays

`String[]` is a `text[]` column in both versions. In Prisma 8 it also gets a CHECK that rejects NULL elements; `String?[]` allows them.

## Code Examples

### Prisma 7

```prisma
model User {
  id              String    @id @default(cuid())

  // varchar(n) where the limit is a real rule
  email           String    @unique @db.VarChar(255)
  username        String    @unique @db.VarChar(50)

  // text: no meaningful maximum
  name            String?
  bio             String?
  avatarUrl       String?

  // Timestamps with time zone
  createdAt       DateTime  @default(now()) @db.Timestamptz(6)
  updatedAt       DateTime  @updatedAt @db.Timestamptz(6)
  emailVerifiedAt DateTime? @db.Timestamptz(6)

  // Date-only
  dateOfBirth     DateTime? @db.Date

  // jsonb (Prisma 7's Json is jsonb)
  preferences     Json?

  interests       String[]
}
```

### Prisma 8

```prisma
// use prisma-8

model User {
  id              Uuid                                   @id @onCreate(uuid(7))

  email           String(storage: varchar, length: 255)  @unique
  username        String(storage: varchar, length: 50)   @unique

  name            String?
  bio             String?
  avatarUrl       String?

  // Plain DateTime is timestamptz(3) in Prisma 8
  createdAt       DateTime                               @default(now()) @onCreate(now())
  updatedAt       temporal.UpdatedAt
  emailVerifiedAt DateTime?

  dateOfBirth     Date?

  preferences     Jsonb?

  interests       String[]                               @default([])
}
```

### Anti-Patterns

```prisma
// Prisma 7
model BadExample {
  createdAt DateTime            // timestamp(3) without a time zone
  payload   Json    @db.Json    // plain json: not indexable
  price     Decimal @db.Money   // money type: locale-dependent
  amount    Float               // floating point for money
}

// Prisma 8
model BadExample {
  createdAt DateTime(storage: timestamp)   // no time zone on a new column
  payload   Json                           // plain json in Prisma 8
  price     Money                          // locale-dependent
  amount    Float                          // floating point for money
}
```

## Context7 Query

To fetch the latest Prisma native types documentation:
```
Library: /prisma/web
Query (Prisma 7): Prisma ORM 7 PostgreSQL native types @db VarChar Timestamptz
Query (Prisma 8): Prisma ORM 8 contract PSL field types storage varchar timestamptz Jsonb
```
