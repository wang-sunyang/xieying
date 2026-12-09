//! 撷英 — 数据模型与 JSON 输出
//! 定义解析结果的数据结构，并负责序列化为 JSON。

const std = @import("std");

/// 一个链接
pub const Link = struct {
    text: []const u8,
    href: []const u8,
};

/// 解析结果
/// 所有字符串都由调用方（解析器）用 allocator 分配，生命周期由调用方管理。
pub const Document = struct {
    title: []const u8 = "",
    links: []Link = &.{},
    text: []const u8 = "",

    /// 统计信息
    pub const Stats = struct {
        title_len: usize = 0,
        link_count: usize = 0,
        text_len: usize = 0,
    };

    pub fn stats(self: Document) Stats {
        return .{
            .title_len = self.title.len,
            .link_count = self.links.len,
            .text_len = self.text.len,
        };
    }

    /// 序列化为 JSON 字符串。返回的内存需由调用方 free。
    pub fn toJson(self: Document, allocator: std.mem.Allocator) ![]u8 {
        // 用 ArrayList 逐字段拼接，避免依赖 json.Stringify 对自定义结构的复杂要求。
        var out = std.ArrayList(u8).init(allocator);
        errdefer out.deinit();
        const w = out.writer();

        try w.writeAll("{\n");
        try w.writeAll("  \"title\": ");
        try writeJsonString(w, self.title);
        try w.writeAll(",\n");

        try w.writeAll("  \"text\": ");
        try writeJsonString(w, self.text);
        try w.writeAll(",\n");

        try w.writeAll("  \"links\": [");
        for (self.links, 0..) |link, i| {
            if (i != 0) try w.writeAll(", ");
            try w.writeAll("\n    {\"text\": ");
            try writeJsonString(w, link.text);
            try w.writeAll(", \"href\": ");
            try writeJsonString(w, link.href);
            try w.writeAll("}");
        }
        if (self.links.len > 0) try w.writeAll("\n  ");
        try w.writeAll("],\n");

        const s = self.stats();
        try w.print(
            "  \"stats\": {{\"title_len\": {d}, \"link_count\": {d}, \"text_len\": {d}}}\n",
            .{ s.title_len, s.link_count, s.text_len },
        );
        try w.writeAll("}\n");

        return out.toOwnedSlice();
    }
};

/// 把字符串写成合法的 JSON 字符串（处理转义）。
fn writeJsonString(writer: anytype, s: []const u8) !void {
    try std.json.stringify(s, .{}, writer);
}

test "Document.toJson 基本输出" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();

    var links = [_]Link{.{ .text = "链接", .href = "https://example.com" }};
    const doc = Document{
        .title = "测试标题",
        .text = "正文内容",
        .links = &links,
    };
    const out = try doc.toJson(a);
    try std.testing.expect(std.mem.indexOf(u8, out, "\"title\": \"测试标题\"") != null);
    try std.testing.expect(std.mem.indexOf(u8, out, "\"link_count\": 1") != null);
}
