// Pure CPU reference port. No external crates, native graphics or game data.
use std::hint::black_box;
use std::time::Instant;

fn bind_state(state: &mut u32, id: u32) { *state = id; }

fn draw(run: u32) -> (u32, u32) {
    let mut state = u32::MAX;
    let mut cached = None;
    let mut count = 0;
    let mut value = 0u32;
    for i in 0u32..1_048_576 {
        if i % 65_537 == 0 {
            state = u32::MAX;
            cached = None;
        }
        let id = (i/run)%29;
        if cached != Some(id) {
            black_box(bind_state as fn(&mut u32, u32))(&mut state, id);
            cached = Some(id);
            count += 1;
        }
        value = (value ^ (state + i)).wrapping_mul(16_777_619);
    }
    (value, count)
}

fn measure(run: u32) -> ((u32, u32), f64) {
    let reference = draw(run);
    let mut ns = [0; 9];
    for sample in &mut ns {
        let start = Instant::now();
        let result = black_box(draw(black_box(run)));
        *sample = start.elapsed().as_nanos();
        assert_eq!(result, reference);
    }
    ns.sort_unstable();
    (reference, ns[4] as f64 / 1e6)
}

fn main() {
    let ((a, n), first) = measure(16);
    let ((b, m), second) = measure(1);
    println!("{:08x} {} {:08x} {}", a, n, b, m);
    println!("Medianas em Rust com cache de estado · repetido {:.3} ms · sempre diferente {:.3} ms.", first, second);
}
