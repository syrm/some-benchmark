// jsonserialize, optimized table (see algos/OPT.md): the single-thread algorithm
// (single/README.md), with the ten builds and writes (independent rounds) run by BENCH_CPU
// std::threads (thread::scope) taking rounds from an atomic counter; the text of the last round is
// checked; Rust version: serde_json::Value trees. 10 times, builds the document of n records
// (single/README.md) and writes it in compact form; prints the size and the CRC-32 (IEEE) of the
// last text.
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
        let mut r = Map::with_capacity(8);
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

fn threads() -> usize {
    std::env::var("BENCH_CPU").ok().and_then(|s| s.parse().ok()).filter(|&t| t > 0)
        .unwrap_or_else(|| thread::available_parallelism().map(|p| p.get()).unwrap_or(1))
}

fn main() {
    let n: u64 = std::env::args().nth(1).map(|a| a.parse().unwrap()).unwrap_or(1000);
    let next = AtomicUsize::new(0);
    let last = Mutex::new(Vec::new());
    thread::scope(|scope| {
        for _ in 0..threads() {
            scope.spawn(|| loop {
                let round = next.fetch_add(1, Ordering::Relaxed);
                if round >= 10 {
                    break;
                }
                let document = build(n);
                let text = serde_json::to_vec(&document).unwrap();
                if round == 9 {
                    *last.lock().unwrap() = text;
                }
            });
        }
    });
    let text = last.into_inner().unwrap();
    let mut table = [0u32; 256];
    for k in 0..256u32 {
        let mut c = k;
        for _ in 0..8 {
            c = if c & 1 != 0 { 0xEDB88320 ^ (c >> 1) } else { c >> 1 };
        }
        table[k as usize] = c;
    }
    let mut crc = 0xFFFFFFFFu32;
    for b in &text {
        crc = table[((crc ^ *b as u32) & 0xFF) as usize] ^ (crc >> 8);
    }
    println!("bytes={} crc32={}", text.len(), crc ^ 0xFFFFFFFF);
}
