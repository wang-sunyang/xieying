//! 撷英 — HTML 解析核心（最小可复现版）
//! 手搓一个轻量 tokenizer，从 HTML 中提取：
//!   1. <title> 标题
//!   2. 可见文本（跳过 script/style）
//!   3. <a href="..."> 链接
//!
//! 设计原则：不追求完整 HTML5 兼容性，只求"够用、可读、可测"。
//! 后续可根据差异化路线（语义结构化）在此模块上扩展。

const std = @import("std");
const model = @import("model.zig");

pub const ParseError = error{OutOfMemory};

/// HTML 实体解码（最小集）：&amp; &lt; &gt; &quot; &#39; &nbsp;
fn decodeEntities(allocator: std.mem.Allocator, raw: []const u8) ![]const u8 {
    var out = std.ArrayList(u8).init(allocator);
    errdefer out.deinit();
    var i: usize = 0;
    while (i < raw.len) {
        if (raw[i] == '&') {
            if (std.mem.startsWith(u8, raw[i..], "&amp;")) {
                try out.append('&');
                i += 5;
                continue;
            } else if (std.mem.startsWith(u8, raw[i..], "&lt;")) {
                try out.append('<');
                i += 4;
                continue;
            } else if (std.mem.startsWith(u8, raw[i..], "&gt;")) {
                try out.append('>');
                i += 4;
                continue;
            } else if (std.mem.startsWith(u8, raw[i..], "&quot;")) {
                try out.append('"');
                i += 6;
                continue;
            } else if (std.mem.startsWith(u8, raw[i..], "&#39;")) {
                try out.append('\'');
                i += 5;
                continue;
            } else if (std.mem.startsWith(u8, raw[i..], "&nbsp;")) {
                try out.append(' ');
                i += 6;
                continue;
            }
        }
        try out.append(raw[i]);
        i += 1;
    }
    return out.toOwnedSlice();
}

/// 在标签字符串中找到某个属性的值，如 href="xxx"。
/// 返回值的切片（未解码）。找不到返回 null。
fn findAttr(tag: []const u8, name: []const u8) ?[]const u8 {
    var i: usize = 0;
    while (i < tag.len) : (i += 1) {
        // 从属性名开始匹配
        if (i + name.len > tag.len) break;
        if (!std.ascii.eqlIgnoreCase(tag[i .. i + name.len], name)) continue;
        // 属性名前必须是空白或 '<'，避免匹配到 data-href 之类的
        if (i > 0 and tag[i - 1] != ' ' and tag[i - 1] != '\t' and tag[i - 1] != '\n') continue;
        var j = i + name.len;
        // 跳过空白
        while (j < tag.len and (tag[j] == ' ' or tag[j] == '\t' or tag[j] == '\n')) : (j += 1) {}
        if (j >= tag.len or tag[j] != '=') continue;
        j += 1;
        while (j < tag.len and (tag[j] == ' ' or tag[j] == '\t')) : (j += 1) {}
        if (j >= tag.len) continue;
        const quote = tag[j];
        if (quote != '"' and quote != '\'') continue;
        j += 1;
        const start = j;
        while (j < tag.len and tag[j] != quote) : (j += 1) {}
        if (j > tag.len) return null;
        return tag[start..j];
    }
    return null;
}

/// 把文本切片追加到 out，做基本清理（trim + 折叠空白）。
fn appendText(out: *std.ArrayList(u8), allocator: std.mem.Allocator, raw: []const u8) !void {
    const decoded = try decodeEntities(allocator, raw);
    defer allocator.free(decoded);

    const trimmed = std.mem.trim(u8, decoded, " \t\r\n");
    if (trimmed.len == 0) return;

    // 若已有内容，先补一个空格分隔相邻标签的文本（如 </h1> 与 <p> 之间）
    var last_was_space = out.items.len > 0;
    if (out.items.len > 0) try out.append(' ');

    // 折叠连续空白为单个空格
    for (trimmed) |c| {
        const is_space = c == ' ' or c == '\t' or c == '\r' or c == '\n';
        if (is_space) {
            if (!last_was_space) try out.append(' ');
        } else {
            try out.append(c);
        }
        last_was_space = is_space;
    }
}

/// 解析 HTML，返回 Document。
/// 所有返回的字符串均由 allocator 分配，调用方负责释放（建议用 ArenaAllocator）。
pub fn parse(allocator: std.mem.Allocator, html: []const u8) !model.Document {
    var title: []const u8 = "";
    var text_buf = std.ArrayList(u8).init(allocator);
    errdefer text_buf.deinit();
    var links = std.ArrayList(model.Link).init(allocator);
    errdefer links.deinit();

    var i: usize = 0;
    // 标记是否处于不需要提取文本的标签内（script/style/title）
    var skip_depth: usize = 0;
    var in_title = false;

    while (i < html.len) {
        if (html[i] == '<') {
            // 找标签结束 '>'
            const end = std.mem.indexOfScalarPos(u8, html, i + 1, '>') orelse break;
            const tag = html[i + 1 .. end]; // 不含 '<' 和 '>'

            // 注释
            if (std.mem.startsWith(u8, tag, "!--")) {
                i = end + 1;
                continue;
            }

            const is_close = tag.len > 0 and tag[0] == '/';
            const name_start: usize = if (is_close) 1 else 0;
            var name_end = name_start;
            while (name_end < tag.len) : (name_end += 1) {
                const c = tag[name_end];
                if (c == ' ' or c == '\t' or c == '\n' or c == '/' or c == '>') break;
            }
            const name = tag[name_start..name_end];

            if (std.ascii.eqlIgnoreCase(name, "script") or std.ascii.eqlIgnoreCase(name, "style")) {
                if (is_close) {
                    if (skip_depth > 0) skip_depth -= 1;
                } else if (!(tag.len > 0 and tag[tag.len - 1] == '/')) {
                    skip_depth += 1;
                }
            } else if (std.ascii.eqlIgnoreCase(name, "title")) {
                in_title = !is_close;
            } else if (!is_close and std.ascii.eqlIgnoreCase(name, "a")) {
                // 提取链接：href 属性 + 标签后的文本（在下一个 '<' 之前）
                if (findAttr(tag, "href")) |href_raw| {
                    const href = try decodeEntities(allocator, href_raw);
                    // 找 </a> 之间的文本
                    const close = std.mem.indexOfPos(u8, html, end + 1, "</a>") orelse end + 1;
                    const link_text_raw = html[end + 1 .. close];
                    var tmp = std.ArrayList(u8).init(allocator);
                    defer tmp.deinit();
                    try appendText(&tmp, allocator, link_text_raw);
                    const link_text = try allocator.dupe(u8, tmp.items);
                    try links.append(.{ .text = link_text, .href = href });
                    // 跳过链接文本，避免重复计入正文
                    i = if (close < html.len) close + 4 else end + 1;
                    continue;
                }
            }

            i = end + 1;
            continue;
        }

        // 普通文本段
        const next = std.mem.indexOfScalarPos(u8, html, i, '<') orelse html.len;
        const chunk = html[i..next];
        if (skip_depth == 0 and !in_title) {
            try appendText(&text_buf, allocator, chunk);
        } else if (in_title) {
            const decoded = try decodeEntities(allocator, chunk);
            defer allocator.free(decoded);
            const trimmed = std.mem.trim(u8, decoded, " \t\r\n");
            if (trimmed.len > 0 and title.len == 0) {
                title = try allocator.dupe(u8, trimmed);
            }
        }
        i = next;
    }

    return .{
        .title = title,
        .links = try links.toOwnedSlice(),
        .text = try text_buf.toOwnedSlice(),
    };
}

test "parse 提取标题、正文与链接" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();

    const html =
        \\<!DOCTYPE html>
        \\<html><head><title>  测试 &amp; 标题  </title>
        \\<style>.x{color:red}</style></head>
        \\<body><h1>你好</h1><p>这是正文  内容。</p>
        \\<a href="https://example.com">示例链接</a>
        \\<script>alert('x')</script></body></html>
    ;

    const doc = try parse(a, html);
    try std.testing.expectEqualStrings("测试 & 标题", doc.title);
    try std.testing.expectEqualStrings("你好 这是正文 内容。", doc.text);
    try std.testing.expectEqual(@as(usize, 1), doc.links.len);
    try std.testing.expectEqualStrings("示例链接", doc.links[0].text);
    try std.testing.expectEqualStrings("https://example.com", doc.links[0].href);
}
