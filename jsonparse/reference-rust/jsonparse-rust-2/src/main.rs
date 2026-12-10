// JSON parsing benchmark, Rust version 2: simd-json with the mimalloc allocator. Builds the
// document of n records (examples/jsonparse/src/JsonDocument.tenor) and writes it once, then
// 10 times parses the text into a tape (one flat array of nodes, like yyjson for C) and walks it;
// prints the size of the text and the totals of the last walk. rust-1 is the same program with
// serde_json::Value (one heap allocation per node).
use simd_json::prelude::*;
use simd_json::tape::Node;
use std::borrow::Cow;

#[global_allocator]
static GLOBAL: mimalloc::MiMalloc = mimalloc::MiMalloc;

use simd_json::borrowed::{Object, Value};
use simd_json::StaticNode;

struct Gen {
    state: u64,
}

fn obj(capacity: usize) -> Object<'static> {
    Object::with_capacity_and_hasher(capacity, Default::default())
}

fn int(v: i64) -> Value<'static> {
    Value::Static(StaticNode::I64(v))
}

fn text(s: String) -> Value<'static> {
    Value::String(Cow::Owned(s))
}

impl Gen {
    fn next(&mut self) -> u64 {
        self.state = self.state.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
        self.state >> 33
    }

    /// Members in alphabetical order, as in every version (examples/jsonparse/src/JsonDocument.tenor).
    fn record(&mut self, i: u64) -> Value<'static> {
        let mut r = obj(9);
        r.insert(Cow::Borrowed("active"), Value::Static(StaticNode::Bool(self.next() % 2 == 0)));
        r.insert(Cow::Borrowed("big"), int((self.next() % 1000000007) as i64 * 1000));
        r.insert(Cow::Borrowed("id"), int(i as i64));
        r.insert(Cow::Borrowed("name"), text(format!("user-{}", self.next() % 1000000)));
        let mut depth = obj(1);
        depth.insert(Cow::Borrowed("value"), int((i % 1000) as i64));
        let mut nested = obj(1);
        nested.insert(Cow::Borrowed("depth"), Value::from(depth));
        r.insert(Cow::Borrowed("nested"), Value::from(nested));
        let note = if i % 16 == 0 { Value::String(Cow::Borrowed("line\n\"quoted\"\\end")) } else { text(format!("note {}", i)) };
        r.insert(Cow::Borrowed("note"), note);
        let mut scores = Vec::with_capacity(4);
        for _ in 0..4 {
            scores.push(Value::Static(StaticNode::F64((2 * (self.next() % 200000) + 1) as f64 / 4.0)));
        }
        r.insert(Cow::Borrowed("scores"), Value::Array(Box::new(scores)));
        let count = self.next() % 4;
        let mut tags = Vec::with_capacity(count as usize);
        for _ in 0..count {
            tags.push(text(format!("t{}", self.next() % 50)));
        }
        r.insert(Cow::Borrowed("tags"), Value::Array(Box::new(tags)));
        Value::from(r)
    }
}

/// The document of n records described in examples/jsonparse/src/JsonDocument.tenor.
fn build(n: u64) -> Value<'static> {
    let mut g = Gen { state: 42 };
    let mut records = Vec::with_capacity(n as usize);
    for i in 0..n {
        records.push(g.record(i));
    }
    let mut root = obj(2);
    root.insert(Cow::Borrowed("count"), int(n as i64));
    root.insert(Cow::Borrowed("records"), Value::Array(Box::new(records)));
    Value::from(root)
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
    /// Visits the value at nodes[i]; returns the index of the node after it.
    fn visit(&mut self, nodes: &[Node], mut i: usize) -> usize {
        match nodes[i] {
            Node::Object { len, .. } => {
                self.objects += 1;
                i += 1;
                for _ in 0..len {
                    if let Node::String(key) = nodes[i] {
                        self.string_bytes += key.len() as u64;
                    }
                    i = self.visit(nodes, i + 1);
                }
                i
            }
            Node::Array { len, .. } => {
                self.arrays += 1;
                i += 1;
                for _ in 0..len {
                    i = self.visit(nodes, i);
                }
                i
            }
            Node::String(s) => {
                self.strings += 1;
                self.string_bytes += s.len() as u64;
                i + 1
            }
            Node::Static(StaticNode::I64(v)) => {
                self.integers = self.integers.wrapping_add(v);
                i + 1
            }
            Node::Static(StaticNode::U64(v)) => {
                self.integers = self.integers.wrapping_add(v as i64);
                i + 1
            }
            Node::Static(StaticNode::F64(v)) => {
                self.quarters += (v * 4.0) as i64;
                i + 1
            }
            Node::Static(StaticNode::Bool(b)) => {
                if b {
                    self.trues += 1;
                }
                i + 1
            }
            Node::Static(StaticNode::Null) => i + 1,
        }
    }
}

fn main() {
    let n: u64 = std::env::args().nth(1).map(|a| a.parse().unwrap()).unwrap_or(1000);
    let text = build(n).encode().into_bytes();
    // simd-json parses in place: each round parses a fresh copy of the text.
    let mut copy = Vec::with_capacity(text.len());
    let mut buffers = simd_json::Buffers::new(text.len());
    let mut last = Walk::default();
    for _ in 0..10 {
        copy.clear();
        copy.extend_from_slice(&text);
        let tape = simd_json::to_tape_with_buffers(&mut copy, &mut buffers).unwrap();
        let mut w = Walk::default();
        w.visit(&tape.0, 0);
        last = w;
    }
    println!(
        "bytes={} objects={} arrays={} strings={} stringBytes={} trues={} integers={} quarters={}",
        text.len(), last.objects, last.arrays, last.strings, last.string_bytes, last.trues, last.integers, last.quarters
    );
}
