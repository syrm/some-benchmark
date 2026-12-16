// binarytrees, opt table (SPEC.md §5.4): the single's algorithm and trees (one Box per node from the
// default allocator, the node before its children, each tree freed node by node by a recursive drop
// as soon as it is checked), with family 1 only: T standard threads (thread::scope) take tasks one
// by one from an atomic counter. The tasks are the stretch tree, the long-lived tree (made and
// checked, then kept until the end of main), then blocks of about it / 8T trees of every depth,
// deepest first. Unlike the multi, no depth waits for the slowest thread of the one before, and the
// two big trees do not run alone on the main thread. T = BENCH_CPU, else the number of logical
// processors. No arena: Rust's standard library has none (§5.4, family 7).

use std::sync::atomic::{AtomicI64, AtomicUsize, Ordering::Relaxed};
use std::sync::Mutex;
use std::thread;

struct Node {
    left: Option<Box<Node>>,
    right: Option<Box<Node>>,
}

fn make(d: i32) -> Box<Node> {
    let mut n = Box::new(Node { left: None, right: None });
    if d > 0 {
        n.left = Some(make(d - 1));
        n.right = Some(make(d - 1));
    }
    n
}

fn check(n: &Node) -> i64 {
    let Some(left) = &n.left else { return 1 };
    1 + check(left) + check(n.right.as_deref().unwrap())
}

fn threads() -> usize {
    std::env::var("BENCH_CPU").ok().and_then(|s| s.parse().ok()).filter(|&t| t > 0)
        .unwrap_or_else(|| thread::available_parallelism().map_or(1, |p| p.get()))
}

enum Task {
    Stretch,
    LongLived,
    // count trees of depth depths[k]
    Trees { k: usize, count: i64 },
}

fn main() {
    let n: i32 = std::env::args().nth(1).map_or(21, |a| a.parse().expect("n: an integer"));
    let nt = threads();
    let min_depth = 4;
    let max_depth = n.max(min_depth + 2);
    let stretch = max_depth + 1;
    let depths: Vec<i32> = (min_depth..=max_depth).step_by(2).collect();
    let iterations = |d: i32| -> i64 { 1 << (max_depth - d + min_depth) };

    let mut tasks = vec![Task::Stretch, Task::LongLived];
    for (k, &d) in depths.iter().enumerate().rev() {
        let it = iterations(d);
        let block = (it / (8 * nt as i64)).max(1);
        let mut done = 0;
        while done < it {
            tasks.push(Task::Trees { k, count: block.min(it - done) });
            done += block;
        }
    }

    let next = AtomicUsize::new(0);
    let stretch_check = AtomicI64::new(0);
    let long_lived = Mutex::new(None);
    let checks: Vec<AtomicI64> = depths.iter().map(|_| AtomicI64::new(0)).collect();
    thread::scope(|s| {
        for _ in 0..nt {
            s.spawn(|| {
                while let Some(task) = tasks.get(next.fetch_add(1, Relaxed)) {
                    match *task {
                        Task::Stretch => stretch_check.store(check(&make(stretch)), Relaxed),
                        Task::LongLived => {
                            let t = make(max_depth);
                            let c = check(&t);
                            *long_lived.lock().unwrap() = Some((t, c));
                        }
                        Task::Trees { k, count } => {
                            let mut c = 0;
                            for _ in 0..count {
                                let t = make(depths[k]);
                                c += check(&t);
                            }
                            checks[k].fetch_add(c, Relaxed);
                        }
                    }
                }
            });
        }
    });

    println!("stretch tree of depth {stretch}\t check: {}", stretch_check.into_inner());
    for (&d, c) in depths.iter().zip(checks) {
        println!("{}\t trees of depth {d}\t check: {}", iterations(d), c.into_inner());
    }
    let (long_lived, c) = long_lived.into_inner().unwrap().unwrap();
    println!("long lived tree of depth {max_depth}\t check: {c}");
    drop(long_lived);
}
