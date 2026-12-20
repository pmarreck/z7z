//! Only the three compiled-in files can enter this in-memory archive.
const std = @import("std");
const archive = @import("archive");

const files = [_]archive.FileEntry{
    .{ .name = "notes.txt", .data = "Field recording 07. Light wind, clear sky.\n" ** 12 },
    .{ .name = "readings.csv", .data = "hour,temp,humidity\n" ++ "09,18,64\n10,19,61\n11,20,59\n12,21,58\n" ** 64 },
    .{ .name = "station.json", .data = "{\"site\":\"North ridge\",\"altitude\":734,\"active\":true}\n" },
};

var scratch: [16 * 1024 * 1024]u8 = undefined;
var buffer: [16384]u8 = undefined;
var used: usize = 0;
var entries: [files.len]archive.FileEntry = undefined;
var count: usize = 0;

export fn reset() void {
    used = 0;
    count = 0;
}

export fn source(i: usize) usize {
    return if (i < files.len) @intFromPtr(files[i].data.ptr) else 0;
}

export fn lengthOf(i: usize) usize {
    return if (i < files.len) files[i].data.len else 0;
}

export fn address() usize {
    return @intFromPtr(&buffer);
}

export fn create(mask: u32, method: u32) usize {
    reset();
    if (mask == 0 or mask > 7 or method > 1) return 0;
    for (files, 0..) |file, i| {
        if ((mask >> @intCast(i)) & 1 != 0) {
            entries[count] = file;
            count += 1;
        }
    }
    var arena = std.heap.FixedBufferAllocator.init(&scratch);
    const result = archive.createWithOptions(entries[0..count], .{
        .method = if (method == 0) .copy else .lzma2,
        .level = 1,
        .thread_count = 1,
    }, arena.allocator()) catch return 0;
    if (result.len > buffer.len) return 0;
    @memcpy(buffer[0..result.len], result);
    used = result.len;
    return used;
}

export fn inspect() usize {
    if (used == 0) return 0;
    var arena = std.heap.FixedBufferAllocator.init(&scratch);
    const stats = archive.inspect(buffer[0..used], null, arena.allocator()) catch return 0;
    return @intCast(stats.file_count);
}

// A reversible bit error in NextHeaderOffset, protected by StartHeaderCRC.
export fn flip() void {
    if (used > 32) buffer[12] ^= 1;
}

export fn verify() i32 {
    if (used == 0) return 0;
    var arena = std.heap.FixedBufferAllocator.init(&scratch);
    const data = buffer[0..used];
    _ = archive.verify(data, .{ .max_total_unpack_size = 16384 }, arena.allocator()) catch |err|
        return if (err == error.ChecksumError) -1 else -2;
    arena.reset();
    const contents = archive.read(data, arena.allocator()) catch return -2;
    if (contents.file_data.len != count or contents.metadata.files.len != count) return -2;
    for (entries[0..count], contents.metadata.files, contents.file_data) |entry, meta, bytes| {
        if (!std.mem.eql(u8, entry.name, meta.name orelse return -2)) return -2;
        if (!std.mem.eql(u8, entry.data, bytes)) return -2;
    }
    return 1;
}
