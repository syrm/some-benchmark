// fasta, optimized table (see algos/OPT.md): the single-thread algorithm, one linear congruential
// generator stepped once per nucleotide, with the linear search of the single program in the
// cumulative probabilities done at compile time (const fn) for each of the 139968 values of the
// generator: a lookup table per alphabet, indexed by the generator state. The lines of 60 are
// written one by one through a BufWriter of the standard library (default capacity).

use std::io::{self, BufWriter, Write};

const IM: u32 = 139968;
const IA: u32 = 3877;
const IC: u32 = 29573;
const LINE: usize = 60;

const ALU: &[u8] = b"GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG\
GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA\
CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT\
ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA\
GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG\
AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC\
AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";

/// The nucleotide of every generator state s, chosen as the single program does with
/// r = s / IM: the first symbol whose cumulative probability exceeds r (the last one otherwise);
/// the search resumes where it stopped for s - 1, since r grows with s: the same symbol, in
/// fewer steps.
const fn lookup<const K: usize>(symbols: &[u8; K], probabilities: &[f64; K]) -> [u8; IM as usize] {
    let mut cumulative = [0.0; K];
    let mut sum = 0.0;
    let mut i = 0;
    while i < K {
        sum += probabilities[i];
        cumulative[i] = sum;
        i += 1;
    }
    let mut table = [0u8; IM as usize];
    let mut s = 0;
    let mut j = 0;
    while s < IM as usize {
        let r = s as f64 / IM as f64;
        while j < K - 1 && r >= cumulative[j] {
            j += 1;
        }
        table[s] = symbols[j];
        s += 1;
    }
    table
}

static IUB: [u8; IM as usize] = lookup(b"acgtBDHKMNRSVWY",
    &[0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02]);
static HOMO: [u8; IM as usize] = lookup(b"acgt",
    &[0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008]);

fn repeat(out: &mut impl Write, header: &str, mut count: usize) -> io::Result<()> {
    out.write_all(header.as_bytes())?;
    let mut line = [0u8; LINE + 1];
    let mut pos = 0;
    while count > 0 {
        let n = count.min(LINE);
        for c in &mut line[..n] {
            *c = ALU[pos];
            pos = if pos + 1 == ALU.len() { 0 } else { pos + 1 };
        }
        line[n] = b'\n';
        out.write_all(&line[..n + 1])?;
        count -= n;
    }
    Ok(())
}

fn random(out: &mut impl Write, seed: &mut u32, header: &str, table: &[u8; IM as usize], mut count: usize) -> io::Result<()> {
    out.write_all(header.as_bytes())?;
    let mut line = [0u8; LINE + 1];
    while count > 0 {
        let n = count.min(LINE);
        for c in &mut line[..n] {
            *seed = (*seed * IA + IC) % IM;
            *c = table[*seed as usize];
        }
        line[n] = b'\n';
        out.write_all(&line[..n + 1])?;
        count -= n;
    }
    Ok(())
}

fn main() -> io::Result<()> {
    let n: usize = std::env::args().nth(1).and_then(|s| s.parse().ok()).unwrap_or(1000);
    let stdout = io::stdout();
    let mut out = BufWriter::new(stdout.lock());
    let mut seed = 42;
    repeat(&mut out, ">ONE Homo sapiens alu\n", n * 2)?;
    random(&mut out, &mut seed, ">TWO IUB ambiguity codes\n", &IUB, n * 3)?;
    random(&mut out, &mut seed, ">THREE Homo sapiens frequency\n", &HOMO, n * 5)?;
    out.flush()
}
