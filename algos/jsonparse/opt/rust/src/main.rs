// jsonparse, optimized table (see algos/OPT.md): the single-thread algorithm (single/README.md),
// with the ten parses and walks (independent rounds) run by BENCH_CPU std::threads (thread::scope)
// taking rounds from an atomic counter; the totals of the last round are printed; Rust version:
// serde_json::Value trees. Builds the document of n records (single/README.md), writes it once,
// then parses the text 10 times into a tree and walks each tree; prints the size of the text and
// the totals of the last walk.
use serde_json::{Map, Value};
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::Mutex;
use std::thread;

struct Gen {
    state: u64,
}

impl Gen {
    fn next(&mut self) -> u64 {
        self.state = self.state.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
        self.state >> 33
    }

    fn record(&mut self, i: u64) -> Value {
        let mut r = Map::new();
        r.insert("active".into(), Value::Bool(self.next() % 2 == 0));
        r.insert("big".into(), Value::from((self.next() % 1000000007) as i64 * 1000));
        r.insert("id".into(), Value::from(i as i64));
        r.insert("name".into(), Value::String(format!("user-{}", self.next() % 1000000)));
        let mut depth = Map::new();
        depth.insert("value".into(), Value::from((i % 1000) as i64));
        let mut nested = Map::new();
        nested.insert("depth".into(), Value::Object(depth));
        r.insert("nested".into(), Value::Object(nested));
        let note = if i % 16 == 0 { "line\n\"quoted\"\\end".to_string() } else { format!("note {}", i) };
        r.insert("note".into(), Value::String(note));
        let mut scores = Vec::with_capacity(4);
        for _ in 0..4 {
            scores.push(Value::from((2 * (self.next() % 200000) + 1) as f64 / 4.0));
        }
        r.insert("scores".into(), Value::Array(scores));
        let count = self.next() % 4;
        let mut tags = Vec::with_capacity(count as usize);
        for _ in 0..count {
            tags.push(Value::String(format!("t{}", self.next() % 50)));
        }
        r.insert("tags".into(), Value::Array(tags));
        Value::Object(r)
    }
}

fn build(n: u64) -> Value {
    let mut g = Gen { state: 42 };
    let mut records = Vec::with_capacity(n as usize);
    for i in 0..n {
        records.push(g.record(i));
    }
    let mut root = Map::new();
    root.insert("count".into(), Value::from(n as i64));
    root.insert("records".into(), Value::Array(records));
    Value::Object(root)
}

#[derive(Default, Clone, Copy)]
struct Walk {
    objects: u64,
    arrays: u64,
    strings: u64,
    string_bytes: u64,
    trues: u64,
    integers: i64,
    quarters: i64,
}

impl Walk {
    fn visit(&mut self, v: &Value) {
        match v {
            Value::Object(o) => {
                self.objects += 1;
                for (k, e) in o {
                    self.string_bytes += k.len() as u64;
                    self.visit(e);
                }
            }
            Value::Array(a) => {
                self.arrays += 1;
                for e in a {
                    self.visit(e);
                }
            }
            Value::String(s) => {
                self.strings += 1;
                self.string_bytes += s.len() as u64;
            }
            Value::Number(x) => {
                if let Some(i) = x.as_i64() {
                    self.integers = self.integers.wrapping_add(i);
                } else {
                    self.quarters += (x.as_f64().unwrap() * 4.0) as i64;
                }
            }
            Value::Bool(b) => {
                if *b {
                    self.trues += 1;
                }
            }
            Value::Null => {}
        }
    }
}

fn threads() -> usize {
    std::env::var("BENCH_CPU").ok().and_then(|s| s.parse().ok()).filter(|&t| t > 0)
        .unwrap_or_else(|| thread::available_parallelism().map(|p| p.get()).unwrap_or(1))
}

fn main() {
    let n: u64 = std::env::args().nth(1).map(|a| a.parse().unwrap()).unwrap_or(1000);
    let text = serde_json::to_vec(&build(n)).unwrap();
    let next = AtomicUsize::new(0);
    let last = Mutex::new(Walk::default());
    thread::scope(|scope| {
        for _ in 0..threads() {
            scope.spawn(|| loop {
                let round = next.fetch_add(1, Ordering::Relaxed);
                if round >= 10 {
                    break;
                }
                let tree: Value = serde_json::from_slice(&text).unwrap();
                let mut w = Walk::default();
                w.visit(&tree);
                if round == 9 {
                    *last.lock().unwrap() = w;
                }
            });
        }
    });
    let last = last.into_inner().unwrap();
    println!(
        "bytes={} objects={} arrays={} strings={} stringBytes={} trues={} integers={} quarters={}",
        text.len(), last.objects, last.arrays, last.strings, last.string_bytes, last.trues, last.integers, last.quarters
    );
}
