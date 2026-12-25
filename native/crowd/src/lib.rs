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

mod layer_probe;
