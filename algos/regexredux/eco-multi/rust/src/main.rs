// regexredux, écosystème, eco-multi (SPEC.md, annex A.11), with the regex crate (bytes API,
// default options), each pattern compiled where it is used: the eco-single algorithm, whose ten
// tasks (task 0: the five IUB replacements one after the other; tasks 1 to 9: the nine variant
// counts) are split into T = BENCH_CPU (default: the logical processors) static contiguous blocks,
// tasks 10*t/T to 10*(t+1)/T - 1 on thread t (std::thread::scope, created once then joined).
// Reading and cleaning the input, and the output, stay on the main thread.

use regex::bytes::Regex;
use std::borrow::Cow;
use std::io::{self, Read, Write};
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

/// Task 0: the length after the five IUB replacements; task i (1 to 9): the matches of variant i - 1.
fn task(i: usize, seq: &[u8]) -> usize {
    if i > 0 {
        return count(VARIANTS[i - 1], seq);
    }
    let mut s = Cow::Borrowed(seq);
    for (pattern, replacement) in IUB {
        s = Cow::Owned(replace(pattern, replacement, &s));
    }
    s.len()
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
    let mut results = [0; 10];
    thread::scope(|scope| {
        let seq = &seq[..];
        let mut rest = &mut results[..];
        for t in 0..nt {
            let (first, last) = (10 * t / nt, 10 * (t + 1) / nt);
            let (block, tail) = rest.split_at_mut(last - first);
            rest = tail;
            scope.spawn(move || {
                for (result, i) in block.iter_mut().zip(first..last) {
                    *result = task(i, seq);
                }
            });
        }
    });
    let mut out = io::stdout().lock();
    for (variant, result) in VARIANTS.iter().zip(&results[1..]) {
        writeln!(out, "{} {}", variant, result)?;
    }
    writeln!(out, "\n{}\n{}\n{}", input.len(), seq.len(), results[0])?;
    out.flush()
}
