# Relations Reference

Prisma relation patterns for PostgreSQL. The syntax is the same in Prisma 7 and Prisma 8 except where a **Prisma 8** note says otherwise. See [prisma-8.md](prisma-8.md#1-which-syntax-does-the-project-use) to tell which version a project uses.

## One-to-Many Relations

The foreign key goes on the "many" side:

```prisma
model User {
  id    Int    @id @default(autoincrement())
  posts Post[]
}

model Post {
  id       Int  @id @default(autoincrement())
  authorId Int
  author   User @relation(fields: [authorId], references: [id], onDelete: Cascade)

  @@index([authorId])  // Prisma 7: required. Prisma 8: created automatically, omit it.
}
```

**Prisma 8:** the FK field and the relation field must agree on optionality. `authorId Int?` needs `author User?`, or emit fails with `PSL_RELATION_NULLABILITY_MISMATCH`. Prisma 7 tolerated a mismatch.

## One-to-One Relations

Put `@unique` on the foreign key; the other side is optional:

```prisma
model User {
  id      Int      @id @default(autoincrement())
  profile Profile?
}

model Profile {
  id     Int  @id @default(autoincrement())
  userId Int  @unique  // makes it one-to-one, and indexes the FK
  user   User @relation(fields: [userId], references: [id], onDelete: Cascade)
}
```

## Self-Referential Relations

A self-relation is an ordinary relation whose field is typed as the same model. **On PostgreSQL any referential action works.** Pick it with the [decision tree](referential-actions.md#decision-tree) like any other relation.

```prisma
model User {
  id               String  @id @default(cuid())
  referredByUserId String?

  // Keep the user when the referrer is deleted; just clear the reference
  referredBy       User?   @relation("UserReferrals", fields: [referredByUserId], references: [id], onDelete: SetNull)
  referrals        User[]  @relation("UserReferrals")

  @@index([referredByUserId])  // Prisma 7; automatic in Prisma 8
}
```

**The "self-relations must use `NoAction`" rule does not apply to PostgreSQL.** Prisma requires `onDelete: NoAction, onUpdate: NoAction` on self-relations and relation cycles only for **SQL Server and MongoDB** ([Prisma 7 docs: special rules for referential actions in SQL Server and MongoDB](https://www.prisma.io/docs/orm/v7/prisma-schema/data-model/relations/referential-actions)). Don't flag a PostgreSQL self-relation for using `SetNull` or `Cascade`. Do check that `SetNull` is only used on an optional foreign key.

## Many-to-Many Relations

### Implicit (Prisma 7 only)

Use it when the relation needs no extra columns:

```prisma
model Post {
  id   Int   @id
  tags Tag[]
}

model Tag {
  id    Int    @id
  posts Post[]
}
// Prisma 7 creates the _PostToTag table automatically
```

**Prisma 8 has no implicit many-to-many.** Two list fields with no join model fail with `PSL_ORPHANED_BACKRELATION`, so write the join model yourself (below). To keep a Prisma 7 `_PostToTag` table, map the join model to it (`@@map("_PostToTag")`, with the FK columns mapped to `"A"` and `"B"`). Better, generate the contract with `prisma contract print`.

### Explicit join model

Use it when you need extra columns such as `isPrimary` or `createdAt`, and always in Prisma 8.

**Prisma 7** (a surrogate `id` is fine):

```prisma
model User {
  id     String      @id @default(cuid())
  skills UserSkill[]
}

model Skill {
  id    String      @id @default(cuid())
  users UserSkill[]
}

model UserSkill {
  id        String   @id @default(cuid())
  userId    String
  skillId   String
  isPrimary Boolean  @default(false)  // extra column: why it's explicit
  createdAt DateTime @default(now()) @db.Timestamptz(6)

  user  User  @relation(fields: [userId], references: [id], onDelete: Cascade)
  skill Skill @relation(fields: [skillId], references: [id], onDelete: Cascade)

  @@unique([userId, skillId])  // no duplicates; also the userId FK index
  @@index([skillId])           // FK index for skillId
}
```

**Prisma 8.** For `Post.tags Tag[]` and `Tag.posts Post[]` to navigate through the join model, its `@@id` must be **exactly the two FK fields**. Extra non-key columns are allowed. A join model with its own surrogate `id` is treated as two ordinary one-to-many relations instead.

```prisma
// use prisma-8

model Post {
  id   Uuid  @id @onCreate(uuid(7))
  tags Tag[]
}

model Tag {
  id    Uuid   @id @onCreate(uuid(7))
  posts Post[]
}

model PostTag {
  postId  Uuid
  tagId   Uuid
  addedAt DateTime @default(now())

  post Post @relation(fields: [postId], references: [id], onDelete: Cascade)
  tag  Tag  @relation(fields: [tagId], references: [id], onDelete: Cascade)

  @@id([postId, tagId])
}
```

In Prisma 8 a nested `deleteAll()` on a many-to-many relation deletes the related rows, so it works only when the join table's FK to that side has `onDelete: Cascade`.

## Named Relations

You need named relations when two models have more than one relation between them:

```prisma
model User {
  id           Int    @id
  writtenPosts Post[] @relation("WrittenPosts")
  editedPosts  Post[] @relation("EditedPosts")
}

model Post {
  id       Int   @id
  authorId Int
  author   User  @relation("WrittenPosts", fields: [authorId], references: [id], onDelete: Cascade)
  editorId Int?
  editor   User? @relation("EditedPosts", fields: [editorId], references: [id], onDelete: SetNull)
}
```

## `relationMode`

Prisma 7's `relationMode = "prisma"`, which emulates foreign keys, means **no database foreign keys exist**. Prisma 7 then needs an `@@index` on every relation field, because nothing else creates one. **Prisma 8 has no `relationMode`**: it always uses database foreign keys.

## Relation Checklist

- [ ] Every FK is indexed. Prisma 7: an `@@index`/`@@unique`/`@@id` whose first column is the FK. Prisma 8: automatic; flag `index: false`.
- [ ] Every relation has an explicit `onDelete` (defaults differ between versions; see [referential-actions.md](referential-actions.md#default-behaviours)).
- [ ] `SetNull` only on optional (nullable) foreign keys.
- [ ] Self-relations: any action is fine on PostgreSQL. `NoAction` is required only on SQL Server and MongoDB.
- [ ] Many-to-many: explicit when it has extra columns, and always in Prisma 8. In Prisma 8, `@@id` must be exactly the two FKs for list navigation.
- [ ] Named relations when two models have several relations between them.
- [ ] `@@unique` or `@@id` on the join model's FK pair.
- [ ] Prisma 8: the FK and the relation field agree on optionality.

## Context7 Query

```
Library: /prisma/web
Query (Prisma 7): Prisma ORM 7 relations self-relations many-to-many explicit implicit
Query (Prisma 8): Prisma ORM 8 contract relations many-to-many join model @@id
```
