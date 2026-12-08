# Referential Actions Reference

`onDelete` and `onUpdate` decide what happens to rows that point at a parent row when the parent is deleted, or its key changes. Write them on the `@relation` of the side that holds the foreign key.

## Action Types

| Action | Behaviour | Use case |
|--------|-----------|----------|
| `Cascade` | Delete or update the related rows too | Child rows that mean nothing without the parent |
| `SetNull` | Set the foreign key to NULL (the FK must be optional) | Optional links, keeping history |
| `Restrict` | Refuse the change while related rows exist | Protecting important data |
| `NoAction` | Like `Restrict`, but the check can be deferred to the end of the transaction if the constraint is deferrable | Same as `Restrict` in most apps |
| `SetDefault` | Set the foreign key to its column default (which must point at an existing row) | Rare: reassign to a default owner or category |

## Decision Tree

```
Is the child row meaningful without the parent?
│
├── NO → Cascade
│        Example: delete a user's UserSkill rows with the user
│
└── YES → Should the child keep existing, without the link?
          │
          ├── YES → SetNull (the FK must be nullable!)
          │         Example: User.referredByUserId → keep the user, clear the referrer
          │
          └── NO → Should deleting the parent be refused?
                   │
                   ├── YES → Restrict
                   │         Example: can't delete a Product that has OrderItems
                   │
                   └── Decide with the user; don't leave it to the default
```

This applies to self-relations too: on PostgreSQL a self-relation can use any action (see below).

## Default Behaviours

**The defaults differ between Prisma 7 and Prisma 8, so always write `onDelete` (and `onUpdate` if it matters) explicitly.**

| When omitted | Prisma 6/7 | Prisma 8 |
|--------------|------------|----------|
| `onDelete`, required FK | `Restrict` | No clause: PostgreSQL `NO ACTION` |
| `onDelete`, optional FK | `SetNull` | No clause: PostgreSQL `NO ACTION` |
| `onUpdate` | `Cascade` | No clause: PostgreSQL `NO ACTION` |

Sources: [Prisma 7 referential actions](https://www.prisma.io/docs/orm/v7/prisma-schema/data-model/relations/referential-actions) ("Referential action defaults"); [Prisma 8 relational data modeling](https://www.prisma.io/docs/orm/data-modeling/relational-databases) ("If you write neither, the foreign key gets neither clause and the database decides what happens").

So a Prisma 7 schema that relies on the implicit `SetNull` or `onUpdate: Cascade` behaves differently once it is ported to Prisma 8 by hand. When reviewing a Prisma 8 contract, ask for an explicit `onUpdate: Cascade` where code changes primary keys.

## Self-Relations and Cycles

On **PostgreSQL**, a self-relation, or a cycle of relations between several models, can use any referential action.

Prisma requires `onDelete: NoAction, onUpdate: NoAction` on one relation in a self-relation or cycle **only on SQL Server and MongoDB** ([Prisma 7 docs: "Special rules for referential actions in SQL Server and MongoDB"](https://www.prisma.io/docs/orm/v7/prisma-schema/data-model/relations/referential-actions)). The error below comes from those databases and is not a PostgreSQL rule:

```
Error parsing attribute "@relation": A self-relation must have `onDelete` and `onUpdate`
referential actions set to `NoAction` in one of the @relation attributes.
```

Prisma 8 has no such rule; it doesn't support SQL Server, and MongoDB is separate.

## Code Examples

### Cascade (delete children with the parent)

```prisma
model Post {
  id       Int  @id
  authorId Int
  author   User @relation(fields: [authorId], references: [id], onDelete: Cascade)
}
// When the User is deleted, all their Posts are deleted too
```

### SetNull (keep the child, clear the reference)

```prisma
model User {
  id               String  @id
  referredByUserId String?  // MUST be nullable for SetNull
  referredBy       User?   @relation("UserReferrals", fields: [referredByUserId], references: [id], onDelete: SetNull)
  referrals        User[]  @relation("UserReferrals")
}
// When the referrer is deleted, this user stays and referredByUserId becomes NULL
```

### Restrict (refuse the delete)

```prisma
model OrderItem {
  id        Int     @id
  productId Int
  product   Product @relation(fields: [productId], references: [id], onDelete: Restrict)
}
// A Product can't be deleted while any OrderItem references it
```

The action belongs on the FK side (`OrderItem.product`), never on the list side (`Product.orderItems`). In Prisma 8, an action on a list back-relation is an error.

## Common Patterns

### Join tables (Cascade on both sides)

```prisma
model UserSkill {
  user  User  @relation(fields: [userId], references: [id], onDelete: Cascade)
  skill Skill @relation(fields: [skillId], references: [id], onDelete: Cascade)
}
// Delete the link row when either the User or the Skill is deleted
```

### Owned data (Cascade from the owner)

```prisma
model UserAnalytics {
  user User @relation(fields: [userId], references: [id], onDelete: Cascade)
}
// No orphaned analytics rows once the User is deleted
```

### History (SetNull or Restrict)

```prisma
model Order {
  userId String?
  user   User? @relation(fields: [userId], references: [id], onDelete: SetNull)
}
// Keep orders for accounting after the customer account is deleted
```

## Anti-Patterns

```prisma
// BAD: SetNull on a required FK
model Post {
  authorId Int  // NOT NULL
  author   User @relation(fields: [authorId], references: [id], onDelete: SetNull)
  // Prisma 7 on PostgreSQL: a validation warning, then the delete fails at runtime (NULL into NOT NULL).
  // Prisma 8: refused when the contract is validated.
}

// BAD: no explicit action
model Post {
  author User @relation(fields: [authorId], references: [id])
  // Prisma 7 defaults to Restrict; Prisma 8 to PostgreSQL's NO ACTION. Say what you mean.
}

// NOT a problem on PostgreSQL: self-relation with SetNull or Cascade
model Employee {
  managerId Int?
  manager   Employee?  @relation("Management", fields: [managerId], references: [id], onDelete: SetNull)
  reports   Employee[] @relation("Management")
}
```

## Context7 Query

```
Library: /prisma/web
Query (Prisma 7): Prisma ORM 7 referential actions onDelete Cascade SetNull Restrict defaults
Query (Prisma 8): Prisma ORM 8 contract onDelete onUpdate referential actions
```
