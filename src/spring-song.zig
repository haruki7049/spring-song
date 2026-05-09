const std = @import("std");

const lightmix = @import("lightmix");

const Scale = @import("./scale.zig");
const Splitter = @import("./splitter.zig");
const Piano = @import("./piano.zig");

pub fn gen(allocator: std.mem.Allocator) anyerror!lightmix.Wave(f64) {
    return try c_major_3_block(
        allocator,
        22050,
        1,
        44100,
    );
}

fn c_major(
    allocator: std.mem.Allocator,
    length: usize,
    channels: u16,
    sample_rate: u32,
) anyerror!lightmix.Wave(f64) {
    const scales: []const Scale = &.{
        .{ .code = .c, .octave = 3 },
        .{ .code = .e, .octave = 3 },
        .{ .code = .g, .octave = 3 },
    };

    var composer = lightmix.Composer(f64).init(allocator, .{ .channels = channels, .sample_rate = sample_rate });
    defer {
        for (composer.info) |waveinfo| {
            waveinfo.wave.deinit();
        }
        composer.deinit();
    }

    for (scales) |scale| {
        const waveinfo: lightmix.Composer(f64).WaveInfo = .{
            .wave = try Piano.gen(scale.gen(), allocator, length, channels, sample_rate),
            .start_point = 0,
        };
        try composer.append(waveinfo);
    }

    return try composer.finalize(.{});
}

fn c_major_3_block(
    allocator: std.mem.Allocator,
    length_per_sound: usize,
    channels: u16,
    sample_rate: u32,
) anyerror!lightmix.Wave(f64) {
    const melodies: []const ?Scale = &.{
        .{ .code = .c, .octave = 3 },
        .{ .code = .e, .octave = 3 },
        .{ .code = .g, .octave = 3 },
        .{ .code = .e, .octave = 3 },
        .{ .code = .c, .octave = 3 },
        null,
        null,
        null,
    };

    const length = length_per_sound * melodies.len;
    var waves: []?lightmix.Wave(f64) = try allocator.alloc(?lightmix.Wave(f64), melodies.len);
    defer for (waves) |wave| {
        if (wave != null) {
            wave.?.deinit();
        }
    };
    for (melodies, 0..) |melody_scale, i| {
        if (melody_scale != null) {
            waves[i] = try Piano.gen(melody_scale.?.gen(), allocator, length_per_sound, channels, sample_rate);
        }
    }

    for (waves) |wave| std.debug.print("{any} = {any}\n", .{ &wave, wave == null });

    const melody: lightmix.Wave(f64) = try Splitter.gen(
        f64,
        allocator,
        length,
        waves,
        sample_rate,
        channels,
    );
    return melody;
}
