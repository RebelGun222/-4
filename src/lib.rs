mod dungeon;
mod weapon;
mod game;
use game::Game;
use godot::classes::RefCounted;
use godot::prelude::*;

#[derive(GodotClass)]
#[class(init, base=RefCounted)]
struct WatchCore {
    game: Game,
    base: Base<RefCounted>,
}

#[godot_api]
impl WatchCore {
    #[func]
    fn step(&mut self, dt: f64, movement: Vector2, aim: Vector2, fire: bool) {
        self.game.step(dt.clamp(0.0, 0.05) as f32, movement.x, movement.y, aim.x, aim.y, fire);
    }
    #[func]
    fn command(&mut self, action: GString) {
        self.game.command(&action.to_string());
    }
    #[func]
    fn snapshot(&self) -> GString {
        GString::from(serde_json::to_string(&self.game).unwrap_or_default().as_str())
    }
    #[func]
    fn restore(&mut self, bank: i32, rank: i32) {
        self.game.bank = bank.clamp(0, 999999);
        self.game.rank = rank.clamp(0, 20);
    }
}
struct WatchExtension;
#[gdextension]
unsafe impl ExtensionLibrary for WatchExtension {}
