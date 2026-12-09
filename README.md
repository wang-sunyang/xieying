# Xieying (撷英)

> An engine that extracts web page essence for AI Agents — turning messy HTML into clean, structured JSON.

[![Zig](https://img.shields.io/badge/Zig-0.14.1-orange.svg)](https://ziglang.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Status: M1](https://img.shields.io/badge/Status-M1%20MVP-yellow.svg)](#roadmap)

**English** | [中文](README.zh-CN.md)

A lightweight web page parser written in Zig. It does one thing well: **distilling noisy web pages into structured data that Agents can consume directly** — no rendering, no bloat.

## Why "Xieying"?

撷英 (xié yīng) means "to pick the essence" in Chinese. Traditional browsers dump the entire page — navigation, ads, scripts and all — into an AI's context. That's noisy and expensive in tokens. Xieying keeps only what matters: **title, main text, and links**.

## Current Status: M1 (Minimum Reproducible Version)

| Feature | Status |
|---------|--------|
| Extract `<title>` | ✅ |
| Extract visible text (skipping `script`/`style`) | ✅ |
| Extract `<a href>` links | ✅ |
| HTML entity decoding (`&amp;`, `&lt;`, ...) | ✅ |
| JSON output | ✅ |
| Unit tests | ✅ |
| Network fetching (M2) | 🚧 Planned |
| MCP protocol / semantic structuring (M3) | 🚧 Planned |

## Quick Start

### Requirements

- Zig 0.14.1 ([installation](https://ziglang.org/download/))

### Build & Run

```bash
# Build
zig build

# Parse a sample HTML file
./zig-out/bin/xieying parse examples/sample.html

# Or in one step
zig build run -- parse examples/sample.html

# Show help
./zig-out/bin/xieying --help

# Run unit tests
zig build test
```

### Example Output

```json
{
  "title": "Xieying Sample & Test",
  "text": "Welcome to Xieying This is body text for demonstrating essence extraction. ...",
  "links": [
    {"text": "Example Site", "href": "https://example.com"},
    {"text": "About Us", "href": "/about"}
  ],
  "stats": {"title_len": 24, "link_count": 2, "text_len": 156}
}
```

## Project Structure

```
xieying/
├── build.zig              # Build config (with run / test steps)
├── src/
│   ├── main.zig           # CLI entry (parse / help / version)
│   ├── parser.zig         # HTML parser core (hand-written tokenizer)
│   └── model.zig          # Data structures + JSON serialization
├── examples/
│   └── sample.html        # Sample web page
├── tests/
│   └── sample_simple.html # Test fixture
└── README.md
```

## Design Principles

1. **Minimum Reproducible**: every stage delivers something that builds and runs — no "wrote a pile of code with no idea if it works".
2. **Good-enough First**: not chasing full HTML5 compliance; get the common 80% right first.
3. **Differentiation from day one**: today's foundation (parse + structure) is the base for semantic structuring ahead (page-type detection, main-content extraction, noise filtering).

## Roadmap

- [x] **M0** Environment & CLI skeleton
- [x] **M1** HTML parsing → JSON (current)
- [ ] **M2** Network fetching of real web pages via `std.http`
- [ ] **M3** MCP protocol + semantic structuring (one Agent call → structured data)
- [ ] **M4** Benchmarks + open-source release

## License

MIT
