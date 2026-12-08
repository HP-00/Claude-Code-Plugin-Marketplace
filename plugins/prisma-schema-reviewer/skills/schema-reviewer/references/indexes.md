# Index Strategy Reference

Indexes speed up reads but cost writes and storage. **The foreign-key rule depends on the Prisma version**: see [prisma-8.md](prisma-8.md#1-which-syntax-does-the-project-use) to tell which one the project uses.

## Foreign Keys

### Prisma 6/7: index every foreign key yourself

From the Prisma 7 docs: "Relation scalar fields like `postId` that refer to another model's primary key are not automatically indexed. Queries filtering by that field may require full table lookups." PostgreSQL also needs that index to delete or update a parent row without scanning the child table.

An FK counts as indexed when **its column is the first column** of an `@@index`, `@@unique` or `@@id`. A separate single-column index is then redundant.

```prisma
model PostTag {
  postId String
  tagId  String

  post Post @relation(fields: [postId], references: [id], onDelete: Cascade)
  tag  Tag  @relation(fields: [tagId], references: [id], onDelete: Cascade)

  @@unique([postId, tagId])  // also the index for postId (leading column)
  @@index([tagId])           // tagId is not leading anywhere, so it needs its own
}
```

This also applies to a Prisma 7 schema read by Prisma 8 through `prisma7Schema(...)`, which treats those foreign keys as having no index.

### Prisma 8: foreign keys are indexed automatically

In a Prisma 8 contract, "each relation's foreign key gets an index on its columns" unless a plain index, unique constraint or primary key on exactly those columns already exists ([PSL syntax §Relations](https://www.prisma.io/docs/orm/contract-authoring/psl-syntax)). So in a Prisma 8 contract:

- **Don't** ask for `@@index([fk])` on every relation.
- **Do** flag `index: false` on a relation. It means no FK index; `contract print` writes it for Prisma 7 foreign keys that had none.
- **Do** know that a partial index, or one with a non-default `type`, doesn't count as the FK's index. `@relation(..., index: "<name>")` reuses an existing index whose first columns are the FK.

## Don't Duplicate Unique Constraints

`@unique`, `@@unique` and `@id` are enforced by a unique index. An extra `@@index` on the same column, or on the leading column of a composite unique, adds write cost for nothing:

```prisma
email String @unique
@@index([email])            // BAD: duplicate of the unique index

@@unique([userId, productId])
@@index([userId])           // BAD: the unique index already leads with userId
@@index([productId])        // GOOD: productId is not a leading column
```

In Prisma 8, an unnamed duplicate is dropped from the contract automatically; a **named** one is kept, with a `PN_INDEX_REDUNDANT` warning.

## Index Decision Matrix

| Query pattern | Index | Prisma 7 | Prisma 8 |
|---------------|-------|----------|----------|
| `WHERE fk = ?` | Single column (Prisma 8: automatic) | `@@index([authorId])` | automatic |
| `WHERE a = ? AND b = ?` | Composite | `@@index([a, b])` | `@@index([a, b])` |
| `WHERE a = ? ORDER BY b` | Composite, equality column first | `@@index([status, createdAt])` | `@@index([status, createdAt])` |
| `WHERE col @> ARRAY[...]` | GIN | `@@index([tags], type: Gin)` | `@@index([tags], type: "gin", name: "…")` |
| Only some rows (e.g. published, not soft-deleted) | Partial | Prisma 7.4+ with the `partialIndexes` preview feature: `@@index([title], where: { published: true })` or ``where: raw("…")``; otherwise a SQL migration | ``@@index([createdAt], where: sql`"deletedAt" IS NULL`, name: "…")`` |
| `WHERE lower(email) = ?` | Expression | SQL migration | ``@@index(expression: sql`lower(email)`, unique: true, name: "…")`` |
| `WHERE text ILIKE '%?%'` | Full-text or trigram | SQL migration (`@@fulltext` is MySQL/MongoDB only) | `@@fullTextIndex([title], name: "…")` |

## Composite Index Rules

### 1. Equality columns first, then range or sort columns

A multicolumn B-tree index is used best when the query constrains its **leading** columns. Equality conditions on the leading columns, plus a range or sort on the next column, narrow the scan ([PostgreSQL docs: multicolumn indexes](https://www.postgresql.org/docs/current/indexes-multicolumn.html)).

```prisma
// Query: WHERE status = 'ACTIVE' ORDER BY createdAt DESC
@@index([status, createdAt])   // GOOD: equality column, then the sort column

@@index([createdAt, status])   // BAD for this query: the range/sort column first
```

### 2. Match real query patterns

Order the columns to match the `WHERE` clauses the app actually runs, and ask the user which queries are hot rather than guessing:

```prisma
// Query: WHERE isActive = true AND displayOrder > 0
@@index([isActive, displayOrder])

// Query: WHERE city = ? AND region = ?
@@index([city, region])
```

### 3. A composite index also serves its leading columns

`@@index([userId, createdAt])` serves `WHERE userId = ?` too, so it can replace a separate `@@index([userId])`. In Prisma 7 it counts as the FK index for `userId`.

## GIN Indexes for Arrays and JSON

A GIN (Generalized Inverted Index) index makes containment queries on arrays and `jsonb` fast:

```prisma
// Prisma 7
model Article {
  searchTerms String[] @default([])
  @@index([searchTerms], type: Gin)
}

// Prisma 8: quoted, lowercase type, and a name
model Article {
  searchTerms String[] @default([])
  @@index([searchTerms], type: "gin", name: "article_search_terms_gin")
}
```

- **Prisma 7:** the client's list filters `has`, `hasSome` and `hasEvery` can use it:
  ```typescript
  const articles = await prisma.article.findMany({
    where: { searchTerms: { hasSome: ["typescript", "prisma", "postgresql"] } },
  })
  ```
- **Prisma 8:** the client has no list or JSON-path filters yet, so the index only helps raw SQL (`@>`, `&&`, `?`). Check that such queries exist before recommending one. Note that `= ANY(col)` doesn't use a GIN index; `col @> ARRAY[...]` does.

## Sort Order

Prisma 7 supports `@@index([createdAt(sort: Desc)])`. Prisma 8 refuses it; create a descending index in a SQL migration step if one is really needed. In practice a plain B-tree index can be scanned in either direction, so this matters only for mixed-direction multicolumn sorts.

## Index Trade-offs

| More indexes | Fewer indexes |
|--------------|---------------|
| Faster reads | Faster writes |
| More storage | Less storage |
| Slower INSERT/UPDATE | Slower SELECT |

**Guidelines:**
- Index columns used in WHERE, JOIN and ORDER BY of real, frequent queries.
- Don't index a low-cardinality column (a boolean, a small status) on its own; put it in a composite with a selective column.
- Every index slows inserts and updates, and takes disk space and cache. Remove ones no query uses.

## Complete Example (Prisma 7)

```prisma
model User {
  id               String     @id @default(cuid())
  organizationId   String
  email            String     @unique              // unique = already indexed
  username         String     @unique @db.VarChar(50)
  status           UserStatus
  role             UserRole
  referredByUserId String?
  createdAt        DateTime   @default(now()) @db.Timestamptz(6)

  organization     Organization @relation(fields: [organizationId], references: [id], onDelete: Cascade)
  referredBy       User?        @relation("UserReferrals", fields: [referredByUserId], references: [id], onDelete: SetNull)
  referrals        User[]       @relation("UserReferrals")

  // FK index for organizationId, extended for "active users in an org"
  @@index([organizationId, status])
  // FK index for the self-relation
  @@index([referredByUserId])
  // "Newest users" listing
  @@index([createdAt])
}
```

In Prisma 8 the same model needs only the query-pattern indexes. `referredByUserId` gets its FK index automatically, and `organizationId` is served by `@@index([organizationId, status])`, a plain index whose first column is the FK. Name that index and point the relation at it with `index: "<name>"` so Prisma 8 doesn't add a second one.

## Anti-Patterns

```prisma
// BAD (Prisma 7): FK without any index
model Post {
  authorId Int
  author   User @relation(fields: [authorId], references: [id], onDelete: Cascade)
  // Missing: @@index([authorId])
}

// BAD (Prisma 8): FK index switched off
author User @relation(fields: [authorId], references: [id], onDelete: Cascade, index: false)

// BAD: low-cardinality column alone
@@index([isActive])

// GOOD: combined with the column the query sorts or filters on
@@index([isActive, displayOrder])

// BAD: duplicate of a unique constraint
email String @unique
@@index([email])
```

## Context7 Query

```
Library: /prisma/web
Query (Prisma 7): Prisma ORM 7 indexes @@index GIN composite foreign key
Query (Prisma 8): Prisma ORM 8 contract @@index type gin where expression foreign key index
```
