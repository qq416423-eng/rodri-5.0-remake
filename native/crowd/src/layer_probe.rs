//! Read-only checks for the eight optional Sprite2D inputs to the soldier shader.
//! All calls stay on the scene thread. GDScript owns texture validation and writes.
use godot::classes::Sprite2D;
use godot::prelude::*;

#[derive(PartialEq)]
struct State {
    grid: Vector2i,
    modulate: Color,
    self_modulate: Color,
}

struct Layer {
    sprite: Gd<Sprite2D>,
    state: Option<State>,
}

#[derive(GodotClass)]
#[class(base=RefCounted, init)]
struct RodriLayerProbe {
    slots: [Option<Layer>; 8],
}

#[godot_api]
impl RodriLayerProbe {
    #[func]
    fn watch(&mut self, slot: i32, sprite: Gd<Sprite2D>) {
        if let Some(target) = self.slots.get_mut(slot as usize) {
            *target = Some(Layer { sprite, state: None });
        }
    }

    // Sprite2D emits texture_changed on replacement, including a swap to null.
    // The original renderer reads the current texture at its next scheduled tick.
    #[func]
    fn invalidate(&mut self, slot: i32) {
        if let Some(Some(layer)) = self.slots.get_mut(slot as usize) {
            layer.state = None;
        }
    }

    #[func]
    fn changed(&mut self) -> i32 {
        let mut dirty = 0;
        for (index, slot) in self.slots.iter_mut().enumerate() {
            let Some(layer) = slot else { continue; };
            let sprite = &layer.sprite;
            if !sprite.is_instance_valid() {
                *slot = None;
                dirty |= 1 << index;
                continue;
            }
            let state = State {
                grid: Vector2i::new(sprite.get_hframes(), sprite.get_vframes()),
                modulate: sprite.get_modulate(),
                self_modulate: sprite.get_self_modulate(),
            };
            if layer.state.as_ref() != Some(&state) {
                layer.state = Some(state);
                dirty |= 1 << index;
            }
        }
        dirty
    }
}
