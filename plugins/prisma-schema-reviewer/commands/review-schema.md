---
description: Interactively review a Prisma schema (Prisma ORM 6/7 schema.prisma or Prisma ORM 8 contract.prisma) with expert guidance and best practices validation
allowed-tools:
  - Read
  - Grep
  - Glob
  - AskUserQuestion
  - mcp__plugin_context7_context7__query-docs
  - mcp__plugin_context7_context7__resolve-library-id
  - mcp__context7__query-docs
  - mcp__context7__resolve-library-id
  - WebFetch
  - Edit
argument-hint: "[schema-file-path or model-name]"
---

# Interactive Prisma Schema Review

**Step 1: Load the skill and reference files:**
- Read `${CLAUDE_PLUGIN_ROOT}/skills/schema-reviewer/SKILL.md` for the review process
- Reference files in `${CLAUDE_PLUGIN_ROOT}/skills/schema-reviewer/references/` as needed
- Example patterns in `${CLAUDE_PLUGIN_ROOT}/skills/schema-reviewer/examples/`

**Step 2: Follow the skill's Interactive Review Process:**
- Phase 1.1: Detect the Prisma version (`schema.prisma` for Prisma 6/7, `contract.prisma` starting with `// use prisma-8` for Prisma 8) and tell the user
- Phase 1.2: Ask context gathering questions (REQUIRED)
- Phase 2: Check Prisma docs with Context7 (`/prisma/web`), naming the detected version in the query
- Phase 3: Validate against checklist categories
- Phase 4: Present structured recommendations in the detected version's syntax

**Step 3: Use the progress checklist from SKILL.md**

If no path is given, look for `prisma/schema.prisma`, `src/prisma/contract.prisma`, or the path in `prisma.config.ts`.

## Reference Files Available

| Topic | File |
|-------|------|
| Prisma version detection, Prisma ORM 8 | `references/prisma-8.md` |
| Column Types | `references/native-types.md` |
| Index Strategy | `references/indexes.md` |
| Relations | `references/relations.md` |
| Referential Actions | `references/referential-actions.md` |
| Example Patterns (Prisma 7) | `examples/good-patterns.prisma` |
| Example Patterns (Prisma 8) | `examples/good-patterns-v8.prisma` |

## User's Request

$ARGUMENTS
