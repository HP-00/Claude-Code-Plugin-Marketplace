# Prisma Schema Reviewer

Interactive Prisma schema review with expert guidance on native types, indexes, relations, and referential actions for PostgreSQL.

Works with Prisma ORM 6 and 7 (`schema.prisma`) and Prisma ORM 8 (`contract.prisma`). The reviewer first works out which version a project uses, then gives every recommendation in that version's syntax.

> Prisma ORM 8 is a release candidate (December 2026), so its syntax can still change. The reviewer checks it against the current Prisma docs through Context7 and never suggests moving to Prisma 8 unless you ask.

## Features

- **Version-aware**: Detects Prisma ORM 6/7 or Prisma ORM 8 and answers in that version's syntax
- **Interactive Review Process**: Asks clarifying questions before making recommendations
- **Context7 Integration**: Fetches latest Prisma documentation for accurate advice
- **Comprehensive Validation**: Checks native types, indexes, relations, constraints, and naming
- **Structured Output**: Presents findings as Critical/Warning/Suggestion with code examples

## Requirements: Context7 MCP Server

This plugin uses **Context7** to fetch up-to-date Prisma documentation. Context7 works without an API key (with rate limits), or you can get a free API key for higher limits.

### Option 1: Quick Setup (No API Key)

Works immediately with lower rate limits:

```bash
claude mcp add context7 -- npx -y @upstash/context7-mcp
```

### Option 2: With Free API Key (Recommended)

1. **Get a free API key** at [context7.com/dashboard](https://context7.com/dashboard)
2. Run one of these commands:

**Local Server (stdio):**
```bash
claude mcp add context7 -- npx -y @upstash/context7-mcp --api-key YOUR_API_KEY
```

**Remote Server (HTTP):**
```bash
claude mcp add --transport http context7 https://mcp.context7.com/mcp --header "CONTEXT7_API_KEY: YOUR_API_KEY"
```

### Option 3: Manual JSON Configuration

Add to your Claude Code settings (`~/.claude/settings.json` or project `.claude/settings.json`):

```json
{
  "mcpServers": {
    "context7": {
      "type": "stdio",
      "command": "npx",
      "args": ["-y", "@upstash/context7-mcp", "--api-key", "YOUR_API_KEY"]
    }
  }
}
```

Or without API key:
```json
{
  "mcpServers": {
    "context7": {
      "type": "stdio",
      "command": "npx",
      "args": ["-y", "@upstash/context7-mcp"]
    }
  }
}
```

### Option 4: Environment Variable

Store your API key securely:
```bash
export CONTEXT7_API_KEY=ctx7sk_your_key_here
claude mcp add context7 -- npx -y @upstash/context7-mcp --api-key $CONTEXT7_API_KEY
```

### Verify Context7 is Working

After setup, run:
```bash
claude mcp list
```

You should see `context7` in the list.

## Plugin Installation

### Option 1: From the marketplace (recommended)
```shell
/plugin marketplace add HP-00/Claude-Code-Plugin-Marketplace
/plugin install prisma-schema-reviewer@hp-00-plugins
```

### Option 2: Clone Repository
```bash
git clone https://github.com/HP-00/Claude-Code-Plugin-Marketplace
cd Claude-Code-Plugin-Marketplace/plugins/prisma-schema-reviewer
```

### Option 3: Copy to Project
```bash
cp -r prisma-schema-reviewer /path/to/your/project/.claude-plugin/
```

### Option 4: Test Locally
```bash
claude --plugin-dir /path/to/prisma-schema-reviewer
```

## Usage

### Command

```
/prisma-schema-reviewer:review-schema [schema-file-path or model-name]
```

Examples:
- `/prisma-schema-reviewer:review-schema` - Review entire schema
- `/prisma-schema-reviewer:review-schema prisma/schema.prisma` - Review specific file
- `/prisma-schema-reviewer:review-schema src/prisma/contract.prisma` - Review a Prisma ORM 8 contract
- `/prisma-schema-reviewer:review-schema User` - Review specific model

### Skill Triggers

The skill activates when you mention:
- "review my schema"
- "check my Prisma schema"
- "database design review"
- "index strategy"
- "Prisma best practices"
- "review my Prisma 8 contract"

## Review Categories

| Category | What It Checks |
|----------|----------------|
| Column Types | Time zones on timestamps, `jsonb` for JSON, money as integer cents or `Decimal` with precision, `varchar(n)` only for real limits (Prisma 7 `@db.*` attributes, Prisma 8 type arguments) |
| Indexes | FK indexes (manual in Prisma 7, automatic in Prisma 8), duplicates of unique constraints, composite column order, GIN for arrays |
| Relations | Explicit `onDelete` (the defaults differ between Prisma 7 and 8), `SetNull` on optional FKs, self-relations, many-to-many |
| Constraints | `@@unique`, nullable fields in constraints, check constraints |
| Enums, Defaults and Naming | Enum storage, generated ids and timestamps, camelCase fields, `*Id` for FKs, `*At` for timestamps |

## Reference Files

The plugin includes detailed reference documentation:

- `references/prisma-8.md` - Detecting the Prisma version, and reviewing Prisma ORM 8 contracts
- `references/native-types.md` - PostgreSQL column types in Prisma 7 and Prisma 8 syntax
- `references/indexes.md` - Index strategy, FK indexes and GIN indexes
- `references/relations.md` - Relation patterns and self-references
- `references/referential-actions.md` - onDelete/onUpdate decision tree and defaults
- `examples/good-patterns.prisma` - Complete e-commerce schema example (Prisma ORM 7)
- `examples/good-patterns-v8.prisma` - The same example as a Prisma ORM 8 contract

## Troubleshooting

### Context7 Rate Limiting

If you see rate limit errors:
1. Get a free API key at [context7.com/dashboard](https://context7.com/dashboard)
2. Update your MCP configuration with the key

### Context7 Not Found

Ensure you have Node.js installed (required for `npx`):
```bash
node --version  # Should be v18+
```

## License

MIT
