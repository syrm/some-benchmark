// spectral-norm, opt table (SPEC.md §5.4, annex A.13): the single's algorithm (A(i, j) divided for
// each element, one scalar sum per row in the order j = 0 … n-1) and its vectors u, v, tmp, with
// family 1 only: the T = BENCH_CPU std threads are created once (thread::scope) instead of once per
// product. Each keeps the multi's block of contiguous rows [n*t/T, n*(t+1)/T) for the 40 products:
// it computes its rows from the input vector (read lock) into its own buffer, copies them into the
// output vector (write lock), then waits for the other threads at a std Barrier before the next
// product. The dot products and the output are computed on the main thread as in the single, so the
// result does not depend on T.

use std::sync::{Barrier, RwLock};
use std::thread;

fn a(i: usize, j: usize) -> f64 {
    1.0 / ((i + j) * (i + j + 1) / 2 + i + 1) as i64 as f64 // signed: one cvtsi2sd on x86-64-v1, as C int; usize→f64 takes several
}

fn threads() -> usize {
    std::env::var("BENCH_CPU").ok().and_then(|s| s.parse().ok()).filter(|&t| t > 0)
        .unwrap_or_else(|| thread::available_parallelism().map(|p| p.get()).unwrap_or(1))
}

// Rows start.. of A·v (Aᵗ·v if transposed), one per element of out.
fn rows(v: &[f64], out: &mut [f64], start: usize, transposed: bool) {
    for (k, o) in out.iter_mut().enumerate() {
        let i = start + k;
        let mut s = 0.0;
        for (j, x) in v.iter().enumerate() {
            s += if transposed { a(j, i) } else { a(i, j) } * x;
        }
        *o = s;
    }
}

fn main() {
    let n: usize = std::env::args().nth(1).and_then(|s| s.parse().ok()).unwrap_or(5500);
    let nt = threads();
    let u = RwLock::new(vec![1.0; n]);
    let v = RwLock::new(vec![0.0; n]);
    let tmp = RwLock::new(vec![0.0; n]);
    // One round: tmp = A·u, v = Aᵗ·tmp, tmp = A·v, u = Aᵗ·tmp.
    let round = [(&u, &tmp, false), (&tmp, &v, true), (&v, &tmp, false), (&tmp, &u, true)];
    let barrier = Barrier::new(nt);
    thread::scope(|scope| {
        for t in 0..nt {
            let (from, to) = (n * t / nt, n * (t + 1) / nt);
            let (round, barrier) = (&round, &barrier);
            scope.spawn(move || {
                let mut block = vec![0.0; to - from];
                for _ in 0..10 {
                    for &(input, output, transposed) in round {
                        rows(&input.read().unwrap(), &mut block, from, transposed);
                        output.write().unwrap()[from..to].copy_from_slice(&block);
                        barrier.wait();
                    }
                }
            });
        }
    });
    let (u, v) = (u.into_inner().unwrap(), v.into_inner().unwrap());
    let (mut vbv, mut vv) = (0.0, 0.0);
    for i in 0..n {
        vbv += u[i] * v[i];
        vv += v[i] * v[i];
    }
    println!("{:.9}", (vbv / vv).sqrt());
}
