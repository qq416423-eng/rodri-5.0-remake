//! One call per physics step. Godot owns the scene and all gameplay state.
use godot::prelude::*;
use std::collections::HashMap;

struct CrowdExtension;
#[gdextension]
unsafe impl ExtensionLibrary for CrowdExtension {}

type Cell = (i32, i32);
const NEXT: [Cell; 4] = [(1, 0), (1, 1), (0, 1), (-1, 1)];
const END: usize = usize::MAX;
const CELL: f32 = 16.0;
const MIN_DIST: f64 = 12.0;

#[derive(GodotClass)]
#[class(base=RefCounted, init)]
struct RodriCrowd {
    // Hash lookup only. Iterating the map would randomize the solver order.
    heads: HashMap<Cell, usize>,
    order: Vec<Cell>,
    tail: Vec<usize>,
    next: Vec<usize>,
}

#[godot_api]
impl RodriCrowd {
    // Keep the first candidate on ties, like GDScript. -1 means no match.
    #[func]
    fn world_nearest(&self, points: PackedVector2Array, origin: Vector2, limit: f64) -> i64 {
        let mut best = limit;
        let mut idx = -1;
        for (i, p) in points.as_slice().iter().enumerate() {
            let d = (*p - origin).length_squared() as f64;
            if d < best {
                best = d;
                idx = i as i64;
            }
        }
        idx
    }

    // Input order controls tie breaking in the script's diplomacy checks.
    #[func]
    fn world_candidates(&self, points: PackedVector2Array, origin: Vector2, radius_sq: f64) -> PackedInt32Array {
        let mut result = PackedInt32Array::new();
        for (index, point) in points.as_slice().iter().enumerate() {
            if ((*point - origin).length_squared() as f64) <= radius_sq {
                result.push(index as i32);
            }
        }
        result
    }

    // One record per market and product. Return only prices, never mutate save data.
    #[func]
    fn world_prices(&self, rows: PackedInt64Array, low: i64, high: i64, step: i64) -> PackedInt64Array {
        let mut out = PackedInt64Array::new();
        if rows.len() % 6 != 0 || low > high || step < 0 {
            return out;
        }
        for row in rows.as_slice().chunks_exact(6) {
            let [base, target, supply, deferred, cash, current] = *<&[i64; 6]>::try_from(row).unwrap();
            let glut = if supply >= 10 { -550 } else { 0 };
            let goal = (base + ((target - supply) * 420).clamp(-2000, 2200)
                + (deferred * 360).min(1800) + cash + glut).clamp(low, high);
            out.push((current + (goal - current).clamp(-step, step)).clamp(low, high));
        }
        out
    }

    #[func]
    fn separate(
        &mut self,
        mut positions: PackedVector2Array,
        velocities: PackedVector2Array,
    ) -> PackedVector2Array {
        let n = positions.len();
        if n != velocities.len() {
            return PackedVector2Array::new();
        }
        self.heads.clear();
        self.order.clear();
        self.tail.resize(n, 0);
        self.next.clear();
        self.next.resize(n, END);
        for (i, p) in positions.as_slice().iter().enumerate() {
            let key = ((p.x / CELL).floor() as i32, (p.y / CELL).floor() as i32);
            if let Some(&h) = self.heads.get(&key) {
                self.next[self.tail[h]] = i;
                self.tail[h] = i;
            } else {
                self.heads.insert(key, i);
                self.order.push(key);
                self.tail[i] = i;
            }
        }
        if n < 2 {
            return positions;
        }
        let p = positions.as_mut_slice();
        let v = velocities.as_slice();
        for &(x, y) in &self.order {
            let head = self.heads[&(x, y)];
            if self.next[head] != END {
                self.resolve(head, head, p, v);
            }
            for (dx, dy) in NEXT {
                if let Some(&other) = self.heads.get(&(x.wrapping_add(dx), y.wrapping_add(dy))) {
                    self.resolve(head, other, p, v);
                }
            }
        }
        positions
    }
}

impl RodriCrowd {
    fn resolve(&self, head: usize, other: usize, p: &mut [Vector2], v: &[Vector2]) {
        let mut i = head;
        while i != END {
            let mut j = if head == other { self.next[i] } else { other };
            while j != END {
                // In-place, so later pairs see all earlier displacements.
                let d = p[j] - p[i];
                let d2 = d.x * d.x + d.y * d.y;
                if d2 < (MIN_DIST * MIN_DIST) as f32 {
                    // Godot 4.3 standard build: vectors are f32, GDScript scalars f64.
                    let dist = f64::from(d2).sqrt();
                    let normal = if dist > 0.0001 {
                        d / dist as f32
                    } else {
                        Vector2::DOWN
                    };
                    let overlap = MIN_DIST - dist;
                    let a = f64::from(v[i].dot(normal)).max(0.0);
                    let b = f64::from(-v[j].dot(normal)).max(0.0);
                    let (wa, wb, total) = if a + b <= 0.000001 {
                        (0.5, 0.5, 1.0)
                    } else {
                        (a, b, a + b)
                    };
                    p[i] -= normal * (overlap * wa / total) as f32;
                    p[j] += normal * (overlap * wb / total) as f32;
                }
                j = self.next[j];
            }
            i = self.next[i];
        }
    }
}
