// binarytrees, opt table (SPEC.md §5.4, annex A.2): proposed family 3 pair layout, subject to
// maintainer interpretation. Each node has one Box from the default allocator, without an arena;
// allocate the parent before recursing left then right, and install both children together.
// Check and recursive drop stay left then right. ARM64 results are exploratory, not qualification.
// As in multi, the single's algorithm and trees are used (one Box per node
// from the default allocator, the node before its children, each tree freed node by node by a
// recursive drop as soon as it is checked). The stretch tree and the long-lived tree are made on
// the main thread; the 2^(maxD - d + minD) trees of each depth are split into T contiguous static
// blocks, thread t making it*(t+1)/T - it*t/T of them, on T standard threads (thread::scope)
// created then joined at every depth. T = BENCH_CPU, else the number of logical processors.

use std::thread;

struct Node {
    children: Option<(Box<Node>, Box<Node>)>,
}

fn make(d: i32) -> Box<Node> {
    let mut n = Box::new(Node { children: None });
    if d > 0 {
        let left = make(d - 1);
        let right = make(d - 1);
        n.children = Some((left, right));
    }
    n
}

fn check(n: &Node) -> i64 {
    let Some((left, right)) = &n.children else { return 1 };
    1 + check(left) + check(right)
}

fn threads() -> i64 {
    std::env::var("BENCH_CPU").ok().and_then(|s| s.parse().ok()).filter(|&t| t > 0)
        .unwrap_or_else(|| thread::available_parallelism().map_or(1, |p| p.get() as i64))
}

fn main() {
    let n: i32 = std::env::args().nth(1).map_or(21, |a| a.parse().expect("n: an integer"));
    let nt = threads();
    let min_depth = 4;
    let max_depth = n.max(min_depth + 2);
    let stretch = max_depth + 1;

    let t = make(stretch);
    println!("stretch tree of depth {stretch}\t check: {}", check(&t));
    drop(t);

    let long_lived = make(max_depth);
    for d in (min_depth..=max_depth).step_by(2) {
        let it: i64 = 1 << (max_depth - d + min_depth);
        let c: i64 = thread::scope(|s| {
            let workers: Vec<_> = (0..nt)
                .map(|t| {
                    s.spawn(move || {
                        let mut c = 0;
                        for _ in 0..it * (t + 1) / nt - it * t / nt {
                            let a = make(d);
                            c += check(&a);
                        }
                        c
                    })
                })
                .collect();
            workers.into_iter().map(|w| w.join().unwrap()).sum()
        });
        println!("{it}\t trees of depth {d}\t check: {c}");
    }
    println!("long lived tree of depth {max_depth}\t check: {}", check(&long_lived));
}
