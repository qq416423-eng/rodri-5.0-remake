//! One scan of a battle-owned roster per long-range charge query. Positions and
//! priorities are read live so earlier soldiers can influence later decisions.
use godot::classes::Node2D;
use godot::prelude::*;

#[derive(GodotClass)]
#[class(base=RefCounted, init)]
struct ChargeRoster {
    units: Vec<Gd<Node2D>>,
    status: Option<StringName>,
    intent: Option<StringName>,
}

#[godot_api]
impl ChargeRoster {
    #[func]
    fn rebuild(&mut self, list: VariantArray) -> bool {
        self.units.clear();
        for value in list.iter_shared() {
            let Ok(node) = value.try_to::<Gd<Node2D>>() else {
                self.units.clear();
                return false;
            };
            self.units.push(node);
        }
        self.status = Some("living_status".into());
        self.intent = Some("enemy_attack_intent_count".into());
        true
    }

    // -1 means no active target; -2 requests the original script path.
    #[func]
    fn choose(&self, origin: Vector2, reach_sq: f64, line: Vector2, active: i64) -> i32 {
        let (Some(status), Some(intent)) = (&self.status, &self.intent) else {
            return -2;
        };
        let mut best = -1;
        let mut minimum = f64::INFINITY;
        for (index, unit) in self.units.iter().enumerate() {
            if !unit.is_instance_valid() {
                return -2;
            }
            let d = unit.get_global_position() - origin;
            // Preserve Godot single-precision vector ops and double-precision sqrt.
            let d2 = f64::from(d.x * d.x + d.y * d.y);
            if d2 >= reach_sq && d2 >= minimum * minimum {
                continue;
            }
            let Ok(life) = unit.get(status).try_to::<i64>() else { return -2; };
            if life != active {
                continue;
            }
            if d2 < reach_sq {
                return index as i32;
            }
            let Ok(count) = unit.get(intent).try_to::<i64>() else { return -2; };
            let penalty = (count - 2).max(0) * 250;
            let rear = (-(d.x * line.x + d.y * line.y) as i64).clamp(0, 220);
            let score = (d2.sqrt() as i64 + penalty + rear) as f64;
            if score < minimum {
                minimum = score;
                best = index as i32;
            }
        }
        best
    }
}
