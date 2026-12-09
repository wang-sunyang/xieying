# 撷英 (xieying)

> 给 AI Agent 采撷网页精华的引擎 — 从 HTML 中提取干净的结构化数据

用 Zig 编写的轻量网页解析引擎。不渲染画面，只做一件事：**把杂乱的网页提炼成 Agent 能直接用的 JSON**。

## 为什么叫撷英

「撷英」意为采撷精华。传统浏览器把整个网页（含导航、广告、脚本）一股脑丢给 AI，噪声大、Token 贵。撷英只留下标题、正文和链接——Agent 真正需要的东西。

## 当前状态：M1（最小可复现版）

| 能力 | 状态 |
|------|------|
| 提取 `<title>` | ✅ |
| 提取可见正文（跳过 script/style） | ✅ |
| 提取 `<a href>` 链接 | ✅ |
| HTML 实体解码 `&amp; &lt; ...` | ✅ |
| JSON 输出 | ✅ |
| 单元测试 | ✅ |
| 联网抓取 (M2) | 🚧 计划中 |
| MCP 协议 / 语义结构化 (M3) | 🚧 计划中 |

## 快速开始

### 依赖

- Zig 0.14.1（[安装说明](https://ziglang.org/download/)）

### 构建与运行

```bash
# 编译
zig build

# 解析示例 HTML
./zig-out/bin/xieying parse examples/sample.html

# 或一步到位
zig build run -- parse examples/sample.html

# 查看帮助
./zig-out/bin/xieying --help

# 运行单元测试
zig build test
```

### 输出示例

```json
{
  "title": "撷英示例页 & 测试",
  "text": "欢迎使用撷英 这是一段 正文内容，用来演示 网页精华的提取。 第二段文本，包含 <标签> 实体。 关于我们 这段隐藏文本也会出现（最小版暂不过滤 class）",
  "links": [
    {"text": "示例网站", "href": "https://example.com"},
    {"text": "关于我们", "href": "/about"}
  ],
  "stats": {"title_len": 21, "link_count": 2, "text_len": 156}
}
```

## 项目结构

```
xieying/
├── build.zig              # 构建配置
├── src/
│   ├── main.zig           # CLI 入口
│   ├── parser.zig         # HTML 解析核心（手搓 tokenizer）
│   └── model.zig          # 数据结构 + JSON 输出
├── examples/
│   └── sample.html        # 示例网页
├── tests/
│   └── sample_simple.html # 测试用 HTML
└── README.md
```

## 设计原则

1. **最小可复现**：每个阶段都有能跑、能测的最小单元，绝不出现"写了一大堆不知道能不能跑"
2. **够用优先**：不追求 HTML5 全兼容，先把 80% 的常见场景做对
3. **差异化打底**：当前是地基（解析+结构化），后续在此之上叠加语义结构化（页面类型识别、主体提取、噪声过滤）

## 路线图

- [x] **M0** 环境与 CLI 骨架
- [x] **M1** HTML 解析 → JSON（当前）
- [ ] **M2** std.http 联网抓取真实网页
- [ ] **M3** MCP 协议 + 语义结构化（Agent 一次调用拿结构化数据）
- [ ] **M4** benchmark + 开源

## License

MIT
