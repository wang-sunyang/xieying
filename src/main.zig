//! 撷英 (xieying) — 给 AI Agent 采撷网页精华的引擎
//!
//! 用法：
//!   xieying parse <文件.html>      解析本地 HTML 文件
//!   xieying --help                 显示帮助
//!   xieying --version              显示版本

const std = @import("std");
const parser = @import("parser.zig");

const version = "0.1.0";

fn printHelp() void {
    const out = std.io.getStdOut().writer();
    out.writeAll(
        \\撷英 (xieying) — 采撷网页精华
        \\
        \\用法:
        \\  xieying parse <文件.html>    解析 HTML 并输出 JSON
        \\  xieying --help               显示本帮助
        \\  xieying --version            显示版本号
        \\
        \\示例:
        \\  xieying parse examples/sample.html
        \\
    ) catch {};
}

pub fn main() !void {
    var arena_state = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena_state.deinit();
    const allocator = arena_state.allocator();

    var args = try std.process.argsWithAllocator(allocator);
    defer args.deinit();

    _ = args.next(); // 跳过程序名
    const cmd = args.next() orelse {
        printHelp();
        return;
    };

    if (std.mem.eql(u8, cmd, "--help") or std.mem.eql(u8, cmd, "-h")) {
        printHelp();
        return;
    }
    if (std.mem.eql(u8, cmd, "--version") or std.mem.eql(u8, cmd, "-v")) {
        try std.io.getStdOut().writer().print("xieying {s}\n", .{version});
        return;
    }
    if (std.mem.eql(u8, cmd, "parse")) {
        const path = args.next() orelse {
            try std.io.getStdErr().writer().writeAll("错误: parse 需要一个 HTML 文件路径\n");
            std.process.exit(1);
        };
        const html = std.fs.cwd().readFileAlloc(allocator, path, 16 * 1024 * 1024) catch |err| {
            try std.io.getStdErr().writer().print("错误: 无法读取文件 '{s}': {s}\n", .{ path, @errorName(err) });
            std.process.exit(1);
        };
        const doc = try parser.parse(allocator, html);
        const json = try doc.toJson(allocator);
        try std.io.getStdOut().writer().writeAll(json);
        return;
    }

    try std.io.getStdErr().writer().print("错误: 未知命令 '{s}'\n", .{cmd});
    printHelp();
    std.process.exit(1);
}
