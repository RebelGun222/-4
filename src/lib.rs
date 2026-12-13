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
    stall: Option<game::Stall>,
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
    floor_trap: Option<game::FloorTrapSignal>,
    #[serde(skip_serializing_if="Option::is_none")]
    ash_vents: Option<[game::FloorTrapSignal;2]>,
    floor_exit: Option<game::FloorExit>,
}
fn make_snapshot(game: &Game) -> Snapshot<'_> {
    let pickup_target=game.pickup_target();
    Snapshot {
        game,
        darya_position: game.darya_position(),
        stall: game.stall(),
        near_name: game.near_name(),
        current_damage: game.current_damage(),
        pickup_target,
        pickup_damage: pickup_target.and_then(|i| game.pickup_damage(i)),
        smith_offer: game.smith_offer(),
        smith_position: game.smith_position(),
        forge_speaker: game.forge_speaker(),
        detour_room: game.detour_room(),
        cache_slots: game.cache_slots(),
        cache_target: game.cache_target(),
        ember_trial_offer: game.ember_trial_offer(),
        hearth_shelter: game.hearth_shelter(),
        floor_trap: game.floor_trap(),
        ash_vents: game.ash_vents(),
        floor_exit: game.floor_exit(),
    }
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
        GString::from(serde_json::to_string(&make_snapshot(&self.game)).unwrap_or_default().as_str())
    }
    #[func]
    fn load_house(&mut self,purse:i32,stalls:i32) {
        self.game.restore_home(purse,stalls);
    }
    #[func]
    fn restore(&mut self, bank: i32, rank: i32) {
        self.game.bank = bank.clamp(0, 999999);
        self.game.rank = rank.clamp(0, 20);
        self.game.price_home();
    }
}
struct WatchExtension;
#[gdextension]
unsafe impl ExtensionLibrary for WatchExtension {}
