mod dungeon;
mod weapon;
mod game;
use game::Game;
use serde::Serialize;

#[derive(Serialize)]
struct Snapshot<'a> {
    #[serde(flatten)]
    game: &'a Game,
    darya_position: Option<game::V>,
    near_name: bool,
    current_damage: f32,
    pickup_target: Option<usize>,
    pickup_damage: Option<f32>,
    smith_offer: Option<game::SmithOffer>,
    smith_position: Option<game::V>,
    forge_speaker: Option<&'static str>,
    detour_room: Option<&'static str>,
    cache_slots: Option<[game::V;2]>,
    ember_trial_offer: Option<game::EmberOffer>,
    hearth_shelter: Option<game::HearthShelter>,
    cache_target: Option<&'static str>,
}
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
        let pickup_target = self.game.pickup_target();
        GString::from(serde_json::to_string(&Snapshot { game: &self.game, darya_position: self.game.darya_position(), near_name: self.game.near_name(), current_damage: self.game.current_damage(), pickup_target, pickup_damage: pickup_target.and_then(|i| self.game.pickup_damage(i)), smith_offer: self.game.smith_offer(), smith_position: self.game.smith_position(), forge_speaker: self.game.forge_speaker(), detour_room: self.game.detour_room(), cache_slots: self.game.cache_slots(), cache_target: self.game.cache_target(), ember_trial_offer: self.game.ember_trial_offer(), hearth_shelter: self.game.hearth_shelter() }).unwrap_or_default().as_str())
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
