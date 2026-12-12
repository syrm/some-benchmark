// regex-redux, optimized table (see algos/OPT.md): the algorithm of the multi-thread table, whose
// ten tasks (task 0: the five replacements one after the other; tasks 1 to 9: the nine variant
// counts) are taken one by one, task 0 first, by BENCH_CPU std::threads (thread::scope) from an
// atomic counter; reading and cleaning stay on the main thread. (the regex crate of the Rust
// project, bytes API).


use regex::bytes::Regex;
use std::io::{self, Read, Write};
use std::sync::atomic::{AtomicUsize, Ordering};
use std::thread;

const VARIANTS: [&str; 9] = [
    "agggtaaa|tttaccct", "[cgt]gggtaaa|tttaccc[acg]", "a[act]ggtaaa|tttacc[agt]t",
    "ag[act]gtaaa|tttac[agt]ct", "agg[act]taaa|ttta[agt]cct", "aggg[acg]aaa|ttt[cgt]ccct",
    "agggt[cgt]aa|tt[acg]accct", "agggta[cgt]a|t[acg]taccct", "agggtaa[cgt]|[acg]ttaccct",
];
const IUB: [(&str, &str); 5] = [
    ("tHa[Nt]", "<4>"), ("aND|caN|Ha[DS]|WaS", "<3>"), ("a[NSt]|BY", "<2>"),
    ("<[^>]*>", "|"), ("\\|[^|][^|]*\\|", "-"),
];

fn count(pattern: &str, seq: &[u8]) -> usize {
    Regex::new(pattern).unwrap().find_iter(seq).count()
}

fn replace(pattern: &str, replacement: &str, seq: &[u8]) -> Vec<u8> {
    Regex::new(pattern).unwrap().replace_all(seq, replacement.as_bytes()).into_owned()
}

/// Task 0: the five replacements, one after the other; task i (1 to 9): variant i - 1.
fn task(i: usize, seq: &[u8]) -> usize {
    if i == 0 {
        let mut s = seq.to_vec();
        for (pattern, replacement) in IUB {
            s = replace(pattern, replacement, &s);
        }
        s.len()
    } else {
        count(VARIANTS[i - 1], seq)
    }
}

fn threads() -> usize {
    std::env::var("BENCH_CPU").ok().and_then(|s| s.parse().ok()).filter(|&t| t > 0)
        .unwrap_or_else(|| thread::available_parallelism().map(|p| p.get()).unwrap_or(1))
}

fn main() -> io::Result<()> {
    let mut input = Vec::new();
    io::stdin().lock().read_to_end(&mut input)?;
    let seq = replace(">.*\n|\n", "", &input);
    let nt = threads();
    let by_task: Vec<AtomicUsize> = (0..10).map(|_| AtomicUsize::new(0)).collect();
    let next = AtomicUsize::new(0);
    thread::scope(|scope| {
        for _ in 0..nt {
            scope.spawn(|| loop {
                let i = next.fetch_add(1, Ordering::Relaxed);
                if i >= 10 {
                    break;
                }
                by_task[i].store(task(i, &seq), Ordering::Relaxed);
            });
        }
    });
    // Same order as the single program: variants 1 to 9, then the replacements.
    let results: Vec<usize> = (1..10).chain(0..1).map(|i| by_task[i].load(Ordering::Relaxed)).collect();
    let stdout = io::stdout();
    let mut out = stdout.lock();
    for (i, variant) in VARIANTS.iter().enumerate() {
        writeln!(out, "{} {}", variant, results[i])?;
    }
    writeln!(out, "\n{}\n{}\n{}", input.len(), seq.len(), results[9])?;
    out.flush()
}
