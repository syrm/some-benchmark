// k-nucleotide, optimized table (see algos/OPT.md): the single-thread algorithm, with the seven
// tables (k = 1, 2, 3, 4, 6, 12, 18) built at the same time, one job each taken by BENCH_CPU
// std::threads (thread::scope) from an atomic counter, longest k first; each job writes its lines
// into a buffer, printed in order at the end. Every k-mer coded on 2 bits per nucleotide in a
// 64-bit key and counted in a std::collections::HashMap (default hasher).

use std::collections::HashMap;
use std::io::{self, Read, Write};
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::Mutex;
use std::thread;

fn code(c: u8) -> u64 {
    match c {
        b'A' => 0,
        b'C' => 1,
        b'G' => 2,
        _ => 3,
    }
}

fn count(seq: &[u8], k: usize, first: usize, last: usize, table: &mut HashMap<u64, u32>) {
    for i in first..last {
        let mut key = 0u64;
        for j in 0..k {
            key = key * 4 + code(seq[i + j]);
        }
        *table.entry(key).or_insert(0) += 1;
    }
}

fn table_of(seq: &[u8], k: usize) -> HashMap<u64, u32> {
    let mut table = HashMap::new();
    if seq.len() >= k {
        count(seq, k, 0, seq.len() - k + 1, &mut table);
    }
    table
}

fn frequencies(out: &mut impl Write, seq: &[u8], k: usize) -> io::Result<()> {
    let table = table_of(seq, k);
    let mut entries: Vec<(u64, u32)> = table.into_iter().collect();
    entries.sort_by(|a, b| b.1.cmp(&a.1).then(a.0.cmp(&b.0)));
    let total = (seq.len() - k + 1) as f64;
    for (key, n) in entries {
        let text: String = (0..k).map(|j| b"ACGT"[((key >> (2 * (k - 1 - j))) & 3) as usize] as char).collect();
        writeln!(out, "{} {:.3}", text, 100.0 * n as f64 / total)?;
    }
    writeln!(out)
}

fn occurrences(out: &mut impl Write, seq: &[u8], motif: &str) -> io::Result<()> {
    let table = table_of(seq, motif.len());
    let key = motif.bytes().fold(0u64, |key, c| key * 4 + code(c));
    writeln!(out, "{}\t{}", table.get(&key).copied().unwrap_or(0), motif)
}

fn threads() -> usize {
    std::env::var("BENCH_CPU").ok().and_then(|s| s.parse().ok()).filter(|&t| t > 0)
        .unwrap_or_else(|| thread::available_parallelism().map(|p| p.get()).unwrap_or(1))
}

fn main() -> io::Result<()> {
    let mut input = Vec::new();
    io::stdin().lock().read_to_end(&mut input)?;
    let mut seq = Vec::with_capacity(input.len());
    let mut inside = false;
    for line in input.split(|&b| b == b'\n') {
        if line.first() == Some(&b'>') {
            if inside {
                break;
            }
            inside = line.starts_with(b">THREE");
        } else if inside {
            seq.extend(line.iter().map(|c| c.to_ascii_uppercase()));
        }
    }
    // Job j: frequencies(1), frequencies(2), then the five motifs; taken longest k first.
    let motifs = ["GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"];
    let texts: Vec<Mutex<Vec<u8>>> = (0..7).map(|_| Mutex::new(Vec::new())).collect();
    let next = AtomicUsize::new(0);
    thread::scope(|scope| {
        for _ in 0..threads() {
            scope.spawn(|| loop {
                let i = next.fetch_add(1, Ordering::Relaxed);
                if i >= 7 {
                    break;
                }
                let j = 6 - i;
                let mut text = texts[j].lock().unwrap();
                if j < 2 {
                    frequencies(&mut *text, &seq, j + 1).unwrap();
                } else {
                    occurrences(&mut *text, &seq, motifs[j - 2]).unwrap();
                }
            });
        }
    });
    let stdout = io::stdout();
    let mut out = stdout.lock();
    for text in texts {
        out.write_all(&text.into_inner().unwrap())?;
    }
    out.flush()
}
