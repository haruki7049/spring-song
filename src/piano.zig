//! # Piano Timbre — Additive Synthesis
//!
//! Characteristic of a piano tone:
//!   - Harmonic amplitudes roll off roughly as 1/n (bright but diminishing)
//!   - Slight inharmonicity: upper partials are stretched slightly sharp
//!   - Fast linear attack (≈ 8 ms) followed by a long exponential decay
//!
//! Produces a C major chord (C4 + E4 + G4) lasting 2 seconds.

const std = @import("std");
const lightmix = @import("lightmix");

const DURATION_S: f64 = 2.0;

// Harmonic partial definition
const Partial = struct {
    /// Frequency multiplier relative to the fundamental (1.0 = fundamental)
    ratio: f64,
    /// Relative amplitude of this partial
    amp: f64,
};

/// Harmonic series for a piano note.
/// Ratios are slightly stretched above 1 to mimic inharmonicity
/// (real piano strings are stiff; upper partials go slightly sharp).
const PIANO_PARTIALS = [_]Partial{
    .{ .ratio = 1.000, .amp = 1.000 },
    .{ .ratio = 2.001, .amp = 0.500 },
    .{ .ratio = 3.003, .amp = 0.260 },
    .{ .ratio = 4.007, .amp = 0.140 },
    .{ .ratio = 5.013, .amp = 0.075 },
    .{ .ratio = 6.021, .amp = 0.040 },
    .{ .ratio = 7.031, .amp = 0.020 },
};

/// Piano amplitude envelope:
///   - Linear attack over ATTACK_S seconds
///   - Exponential decay for the remainder
fn envelope(t: f64) f64 {
    const ATTACK_S: f64 = 0.008;
    if (t < ATTACK_S) return t / ATTACK_S;
    // Tuned so that the signal decays to ~10 % at the end of DURATION_S
    return @exp(-2.5 * (t - ATTACK_S) / (DURATION_S - ATTACK_S));
}

/// Synthesise one piano note at the given fundamental frequency.
pub fn gen(
    freq: f64,
    allocator: std.mem.Allocator,
    length: usize,
    channels: u16,
    sample_rate: u32,
) anyerror!lightmix.Wave(f64) {
    const SAMPLE_RATE_F: f64 = @floatFromInt(sample_rate);
    var buf: []f64 = try allocator.alloc(f64, length);

    for (0..length) |i| {
        const t: f64 = @as(f64, @floatFromInt(i)) / SAMPLE_RATE_F;
        const env: f64 = envelope(t);

        var sample: f64 = 0.0;
        for (PIANO_PARTIALS) |p| {
            sample += p.amp * @sin(2.0 * std.math.pi * freq * p.ratio * t);
        }
        // Normalise partial sum then apply envelope and per-note gain
        buf[i] = sample / 2.035 * env * 0.22;
    }

    return lightmix.Wave(f64){
        .samples = buf,
        .allocator = allocator,
        .sample_rate = sample_rate,
        .channels = channels,
    };
}
