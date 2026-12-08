# HP-00 Claude Code Plugin Marketplace

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Claude Code](https://img.shields.io/badge/Claude%20Code-Plugin%20Marketplace-blueviolet)](https://code.claude.com/docs/en/plugin-marketplaces)

A collection of Claude Code plugins by HP-00.

> **Website**: [huzayfah.here.now/plugins](https://huzayfah.here.now/plugins/) — browsable plugin listing, per-plugin pages, install commands. Regenerated from this repo on every push.

## Overview

This marketplace provides plugins for [Claude Code](https://www.anthropic.com/news/claude-code-plugins), Anthropic's agentic coding tool. Plugins can include slash commands, subagents, agent skills, hooks, and MCP server integrations.

> **Note**: Claude Code plugins are in public beta. Features and best practices may evolve.

## Installation

Add this marketplace to Claude Code:

```shell
/plugin marketplace add HP-00/Claude-Code-Plugin-Marketplace
```

Or using the full URL:

```shell
/plugin marketplace add https://github.com/HP-00/Claude-Code-Plugin-Marketplace.git
```

## Installing Plugins

Once the marketplace is added, install any plugin:

```shell
/plugin install <plugin-name>@hp-00-plugins
```

## Available Plugins

| Plugin | Version | Description | Category |
|--------|---------|-------------|----------|
| [prisma-schema-reviewer](plugins/prisma-schema-reviewer) | 1.1.0 | Interactive Prisma schema review for Prisma ORM 6/7 schemas and Prisma ORM 8 contracts: column types, indexes, relations, and referential actions | Database |
| [dependency-security-gate](plugins/dependency-security-gate) | 1.1.0 | Pre-install security gate: blocks `npm install` / `pip install` / `cargo install` / curl-downloads / `git clone` / HuggingFace pulls and forces a structured 11-item review (delegated to a `dependency-research` subagent) before approving | Security |
| [minimal-mono-design](plugins/minimal-mono-design) | 1.0.0 | Minimal monochrome design system — Geist Mono, light/dark/system theme via CSS custom properties with FOUC-free init, terminal-styled components. Optimized for Astro + Tailwind 4; explicit guidance for Next.js (App Router), plain HTML/CSS, and other CSS frameworks | Design |

## Managing the Marketplace

```shell
# Update marketplace to get latest plugins
/plugin marketplace update hp-00-plugins

# List installed plugins
/plugin list

# Remove marketplace
/plugin marketplace remove hp-00-plugins
```

## Validation

Validate the marketplace structure:

```shell
/plugin validate .
```

CI (`.github/workflows/validate.yml`) runs `claude plugin validate --strict` on the marketplace and on every plugin for each pull request, along with the dependency-gate regression tests.

## Plugin Structure

Each plugin should be in the `plugins/` directory with the following structure:

```
plugins/
└── your-plugin/
    ├── .claude-plugin/
    │   └── plugin.json     # Required: plugin metadata
    ├── commands/           # Optional: slash commands
    ├── agents/             # Optional: subagents
    ├── skills/             # Optional: agent skills
    ├── hooks/              # Optional: event hooks
    └── README.md           # Recommended: plugin documentation
```

### Plugin Manifest (plugin.json)

```json
{
  "name": "your-plugin",
  "version": "1.0.0",
  "description": "What your plugin does",
  "author": {
    "name": "Your Name"
  },
  "license": "MIT",
  "keywords": ["keyword1", "keyword2"]
}
```

### Adding to Marketplace

Add your plugin to `.claude-plugin/marketplace.json`:

```json
{
  "plugins": [
    {
      "name": "your-plugin",
      "source": "./plugins/your-plugin",
      "description": "What your plugin does",
      "category": "productivity",
      "keywords": ["keyword1", "keyword2"]
    }
  ]
}
```

Leave `version` out of the marketplace entry; it belongs in `plugin.json` only (see below). Then add a row for the plugin to the table under [Available Plugins](#available-plugins).

### Versions

A plugin's version is set in **one place: its own `plugin.json`**. Claude Code reads `plugin.json` first, and the [plugin docs](https://code.claude.com/docs/en/plugins/host-marketplace#release-a-new-version) advise against also setting it in the marketplace entry, where it would be silently ignored.

Users only receive a change once the version string changes, so for each release:

1. Bump `version` in `plugins/<name>/.claude-plugin/plugin.json`.
2. Update the plugin's row in the [Available Plugins](#available-plugins) table to match.

CI checks both: `claude plugin validate --strict` fails if `plugin.json` has no `version` or a marketplace entry declares a different one, and a README check fails if the table disagrees with `plugin.json`. The website reads versions from `plugin.json`.

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Marketplace not found | Ensure the repository is public and URL is correct |
| Plugin not loading | Run `/plugin validate .` to check structure |
| Commands not appearing | Verify command files have `.md` extension and valid frontmatter |

## Documentation

- [Claude Code Plugins](https://www.anthropic.com/news/claude-code-plugins)
- [Plugin Marketplaces](https://code.claude.com/docs/en/plugin-marketplaces)
- [Plugins Reference](https://code.claude.com/docs/en/plugins-reference)
- [Creating Plugins](https://code.claude.com/docs/en/plugins)

## Contributing

1. Fork this repository
2. Create your plugin in `plugins/your-plugin/`
3. Add the plugin entry to `.claude-plugin/marketplace.json`
4. Submit a pull request

## License

MIT

---

**Maintainer**: HP-00
**Repository**: [GitHub](https://github.com/HP-00/Claude-Code-Plugin-Marketplace)
