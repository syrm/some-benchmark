// Benchmarks Game fasta, single thread: a port to Rust of the Tenor program examples/fasta/src, same
// algorithm (not a Benchmarks Game program): 12-lane LCG with the exact 12-step jump-ahead (5 steps
// of the 12 lanes per line of 60), a selection table (one load per nucleotide) and output buffers
// of 4096 lines. The multithreaded version is fasta-rust-jump.

use std::fs::File;
use std::io::Write;
use std::mem::ManuallyDrop;
use std::os::fd::FromRawFd;

const IM: u32 = 139968;
const IA: u32 = 3877;
const IC: u32 = 29573;
// Exact 12-step jump-ahead constants: s_{k+12} = (s_k * A12 + C12) % IM (< 2^32 before the %).
const A12: u32 = 2449;
const C12: u32 = 133476;
// Modular inverse of IA mod IM: 3877 * 80941 = 1 (mod 139968).
const INV_IA: u32 = 80941;
const LINE: usize = 60;
const BUFFER_LINES: usize = 4096;
const REPEAT_TILES: usize = 16;

const ALU: &[u8] = b"GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG\
GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA\
CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT\
ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA\
GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG\
AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC\
AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";

/// Previous LCG state: inverse of s -> (s * IA + IC) % IM.
fn prev_seed(s: u32) -> u32 {
    (((s as u64 + (IM - IC) as u64) * INV_IA as u64) % IM as u64) as u32
}

/// Nucleotide selected for each generator output r: the first symbol whose cumulative
/// probability exceeds r / IM (the last symbol if none does).
fn selection_table(symbols: &[u8], probabilities: &[f64]) -> Vec<u8> {
    let mut table = vec![0u8; IM as usize];
    let mut sum = probabilities[0];
    let mut j = 0;
    for (i, slot) in table.iter_mut().enumerate() {
        let r = i as f64 / IM as f64;
        while j + 1 < symbols.len() && r >= sum {
            j += 1;
            sum += probabilities[j];
        }
        *slot = symbols[j];
    }
    table
}

/// The ALU sequence repeated over count nucleotides, in lines of 60.
fn repeat(out: &mut File, header: &[u8], count: usize) {
    out.write_all(header).unwrap();
    let len = ALU.len();
    // One period of the formatted text: len lines of 60 nucleotides cover len * 60 nucleotides.
    let period_bytes = len * (LINE + 1);
    let mut tiled = Vec::with_capacity(period_bytes * REPEAT_TILES);
    for line in 0..len {
        for c in 0..LINE {
            tiled.push(ALU[(line * LINE + c) % len]);
        }
        tiled.push(b'\n');
    }
    for _ in 1..REPEAT_TILES {
        tiled.extend_from_within(0..period_bytes);
    }
    let periods = count / (len * LINE);
    for _ in 0..periods / REPEAT_TILES {
        out.write_all(&tiled).unwrap();
    }
    out.write_all(&tiled[..periods % REPEAT_TILES * period_bytes]).unwrap();
    let rest = count - periods * len * LINE;
    out.write_all(&tiled[..rest + rest / LINE]).unwrap();
    if rest % LINE != 0 {
        out.write_all(b"\n").unwrap();
    }
}

/// count nucleotides drawn from table after generator state seed, in lines of 60; returns the
/// state after the last one.
fn random(out: &mut File, header: &[u8], seed: u32, count: usize, table: &[u8]) -> u32 {
    out.write_all(header).unwrap();
    let table: &[u8; IM as usize] = table.try_into().unwrap();
    let mut buffer = vec![b'\n'; BUFFER_LINES * (LINE + 1)];
    let mut s = seed;
    let full_lines = count / LINE;
    if full_lines > 0 {
        let mut lanes = [0u32; 12];
        lanes[11] = s;
        for j in (0..11).rev() {
            lanes[j] = prev_seed(lanes[j + 1]);
        }
        let mut done = 0;
        while done < full_lines {
            let batch = (full_lines - done).min(BUFFER_LINES);
            for line in buffer[..batch * (LINE + 1)].chunks_exact_mut(LINE + 1) {
                for group in line[..LINE].chunks_exact_mut(12) {
                    for (lane, out) in lanes.iter_mut().zip(group.iter_mut()) {
                        *lane = (*lane * A12 + C12) % IM;
                        *out = table[*lane as usize];
                    }
                }
            }
            out.write_all(&buffer[..batch * (LINE + 1)]).unwrap();
            done += batch;
        }
        s = lanes[11];
    }
    let rem = count - full_lines * LINE;
    if rem > 0 {
        for slot in &mut buffer[..rem] {
            s = (s * IA + IC) % IM;
            *slot = table[s as usize];
        }
        buffer[rem] = b'\n';
        out.write_all(&buffer[..rem + 1]).unwrap();
    }
    s
}

fn main() {
    let n = std::env::args().nth(1).and_then(|s| s.parse::<usize>().ok()).unwrap_or(1000);
    // SAFETY: descriptor 1 stays open for the whole program and is never closed here.
    let mut out = ManuallyDrop::new(unsafe { File::from_raw_fd(1) });
    repeat(&mut out, b">ONE Homo sapiens alu\n", n * 2);
    let iub = selection_table(b"acgtBDHKMNRSVWY",
        &[0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02]);
    let seed = random(&mut out, b">TWO IUB ambiguity codes\n", 42, n * 3, &iub);
    let homo = selection_table(b"acgt", &[0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008]);
    random(&mut out, b">THREE Homo sapiens frequency\n", seed, n * 5, &homo);
}
