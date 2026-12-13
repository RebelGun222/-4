use serde::Serialize;
use std::hash::{BuildHasher,Hasher};
use crate::dungeon::{self,Room,Rng,TREASURE,MERCHANT,BOSS};
use crate::weapon::Weapon;
mod rites;
mod market;
pub(crate) use market::Stall;

#[derive(Clone,Copy,Debug,Serialize,Default)]
pub struct V {pub x:f32,pub y:f32}
impl V {
    const fn new(x:f32,y:f32)->Self {Self{x,y}}
    fn sub(self,b:Self)->Self {Self::new(self.x-b.x,self.y-b.y)}
    fn len(self)->f32 {self.x.hypot(self.y)}
    fn unit(self)->Self {let l=self.len().max(0.0001);Self::new(self.x/l,self.y/l)}
    fn add(self,b:Self,k:f32)->Self {Self::new(self.x+b.x*k,self.y+b.y*k)}
    fn dot(self,b:Self)->f32 {self.x*b.x+self.y*b.y}
    fn bound(self)->Self {Self::new(self.x.clamp(54.,906.),self.y.clamp(124.,546.))}
}
// Directions index the move, so the corresponding entry is at the opposite wall.
const ROOM_ARRIVALS:[V;4]=[V::new(480.,485.),V::new(115.,333.),V::new(480.,185.),V::new(845.,333.)];
// The first Salt Cellars fight uses two shooting wings and a clear entry aisle.
const ASH_ENTRY_FOES:[(f32,f32);5]=[(603.,232.),(325.,214.),(617.,311.),(350.,246.),(715.,227.)];
const SALT_ENTRY_FOES:[(f32,f32);4]=[(333.,260.),(232.,236.),(613.,255.),(736.,234.)];

#[derive(Clone, Copy)]
enum SaltRoom {
    Assay,
    Drying,
}
impl SaltRoom {
    fn for_room(floor:u8,id:usize,room:&dungeon::Room)->Option<Self> {
        if floor!=2||id==0||room.kind!=dungeon::COMBAT {return None;}
        Some(if (room.x+room.y).rem_euclid(2)==0 {Self::Assay}else{Self::Drying})
    }
    fn note(self)->&'static str {
        match self {
            Self::Assay=>"Мерная. Стрелки по диагонали. Выбери, с какого края зайти.",
            Self::Drying=>"Сушильня. Оба стрелка справа. Ящики прикроют подступ.",
        }
    }
    fn foe(self,i:usize)->Option<(f32,f32)> {
        match self {
            Self::Assay=>[(290.,210.),(176.,190.),(635.,460.),(755.,487.),(486.,322.)],
            Self::Drying=>[(625.,224.),(769.,220.),(607.,451.),(774.,433.),(500.,322.)],
        }.get(i).copied()
    }
    fn crate_at(self,i:usize,jitter:f32)->V {
        let (x,y)=match self {
            Self::Assay=>[(288.,289.),(650.,408.)],
            Self::Drying=>[(576.,266.),(571.,398.)],
        }[i];
        V::new(x,y+(jitter-0.5)*6.)
    }
}
const CACHE_SLOTS:[V;2]=[V::new(410.,350.),V::new(550.,350.)];
const CACHE_REACH:f32=42.;
const EMBER_POS:V=V::new(733.,224.);
const EMBER_REWARD:i32=8;
const EMBER_BREW_SHARDS:i32=4;
const NAME_HEARTH:V=V::new(480.,400.);
const HEARTH_RADIUS:f32=100.;
const FROST_MARK_DURATION:f32=1.25;
const FROST_SHATTER:f32=1.25;
const HEAVY_FOLLOW_THROUGH:f32=0.55;
const TRAP_CYCLE:f32=2.2;
const TRAP_WARNING:f32=0.9;
const TRAP_ACTIVE:f32=1.3;
const TRAP_RADIUS:f32=30.;
const ASH_VENT_SPACING:f32=TRAP_CYCLE*0.5;

#[derive(Serialize,PartialEq)]
#[serde(rename_all="snake_case")]
enum FloorTrapPhase { Idle, Warning, Active }
#[derive(Serialize)]
pub struct FloorTrapSignal {
    phase:FloorTrapPhase,
    progress:f32,
    radius:f32,
}
impl FloorTrapSignal {
    fn at(time:f32)->Self {
        let t=time%TRAP_CYCLE;
        let (phase,progress)=if t>TRAP_ACTIVE {
            (FloorTrapPhase::Active,(t-TRAP_ACTIVE)/(TRAP_CYCLE-TRAP_ACTIVE))
        } else if t>=TRAP_WARNING {
            (FloorTrapPhase::Warning,(t-TRAP_WARNING)/(TRAP_ACTIVE-TRAP_WARNING))
        } else {
            (FloorTrapPhase::Idle,0.)
        };
        Self{phase,progress,radius:TRAP_RADIUS}
    }
}
const JUNCTION_ARRIVAL_CLEARANCE:f32=105.;
const JUNCTION_SPAWN_SEPARATION:f32=47.;
const JUNCTION_SPAWN_ALTERNATIVES:[V;4]=[V::new(245.,240.),V::new(345.,240.),V::new(615.,240.),V::new(715.,240.)];

#[derive(Clone,Copy,Serialize)]
pub struct ArenaRect {pub x:f32,pub y:f32,pub w:f32,pub h:f32}

impl ArenaRect {
    const fn new(x:f32,y:f32,w:f32,h:f32)->Self {Self{x,y,w,h}}
    fn contains(&self,p:V)->bool {
        p.x>=self.x&&p.y>=self.y&&p.x<self.x+self.w&&p.y<self.y+self.h
    }
    fn subtract(self,safe:Self)->Vec<Self> {
        let ax=self.x.max(safe.x);let ay=self.y.max(safe.y);
        let bx=(self.x+self.w).min(safe.x+safe.w);let by=(self.y+self.h).min(safe.y+safe.h);
        if ax>=bx||ay>=by {return vec![self]}
        [
            Self::new(self.x,self.y,self.w,ay-self.y),
            Self::new(self.x,by,self.w,self.y+self.h-by),
            Self::new(self.x,ay,ax-self.x,by-ay),
            Self::new(bx,ay,self.x+self.w-bx,by-ay),
        ].into_iter().filter(|r|r.w>0.&&r.h>0.).collect()
    }
}

const ARENA_LANES:[ArenaRect;4]=[
    ArenaRect::new(271.,108.,58.,450.),
    ArenaRect::new(631.,108.,58.,450.),
    ArenaRect::new(38.,231.,884.,58.),
    ArenaRect::new(38.,425.,884.,58.),
];

#[derive(Clone,Serialize)]
pub struct ArenaStrike {
    pub vertical:bool,pub forked:bool,pub duration:f32,pub remaining:f32,pub active:bool,pub segments:Vec<ArenaRect>,
}
impl ArenaStrike {
    fn new(vertical:bool, player:V, forked:bool)->Self {
        let center=if vertical {player.x.clamp(84.,876.)} else {player.y.clamp(151.,515.)};
        let radius=if forked {34.} else {43.};
        let band=|at:f32| if vertical {ArenaRect::new(at-radius,108.,radius*2.,450.)}
            else {ArenaRect::new(38.,at-radius,884.,radius*2.)};
        let mut bands=vec![band(center)];
        if forked {
            // Choose a second lane in genuinely dry space, and leave room to
            // cross between the bands. Both lanes lock at warning time.
            let options:&[f32]=if vertical {&[150.,220.,400.,560.,743.,828.]} else {&[176.,355.,519.]};
            if let Some(&second)=options.iter().filter(|c|(*c-center).abs()>=112.)
                .min_by(|a,b|(*a-center).abs().total_cmp(&(*b-center).abs())) {
                bands.push(band(second));
            }
        }
        let segments=ARENA_LANES.into_iter().fold(bands,|pieces,gap| {
            pieces.into_iter().flat_map(|r|r.subtract(gap)).collect()
        });
        let duration=if forked {1.15} else {0.9};
        Self{vertical,forked,duration,remaining:duration,active:false,segments}
    }
}

#[derive(Clone,Serialize)]
pub struct BellRing {
    pub center:V,pub aim:V,pub inner:f32,pub outer:f32,
    pub duration:f32,pub remaining:f32,pub active:bool,
    pub echo_armed:bool,pub echo:bool,
}
impl BellRing {
    fn new(center:V,player:V)->Self {
        let offset=player.sub(center);
        let aim=if offset.len()<0.001 {V::new(0.,1.)} else {offset.unit()};
        Self{center,aim,inner:58.,outer:156.,duration:0.86,remaining:0.86,active:false,echo_armed:false,echo:false}
    }
    fn begin_echo(&mut self) {
        self.echo_armed=false;self.echo=true;
        self.inner=0.;self.outer=86.;
        self.duration=0.76;self.remaining=0.76;self.active=false;
    }
    fn contains(&self,p:V)->bool {
        let d=p.sub(self.center).len();
        d>=self.inner&&d<=self.outer
    }
}

#[derive(Clone,Copy,Serialize,PartialEq)]
#[serde(rename_all="snake_case")]
pub enum ChargePhase { Warning, Rush, Recovery }

#[derive(Clone,Serialize)]
pub struct SluiceCharge {
    pub origin:V,pub end:V,pub aim:V,pub half_width:f32,
    pub phase:ChargePhase,pub duration:f32,pub remaining:f32,
    #[serde(skip)] hit_player:bool,
}
impl SluiceCharge {
    fn new(origin:V,aim:V)->Option<Self> {
        // Stop at the first wall without changing the locked direction.
        let mut length=225_f32;
        for (v,d,lo,hi) in [(origin.x,aim.x,54.,906.),(origin.y,aim.y,124.,546.)] {
            if d>0.001 {length=length.min((hi-v)/d);}
            else if d < -0.001 {length=length.min((lo-v)/d);}
        }
        if length<68. {return None}
        let duration=0.75;
        Some(Self{origin,end:origin.add(aim,length),aim,half_width:27.,phase:ChargePhase::Warning,duration,remaining:duration,hit_player:false})
    }
    fn advance(&mut self,phase:ChargePhase,duration:f32) {
        self.phase=phase;self.duration=duration;self.remaining=duration;
    }
    fn reaches(&self,player:V,old:V,new:V)->bool {
        let from=player.sub(old);
        let along=from.dot(self.aim);
        let travel=new.sub(old).dot(self.aim);
        along>=-0.001&&along<=travel+0.001&&(from.x*self.aim.y-from.y*self.aim.x).abs()<=self.half_width
    }
}

#[derive(Clone,Serialize)]
pub struct Enemy {pub id:u32,pub p:V,pub hp:f32,pub max:f32,pub kind:u8,pub cd:f32,pub slow:f32,pub frost_mark:f32,pub hit:f32, pub windup:Option<Windup>,pub melee:Option<MeleeWindup>,
    pub ring:Option<BellRing>,pub charge:Option<SluiceCharge>,
    #[serde(skip)] bell_rung:bool,
}
#[derive(Clone,Serialize)]
pub struct MeleeWindup {pub remaining:f32,pub duration:f32,pub origin:V,pub aim:V,pub radius:f32,pub half:f32}
#[derive(Clone,Serialize)]
pub struct Windup {pub remaining:f32,pub duration:f32,pub reach:f32,pub directions:Vec<V>}
const HOSTILE_SHOT_SPEED:f32=215.;
const HOSTILE_SHOT_LIFE:f32=3.;
#[derive(Clone,Copy)]
enum BoltFlight { Normal, Heavy, Passed(u32) }
#[derive(Clone,Serialize)]
pub struct Shot {pub clip:&'static str,pub p:V,pub v:V,pub life:f32,pub damage:f32,pub hostile:bool,pub slow:bool,pub knockback:f32,#[serde(skip)] flight:BoltFlight}
#[derive(Clone,Serialize)]
pub struct CrateObj {pub p:V,pub hp:f32}
#[derive(Clone,Serialize)]
pub struct Pickup {
    pub p:V, pub kind:u8, pub amount:i32, pub weapon:Option<Weapon>,
    pub ammo:u8, pub reload:f32,
}
#[derive(Clone,Serialize)]
pub struct Hit {pub id:u32,pub p:V,pub damage:f32,pub killed:bool,pub shatter:bool,pub through:bool,pub counter:bool}
#[derive(Clone,Default)]
struct Memory {enemies:Vec<Enemy>,crates:Vec<CrateObj>,traps:Vec<V>,pickups:Vec<Pickup>}
#[derive(Serialize)]
pub struct SmithOffer {
    pub status: &'static str,
    pub cost: i32,
    pub missing: i32,
    pub before: f32,
    pub after: f32,
    pub interval: f32,
    pub interval_tuned: f32,
    pub heal: f32,
}

#[derive(Clone,Copy,PartialEq)]
enum EmberTrial { Waiting, Fighting, Done }

#[derive(Serialize)]
pub struct EmberOffer {
    pub p:V,pub near:bool,pub status:&'static str,pub reward:i32,
    pub brew_shards:i32,pub brew_available:bool,pub brew_prize:bool,
}

#[derive(Serialize)]
pub struct HearthShelter {pub center:V,pub radius:f32}

#[derive(Clone, Copy, Serialize)]
#[serde(rename_all = "snake_case")]
enum ExitDestination { SaltCellars, Undercroft, Surface }

#[derive(Serialize)]
pub struct FloorExit { p: V, radius: f32, destination: ExitDestination }

#[derive(Clone, Copy, PartialEq, Serialize)]
#[serde(rename_all = "snake_case")]
enum DamageCause {
    Melee, Projectile, SluiceRush, BellRing, BellEcho, FurnaceFissure, FloorTrap, Eclipse, Mixed,
}

#[derive(Clone, Copy, Default, Serialize)]
struct FloorStats {
    seconds: f64,
    lost_hp: f32,
    healed_hp: f32,
}

#[derive(Serialize)]
pub struct Game {
    rites:rites::Rites,
    market:market::Market,
    floor_stats: [FloorStats; 3],
    pub mode:String,pub floor:u8,pub room:usize,pub map:Vec<Room>,pub player:V,pub hp:f32,pub max_hp:f32,
    pub bank:i32,pub loot:i32,pub result_award:i32,pub rank:i32,pub keys:u8,pub weapon:Weapon,pub passive:u8,pub active:u8,
    defeat_cause:Option<DamageCause>,
    pub ammo:u8,pub reload:f32,pub attack:f32,pub invuln:f32,pub enemies:Vec<Enemy>,pub shots:Vec<Shot>,
    pub crates:Vec<CrateObj>,pub traps:Vec<V>,pub pickups:Vec<Pickup>,pub hits:Vec<Hit>,pub cover_hits:Vec<V>,
    pub time:f32,pub message:String,pub next_enemy_id:u32,pub aim:V,pub swing:f32,pub boost:f32,pub dash:f32,
    pub name_fate: &'static str, pub book_open: bool, pub darya_gave_brew: bool,
    pub seed_text:String,pub merchant_cost:i32,
    pub attacking:bool,pub attack_phase:f32,pub attack_aim:V,pub strike_origin:V,pub strike_aim:V,pub release_id:u32,
    pub move_aim:V,
    pub arena_lanes:Vec<ArenaRect>,pub arena_strike:Option<ArenaStrike>,
    #[serde(skip)] arena_turn:u32,
    #[serde(skip)] ash_vent_origin:Option<f32>,
    #[serde(skip)] ember_trial:EmberTrial,
    #[serde(skip)] ember_brew_prize:bool,
    #[serde(skip)] hearth_standoff:bool,
    #[serde(skip)] pending_attack:bool,
    #[serde(skip)] seed:u64,#[serde(skip)] rng:Rng,#[serde(skip)] memories:Vec<Option<Memory>>,
    #[serde(skip)] door_delay:f32,
}
impl Default for Game {
    fn default()->Self {
        Self{market:market::Market::new(),rites:rites::Rites::default(),floor_stats:[FloorStats::default();3],mode:"hub".into(),floor:1,room:0,map:vec![],player:V::new(480.,320.),hp:100.,max_hp:100.,
            bank:0,loot:0,result_award:0,rank:0,keys:0,defeat_cause:None,weapon:Weapon::new(0,0,1),passive:0,active:0,ammo:0,reload:0.,attack:0.,invuln:0.,
            enemies:vec![],shots:vec![],crates:vec![],traps:vec![],pickups:vec![],hits:vec![],cover_hits:vec![],time:0.,
            message:"Под деревней горит окно. Enter — спуститься.".into(),next_enemy_id:0,
            aim:V::new(1.,0.),swing:0.,boost:0.,dash:0.,name_fate:"found",book_open:false,darya_gave_brew:false,seed_text:String::new(),merchant_cost:8,
            attacking:false,attack_phase:0.,attack_aim:V::new(1.,0.),strike_origin:V::default(),strike_aim:V::new(1.,0.),release_id:0,pending_attack:false,move_aim:V::new(1.,0.),
            seed:0,rng:Rng(0),memories:vec![],door_delay:0.,arena_lanes:vec![],arena_strike:None,arena_turn:0,ash_vent_origin:None,ember_trial:EmberTrial::Waiting,ember_brew_prize:false,hearth_standoff:true}
    }
}
impl Game {
    fn random_seed()->u64 {
        let mut h=std::collections::hash_map::RandomState::new().build_hasher();
        h.write_u64(std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap_or_default().as_nanos() as u64);
        h.finish()
    }
    fn start(&mut self,seed:u64) {
        let bank=self.bank;let rank=self.rank;
        let (purse,stalls)=(self.market.purse,self.market.stalls);
        let (kit,night)=(self.rites.kit,self.rites.night);
        *self=Self::default();self.bank=bank;self.rank=rank;self.seed=seed;self.seed_text=format!("{seed:016X}");
        self.mode="run".into();self.max_hp=100.+rank.min(10) as f32*2.;self.hp=self.max_hp;
        self.market.purse=purse;self.market.stalls=stalls;self.price_home();
        self.init_rites(kit,night);
        self.rng=Rng(seed);self.new_floor();
    }
    fn new_floor(&mut self) {
        self.stock_floor();
        self.map=dungeon::generate(self.seed,self.floor);self.memories=vec![None;self.map.len()];
        self.merchant_cost=6+i32::from(self.floor)*2;self.enter(0,V::new(480.,400.));
    }
    fn spawn(&mut self,kind:u8,p:V) {
        let hp=match kind {3=>350.,2=>150.,1=>30.,_=>32.}+f32::from(self.floor-1)*match kind {3=>50.,2=>45.,_=>7.};
        let id=self.next_enemy_id;self.next_enemy_id+=1;
        self.enemies.push(Enemy{id,p,hp,max:hp,kind,cd:0.8,slow:0.,frost_mark:0.,hit:0.,windup:None,melee:None,ring:None,charge:None,bell_rung:false});
    }
    fn drop_item(&mut self,kind:u8,p:V,amount:i32,weapon:Option<Weapon>) {
        self.pickups.push(Pickup{p:p.bound(),kind,amount,weapon,ammo:weapon.map_or(0, |w| w.magazine),reload:0.});
    }
    fn roll_weapon(&mut self)->Weapon {
        let kind=self.rng.index(3) as u8;let variant=self.rng.index(3) as u8;
        let roll=self.rng.index(100);
        let tier=if self.floor==3&&roll<30 {3}else if roll<usize::from(self.floor)*22 {2}else{1};
        Weapon::new(kind,variant,tier)
    }
    fn save_room(&mut self) {
        self.memories[self.room]=Some(Memory{enemies:self.enemies.clone(),crates:self.crates.clone(),traps:self.traps.clone(),pickups:self.pickups.clone()});
    }
    fn clear_junction_arrivals(&mut self) {
        for i in 0..self.enemies.len() {
            let raw=self.enemies[i].p;
            if ROOM_ARRIVALS.iter().all(|&a|raw.sub(a).len()>=JUNCTION_ARRIVAL_CLEARANCE) {continue}
            // The four points are already outside the approaches. With a 100-unit
            // spacing, each of the other three foes can block at most one point.
            if let Some(p)=JUNCTION_SPAWN_ALTERNATIVES.iter().copied()
                .filter(|&p|self.enemies.iter().enumerate().all(|(j,e)|i==j||p.sub(e.p).len()>=JUNCTION_SPAWN_SEPARATION))
                .min_by(|&a,&b|raw.sub(a).len().total_cmp(&raw.sub(b).len())) {
                self.enemies[i].p=p;
            }
        }
    }
    pub fn detour_room(&self) -> Option<&'static str> {
        if self.mode != "run" || self.floor != 1 ||
            !self.map.get(self.room).is_some_and(|room| room.kind == dungeon::COMBAT) {return None}
        match self.room {1=>Some("canopy"),2=>Some("yard"),_=>None}
    }
    fn enter(&mut self,id:usize,position:V) {
        self.rites.reset_room();
        self.room=id;self.player=position.bound();self.shots.clear();self.hits.clear();self.cover_hits.clear();self.cancel_attack();self.door_delay=0.25;
        self.enemies.clear();self.crates.clear();self.traps.clear();self.pickups.clear();
        let kind=self.map[id].kind;self.map[id].visited=true;
        let detour = self.detour_room();
        let salt_entry = self.floor==2&&id==0&&kind==dungeon::COMBAT;
        let salt_room = SaltRoom::for_room(self.floor,id,&self.map[id]);
        let ash_entry = self.floor==3&&id==0&&kind==dungeon::COMBAT;
        let ash_vents = self.floor==3&&id>0&&id%3==2&&kind==dungeon::COMBAT;
        self.ash_vent_origin=ash_vents.then_some(self.time);
        let final_arena=kind==BOSS&&self.floor==3;
        self.arena_lanes=if final_arena {ARENA_LANES.to_vec()}else{vec![]};
        self.arena_strike=None;self.arena_turn=0;
        self.message=match kind {
            TREASURE if self.map[id].cache_used=>"Кладовая. Припас уже взят; оружие можно заменить.",
            TREASURE=>"Кладовая. Здесь оставили два припаса. Возьми один.",
            MERCHANT if self.map[id].upgraded=>"Кузнец уже помог на этом этаже.",
            MERCHANT if self.floor == 1 && self.name_fate == "return" => "Дарья вернулась. Кузнец берёт четыре осколка вместо восьми.",
            MERCHANT=>"Кузнец берёт за работу осколки.",
            BOSS if self.map[id].cleared=>"Этаж зачищен. Подойди к лестнице.",
            BOSS if final_arena=>"Печь на ногах. Светлые соляные дорожки не трескаются.",
            BOSS=>"Страж этажа.",
            _ if self.map[id].cleared=>"Зачищено. Пройди через открытую дверь.",
            _ if ash_vents => "Дымовой зал. Выбросы по очереди. Середина свободна.",
            _ if ash_entry => "Печной лаз. Стрелки слева, ближние справа. У входа есть укрытие.",
            _ if salt_entry => "Развеска. Весовщицы бьют с двух сторон. Ящики прикроют от выстрела.",
            _ if detour==Some("canopy") => "Соляной навес. Стрелки держат правый край.",
            _ if detour==Some("yard") => "Размытый двор. Враги заходят с двух сторон.",
            _=>salt_room.map_or("Зачисти комнату. Двери откроются.",SaltRoom::note),
        }.into();
        if let Some(m)=self.memories[id].take() {
            self.enemies=m.enemies;
            for e in &mut self.enemies {
                e.frost_mark=0.;
                let had_ranged=e.windup.take().is_some();
                let had_melee=e.melee.take().is_some();
                let had_ring=e.ring.take().is_some();
                let had_charge=e.charge.take().is_some();
                if had_ranged||had_melee||had_ring||had_charge {e.cd=e.cd.max(0.25);}
            }
            self.crates=m.crates;self.traps=m.traps;self.pickups=m.pickups;
            return
        }
        // Every room has its own RNG; exploration order does not change initial room contents.
        self.rng=Rng(self.seed^u64::from(self.floor).wrapping_mul(0xA0761D6478BD642F)^(id as u64).wrapping_mul(0xE7037ED1A0B428DB));
        if kind==TREASURE||kind==MERCHANT {
            self.map[id].cleared=true;
            if kind==TREASURE {
                let w=self.roll_weapon();self.drop_item(1,V::new(480.,270.),1,Some(w));
            }
            return
        }
        if kind==BOSS {
            self.spawn(if self.floor==3 {3}else{2},V::new(480.,225.));
        }else {
            for i in 0..(2+self.floor+(id%2) as u8) {
                let rx=self.rng.float();let ry=self.rng.float();
                // Keep the old RNG cadence: crates and subsequent drops remain seeded as before.
                let anchor=match detour {
                    Some("canopy")=>[(301.,255.),(654.,190.),(481.,327.),(729.,252.)].get(usize::from(i)).copied(),
                    Some("yard")=>[(229.,239.),(480.,302.),(721.,239.)].get(usize::from(i)).copied(),
                    _ if ash_entry=>ASH_ENTRY_FOES.get(usize::from(i)).copied(),
                    _ if salt_entry=>SALT_ENTRY_FOES.get(usize::from(i)).copied(),
                    _=>salt_room.and_then(|layout|layout.foe(usize::from(i))),
                };
                let p=anchor.map_or_else(||V::new(190.+rx*580.,175.+ry*105.),|(x,y)|V::new(x+(rx-0.5)*32.,y+(ry-0.5)*16.));
                self.spawn(i%2,p);
            }
            if self.floor==1&&id==dungeon::PIER_JUNCTION {self.clear_junction_arrivals()}
        }
        for i in 0..2 {
            let jitter=self.rng.float();
            let p=if salt_entry {V::new(320.+i as f32*320.,322.+(jitter-0.5)*10.)}
                  else if ash_entry {let (x,y)=[(416.,320.),(676.,385.)][i];V::new(x,y+(jitter-0.5)*8.)}
                  else if let Some(layout)=salt_room {layout.crate_at(i,jitter)}
                  else {V::new(165.+i as f32*630.,200.+jitter*160.)};
            self.crates.push(CrateObj{p,hp:18.});
        }
        if ash_vents {self.traps=vec![V::new(335.,270.),V::new(625.,395.)];}
        else if !final_arena&&!(self.floor==2&&kind==BOSS)&&(id%3==2||kind==BOSS) {self.traps=vec![V::new(330.,330.),V::new(630.,330.)];}
    }
    fn finish(&mut self,win:bool) {
        self.arena_strike=None;
        self.settle(win);
        self.mode=if win {"win"}else{"dead"}.into();
        self.message=if win {"Печь больше не ходит."}else{"Перевозчик пал. Часть осколков утонула."}.into();
    }
    fn move_room(&mut self,dir:usize)->bool {
        if self.door_delay>0.||!self.map[self.room].cleared {return false}
        let target=self.map[self.room].doors[dir];
        if target<0 {return false}
        let target=target as usize;
        if self.map[target].locked {
            if self.keys==0 {self.message="Нужен ключ.".into();return false}
            self.keys-=1;self.map[target].locked=false;
        }
        let arrival=ROOM_ARRIVALS[dir];
        self.save_room();self.enter(target,arrival);true
    }
    fn door_check(&mut self,m:V)->bool {
        if self.door_delay>0. {return false}
        let p=self.player;
        if (p.x-480.).abs()<50. {
            if p.y<=124.&&m.y< -0.1 {return self.move_room(0)}
            if p.y>=546.&&m.y>0.1 {return self.move_room(2)}
        }
        if (p.y-333.).abs()<48. {
            if p.x>=906.&&m.x>0.1 {return self.move_room(1)}
            if p.x<=54.&&m.x< -0.1 {return self.move_room(3)}
        }
        false
    }
    fn trap_signal_at(&self,index:usize)->FloorTrapSignal {
        let t=self.ash_vent_origin.map_or(self.time,|start|
            (self.time-start-index as f32*ASH_VENT_SPACING).max(0.));
        FloorTrapSignal::at(t)
    }
    pub fn floor_trap(&self)->Option<FloorTrapSignal> {
        (!self.traps.is_empty()).then(||self.trap_signal_at(0))
    }
    pub fn ash_vents(&self)->Option<[FloorTrapSignal;2]> {
        (self.ash_vent_origin.is_some()&&self.traps.len()==2)
            .then(||[self.trap_signal_at(0),self.trap_signal_at(1)])
    }
    fn cancel_attack(&mut self) {
        self.attack=0.;self.swing=0.;self.attacking=false;self.pending_attack=false;self.attack_phase=0.;
    }
    fn equip(&mut self,w:Weapon,ammo:u8,reload:f32) {
        self.cancel_attack();
        self.weapon=w; self.ammo=ammo; self.reload=reload; self.attack=0.15;
        self.message=format!("{} • T{} • {:.1} урон",w.name,w.tier,w.damage);
    }
    pub fn darya_position(&self) -> Option<V> {
        (self.mode == "run" && self.floor == 1 && self.name_fate == "return"
            && self.map[self.room].kind == MERCHANT).then(|| V::new(575., 260.))
    }
    fn talk_to_darya(&mut self) {
        let Some(p) = self.darya_position() else {return};
        if self.player.sub(p).len() > 65. {return}
        if self.darya_gave_brew {
            self.message = "Дарья: У переправы я стучала дважды. Отец слышал даже сквозь шум воды.".into();
        } else if self.active == u8::MAX {
            self.message = "Дарья: Фляга полна. Поставлю отвар у огня, заходи за ним.".into();
        } else {
            self.darya_gave_brew = true;
            self.active += 1;
            self.message = "Дарья: Возьми отвар, пока тёплый. Q — выпить в бою.".into();
        }
    }
    pub fn smith_position(&self) -> Option<V> {
        (self.mode=="run" && self.map[self.room].kind==MERCHANT).then(|| V::new(480.,260.))
    }
    pub fn forge_speaker(&self) -> Option<&'static str> {
        if self.floor != 1 || self.book_open {return None}
        let smith_distance = self.smith_position()?.sub(self.player).len();
        let darya_distance = self.darya_position().map_or(f32::INFINITY, |p| p.sub(self.player).len());
        if darya_distance <= 65. && darya_distance < smith_distance {Some("darya")}
        else if smith_distance <= 65. {Some("smith")}
        else {None}
    }
    pub fn ember_trial_offer(&self) -> Option<EmberOffer> {
        if self.floor!=3 || self.cache_slots().is_none() {return None}
        Some(EmberOffer {
            p:EMBER_POS, near:self.player.sub(EMBER_POS).len()<=52.,
            status:match self.ember_trial {EmberTrial::Waiting=>"waiting",EmberTrial::Fighting=>"fighting",EmberTrial::Done=>"done"},
            reward:if self.ember_brew_prize {EMBER_BREW_SHARDS}else{EMBER_REWARD},
            brew_shards:EMBER_BREW_SHARDS,brew_available:self.active<u8::MAX,brew_prize:self.ember_brew_prize,
        })
    }
    fn try_ember_trial(&mut self, brew_prize:bool) -> bool {
        if self.ember_trial!=EmberTrial::Waiting || !self.ember_trial_offer().is_some_and(|offer|offer.near) ||
            !self.map[self.room].cleared || !self.enemies.is_empty() || (brew_prize&&self.active==u8::MAX) {return false}
        self.cancel_attack();
        self.ember_trial=EmberTrial::Fighting;
        self.ember_brew_prize=brew_prize;
        self.map[self.room].cleared=false;
        self.spawn(0,V::new(344.,207.));
        self.spawn(1,V::new(613.,380.));
        self.message="Жаровня зажглась. Двери откроются после победы.".into();
        true
    }
    pub fn cache_slots(&self) -> Option<[V;2]> {
        (self.mode=="run" && self.map.get(self.room).is_some_and(|r|r.kind==TREASURE))
            .then_some(CACHE_SLOTS)
    }
    pub fn cache_target(&self) -> Option<&'static str> {
        let slots=self.cache_slots()?;
        if self.book_open || self.map[self.room].cache_used {return None}
        if self.player.sub(slots[0]).len()<CACHE_REACH {Some("charm")}
        else if self.player.sub(slots[1]).len()<CACHE_REACH {Some("brew")}
        else {None}
    }
    fn take_cache_reward(&mut self, choice:&str) {
        self.message = match choice {
            "charm" if self.passive<12 => {
                self.passive+=1;
                "Оберег взят. Урон выше до конца забега."
            }
            "charm" => {
                self.loot+=1;
                "Оберегов достаточно. Взял один осколок."
            }
            "brew" if self.active<u8::MAX => {
                self.active+=1;
                "Отвар взят. Q — выпить в бою."
            }
            "brew" => {
                self.message="Фляга полна. Можно взять оберег.".into();
                return
            }
            _ => return,
        }.into();
        self.map[self.room].cache_used=true;
    }
    fn talk_at_forge(&mut self) {
        match self.forge_speaker() {
            Some("darya") => self.talk_to_darya(),
            Some("smith") => {
                self.message = match self.name_fate {
                    "burn" => "Кузнец: С утра убрал одну кружку. А рука всё тянется поставить обратно.",
                    "return" => "Кузнец: С порога позвала меня по имени. Я чуть молот не уронил.",
                    _ => "Кузнец: Её лист ещё у огня. Если вернёшься, не решай сгоряча.",
                }.into();
            }
            _ => {}
        }
    }
    fn near_smith(&self)->bool {
        self.smith_position().is_some_and(|feet| self.player.sub(feet).len()<82.)
    }
    pub fn pickup_target(&self)->Option<usize> {
        if self.mode!="run" || self.near_smith() {return None}
        self.pickups.iter().enumerate()
            .filter(|(_,p)| p.weapon.is_some() && p.p.sub(self.player).len()<62.)
            .min_by(|(_,a),(_,b)| a.p.sub(self.player).len().total_cmp(&b.p.sub(self.player).len()))
            .map(|(i,_)| i)
    }
    pub fn smith_offer(&self) -> Option<SmithOffer> {
        if !self.near_smith() {return None}
        let missing=(self.merchant_cost-self.loot).max(0);
        let before=self.current_damage();
        let status=if self.map[self.room].upgraded {"done"} else if self.weapon.tier==3 {"max"} else if missing>0 {"short"} else {"ready"};
        let available=status=="ready" || status=="short";
        Some(SmithOffer{
            status, cost:self.merchant_cost, missing,
            before,
            after:if available {self.damage_at(self.weapon.upgrade(), self.rank)} else {before},
            interval:self.weapon.cooldown,
            interval_tuned:if available {self.weapon.tune().cooldown} else {self.weapon.cooldown},
            heal:if available {(self.max_hp-self.hp).clamp(0.,12.)} else {0.},
        })
    }
    fn heal_player(&mut self,amount:f32) {
        let before=self.hp;
        self.hp=(self.hp+amount).min(self.max_hp);
        if let Some(stats)=self.floor_stats.get_mut(usize::from(self.floor.saturating_sub(1))) {
            stats.healed_hp+=(self.hp-before).max(0.);
        }
    }
    fn buy_upgrade(&mut self,tempo:bool)->bool {
        let Some(offer)=self.smith_offer() else {return false};
        match offer.status {
            "done" => self.message="Кузнец уже помог на этом этаже.".into(),
            "max" => self.message="Оружие уже высшего тира. Принеси другое.".into(),
            "short" => self.message=format!("Нужно {} осколков.",offer.cost),
            _ => {
                self.loot-=offer.cost;
                self.map[self.room].upgraded=true;
                self.equip(if tempo {self.weapon.tune()} else {self.weapon.upgrade()},self.ammo,self.reload);
                self.heal_player(12.);
                self.message=if tempo {"Кузнец уменьшил интервал атак и восстановил здоровье."}
                    else {"Кузнец улучшил оружие и восстановил здоровье."}.into();
            }
        }
        true
    }
    fn interact(&mut self) {
        if self.buy_upgrade(false) {return}
        if let Some(i)=self.pickup_target() {
            let item=&mut self.pickups[i];
            let incoming=item.weapon.replace(self.weapon).unwrap();
            let ammo=std::mem::replace(&mut item.ammo,self.ammo);
            let reload=std::mem::replace(&mut item.reload,self.reload.max(0.));
            self.equip(incoming,ammo,reload);
        }
    }
    fn evade(&mut self,m:V) {
        if self.dash>0. {return}
        if m.len()>0.01 {self.move_aim=m.unit();}
        if self.pending_attack {self.cancel_attack();}
        self.rites.dash(self.player);
        self.dash=1.5;self.invuln=self.invuln.max(0.25);
        self.player=self.player.add(self.move_aim,92.).bound();
    }
    fn fire_multiplier(&self) -> f32 {
        if self.name_fate == "burn" { 1.2 } else { 1.0 }
    }
    fn damage_at(&self, weapon: Weapon, rank: i32) -> f32 {
        weapon.damage*self.rites.bonus()*self.fire_multiplier()*(1.+0.045*f32::from(self.passive.min(12))+0.01*rank.min(10) as f32)*if self.boost>0. {1.20}else{1.}
    }
    pub fn current_damage(&self) -> f32 { self.damage_at(self.weapon,self.rank) }
    pub fn floor_exit(&self) -> Option<FloorExit> {
        if self.mode!="run"||!self.map.get(self.room).is_some_and(|r|r.kind==BOSS&&r.cleared) {return None;}
        let destination=match self.floor {
            1=>ExitDestination::SaltCellars,
            2=>ExitDestination::Undercroft,
            3=>ExitDestination::Surface,
            _=>return None,
        };
        Some(FloorExit{p:V::new(480.,215.),radius:35.,destination})
    }
    pub fn pickup_damage(&self, target: usize) -> Option<f32> {
        self.pickups.get(target)?.weapon.map(|w| self.damage_at(w, self.rank))
    }
    pub fn hearth_shelter(&self) -> Option<HearthShelter> {
        (self.hearth_standoff && self.mode=="run" && self.floor==1 && self.room==0 &&
            self.map.first().is_some_and(|r|!r.cleared) && !self.enemies.is_empty())
            .then_some(HearthShelter{center:NAME_HEARTH,radius:HEARTH_RADIUS})
    }
    pub fn near_name(&self) -> bool {
        self.mode == "run" && self.floor == 1 && self.room == 0 && self.name_fate == "found"
            && self.player.sub(NAME_HEARTH).len() <= 75.
    }
    pub fn command(&mut self,a:&str) {
        if self.mode=="hub" {
            if let Some(i)=a.strip_prefix("invest:").and_then(|v|v.parse::<usize>().ok()) {self.invest(i);return}
            if let Some(kit)=a.strip_prefix("kit:").and_then(|v|v.parse::<u8>().ok()).filter(|k|*k<3) {
                self.rites.kit=kit;return
            }
            if a=="night" {self.rites.night=!self.rites.night;return}
            if a=="start" {self.start(Self::random_seed());return}
            if let Some(s)=a.strip_prefix("start:") {if let Ok(seed)=u64::from_str_radix(s,16){self.start(seed);return}}
        }
        if a=="retry"&&(self.mode=="dead"||self.mode=="win") {self.start(self.seed);return}
        if a=="hub"&&(self.mode=="dead"||self.mode=="win") {self.mode="hub".into();return}
        if self.mode!="run" {return}
        if self.book_open {
            match a {
                "burn" => {
                    self.name_fate = "burn";
                    self.message = "Имя сгорело. Огонь усиливает каждый удар на 20%.".into();
                }
                "return" => {
                    self.name_fate = "return";
                    dungeon::lower_pier_bridge(&mut self.map);
                    self.merchant_cost -= 4;
                    if self.map.iter().any(|room| room.kind == MERCHANT && room.upgraded) {
                        self.loot += 4;
                    }
                    self.message = "Дарья показала, как опустить настил. Кузнец ждёт.".into();
                }
                "close_book" => {}
                _ => return,
            }
            self.book_open = false;
            return;
        }
        if let Some(i)=a.strip_prefix("trade:").and_then(|v|v.parse::<usize>().ok()) {self.trade(i);return}
        if a=="lamp" {self.request_cast();return}
        if let Some(choice)=a.strip_prefix("rite:").and_then(|v|v.parse::<usize>().ok()) {
            self.choose_rite(choice);return
        }
        if a == "book" && self.near_name() {
            self.cancel_attack();
            self.book_open = true;
            return;
        }
        if let Some(raw)=a.strip_prefix("dash:") {
            if let Some((x,y))=raw.split_once(':') {
                if let (Ok(x),Ok(y))=(x.parse::<f32>(),y.parse::<f32>()) {
                    if x.is_finite()&&y.is_finite() {self.evade(V::new(x,y));}
                }
            }
            return
        }
        match a {
            "reload"=>if !self.pending_attack&&self.weapon.magazine>0&&self.ammo<self.weapon.magazine&&self.reload<=0. {self.reload=self.weapon.reload_time;},
            "dash"=>self.evade(V::default()),
            "active"=>if self.active>0 {self.active-=1;self.heal_player(20.);self.boost=4.;},
            "talk_forge"=>{
                if self.try_ember_trial(false) {return}
                if let Some(choice)=self.cache_target() {self.take_cache_reward(choice)} else {self.talk_at_forge()}
            },
            "talk_darya"=>self.talk_to_darya(),
            "interact"=>self.interact(),
            "tune"=>{if !self.try_ember_trial(true) {self.buy_upgrade(true);}},
            _=>{}
        }
    }
    fn apply_hit(e:&mut Enemy,damage:f32,dir:V,knockback:f32,slow:bool,hits:&mut Vec<Hit>) {
        if e.hp<=0. {return}
        let counter=e.kind==2&&e.charge.as_ref().is_some_and(|charge|charge.phase==ChargePhase::Recovery&&charge.remaining>0.);
        let damage=if counter {damage*1.25}else{damage};
        e.hp-=damage;e.hit=0.15;
        let boss_braced=e.hp>0.&&((e.kind==3&&e.windup.is_some())||(e.kind==2&&(e.melee.is_some()||e.ring.is_some()||e.charge.as_ref().is_some_and(|charge|charge.phase!=ChargePhase::Recovery))));
        if e.kind!=2||e.hp<=0. {
            if e.melee.take().is_some() {e.cd=0.45;}
        }
        if e.kind!=3||e.hp<=0. {
            if e.windup.take().is_some() {e.cd=0.65;}
        }
        if e.hp<=0. {e.ring=None;e.charge=None;}
        if !boss_braced {
            let kb=if e.kind>=2 {knockback*0.2}else{knockback};
            e.p=e.p.add(dir,kb).bound();
        }
        if slow {e.slow=1.35;}
        hits.push(Hit{id:e.id,p:e.p,damage,killed:e.hp<=0.,shatter:false,through:false,counter});
    }
    fn in_attack_sector(d:V,aim:V,radius:f32,half:f32)->bool {
        let distance=d.len();distance<=radius&&(distance<0.001||d.unit().dot(aim)>=half.cos())
    }
    fn segment_dist(a:V,b:V,p:V)->f32 {
        let d=b.sub(a);let t=p.sub(a).dot(d)/d.dot(d).max(0.0001);
        p.sub(a.add(d,t.clamp(0.,1.))).len()
    }
    fn segment_contact(origin:V, end:V, center:V, radius:f32)->Option<f32> {
        let delta=end.sub(origin);
        let offset=origin.sub(center);
        let c=offset.dot(offset)-radius*radius;
        if c<=0. {return Some(0.)}
        let a=delta.dot(delta);
        let b=offset.dot(delta);
        let discriminant=b*b-a*c;
        if a<=0.000001||b>=0.||discriminant<0. {return None}
        let t=(-b-discriminant.sqrt())/a;
        if (0. ..=1.).contains(&t) {Some(t)}else{None}
    }

    fn heavy_contacts(shot:&mut Shot,mut origin:V,enemies:&mut [Enemy],crates:&mut [CrateObj],hits:&mut Vec<Hit>) {
        // Re-evaluate the remaining segment from the actual first contact.
        // One surviving enemy may overlap the bolt for more than one tick.
        for _ in 0..2 {
            let first=match shot.flight {BoltFlight::Passed(id)=>Some(id),_=>None};
            let enemy=enemies.iter().enumerate().filter(|(_,e)|e.hp>0.&&Some(e.id)!=first)
                .filter_map(|(i,e)|Self::segment_contact(origin,shot.p,e.p,if e.kind>=2 {32.}else{18.}).map(|t|(i,t)))
                .min_by(|a,b|a.1.total_cmp(&b.1));
            let prop=crates.iter().enumerate().filter(|(_,c)|c.hp>0.)
                .filter_map(|(i,c)|Self::segment_contact(origin,shot.p,c.p,20.).map(|t|(i,t)))
                .min_by(|a,b|a.1.total_cmp(&b.1));
            let scale=if first.is_some() {HEAVY_FOLLOW_THROUGH}else{1.};
            let damage=shot.damage*scale;
            if let Some((i,t))=prop {
                if enemy.is_none_or(|(_,et)|t<=et) {
                    crates[i].hp-=damage;
                    shot.life=0.;
                    break;
                }
            }
            let Some((i,t))=enemy else {break};
            let e=&mut enemies[i];
            Self::apply_hit(e,damage,shot.v.unit(),shot.knockback*scale,false,hits);
            if let Some(hit)=hits.last_mut() {hit.through=first.is_some();}
            if first.is_some()||e.kind>=2 {
                shot.life=0.;
                break;
            }
            shot.flight=BoltFlight::Passed(e.id);
            origin=origin.add(shot.p.sub(origin),t);
        }
    }

    pub fn step(&mut self,dt:f32,mx:f32,my:f32,ax:f32,ay:f32,fire:bool) {
        if self.mode!="run" {return}
        if self.book_open {return}
        let floor_slot=usize::from(self.floor.saturating_sub(1));
        if let Some(stats)=self.floor_stats.get_mut(floor_slot) {
            stats.seconds+=f64::from(dt);
        }
        self.hits.clear();self.cover_hits.clear();self.time+=dt;
        self.attack=(self.attack-dt).max(0.);self.invuln=(self.invuln-dt).max(0.);
        self.swing=(self.swing-dt).max(0.);self.boost=(self.boost-dt).max(0.);self.dash=(self.dash-dt).max(0.);
        self.door_delay=(self.door_delay-dt).max(0.);
        if self.reload>0. {self.reload-=dt;if self.reload<=0. {self.reload=0.;self.ammo=self.weapon.magazine;}}
        let m=V::new(mx,my);if m.len()>0.01 {self.move_aim=m.unit();}self.player=self.player.add(if m.len()>1. {m.unit()}else{m},dt*210.).bound();
        if self.door_check(m) {return}
        let sheltered=if let Some(shelter)=self.hearth_shelter() {
            let hold=!fire && self.player.sub(shelter.center).len()<=shelter.radius;
            self.hearth_standoff=hold;
            hold
        } else {false};
        if let Some(exit)=self.floor_exit() {
            if self.player.sub(exit.p).len()<exit.radius&&self.door_delay<=0. {
                match exit.destination {
                    ExitDestination::Surface=>self.finish(true),
                    _=>{self.floor+=1;self.new_floor();},
                }
                return
            }
        }
        let aim=V::new(ax,ay).sub(self.player);if aim.len()>1. {self.aim=aim.unit();}
        for e in &mut self.enemies {e.hit=(e.hit-dt).max(0.);}
        self.tick_rites(dt);
        let primary=self.hits.len();
        let eclipse_hit=self.night_tick(dt,sheltered);
        let w=self.weapon;
        if self.attacking {
            self.attack_phase=(1.-self.attack/w.cooldown).clamp(0.,1.);
            if self.pending_attack&&self.attack_phase>=w.release_phase {
                self.pending_attack=false;self.release_id=self.release_id.wrapping_add(1);
                self.strike_origin=self.player;self.strike_aim=self.attack_aim;
                let damage=self.current_damage();
                if w.kind==0 {
                    self.swing=0.13;
                    for e in &mut self.enemies {
                        let d=e.p.sub(self.strike_origin);
                        if Self::in_attack_sector(d,self.strike_aim,w.range,w.arc_half) {
                            Self::apply_hit(e,damage,if d.len()>0.01 {d.unit()}else{self.strike_aim},w.knockback,false,&mut self.hits);
                        }
                    }
                    for c in &mut self.crates {
                        if Self::in_attack_sector(c.p.sub(self.strike_origin),self.strike_aim,w.range,w.arc_half) {c.hp-=damage;}
                    }
                } else {
                    if w.magazine>0 {self.ammo-=1;if self.ammo==0 {self.reload=w.reload_time;}}
                    let muzzle=self.strike_origin.add(self.strike_aim,24.);
                    let clip=match (w.kind,w.variant) {
                        (1,0)=>"wisp", (1,1)=>"ice", (1,2)=>"explosion", _=>"bolt",
                    };
                    self.shots.push(Shot{clip,p:muzzle,v:V::new(self.strike_aim.x*w.speed,self.strike_aim.y*w.speed),life:w.range/w.speed,damage,hostile:false,slow:w.kind==1&&w.variant!=2,knockback:w.knockback,flight:if (w.kind,w.variant)==(2,1) {BoltFlight::Heavy}else{BoltFlight::Normal}});
                }
            }
            if self.attack<=0. {self.attacking=false;self.pending_attack=false;}
        }
        if fire&&self.attack<=0.&&(w.magazine==0||(self.ammo>0&&self.reload<=0.)) {
            self.attack=w.cooldown;self.attacking=true;self.pending_attack=true;self.attack_phase=0.;self.attack_aim=self.aim;
        }
        let mut hurt=0.;
        let mut damage_cause=None;
        let mut take_hit=|amount:f32, cause:DamageCause| {
            if amount<=0. {return}
            hurt+=amount;
            damage_cause=match damage_cause {
                None=>Some(cause),
                Some(first) if first==cause=>Some(first),
                Some(_)=>Some(DamageCause::Mixed),
            };
        };
        if eclipse_hit {take_hit(9.,DamageCause::Eclipse);}
        for e in &mut self.enemies {
            if sheltered {break}
            if e.hp<=0. {continue}
            e.slow=(e.slow-dt).max(0.);
            e.frost_mark=(e.frost_mark-dt).max(0.);
            if e.kind==3&&self.arena_strike.is_some() {continue}
            if let Some(charge)=&mut e.charge {
                charge.remaining=(charge.remaining-dt).max(0.);
                match charge.phase {
                    ChargePhase::Warning => {
                        if charge.remaining<=0. {charge.advance(ChargePhase::Rush,0.30);}
                    },
                    ChargePhase::Rush => {
                        let next=charge.origin.add(charge.end.sub(charge.origin),1.-charge.remaining/charge.duration);
                        if !charge.hit_player&&charge.reaches(self.player,e.p,next) {
                            take_hit(10.,DamageCause::SluiceRush);charge.hit_player=true;
                        }
                        e.p=next;
                        if charge.remaining<=0. {charge.advance(ChargePhase::Recovery,0.55);}
                    },
                    ChargePhase::Recovery => {
                        if charge.remaining<=0. {e.charge=None;}
                    },
                }
                continue;
            }
            if let Some(ring)=&mut e.ring {
                ring.remaining-=dt;
                if ring.remaining<=0. {
                    if ring.active {
                        if ring.echo_armed {ring.begin_echo();} else {e.ring=None;}
                    } else {
                        if ring.contains(self.player) {
                            let (damage,cause)=if ring.echo {(8.,DamageCause::BellEcho)}else{(10.,DamageCause::BellRing)};
                            take_hit(damage,cause);
                        }
                        ring.active=true;ring.duration=0.32;ring.remaining=0.32;
                    }
                }
                continue;
            }
            if let Some(windup)=&mut e.windup {
                windup.remaining-=dt;
                if windup.remaining<=0. {
                    for dir in e.windup.take().unwrap().directions {
                        self.shots.push(Shot{clip:"enemy_fire",p:e.p,v:V::new(dir.x*HOSTILE_SHOT_SPEED,dir.y*HOSTILE_SHOT_SPEED),life:HOSTILE_SHOT_LIFE,damage:if e.kind==3{8.}else{6.},hostile:true,slow:false,knockback:0.,flight:BoltFlight::Normal});
                    }
                }
                continue;
            }
            if let Some(mark)=&mut e.melee {
                mark.remaining-=dt;
                if mark.remaining<=0. {
                    if Self::in_attack_sector(self.player.sub(mark.origin),mark.aim,mark.radius,mark.half) {
                        take_hit(if e.kind==2 {10.}else{7.},DamageCause::Melee);
                    }
                    e.melee=None;
                }
                continue;
            }
            e.cd-=dt;
            let d=self.player.sub(e.p);let dist=d.len();let v=d.unit();
            let speed=match e.kind {0=>86.,1=>61.,2=>99.,_=>73.}*if e.slow>0. {0.5}else{1.};
            if e.hit<=0.&&dist>if e.kind==1 {175.}else{23.} {e.p=e.p.add(v,speed*dt).bound();}
            if e.cd<=0.&&e.hit<=0. {
                if self.floor==1&&e.kind==2&&dist>=60.&&dist<198. {
                    if let Some(charge)=SluiceCharge::new(e.p,v) {
                        e.charge=Some(charge);
                        e.cd=0.55;
                        continue
                    }
                }
                if self.floor==2&&e.kind==2&&dist<245.&&(!e.bell_rung||e.cd<=-1.3) {
                    let mut ring=BellRing::new(e.p,self.player);
                    ring.echo_armed=e.hp<=e.max*0.45;
                    e.ring=Some(ring);
                    e.bell_rung=true;
                    e.cd=0.62;
                    continue;
                }
                if e.kind==3&&!self.arena_lanes.is_empty() {
                    let turn=self.arena_turn;
                    self.arena_turn=self.arena_turn.wrapping_add(1);
                    if turn%3==0 {
                        self.arena_strike=Some(ArenaStrike::new((turn/3)%2==1,self.player,e.hp<=e.max*0.45));
                        e.cd=1.25;
                        continue;
                    }
                }
                if e.kind==1||e.kind==3 {
                    let (duration,period,spread)=if e.kind==3 {(0.55,1.15,-1..=1)}else{(0.45,1.9,0..=0)};
                    let offset=self.player.sub(e.p);
                    let locked=if offset.len()>1. {offset.unit()}else if dist>0.1 {v}else {V::new(0.,1.)};
                    let directions=spread.map(|k| {
                        let angle=k as f32*0.28;
                        V::new(locked.x*angle.cos()-locked.y*angle.sin(),locked.x*angle.sin()+locked.y*angle.cos())
                    }).collect();
                    e.windup=Some(Windup{remaining:duration,duration,reach:HOSTILE_SHOT_LIFE*HOSTILE_SHOT_SPEED,directions});
                    e.cd=period-duration;
                }else{
                    let (duration,radius,half)=if e.kind==2 {(0.54,56.,1.04)}else{(0.34,42.,0.82)};
                    let offset=self.player.sub(e.p);
                    if offset.len()<radius-4. {
                        let aim=if offset.len()>0.001 {offset.unit()}else{V::new(0.,1.)};
                        e.melee=Some(MeleeWindup{remaining:duration,duration,origin:e.p,aim,radius,half});
                        e.bell_rung=false;
                        e.cd=1.1-duration;
                    }
                }
            }
        }
        for s in &mut self.shots {
            if s.life<=0. {continue}
            let travel=dt.min(s.life);
            let old=s.p;s.p=s.p.add(s.v,travel);
            if s.hostile {
                let hero=Self::segment_contact(old,s.p,self.player,17.);
                let cover=self.crates.iter().enumerate().filter(|(_,c)|c.hp>0.)
                    .filter_map(|(i,c)|Self::segment_contact(old,s.p,c.p,20.).map(|t|(i,t)))
                    .min_by(|a,b|a.1.total_cmp(&b.1));
                if let Some((i,t))=cover.filter(|&(_,t)|hero.is_none_or(|h|t<=h)) {
                    self.crates[i].hp-=s.damage;
                    self.cover_hits.push(old.add(s.p.sub(old),t));
                    s.life=0.;
                }else if hero.is_some() {take_hit(s.damage,DamageCause::Projectile);s.life=0.;}
            }else if !matches!(s.flight,BoltFlight::Normal) {
                Self::heavy_contacts(s,old,&mut self.enemies,&mut self.crates,&mut self.hits);
            }else{
                let target=self.enemies.iter().enumerate().filter(|(_,e)|e.hp>0.&&Self::segment_dist(old,s.p,e.p)<if e.kind>=2 {32.}else{18.})
                    .min_by(|(_,a),(_,b)|a.p.sub(old).len().total_cmp(&b.p.sub(old).len())).map(|(i,_)|i);
                let crate_target=self.crates.iter().enumerate().filter(|(_,c)|c.hp>0.&&Self::segment_dist(old,s.p,c.p)<20.)
                    .min_by(|(_,a),(_,b)|a.p.sub(old).len().total_cmp(&b.p.sub(old).len())).map(|(i,_)|i);
                if let Some(i)=crate_target {
                    if target.is_none_or(|j|self.crates[i].p.sub(old).len()<self.enemies[j].p.sub(old).len()) {
                        self.crates[i].hp-=s.damage;s.life=0.;
                    }
                }
                if s.life>0. {if let Some(i)=target {
                    let enemy=&mut self.enemies[i];
                    // Only the Frost Wand marks a target. Slows from the willow
                    // staff and any physical hits are not the second cast.
                    let frost=s.clip=="ice" && enemy.kind<2;
                    let shatter=frost && enemy.frost_mark>0.;
                    if frost {enemy.frost_mark=if shatter {0.} else {FROST_MARK_DURATION};}
                    let damage=if shatter {s.damage*FROST_SHATTER} else {s.damage};
                    Self::apply_hit(enemy,damage,s.v.unit(),s.knockback,s.slow,&mut self.hits);
                    if shatter {
                        if let Some(hit)=self.hits.last_mut() {hit.shatter=true;}
                    }
                    s.life=0.;
                }}
            }
            s.life=(s.life-travel).max(0.);
            if s.p.x<35.||s.p.x>925.||s.p.y<105.||s.p.y>565. {s.life=0.;}
        }
        self.shots.retain(|s|s.life>0.);
        if let Some(mark)=&mut self.arena_strike {
            if self.enemies.iter().any(|e|e.kind==3&&e.hp>0.) {
                mark.remaining-=dt;
                if mark.remaining<=0. {
                    if mark.active { self.arena_strike=None; }
                    else {
                        if mark.segments.iter().any(|r|r.contains(self.player)) {take_hit(12.,DamageCause::FurnaceFissure);}
                        mark.active=true;mark.duration=0.36;mark.remaining=mark.duration;
                    }
                }
            } else {self.arena_strike=None;}
        }
        self.finish_contacts(primary);
        let dead:Vec<V>=self.enemies.iter().filter(|e|e.hp<=0.).map(|e|e.p).collect();
        self.enemies.retain(|e|e.hp>0.);
        for p in dead {
            self.drop_item(0,p,if self.rites.night {2}else{1},None);
            let r=self.rng.index(100);
            if r<9 {self.drop_item(3,p.add(V::new(1.,0.),24.),1,None);}
            else if r<16 {self.drop_item(2,p.add(V::new(1.,0.),24.),1,None);}
        }
        let destroyed:Vec<V>=self.crates.iter().filter(|c|c.hp<=0.).map(|c|c.p).collect();
        self.crates.retain(|c|c.hp>0.);
        for p in destroyed {self.drop_item(0,p,1,None);}
        if self.traps.iter().enumerate().any(|(i,t)|t.sub(self.player).len()<TRAP_RADIUS&&
            self.trap_signal_at(i).phase==FloorTrapPhase::Active) {
            take_hit(7.,DamageCause::FloorTrap);
        }
        if hurt>0.&&self.invuln<=0. {
            let before=self.hp;
            self.hp-=self.rites.guard_damage(hurt.min(12.));self.invuln=1.0;
            if let Some(stats)=self.floor_stats.get_mut(floor_slot) {
                stats.lost_hp+=(before-self.hp.max(0.)).max(0.);
            }
            if self.hp<=0. {self.defeat_cause=damage_cause;}
        }
        if self.hp<=0. {self.hp=0.;self.finish(false);return}
        if self.enemies.is_empty()&&!self.map[self.room].cleared {
            self.map[self.room].cleared=true;
            self.on_clear();
            if self.ember_trial==EmberTrial::Fighting && self.ember_trial_offer().is_some() {
                self.ember_trial=EmberTrial::Done;
                if self.ember_brew_prize && self.active<u8::MAX {
                    self.active+=1;
                    self.loot=self.loot.saturating_add(EMBER_BREW_SHARDS);
                    self.message=format!("Жаровня погасла. +{} осколка и отвар. Двери открыты.",EMBER_BREW_SHARDS);
                } else {
                    self.ember_brew_prize=false;
                    self.loot=self.loot.saturating_add(EMBER_REWARD);
                    self.message=format!("Жаровня погасла. +{} осколков. Двери открыты.",EMBER_REWARD);
                }
            } else {
                let payout=if self.map[self.room].kind==BOSS {6} else if self.room==0 {3}
                    else {Rng(self.seed^(self.room as u64)^(u64::from(self.floor)<<32)).index(4) as i32};
                if payout>0 {self.drop_item(0,V::new(480.,335.),payout,None);}
                if self.room==0 {self.drop_item(4,V::new(450.,335.),1,None);}
                if self.map[self.room].kind==BOSS||self.rng.index(100)<30 {
                    let w=self.roll_weapon();self.drop_item(1,V::new(520.,335.),1,Some(w));
                }
                self.message=if self.map[self.room].kind==BOSS {"Этаж зачищен. Подойди к лестнице."}else{"Зачищено. Пройди через открытую дверь."}.into();
            }
        }
        self.pull_loot(dt);
        let mut i=0;
        while i<self.pickups.len() {
            if self.pickups[i].kind!=1&&self.pickups[i].p.sub(self.player).len()<34. {
                let item=self.pickups.remove(i);
                match item.kind {
                    0=>self.loot+=item.amount,
                    2=>{
                        let gained=item.amount.min(12-i32::from(self.passive));
                        self.passive+=gained as u8;
                        self.loot+=item.amount-gained;
                        if gained<item.amount {self.message="Обереги собраны. Лишний оберег обращён в осколок.".into();}
                    },
                    3=>self.active=self.active.saturating_add(item.amount as u8),
                    4=>self.keys=self.keys.saturating_add(item.amount as u8),
                    _=>{}
                }
            }else{i+=1;}
        }
    }
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn ash_entry_shelters_from_one_flank_and_leaves_a_melee_approach() {
        let entry=V::new(480.,400.);
        for seed in 0..128u64 {
            let mut g=Game::default();
            g.command(&format!("start:{seed:X}"));g.floor=3;g.new_floor();
            assert_eq!(g.room,0);assert!(g.player.sub(entry).len()<0.001);
            assert_eq!(g.enemies.len(),5);assert_eq!(g.crates.len(),2);
            for foe in &g.enemies {
                let p=foe.p;
                if foe.kind==1 {
                    assert!(p.x<375.&&p.y<260.,"both Underfloor shooters stand left, seed {seed}");
                    assert!(Game::segment_dist(p,entry,g.crates[0].p)<=20.,"shared crate intercepts both shots, seed {seed}");
                } else {
                    assert!(p.x>520.&&p.y<335.,"Underfloor melee advance on the right, seed {seed}");
                }
                assert!(p.sub(entry).len()>125.&&ROOM_ARRIVALS.iter().all(|&a|p.sub(a).len()>100.));
            }
            assert!(g.crates[1].p.x>645.&&g.crates.iter().all(|c|c.hp==18.&&ROOM_ARRIVALS.iter().all(|&a|c.p.sub(a).len()>100.)));
            assert!(g.traps.is_empty()&&g.pickups.is_empty());
            let mut old_rng=Rng(seed^3u64.wrapping_mul(0xA0761D6478BD642F));
            for _ in 0..12 {old_rng.float();}
            assert_eq!(g.rng.0,old_rng.0,"do not alter drop RNG");
            let original=g.enemies.iter().map(|e|(e.p.x,e.p.y)).collect::<Vec<_>>();
            g.new_floor();
            assert_eq!(g.enemies.iter().map(|e|(e.p.x,e.p.y)).collect::<Vec<_>>(),original);
            if seed==0x1A {
                // At the actual arrival, let the intact room run without attacks.
                let mut catches=0;
                for _ in 0..150 {
                    g.step(1./60.,0.,0.,0.,0.,false);
                    catches+=g.cover_hits.iter().filter(|p|p.sub(V::new(416.,320.)).len()<25.).count();
                    if catches>=2 {break;}
                }
                assert_eq!(catches,2,"the shared entrance crate must catch both real hostile shots");
                assert!(g.crates.iter().any(|c|c.p.x>645.&&c.hp==18.),"the outer crate should remain intact");
            }
        }
    }
    #[test] fn salt_entry_puts_shooters_on_two_wings_with_clear_arrivals() {
        let entry=V::new(480.,400.);
        for seed in 0..128u64 {
            let mut g=Game::default();
            g.command(&format!("start:{seed:X}"));g.floor=2;g.new_floor();
            assert_eq!(g.room,0);assert!(g.player.sub(entry).len()<0.001);
            assert_eq!(g.enemies.len(),4);assert_eq!(g.crates.len(),2);
            assert_eq!(g.enemies.iter().map(|e|(e.kind,e.hp)).collect::<Vec<_>>(),
                vec![(0,39.),(1,37.),(0,39.),(1,37.)]);
            let wings=g.enemies.iter().filter(|e|e.kind==1).map(|e|e.p).collect::<Vec<_>>();
            assert!(wings[0].x<280.&&wings[1].x>680.,"salt entry shooters must be split, seed {seed}");
            for e in &g.enemies {
                assert!(e.p.sub(entry).len()>135.);
                assert!(ROOM_ARRIVALS.iter().all(|&p|e.p.sub(p).len()>105.));
            }
            for (i,c) in g.crates.iter().enumerate() {
                let side=if i==0 {280. .. 380.}else{580. .. 680.};
                assert!(side.contains(&c.p.x)&&c.p.y>=300.&&c.p.y<=345.&&c.hp==18.);
                assert!(c.p.sub(entry).len()>110.);
                assert!(ROOM_ARRIVALS.iter().all(|&p|c.p.sub(p).len()>100.));
                let lean=V::new(400.+160.*i as f32,400.);
                assert!(Game::segment_dist(wings[i],lean,c.p)<18.,
                    "crate must intercept fire on its corresponding flank, seed {seed}/{i}");
            }
            assert!(g.traps.is_empty()&&g.pickups.is_empty());
            let mut expected=Rng(seed^2u64.wrapping_mul(0xA0761D6478BD642F));
            for _ in 0..10 {expected.float();}
            assert_eq!(g.rng.0,expected.0,"changing positions must not change drop RNG");
            let original=g.enemies.iter().map(|e|(e.p.x,e.p.y)).collect::<Vec<_>>();
            g.new_floor();
            assert_eq!(g.enemies.iter().map(|e|(e.p.x,e.p.y)).collect::<Vec<_>>(),original);
        }
    }
    #[test] fn ordinary_salt_rooms_split_or_stack_shooters_without_moving_doorways_or_rng() {
        let mut seen=[0,0];
        for seed in 0..128u64 {
            let mut g=Game::default();
            g.command(&format!("start:{seed:X}"));g.floor=2;g.new_floor();
            let rooms=g.map.clone();
            for (id,room) in rooms.iter().enumerate().skip(1).filter(|(_,r)|r.kind==dungeon::COMBAT) {
                let diagonal=(room.x+room.y).rem_euclid(2)==0;
                seen[usize::from(diagonal)]+=1;
                let entry=ROOM_ARRIVALS[id%4];
                g.enter(id,entry);
                assert!(g.message.starts_with(if diagonal {"Мерная."}else{"Сушильня."}),"ordinary rooms need distinct tells: {seed}/{id}");
                assert!(g.player.sub(entry).len()<0.001);
                let count=4+id%2;
                assert_eq!(g.enemies.len(),count);
                assert_eq!(g.crates.len(),2);
                let shooters=g.enemies.iter().filter(|e|e.kind==1).map(|e|e.p).collect::<Vec<_>>();
                assert!(shooters[0].y<240.&&shooters[1].y>415.);
                assert!(shooters[1].x>690.);
                if diagonal { assert!(shooters[0].x<230.); }
                else { assert!(shooters[0].x>690.); }
                for (i,e) in g.enemies.iter().enumerate() {
                    assert_eq!((e.kind,e.hp),((i%2) as u8,if i%2==0 {39.}else{37.}));
                    assert!(ROOM_ARRIVALS.iter().all(|&a|e.p.sub(a).len()>105.),"foe at doorway {seed}/{id}/{i}");
                    assert!(g.crates.iter().all(|c|e.p.sub(c.p).len()>35.),"foe overlaps crate {seed}/{id}/{i}");
                }
                for (i,c) in g.crates.iter().enumerate() {
                    assert_eq!(c.hp,18.);
                    assert!(ROOM_ARRIVALS.iter().all(|&a|c.p.sub(a).len()>100.));
                    let lean=if diagonal {[V::new(414.,397.),V::new(520.,310.)][i]}
                        else {[V::new(390.,310.),V::new(384.,364.)][i]};
                    assert!(Game::segment_dist(shooters[i],lean,c.p)<18.,"there must be usable cover {seed}/{id}/{i}");
                    assert!(g.traps.iter().all(|&t|c.p.sub(t).len()>45.));
                }
                assert_eq!(g.traps.len(),if id%3==2 {2}else{0});
                let mut expected=Rng(seed^2u64.wrapping_mul(0xA0761D6478BD642F)^(id as u64).wrapping_mul(0xE7037ED1A0B428DB));
                for _ in 0..(count*2+2) {expected.float();}
                assert_eq!(g.rng.0,expected.0);
                assert_eq!(g.map[id].doors,room.doors);
            }
        }
        assert!(seen.into_iter().all(|n|n>100),"both profiles must occur, got {seen:?}");
    }
    #[test] fn doors_lock_in_battle_and_return_to_saved_room() {
        let mut g=Game::default();g.command("start:AB");
        let d=g.map[0].doors.iter().position(|&n|n>=0&&!g.map[n as usize].locked).unwrap();
        g.door_delay=0.;assert!(!g.move_room(d));g.enemies.clear();g.step(0.,0.,0.,0.,0.,false);
        assert!(g.map[0].cleared);assert!(g.move_room(d));
        let next=g.room;g.enemies.clear();g.map[next].cleared=true;g.door_delay=0.;
        assert!(g.move_room((d+2)%4));assert_eq!(g.room,0);assert!(g.enemies.is_empty());
        assert_eq!(g.message,"Зачищено. Пройди через открытую дверь.");
        assert!(g.pickups.iter().any(|p|p.kind==4));
    }
    #[test] fn pickup_replaces_weapon_not_class_and_drops_old() {
        let mut g=Game::default();g.command("start:123");assert_eq!(g.weapon.kind,0);
        g.command("bow");assert_eq!(g.weapon.kind,0);
        let p=g.player;let w=Weapon::new(2,1,2);g.drop_item(1,p,1,Some(w));
        g.command("interact");assert_eq!(g.weapon,w);assert_eq!(g.ammo,4);
        assert!(g.pickups.iter().any(|p|p.weapon.is_some_and(|w|w.kind==0)));
    }
    #[test] fn smith_preview_matches_each_purchase_without_spending() {
        for fate in ["burn", "return", "found"] {
            for kind in 0..3 { for variant in 0..3 { for tier in 1..=2 {
                let mut g=Game::default();
                g.command("start:1A");
                if fate!="found" { g.command("book"); g.command(fate); }
                let cost=if fate=="return" {4} else {8};
                let shop=g.map.iter().position(|r|r.kind==MERCHANT).unwrap();
                assert!(g.smith_offer().is_none());
                g.enter(shop,V::new(480.,260.));g.weapon=Weapon::new(kind,variant,tier);
                g.bank=2;g.loot=cost-3;g.hp=71.;g.boost=1.0;g.rank=7;
                let quote=g.smith_offer().unwrap();
                assert_eq!(quote.status,"short");
                assert_eq!(quote.cost,cost);assert_eq!(quote.missing,3);
                g.command("interact");assert_eq!(g.loot,cost-3);
                g.loot+=3;
                let quote=g.smith_offer().unwrap();
                assert_eq!(quote.status,"ready");
                assert_eq!(quote.before,g.current_damage());
                assert_eq!(g.loot,cost);assert_eq!(g.bank,2);
                assert_eq!(quote.heal,12.);
                g.command("interact");
                assert_eq!((g.loot,g.bank),(0,2));
                assert_eq!(g.current_damage(),quote.after);
                assert_eq!(g.hp,83.);
                assert_eq!(g.smith_offer().unwrap().status,"done");
                g.command("interact");assert_eq!(g.rank,7);
            }}}
        }
        let mut g=Game::default();g.command("start:1A");
        let shop=g.map.iter().position(|r|r.kind==MERCHANT).unwrap();
        g.enter(shop,V::new(480.,260.));g.weapon=Weapon::new(2,0,3);g.loot=100;
        assert_eq!(g.smith_offer().unwrap().status,"max");
        g.command("interact");assert_eq!(g.loot,100);
        g.player=V::new(480.,345.);
        assert!(g.smith_offer().is_none());
    }
    #[test] fn smith_visual_anchor_matches_the_action_on_each_floor() {
        let mut g = Game::default();
        assert!(g.smith_position().is_none());
        g.command("start:1A");
        for floor in 1..=3 {
            assert_eq!(g.floor,floor);
            assert!(g.smith_position().is_none());
            let shop=g.map.iter().position(|room|room.kind==MERCHANT).unwrap();
            g.enter(shop,V::new(480.,345.));
            let anchor=g.smith_position().unwrap();
            assert_eq!((anchor.x,anchor.y),(480.,260.));
            assert!(g.smith_offer().is_none());
            g.loot=100;
            g.weapon=Weapon::new(0,0,1);
            g.command("interact");
            assert_eq!(g.loot,100);
            g.player=anchor;
            assert_eq!(g.smith_offer().unwrap().status,"ready");
            let price=g.merchant_cost;
            g.command("interact");
            assert_eq!(g.loot,100-price);
            assert_eq!(g.smith_offer().unwrap().status,"done");
            if floor < 3 { g.floor+=1;g.new_floor(); }
        }
    }
    #[test]
    fn tuning_costs_the_same_and_preserves_damage_ammo_and_reload() {
        for fate in ["burn","return","found"] { for kind in 0..3 { for variant in 0..3 {
            let mut g=Game::default();g.command("start:1A");
            if fate!="found" {g.command("book");g.command(fate);}
            let shop=g.map.iter().position(|r|r.kind==MERCHANT).unwrap();
            let cost=g.merchant_cost;
            g.enter(shop,V::new(480.,260.));
            g.weapon=Weapon::new(kind,variant,1);
            g.ammo=g.weapon.magazine.saturating_sub(1);
            g.reload=if g.weapon.magazine>0 {0.45}else{0.};
            g.hp=72.;
            let saved=(g.weapon,g.ammo,g.reload);
            g.loot=cost-1;
            g.command("tune");
            assert_eq!(g.weapon,saved.0);
            assert_eq!(g.loot,cost-1);
            g.bank=1;
            g.command("tune");
            assert_eq!((g.loot,g.bank,g.rank),(cost-1,1,0));
            g.loot+=1;g.command("tune");
            assert_eq!((g.loot,g.bank,g.rank),(0,1,0));
            assert_eq!(g.hp,84.);
            assert_eq!(g.weapon.tier,2);
            assert_eq!(g.weapon.tempo,1);
            assert_eq!(g.weapon.damage,saved.0.damage);
            assert!((g.weapon.cooldown-saved.0.cooldown*0.83).abs()<0.0001);
            assert_eq!((g.ammo,g.reload,g.weapon.reload_time),(saved.1,saved.2,saved.0.reload_time));
            g.loot=40;
            g.command("interact");g.command("tune");
            assert_eq!(g.loot,40);
        }}}
    }

    #[test]
    fn tuning_changes_actual_swing_timing_without_double_releases() {
        let shots=|weapon: Weapon|{
            let mut g=Game::default();
            g.start(26);
            g.enemies.clear();g.traps.clear();g.crates.clear();
            g.weapon=weapon;
            let mut strikes=vec![];
            let mut last=0;
            for tick in 0..180 {
                g.step(1./120.,0.,0.,600.,400.,true);
                if g.release_id!=last {
                    assert_eq!(g.release_id,last+1);
                    last=g.release_id;
                    strikes.push(tick as f32/120.);
                }
            }
            strikes
        };
        let base=Weapon::new(0,0,1);
        let tuned=base.tune();
        let a=shots(base);
        let b=shots(tuned);
        assert!(a.len()>=2&&b.len()>a.len());
        assert!((a[1]-a[0]-base.cooldown).abs()<0.015);
        assert!((b[1]-b[0]-tuned.cooldown).abs()<0.015);
    }

    #[test]
    fn tempo_follows_the_item_and_can_mix_with_power() {
        let mut g=Game::default();g.command("start:1A");
        g.enter(g.map.iter().position(|r|r.kind==MERCHANT).unwrap(),V::new(480.,260.));
        g.loot=100;
        g.command("tune");
        let tuned=g.weapon;
        assert!(tuned.cooldown<Weapon::new(0,0,1).cooldown);
        g.floor=2;g.new_floor();
        g.enter(g.map.iter().position(|r|r.kind==MERCHANT).unwrap(),V::new(480.,260.));
        g.command("interact");
        assert_eq!(g.weapon.tier,3);
        assert_eq!(g.weapon.cooldown,tuned.cooldown);
        assert_eq!(g.weapon.damage,tuned.damage*1.25);
        let hybrid=g.weapon;
        g.loot=100;
        g.command("tune");
        assert_eq!(g.loot,100);
        g.player=V::new(310.,400.);
        g.drop_item(1,g.player,1,Some(Weapon::new(1,1,1)));
        g.command("tune");
        assert_eq!(g.weapon,hybrid,"G outside buy range must not pick up");
        g.command("interact");
        assert_eq!(g.weapon.kind,1);
        g.command("interact");
        assert_eq!(g.weapon,hybrid);
    }

    #[test] fn merchant_is_once_per_floor() {
        let mut g=Game::default();g.command("start:123");
        let shop=g.map.iter().position(|r|r.kind==MERCHANT).unwrap();
        g.enter(shop,V::new(480.,260.));g.loot=50;g.command("interact");
        assert_eq!(g.weapon.tier,2);assert_eq!(g.loot,42);g.command("interact");assert_eq!(g.loot,42);
    }
    #[test]
    fn swapping_preserves_the_magazine_and_paused_reload() {
        let mut g=Game::default();
        g.command("start:123");
        let p=g.player;
        let bow=Weapon::new(2,1,1);
        g.drop_item(1,p,1,Some(bow));
        g.command("interact");
        g.step(0.20,0.,0.,700.,400.,true);
        g.step(0.20,0.,0.,700.,400.,false);
        assert_eq!(g.ammo,3);
        g.command("reload");
        g.step(0.25,0.,0.,700.,400.,false);
        let remaining=g.reload;
        assert!(remaining>0.);
        g.command("interact");
        assert_eq!(g.weapon.kind,0);
        g.save_room();
        g.enter(0,p);
        g.command("interact");
        assert_eq!(g.weapon,bow);
        assert_eq!(g.ammo,3);
        assert_eq!(g.reload,remaining);
        g.step(remaining+0.01,0.,0.,700.,400.,false);
        assert_eq!(g.ammo,bow.magazine);
        assert_eq!(g.reload,0.);
    }

    #[test]
    fn pickup_prompt_tracks_the_actionable_item() {
        let mut g=Game::default();
        g.command("start:123");
        let axe=g.weapon;
        g.drop_item(1,g.player.add(V::new(1.,0.),72.),1,Some(axe));
        assert_eq!(g.pickup_target(),None);
        g.drop_item(1,g.player.add(V::new(1.,0.),50.),1,Some(Weapon::new(1,0,1)));
        assert_eq!(g.pickup_target(),Some(1));
        g.command("interact");
        assert_eq!(g.weapon.kind,1);
    }

    #[test]
    fn max_tier_weapon_keeps_the_smith_available() {
        let mut g=Game::default();
        g.command("start:123");
        let shop=g.map.iter().position(|r|r.kind==MERCHANT).unwrap();
        g.enter(shop,V::new(480.,260.));
        g.loot=10;
        g.equip(Weapon::new(2,0,3),2,0.);
        g.command("interact");
        assert_eq!((g.loot,g.ammo),(10,2));
        assert!(!g.map[shop].upgraded);
        g.equip(Weapon::new(2,0,2),2,0.);
        g.command("interact");
        assert_eq!((g.weapon.tier,g.loot,g.ammo),(3,2,2));
        assert!(g.map[shop].upgraded);
    }

    #[test]
    fn extra_amulets_convert_to_shards_at_the_damage_cap() {
        let mut g=Game::default();
        g.command("start:123");
        g.passive=11;
        g.drop_item(2,g.player,2,None);
        g.step(0.,0.,0.,700.,400.,false);
        assert_eq!((g.passive,g.loot),(12,1));
        g.step(0.,0.,0.,700.,400.,false);
        assert_eq!(g.loot,1);
    }

    #[test] fn hit_records_damage_and_knockback() {
        let mut g=Game::default();g.command("start:123");
        g.enemies.clear();g.spawn(0,V::new(530.,400.));g.player=V::new(480.,400.);
        g.step(0.,0.,0.,600.,400.,true);
        assert!(g.hits.is_empty());assert_eq!(g.enemies[0].hp,32.);
        g.step(0.25,0.,0.,360.,400.,false);
        assert_eq!(g.hits.len(),1);assert_eq!(g.hits[0].damage,10.);
        assert!(g.enemies[0].p.x>530.);assert_eq!(g.enemies[0].hp,22.);
    }
    #[test] fn melee_sector_matches_angle_and_range() {
        let w=Weapon::new(0,0,1);let aim=V::new(1.,0.);
        assert!(Game::in_attack_sector(V::new(w.range,0.),aim,w.range,w.arc_half));
        assert!(!Game::in_attack_sector(V::new(w.range+0.01,0.),aim,w.range,w.arc_half));
        assert!(!Game::in_attack_sector(V::new(-10.,0.),aim,w.range,w.arc_half));
        let outside=w.arc_half+0.05;
        assert!(!Game::in_attack_sector(V::new(50.*outside.cos(),50.*outside.sin()),aim,w.range,w.arc_half));
        let inside=w.arc_half-0.05;
        assert!(Game::in_attack_sector(V::new(50.*inside.cos(),50.*inside.sin()),aim,w.range,w.arc_half));
    }
    #[test] fn release_once_and_crates_share_same_sector() {
        let mut g=Game::default();g.command("start:123");g.enemies.clear();
        g.player=V::new(480.,400.);g.spawn(0,V::new(525.,400.));
        g.crates=vec![CrateObj{p:V::new(430.,400.),hp:18.},CrateObj{p:V::new(520.,400.),hp:18.}];
        g.step(0.,0.,0.,600.,400.,true);
        assert_eq!(g.release_id,0);assert_eq!(g.crates[1].hp,18.);
        g.step(0.12,0.,0.,600.,400.,false);assert_eq!(g.release_id,0);
        g.step(0.13,0.,0.,300.,400.,false);assert_eq!(g.release_id,1);
        assert_eq!(g.crates[0].hp,18.);assert_eq!(g.crates[1].hp,8.);
        assert!(g.strike_aim.x>0.99);
        g.step(0.05,0.,0.,600.,400.,false);assert_eq!(g.release_id,1);assert!(g.hits.is_empty());
    }
    #[test] fn ranged_weapon_waits_for_release_and_uses_muzzle() {
        let mut g=Game::default();g.command("start:123");g.enemies.clear();g.crates.clear();
        g.equip(Weapon::new(2,0,1),6,0.);g.attack=0.;g.player=V::new(480.,400.);
        g.step(0.,0.,0.,700.,400.,true);assert!(g.shots.is_empty());assert_eq!(g.ammo,6);
        g.step(0.09,0.,0.,700.,400.,false);assert_eq!(g.release_id,1);assert_eq!(g.ammo,5);
        assert_eq!(g.shots.len(),1);assert!(g.shots[0].p.x>=504.);
    }
    #[test] fn run_seed_replay_and_new_floor() {
        let mut a=Game::default();a.command("start:123");
        let mut b=Game::default();b.command("start:123");assert_eq!(a.map,b.map);
        assert_eq!(a.seed_text,"0000000000000123");
        let boss=a.map.iter().position(|r|r.kind==BOSS).unwrap();a.enter(boss,V::new(480.,215.));
        a.enemies.clear();a.map[boss].cleared=true;a.door_delay=0.;a.step(0.,0.,0.,0.,0.,false);
        assert_eq!(a.floor,2);assert_eq!(a.map.len(),8);
    }
    #[test] fn dodge_follows_movement_not_aim() {
        let mut g=Game::default();g.command("start:123");
        g.player=V::new(480.,335.);g.aim=V::new(-1.,0.);
        g.command("dash:1:1");
        let d=g.player.sub(V::new(480.,335.));
        assert!((d.len()-92.).abs()<0.001);assert!(d.x>0.&&d.y>0.);
    }

    fn cover_game() -> Game {
        let mut g=Game::default();g.command("start:123");
        g.enemies.clear();g.crates.clear();g.traps.clear();
        g.map[g.room].cleared=true;g.player=V::new(500.,400.);
        g
    }

    fn cover_test_shot() -> Shot {
        Shot{clip:"enemy_fire",p:V::new(380.,400.),v:V::new(3600.,0.),life:0.05,
            damage:6.,hostile:true,slow:false,knockback:0.,flight:BoltFlight::Normal}
    }

    fn fire_at_cover(g:&mut Game) {
        g.shots.push(cover_test_shot());
        g.step(0.05,0.,0.,0.,0.,false);
    }

    #[test] fn floor_accounting_records_actual_health_changes_not_attempts() {
        let mut g=cover_game();
        g.player=NAME_HEARTH;
        g.command("book");
        assert!(g.book_open);
        g.step(0.05,0.,0.,0.,0.,false);
        assert_eq!(g.floor_stats[0].seconds,0.);
        g.command("close_book");
        g.player=V::new(500.,400.);
        g.crates.push(CrateObj{p:V::new(438.,400.),hp:18.});
        fire_at_cover(&mut g);
        assert_eq!(g.floor_stats[0].lost_hp,0.);
        g.crates.clear();
        fire_at_cover(&mut g);
        fire_at_cover(&mut g);
        assert_eq!(g.floor_stats[0].lost_hp,6.);
        assert_eq!(g.hp,94.);
        g.active=1;
        g.command("active");
        assert_eq!(g.floor_stats[0].healed_hp,6.);
        assert_eq!(g.hp,100.);
        g.hp=4.;
        g.invuln=0.;
        fire_at_cover(&mut g);
        assert_eq!(g.mode,"dead");
        assert_eq!(g.floor_stats[0].lost_hp,10.);
        assert!((g.floor_stats[0].seconds-0.2).abs()<1e-6);
        g.step(0.05,0.,0.,0.,0.,false);
        assert!((g.floor_stats[0].seconds-0.2).abs()<1e-6);
        g.command("retry");
        assert!(g.floor_stats.iter().all(|f|f.seconds==0.&&f.lost_hp==0.&&f.healed_hp==0.));
    }

    #[test] fn stair_tick_is_counted_on_departure_floor_and_victory_freezes_it() {
        let mut g=cover_game();
        for floor in 1_usize..=3 {
            let boss=g.map.iter().position(|r|r.kind==BOSS).unwrap();
            g.enter(boss,V::new(480.,215.));
            g.enemies.clear();g.map[boss].cleared=true;g.door_delay=0.;
            g.step(0.05,0.,0.,0.,0.,false);
            assert!((g.floor_stats[floor-1].seconds-0.05).abs()<1e-6);
            assert!(g.floor_stats[floor..].iter().all(|f|f.seconds==0.));
        }
        assert_eq!(g.mode,"win");
        g.step(0.05,0.,0.,0.,0.,false);
        assert!(g.floor_stats.iter().all(|f|(f.seconds-0.05).abs()<1e-6));
        g.command("retry");
        assert!(g.floor_stats.iter().all(|f|f.seconds==0.));
    }

    #[test] fn first_projectile_of_a_volley_can_break_cover_for_the_next() {
        let mut g=cover_game();
        g.crates=vec![CrateObj{p:V::new(467.,400.),hp:18.},CrateObj{p:V::new(438.,400.),hp:6.}];
        g.shots=vec![cover_test_shot(),cover_test_shot()];
        g.step(0.05,0.,0.,0.,0.,false);
        assert_eq!(g.hp,100.);
        assert_eq!(g.crates.len(),1);
        assert_eq!(g.crates[0].hp,12.);
        assert_eq!(g.cover_hits.len(),2);
        assert!((g.cover_hits[0].x-418.).abs()<0.01);
        assert!((g.cover_hits[1].x-447.).abs()<0.01);
        g.step(0.05,0.,0.,0.,0.,false);
        assert!(g.cover_hits.is_empty(),"impact contact lasts one step");
    }

    #[test] fn first_intact_crate_stops_hostile_shots_until_broken() {
        let mut g=cover_game();
        g.crates=vec![CrateObj{p:V::new(535.,400.),hp:18.},CrateObj{p:V::new(438.,400.),hp:18.}];
        for hp in [12.,6.] {
            fire_at_cover(&mut g);
            assert_eq!(g.hp,100.,"crate before hero must absorb the shot");
            assert_eq!(g.crates[1].hp,hp);
            assert_eq!(g.crates[0].hp,18.);
            assert!(g.shots.is_empty());
        }
        fire_at_cover(&mut g);
        assert_eq!(g.hp,100.);
        assert_eq!(g.crates.len(),1);
        assert_eq!(g.pickups.iter().filter(|p|p.kind==0).count(),1);
        fire_at_cover(&mut g);
        assert_eq!(g.hp,94.);
        assert_eq!(g.crates[0].hp,18.,"a crate behind the hit hero is not struck");
        assert_eq!(g.pickups.iter().filter(|p|p.kind==0).count(),1);
    }

    #[test] fn a_crate_outside_the_shot_cannot_cover_the_hero() {
        let mut g=cover_game();
        g.crates.push(CrateObj{p:V::new(438.,423.),hp:18.});
        fire_at_cover(&mut g);
        assert_eq!(g.hp,94.);
        assert_eq!(g.crates[0].hp,18.);
    }

    #[test] fn projectile_checks_last_segment_without_exceeding_range() {
        let mut g=Game::default();g.command("start:123");
        g.enemies.clear();g.crates.clear();g.traps.clear();
        g.player=V::new(480.,400.);g.invuln=0.;
        let shot=|p:V,life:f32| Shot{clip:"enemy_fire",p,v:V::new(200.,0.),life,damage:6.,hostile:true,slow:false,knockback:0.,flight:BoltFlight::Normal};
        // With only 0.02 s of life, this shot reaches the hit radius during the final segment.
        g.shots.push(shot(V::new(460.,400.),0.02));
        let hp=g.hp;
        g.step(0.05,0.,0.,600.,400.,false);
        assert_eq!(g.hp,hp-6.);assert!(g.shots.is_empty());
        // A shot ending before the hit radius must not travel for the entire frame.
        g.invuln=0.;
        g.shots.push(shot(V::new(457.,400.),0.02));
        g.step(0.05,0.,0.,600.,400.,false);
        assert_eq!(g.hp,hp-6.);assert!(g.shots.is_empty());
    }

}

#[cfg(test)]
mod name_tests {
    use super::*;

    #[test]
    fn first_forge_conversation_matches_the_name_and_never_spends() {
        for (fate, line) in [("burn","одну кружку"),("return","позвала меня по имени"),("found","не решай сгоряча")] {
            let mut g=Game::default();
            g.command("start:1A");
            if fate!="found" {g.command("book");g.command(fate);}
            let forge=g.map.iter().position(|r|r.kind==MERCHANT).unwrap();
            g.enter(forge,V::new(480.,260.));
            g.loot=40;
            let before=(g.loot,g.hp,g.weapon,g.active,g.merchant_cost,g.map[forge].upgraded);
            g.command("talk_forge");
            assert!(g.message.starts_with("Кузнец:")&&g.message.contains(line),"wrong smith reply for {fate}: {}",g.message);
            assert_eq!((g.loot,g.hp,g.weapon,g.active,g.merchant_cost,g.map[forge].upgraded),before);
            g.player=V::new(120.,480.);
            let text=g.message.clone();
            g.command("talk_forge");
            assert_eq!(g.message,text);
            if fate=="return" {
                g.player=V::new(527.5,260.);
                g.command("talk_forge");
                assert!(g.message.starts_with("Кузнец:"));
                g.player=V::new(542.,260.);
                g.active=u8::MAX;
                g.command("talk_forge");
                assert!(!g.darya_gave_brew && g.message.contains("Фляга полна"));
                g.active=0;
                g.command("talk_forge");
                assert!(g.message.starts_with("Дарья:") && g.message.contains("Q"));
                assert_eq!(g.active,1);
                g.command("talk_forge");
                assert!(g.message.starts_with("Дарья:") && g.message.contains("стучала дважды"));
                assert_eq!(g.active,1);
            }
            g.floor=2;
            g.new_floor();
            let deep_forge=g.map.iter().position(|r|r.kind==MERCHANT).unwrap();
            g.enter(deep_forge,V::new(480.,260.));
            let text=g.message.clone();
            g.command("talk_forge");
            assert_eq!(g.message,text);
        }
    }

    #[test]
    fn darya_offers_a_single_combat_brew_in_the_first_forge() {
        for fate in ["return", "burn"] {
            let mut g = Game::default();
            g.command("start:1A");
            g.command("book");
            g.command(fate);
            g.command("talk_darya");
            assert_eq!(g.active, 0);
            let forge = g.map.iter().position(|r| r.kind == MERCHANT).unwrap();
            g.enter(forge, V::new(100., 400.));
            g.command("talk_darya");
            assert_eq!(g.active, 0);
            g.player = V::new(575., 260.);
            g.command("talk_darya");
            g.command("talk_darya");
            if fate == "return" {
                assert_eq!(g.active, 1);
                assert_eq!(g.merchant_cost, 4);
                g.hp = 50.;
                g.command("active");
                assert_eq!((g.active, g.hp, g.boost), (0, 70., 4.));
                g.enter(0, V::new(480.,400.));
                g.enter(forge, V::new(575.,260.));
                g.command("talk_darya");
                assert_eq!(g.active, 0);
            } else {
                assert_eq!(g.active, 0);
                assert_eq!(g.merchant_cost, 8);
            }
            g.floor = 2;
            g.new_floor();
            let shop = g.map.iter().position(|r| r.kind == MERCHANT).unwrap();
            g.enter(shop, V::new(575.,260.));
            g.command("talk_darya");
            assert_eq!(g.active, 0);
        }
    }

    #[test]
    fn named_fire_matches_damage_shown_and_both_choices_reach_final_stairs() {
        for (choice, expected) in [("burn", 12.0), ("return", 10.0)] {
            let mut g = Game::default();
            g.command("start:1A");
            g.command("book");
            g.command(choice);
            g.enemies.clear();
            g.spawn(0, V::new(530.,400.));
            g.step(0.,0.,0.,600.,400.,true);
            g.step(0.25,0.,0.,600.,400.,false);
            assert_eq!(g.hits[0].damage, expected);
            assert_eq!(g.current_damage(), expected);
            for floor in 1..=3 {
                assert_eq!(g.floor, floor);
                let boss = g.map.iter().position(|r|r.kind == BOSS).unwrap();
                let mut paths = vec![(0, Vec::new())];
                let mut seen = vec![false; g.map.len()];
                let route = loop {
                    let (room, path) = paths.pop().expect("boss reachable without locked doors");
                    if room == boss {break path}
                    if seen[room] {continue}
                    seen[room] = true;
                    for (dir, &next) in g.map[room].doors.iter().enumerate() {
                        if next >= 0 && !g.map[next as usize].locked {
                            let mut branch = path.clone();
                            branch.push(dir);
                            paths.push((next as usize, branch));
                        }
                    }
                };
                for dir in route {
                    g.map[g.room].cleared = true;
                    g.door_delay = 0.;
                    assert!(g.move_room(dir));
                }
                g.map[boss].cleared = true;
                g.enemies.clear();
                g.door_delay = 0.;
                g.player = V::new(480., 215.);
                g.step(0.,0.,0.,480.,180.,false);
            }
            assert_eq!(g.mode, "win");
        }
    }

    #[test]
    fn name_is_spent_once_and_only_at_the_first_hearth() {
        for (choice, other, cost) in [("burn", "return", 8), ("return", "burn", 4)] {
            let mut g = Game::default();
            g.command("start:1A");
            g.command(choice);
            assert_eq!(g.name_fate, "found");
            g.command("book");
            assert!(g.book_open);
            let t = g.time;
            g.step(0.05, 1., 0., 900., 400., true);
            assert_eq!(g.time, t);
            g.command("close_book");
            assert_eq!(g.name_fate, "found");
            g.command("book");
            g.command(choice);
            assert!(!g.book_open);
            g.command(choice);
            g.command(other);
            let map = g.map.clone();
            let shop = map.iter().position(|r| r.kind == MERCHANT).unwrap();
            g.enter(shop, V::new(480., 300.));
            assert_eq!(g.merchant_cost, cost);
            g.enter(0, V::new(480., 400.));
            g.command("book");
            assert!(!g.book_open);
            assert_eq!(g.name_fate, choice);
            assert_eq!(g.fire_multiplier(), if choice == "burn" {1.2} else {1.0});
            assert_eq!(g.map.iter().map(|r|r.doors).collect::<Vec<_>>(), map.iter().map(|r|r.doors).collect::<Vec<_>>());
            g.floor = 2;
            g.new_floor();
            assert_eq!(g.merchant_cost, 10);
            g.start(26);
            assert_eq!(g.name_fate, "found");
        }
    }
}

#[cfg(test)]
mod route_tests {
    use super::*;

    fn distance(g: &Game, kind: u8) -> Option<usize> {
        let mut q = std::collections::VecDeque::from([(0, 0)]);
        let mut seen = vec![false; g.map.len()];
        while let Some((id, d)) = q.pop_front() {
            if seen[id] { continue }
            seen[id] = true;
            if g.map[id].kind == kind { return Some(d) }
            for &n in &g.map[id].doors {
                if n >= 0 && !g.map[n as usize].locked {
                    q.push_back((n as usize, d + 1));
                }
            }
        }
        None
    }

    #[test]
    fn first_floor_shortcut_saves_two_rooms_without_locking_progress() {
        for seed in 0..128 {
            let mut g = Game::default();
            g.start(seed);
            assert_eq!(g.map[0].doors[1], -1);
            let detour = (distance(&g, MERCHANT).unwrap(), distance(&g, BOSS).unwrap());
            assert!(detour.0 >= 4 && detour.1 >= 4);
            g.command("book");
            g.command("close_book");
            assert_eq!(g.map[0].doors[1], -1);
            g.command("book");
            g.command("burn");
            assert_eq!((distance(&g, MERCHANT), distance(&g, BOSS)), (Some(detour.0), Some(detour.1)));
            assert_eq!(g.map[0].doors[1], -1);
            g.start(seed);
            g.command("book");
            g.command("return");
            let junction = g.map[0].doors[1];
            assert_eq!(junction, 3);
            assert_eq!(g.map[junction as usize].doors[3], 0);
            assert_eq!(g.map[0].doors[0], 1);
            assert_eq!((distance(&g, MERCHANT), distance(&g, BOSS)), (Some(detour.0-2), Some(detour.1-2)));
            g.door_delay = 0.;
            assert!(!g.move_room(1));
            g.map[0].cleared = true;
            assert!(g.move_room(1));
            assert_eq!(g.room, 3);
            g.map[3].cleared = true;
            assert!(!g.move_room(3));
            g.door_delay = 0.;
            assert!(g.move_room(3));
            assert_eq!((g.room, g.keys), (0, 0));
            g.start(seed);
            assert_eq!(g.map[0].doors[1], -1);
            assert_eq!(g.map[3].doors[3], -1);
        }
    }
}

#[cfg(test)]
mod ranged_tell_tests {
    use super::*;

    fn isolated(kind:u8)->Game {
        let mut g=Game::default();
        g.start(26);
        g.enemies.clear();
        g.player=V::new(600.,330.);
        g.spawn(kind,V::new(360.,330.));
        g.enemies[0].cd=0.;
        g
    }
    fn tick(g:&mut Game,dt:f32,dy:f32) {g.step(dt,0.,dy,480.,330.,false);}

    #[test]
    fn caster_holds_aim_and_the_book_freezes_the_windup() {
        let mut g=isolated(1);
        tick(&mut g,0.01,0.);
        assert!(g.shots.is_empty(),"the caster fired before the warning");
        let mark=g.enemies[0].windup.clone().unwrap();
        let p=g.enemies[0].p;
        g.book_open=true;
        tick(&mut g,1.,1.);
        assert_eq!(g.enemies[0].windup.as_ref().unwrap().remaining,mark.remaining);
        g.book_open=false;
        tick(&mut g,0.2,1.);
        assert!(g.shots.is_empty());
        assert!(g.player.y>350.);
        assert_eq!(mark.reach,645.);
        assert_eq!(g.enemies[0].p.sub(p).len(),0.);
        tick(&mut g,0.3,0.);
        assert_eq!(g.shots.len(),1);
        assert!(g.shots[0].v.unit().sub(mark.directions[0]).len()<0.001);
        assert_eq!(g.hp,100.);
        tick(&mut g,0.2,0.);
        assert_eq!(g.shots.len(),1);
    }

    #[test]
    fn reentering_a_room_does_not_restore_a_pending_shot() {
        let mut g=isolated(1);
        tick(&mut g,0.01,0.);
        assert!(g.enemies[0].windup.is_some());
        g.save_room();
        g.enter(0,V::new(600.,330.));
        assert!(g.enemies[0].windup.is_none());
        tick(&mut g,0.2,0.);
        assert!(g.shots.is_empty());
    }

    #[test]
    fn hit_interrupts_caster_but_boss_fan_is_fixed_until_death_or_fire() {
        let mut g=isolated(1);
        tick(&mut g,0.01,0.);
        Game::apply_hit(&mut g.enemies[0],1.,V::new(1.,0.),18.,false,&mut g.hits);
        assert!(g.enemies[0].windup.is_none());
        tick(&mut g,0.5,0.);
        assert!(g.shots.is_empty());

        let mut boss=isolated(3);
        tick(&mut boss,0.01,0.);
        let origin=boss.enemies[0].p;
        let mark=boss.enemies[0].windup.clone().unwrap();
        assert_eq!(mark.directions.len(),3);
        Game::apply_hit(&mut boss.enemies[0],1.,V::new(1.,0.),40.,false,&mut boss.hits);
        tick(&mut boss,0.25,1.);
        assert!(boss.shots.is_empty());
        assert_eq!(boss.enemies[0].p.sub(origin).len(),0.);
        tick(&mut boss,0.35,0.);
        assert_eq!(boss.shots.len(),3);
        for (shot,dir) in boss.shots.iter().zip(mark.directions) {
            assert!(shot.v.unit().sub(dir).len()<0.001);
        }

        let mut dying=isolated(3);
        tick(&mut dying,0.01,0.);
        Game::apply_hit(&mut dying.enemies[0],999.,V::new(1.,0.),40.,false,&mut dying.hits);
        tick(&mut dying,0.7,0.);
        assert!(dying.enemies.is_empty() && dying.shots.is_empty());
    }
}

#[cfg(test)]
mod melee_tell_tests {
    use super::*;

    fn isolated(kind:u8)->Game {
        let mut g=Game::default();
        g.start(26);
        // This synthetic encounter measures melee after the first fight has started.
        g.hearth_standoff=false;
        g.enemies.clear();
        g.player=V::new(510.,330.);
        g.spawn(kind,V::new(480.,330.));
        g.enemies[0].cd=0.;
        g
    }

    #[test]
    fn melee_warns_before_damage_and_will_not_track_around_the_enemy() {
        for kind in [0,2] {
            let mut g=isolated(kind);
            g.step(0.01,0.,0.,0.,0.,false);
            assert_eq!(g.hp,100.,"damage occurred without a warning");
            let mark=g.enemies[0].melee.clone().expect("melee warning");
            assert!(g.player.sub(mark.origin).len()<mark.radius);
            g.book_open=true;
            g.step(1.,0.,0.,0.,0.,false);
            assert_eq!(g.enemies[0].melee.as_ref().unwrap().remaining,mark.remaining);
            g.book_open=false;
            g.step(mark.duration+0.01,0.,0.,0.,0.,false);
            assert_eq!(g.hp,if kind==2 {90.}else{93.});
            assert!(g.enemies[0].melee.is_none());
            g.step(0.05,0.,0.,0.,0.,false);
            assert_eq!(g.hp,if kind==2 {90.}else{93.});

            let mut side=isolated(kind);
            side.step(0.01,0.,0.,0.,0.,false);
            let mark=side.enemies[0].melee.clone().unwrap();
            // The player stays within reach but sidesteps behind the fixed origin.
            side.player=mark.origin.add(mark.aim,-20.);
            side.step(mark.duration,0.,0.,0.,0.,false);
            assert_eq!(side.hp,100.);
        }
    }

    #[test]
    fn melee_interrupts_the_small_enemy_but_not_a_surviving_guard() {
        for kind in [0,2] {
            let mut g=isolated(kind);
            g.step(0.01,0.,0.,0.,0.,false);
            let mark=g.enemies[0].melee.clone().unwrap();
            Game::apply_hit(&mut g.enemies[0],2.,V::new(1.,0.),12.,false,&mut g.hits);
            assert_eq!(g.enemies[0].melee.is_some(),kind==2);
            if kind==2 {assert_eq!(g.enemies[0].p.sub(mark.origin).len(),0.);}
            Game::apply_hit(&mut g.enemies[0],999.,V::new(1.,0.),12.,false,&mut g.hits);
            g.step(0.6,0.,0.,0.,0.,false);
            assert!(g.enemies.is_empty());
            assert_eq!(g.hp,100.);
        }
    }
}

#[cfg(test)]
mod arena_tests {
    use super::*;

    fn fixture(pos:V)->Game {
        let mut g=Game::default();
        g.start(26);
        g.floor=3;
        g.new_floor();
        let boss=g.map.iter().position(|room|room.kind==BOSS).unwrap();
        g.enter(boss,pos);
        assert!(g.traps.is_empty(),"final room must not stack random traps with fissures");
        g.enemies[0].cd=0.;
        g
    }
    fn tick(g:&mut Game,dt:f32,mx:f32,my:f32) {
        g.step(dt,mx,my,0.,0.,false);
    }

    #[test]
    fn floor_fissure_has_real_safe_routes_and_real_impact() {
        let mut g=fixture(V::new(475.,380.));
        tick(&mut g,0.01,0.,0.);
        let mark=g.arena_strike.clone().expect("final boss must rupture the floor");
        assert!(!mark.active && !mark.vertical && mark.segments.iter().any(|r|r.contains(g.player)));
        assert!(g.shots.is_empty());
        assert_eq!(g.hp,100.);
        g.book_open=true;
        tick(&mut g,0.5,0.,0.);
        assert_eq!(g.arena_strike.as_ref().unwrap().remaining,mark.remaining);
        g.book_open=false;
        tick(&mut g,mark.remaining*0.5,0.,0.);
        assert_eq!(g.hp,100.);
        tick(&mut g,mark.remaining*0.5+0.02,0.,0.);
        assert_eq!(g.hp,88.);
        assert!(g.arena_strike.as_ref().unwrap().active);
        tick(&mut g,0.18,0.,0.);
        assert_eq!(g.hp,88.);
        tick(&mut g,0.25,0.,0.);
        assert!(g.arena_strike.is_none());

        for (pos,walk) in [(V::new(300.,380.),false),(V::new(475.,380.),true)] {
            let mut safe=fixture(pos);
            tick(&mut safe,0.01,0.,0.);
            let mark=safe.arena_strike.clone().unwrap();
            if walk {tick(&mut safe,0.4,0.,1.);}
            assert!(mark.segments.iter().all(|r|!r.contains(safe.player)));
            tick(&mut safe,mark.remaining,0.,0.);
            assert_eq!(safe.hp,100.);
        }
    }

    #[test]
    fn late_furnace_forks_without_retargeting_or_removing_salt() {
        let target=V::new(475.,370.);
        for vertical in [false,true] {
            let mut g=fixture(target);
            g.arena_turn=if vertical {3}else{0};
            g.enemies[0].hp=g.enemies[0].max*0.45;
            tick(&mut g,0.01,0.,0.);
            let mark=g.arena_strike.clone().unwrap();
            assert_eq!(mark.vertical,vertical);
            assert!(mark.duration>1.1,"Late furnace needs a longer double-band tell");
            assert!(mark.segments.iter().any(|r|r.contains(target)));
            let other=if vertical {V::new(220.,370.)}else{V::new(475.,519.)};
            assert!(mark.segments.iter().any(|r|r.contains(other)),"The second band must be distinct");
            for segment in &mark.segments {
                assert!(segment.x>=38. && segment.x+segment.w<=922. && segment.y>=108. && segment.y+segment.h<=558.);
                for lane in ARENA_LANES {
                    assert!((segment.x+segment.w)<=lane.x || (lane.x+lane.w)<=segment.x ||
                        (segment.y+segment.h)<=lane.y || (lane.y+lane.h)<=segment.y,"Salt cannot be hit");
                }
            }
            if !vertical {
                if let Some(dir)=std::env::var_os("PODPECHYE_ARENA_FIXTURE_DIR") {
                    let dir=std::path::PathBuf::from(dir);
                    std::fs::write(dir.join("fork-warning.json"),serde_json::to_vec(&g).unwrap()).unwrap();
                }
            }
            tick(&mut g,mark.remaining+0.01,0.,0.);
            assert_eq!(g.hp,88.);
            assert!(g.arena_strike.as_ref().unwrap().active);
            if !vertical {
                if let Some(dir)=std::env::var_os("PODPECHYE_ARENA_FIXTURE_DIR") {
                    let dir=std::path::PathBuf::from(dir);
                    std::fs::write(dir.join("fork-impact.json"),serde_json::to_vec(&g).unwrap()).unwrap();
                }
            }
            tick(&mut g,0.18,0.,0.);
            assert_eq!(g.hp,88.);
        }
        let mut g=fixture(target);
        g.enemies[0].hp=g.enemies[0].max*0.451;
        tick(&mut g,0.01,0.,0.);
        assert_eq!(g.arena_strike.as_ref().unwrap().duration,0.9);
        g.enemies[0].hp=10.;
        tick(&mut g,0.32,0.,1.);
        let mark=g.arena_strike.clone().unwrap();
        assert_eq!(mark.duration,0.9,"Crossing the threshold cannot change a shown attack");
        assert!(ARENA_LANES.iter().any(|lane|lane.contains(g.player)));
        tick(&mut g,mark.remaining+0.01,0.,0.);
        assert_eq!(g.hp,100.);
        let mut late=fixture(target);
        late.enemies[0].hp=50.;
        tick(&mut late,0.01,0.,0.);
        tick(&mut late,0.32,0.,1.);
        assert!(ARENA_LANES.iter().any(|lane|lane.contains(late.player)));
        assert!(late.arena_strike.as_ref().unwrap().segments.iter().all(|r|!r.contains(late.player)));
        let dt=late.arena_strike.as_ref().unwrap().remaining+0.01;
        tick(&mut late,dt,0.,0.);
        assert_eq!(late.hp,100.);
    }

    #[test]
    fn boss_alternates_axes_and_does_not_rupture_after_death() {
        let mut g=fixture(V::new(475.,380.));
        tick(&mut g,0.01,0.,0.);
        let before=g.arena_strike.as_ref().unwrap().clone();
        if let Some(dir)=std::env::var_os("PODPECHYE_ARENA_FIXTURE_DIR") {
            let dir=std::path::PathBuf::from(dir);
            std::fs::write(dir.join("warning.json"),serde_json::to_vec(&g).unwrap()).unwrap();
            tick(&mut g,before.remaining+0.01,0.,0.);
            std::fs::write(dir.join("impact.json"),serde_json::to_vec(&g).unwrap()).unwrap();
        }
        g.arena_strike=None;
        g.arena_turn=3;
        g.enemies[0].cd=0.;
        tick(&mut g,0.01,0.,0.);
        let second=g.arena_strike.clone().unwrap();
        assert!(second.vertical && second.segments.iter().any(|r|r.contains(g.player)));
        assert!(second.segments.iter().all(|r|!r.contains(V::new(475.,260.))));
        if let Some(dir)=std::env::var_os("PODPECHYE_ARENA_FIXTURE_DIR") {
            let dir=std::path::PathBuf::from(dir);
            std::fs::write(dir.join("vertical-warning.json"),serde_json::to_vec(&g).unwrap()).unwrap();
        }
        g.enemies[0].hp=0.;
        tick(&mut g,second.remaining+0.01,0.,0.);
        assert!(g.arena_strike.is_none() && g.map[g.room].cleared);
        let hp=g.hp;
        tick(&mut g,1.,0.,0.);
        assert_eq!(g.hp,hp);
    }
}

#[cfg(test)]
mod bell_ring_tests {
    use super::*;

    fn fixture(floor:u8, distance:f32)->Game {
        let mut g=Game::default();
        g.start(26);
        g.floor=floor;
        g.new_floor();
        let boss=g.map.iter().position(|room|room.kind==BOSS).unwrap();
        g.enter(boss,V::new(480.+distance,225.));
        if floor==2 {assert!(g.traps.is_empty());}
        g.enemies[0].cd=0.;
        g
    }
    fn tick(g:&mut Game,dt:f32,mx:f32) {
        g.step(dt,mx,0.,0.,0.,false);
    }

    #[test]
    fn bell_ring_hits_only_the_marked_band_once() {
        for (distance,hp) in [(35.,100.),(103.,90.),(181.,100.)] {
            let mut g=fixture(2,distance);
            tick(&mut g,0.01,0.);
            let ring=g.enemies[0].ring.clone().expect("Bell must begin with the ring");
            assert!(!ring.active);
            assert_eq!(g.hp,100.);
            assert_eq!(ring.contains(g.player),distance==103.);
            Game::apply_hit(&mut g.enemies[0],2.,V::new(1.,0.),52.,false,&mut g.hits);
            assert!(g.enemies[0].p.sub(ring.center).len()<0.001);
            g.book_open=true;
            tick(&mut g,0.4,0.);
            assert_eq!(g.enemies[0].ring.as_ref().unwrap().remaining,ring.remaining);
            g.book_open=false;
            tick(&mut g,ring.remaining+0.01,0.);
            assert!(g.enemies[0].ring.as_ref().unwrap().active);
            assert_eq!(g.hp,hp);
            g.invuln=0.;
            tick(&mut g,0.16,0.);
            assert_eq!(g.hp,hp,"the active visual phase cannot damage again");
            tick(&mut g,0.20,0.);
            assert!(g.enemies[0].ring.is_none());
        }
    }

    #[test]
    fn late_echo_warns_before_hitting_only_the_center_once() {
        for (distance,leave,expected) in [(35.,false,92.),(35.,true,100.),(182.,false,100.)] {
            let mut g=fixture(2,distance);
            g.enemies[0].hp=g.enemies[0].max*0.40;
            tick(&mut g,0.01,0.);
            tick(&mut g,0.87,0.);
            assert_eq!(g.hp,100.,"first ring still spares both initial positions");
            tick(&mut g,0.34,0.);
            let echo=g.enemies[0].ring.clone().expect("late Bell owes a second warning");
            assert!(echo.echo&&!echo.echo_armed&&!echo.active&&echo.remaining>=0.7);
            assert_eq!((echo.inner,echo.outer),(0.,86.));
            tick(&mut g,0.35,if leave {1.} else {0.});
            assert_eq!(g.hp,100.,"warning must be safe");
            tick(&mut g,0.43,0.);
            assert_eq!(g.hp,expected);
            g.invuln=0.;
            tick(&mut g,0.15,0.);
            assert_eq!(g.hp,expected,"a lingering flash may not deal extra damage");
            tick(&mut g,0.20,0.);
            assert!(g.enemies[0].ring.is_none(),"there is no third hit");
        }
    }

    #[test]
    fn late_echo_is_locked_on_first_warning_and_cancels_when_the_bell_dies() {
        let mut g=fixture(2,35.);
        tick(&mut g,0.01,0.);
        g.enemies[0].hp=g.enemies[0].max*0.4;
        tick(&mut g,0.87,0.);
        tick(&mut g,0.34,0.);
        assert!(g.enemies[0].ring.is_none(),"the low-health combo never starts without the new warning");
        g.enemies[0].bell_rung=false;
        g.enemies[0].cd=0.;
        tick(&mut g,0.01,0.);
        tick(&mut g,0.87,0.);
        tick(&mut g,0.34,0.);
        assert!(g.enemies[0].ring.as_ref().is_some_and(|r|r.outer==86.));
        Game::apply_hit(&mut g.enemies[0],999.,V::new(1.,0.),0.,false,&mut g.hits);
        tick(&mut g,0.79,0.);
        assert_eq!(g.hp,100.);
        assert!(g.enemies.is_empty());
    }

    #[test]
    fn bell_keeps_threatening_a_player_outside_swipe_range() {
        let mut g=fixture(2,180.);
        g.enemies[0].bell_rung=true;
        tick(&mut g,0.01,0.);
        assert!(g.enemies[0].ring.is_none()&&g.enemies[0].melee.is_none());
        g.enemies[0].cd=-1.3;
        tick(&mut g,0.01,0.);
        assert!(g.enemies[0].ring.is_some());
    }

    #[test]
    fn bell_has_two_walk_outs_alternates_swipe_and_cancels_on_death() {
        for direction in [-1.,1.] {
            let mut g=fixture(2,103.);
            tick(&mut g,0.01,0.);
            tick(&mut g,0.31,direction);
            tick(&mut g,0.60,0.);
            assert_eq!(g.hp,100.);
        }
        let mut g=fixture(2,35.);
        tick(&mut g,0.01,0.);
        tick(&mut g,0.88,0.);
        tick(&mut g,0.34,0.);
        tick(&mut g,0.66,0.);
        let swipe=g.enemies[0].melee.clone().expect("next close-range attack must be a swipe");
        tick(&mut g,swipe.duration+0.01,0.);
        assert_eq!(g.hp,90.);
        tick(&mut g,0.57,0.);
        assert!(g.enemies[0].ring.is_some());
        let mut dead=fixture(2,100.);
        tick(&mut dead,0.01,0.);
        Game::apply_hit(&mut dead.enemies[0],999.,V::new(1.,0.),15.,false,&mut dead.hits);
        tick(&mut dead,0.90,0.);
        assert_eq!(dead.hp,100.);
        assert!(dead.enemies.is_empty() && dead.map[dead.room].cleared);
        let mut first=fixture(1,35.);
        tick(&mut first,0.01,0.);
        assert!(first.enemies[0].ring.is_none() && first.enemies[0].melee.is_some());
    }
}

#[cfg(test)]
mod sluice_charge_tests {
    use super::*;

    fn boss_at(distance:f32)->Game {
        let mut game=Game::default();
        game.start(26);
        let boss=game.map.iter().position(|room|room.kind==BOSS).unwrap();
        game.enter(boss,V::new(480.+distance,225.));
        game.traps.clear();
        game.enemies[0].cd=0.;
        game
    }
    fn ticks(game:&mut Game,n:usize,x:f32,y:f32) {
        for _ in 0..n {game.step(1./60.,x,y,0.,0.,false);}
    }
    fn charge(game:&Game)->serde_json::Value {
        serde_json::to_value(&game.enemies[0]).unwrap()["charge"].clone()
    }

    #[test]
    fn sluice_uses_a_committed_charge_at_midrange() {
        let mut game=boss_at(116.);
        ticks(&mut game,1,0.,0.);
        let windup=charge(&game);
        assert_eq!(windup["phase"],"warning","the Sluice Guard needs a fixed charge of its own");
        ticks(&mut game,21,0.,1.);
        let locked=charge(&game);
        assert_eq!(locked["origin"],windup["origin"]);
        assert_eq!(locked["end"],windup["end"]);
        assert_eq!(locked["phase"],"warning");
        ticks(&mut game,80,0.,0.);
        assert_eq!(game.hp,100.,"sidestepping the marked corridor must avoid the hit");
        assert!(game.enemies[0].p.x > 630.,"the guard itself should travel along the marker");
    }

    #[test]
    fn sluice_charges_hit_once_and_nearby_players_can_still_bait_a_swipe() {
        let mut game=boss_at(96.);
        ticks(&mut game,1,0.,0.);
        assert_eq!(charge(&game)["phase"],"warning");
        ticks(&mut game,66,0.,0.);
        assert_eq!(game.hp,90.);
        game.invuln=0.;
        ticks(&mut game,30,0.,0.);
        assert_eq!(game.hp,90.,"recovery cannot touch the player again");
        let mut nearby=boss_at(32.);
        ticks(&mut nearby,1,0.,0.);
        assert!(nearby.enemies[0].melee.is_some());
        assert!(charge(&nearby).is_null());
    }
    #[test]
    fn sluice_recovery_rewards_a_real_sidestep_then_axe_hit() {
        let mut game=boss_at(116.);
        ticks(&mut game,1,0.,0.);
        ticks(&mut game,32,1.,1.);
        for _ in 0..100 {
            if charge(&game)["phase"]=="recovery" {break}
            ticks(&mut game,1,0.,0.);
        }
        assert_eq!(game.hp,100.,"sidestep must avoid the rush");
        assert_eq!(charge(&game)["phase"],"recovery");
        let target=game.enemies[0].p;
        let before=game.enemies[0].hp;
        let base=game.current_damage();
        for _ in 0..22 {
            game.step(1./60.,0.,0.,target.x,target.y,true);
            if let Some(hit)=game.hits.first() {
                assert!(hit.counter);
                assert_eq!(hit.damage,base*1.25);
                assert_eq!(game.enemies[0].hp,before-base*1.25);
                return
            }
        }
        panic!("ordinary axe swing should reach the recovering guard from the sidestep");
    }

    #[test]
    fn only_hits_during_sluice_recovery_get_the_bonus_even_for_bolts() {
        for (phase,remaining,bonus) in [
            (ChargePhase::Warning,0.30,false),
            (ChargePhase::Rush,0.10,false),
            (ChargePhase::Recovery,0.30,true),
            (ChargePhase::Recovery,0.,false),
        ] {
            let mut game=boss_at(116.);
            let target=game.enemies[0].p;
            let mut charge=SluiceCharge::new(target,V::new(1.,0.)).unwrap();
            charge.phase=phase;charge.remaining=remaining;
            game.enemies[0].charge=Some(charge);
            // A heavy bolt that already hit an ordinary enemy still stops
            // on this guard. Its existing second-target scale is applied once.
            let origin=target.add(V::new(-50.,0.),1.);
            let mut bolt=Shot{clip:"bolt",p:target,v:V::new(570.,0.),life:1.,
                damage:16.,hostile:false,slow:false,knockback:0.,flight:BoltFlight::Passed(u32::MAX)};
            Game::heavy_contacts(&mut bolt,origin,&mut game.enemies,&mut [],&mut game.hits);
            let hit=&game.hits[0];
            assert!(hit.through);
            assert_eq!(hit.counter,bonus);
            let base=16.*HEAVY_FOLLOW_THROUGH;
            assert_eq!(hit.damage,if bonus {base*1.25}else{base});
            assert_eq!(game.enemies[0].charge.as_ref().unwrap().remaining,remaining);
            assert_eq!(bolt.life,0.);
        }
        let mut other=boss_at(116.);
        other.enemies[0].kind=3;
        Game::apply_hit(&mut other.enemies[0],10.,V::new(1.,0.),0.,false,&mut other.hits);
        assert!(!other.hits[0].counter);
        assert_eq!(other.hits[0].damage,10.);
    }

    #[test]
    fn sluice_charge_is_bounded_and_cleared_when_the_encounter_ends() {
        let wall=SluiceCharge::new(V::new(820.,260.),V::new(1.,0.)).unwrap();
        assert_eq!(wall.end.x,906.);
        assert!(SluiceCharge::new(V::new(885.,260.),V::new(1.,0.)).is_none());
        let mut game=boss_at(116.);
        ticks(&mut game,1,0.,0.);
        assert!(game.enemies[0].charge.is_some());
        let room=game.room;
        let spawn=game.player;
        game.save_room();
        game.enter(room,spawn);
        assert!(game.enemies[0].charge.is_none());
        game.enemies[0].cd=0.;
        ticks(&mut game,1,0.,0.);
        assert!(game.enemies[0].charge.is_some());
        Game::apply_hit(&mut game.enemies[0],999.,V::new(1.,0.),0.,false,&mut game.hits);
        ticks(&mut game,45,0.,0.);
        assert_eq!(game.hp,100.);
        assert!(game.enemies.is_empty());
    }

}

#[cfg(test)]
mod salt_bend_tests {
    use super::*;
    #[test]
    fn detour_has_two_distinct_formations_without_door_spawn_collisions() {
        let mut g = Game::default();
        let arrivals = [V::new(480.,485.), V::new(115.,333.), V::new(480.,185.), V::new(845.,333.)];
        for seed in 0..128 {
            g.start(seed);
            g.enter(1, arrivals[0]);
            assert_eq!(g.enemies.iter().map(|e| e.kind).collect::<Vec<_>>(),[0,1,0,1]);
            assert!(g.enemies.iter().filter(|e| e.kind==1).all(|e| e.p.x >= 628.),
                    "salt canopy ranged foes must start on the right (seed {seed})");
            assert!(g.enemies.iter().filter(|e| e.kind==0).all(|e| e.p.x < 550.));
            assert!(g.traps.is_empty());
            assert!(g.enemies.iter().all(|e| arrivals.iter().all(|a| e.p.sub(*a).len() >= 95.)));
            g.enter(2, arrivals[1]);
            assert_eq!(g.enemies.iter().map(|e| e.kind).collect::<Vec<_>>(),[0,1,0]);
            assert!(g.enemies[0].p.x < 300. && g.enemies[2].p.x > 660.);
            assert!((g.enemies[1].p.x-480.).abs() < 26. && g.enemies[1].p.y > 274.);
            assert_eq!(g.traps.len(),2);
            assert!(g.enemies.iter().all(|e| arrivals.iter().all(|a| e.p.sub(*a).len() >= 95.)));
        }
    }
}


#[cfg(test)]
mod junction_entry_tests {
    use super::*;

    #[test]
    fn fresh_junction_is_clear_of_all_arrival_points_on_either_route() {
        let arrivals = [V::new(480.,485.), V::new(115.,333.), V::new(480.,185.), V::new(845.,333.)];
        for seed in std::iter::once(0x1a).chain(0..512) {
            let mut g = Game::default();
            g.start(seed);
            g.enter(dungeon::PIER_JUNCTION,arrivals[2]);
            let north: Vec<_> = g.enemies.iter().map(|e| (e.kind,e.p.x,e.p.y)).collect();
            assert_eq!(north.iter().map(|e|e.0).collect::<Vec<_>>(),[0,1,0,1]);
            let mut rng=Rng(seed^0xA0761D6478BD642F^3u64.wrapping_mul(0xE7037ED1A0B428DB));
            let raw: Vec<_> = (0..4).map(|_| V::new(190.+rng.float()*580.,175.+rng.float()*105.)).collect();
            for (i,e) in g.enemies.iter().enumerate() {
                assert!(arrivals.iter().all(|a|e.p.sub(*a).len()>=105.),
                        "junction seed {seed:X} has foe at {:?} next to a door approach",e.p);
                if arrivals.iter().all(|a|raw[i].sub(*a).len()>=105.) {
                    assert_eq!((e.p.x,e.p.y),(raw[i].x,raw[i].y),"unaffected foe was moved");
                } else {
                    assert!(g.enemies.iter().enumerate().all(|(j,other)|j==i||e.p.sub(other.p).len()>=47.),
                        "relocated foe overlaps an enemy");
                }
            }
            let expected_crates=[200.+rng.float()*160.,200.+rng.float()*160.];
            assert_eq!(g.crates.iter().map(|c|c.p.y).collect::<Vec<_>>(),expected_crates);
            g.start(seed);
            g.command("book");
            g.command("return");
            g.enter(dungeon::PIER_JUNCTION,arrivals[1]);
            assert_eq!(north,g.enemies.iter().map(|e| (e.kind,e.p.x,e.p.y)).collect::<Vec<_>>());
        }
    }
}

#[cfg(test)]
mod retry_tests {
    use super::*;
    #[test]
    fn result_award_is_exact_even_at_the_reserve_cap() {
        for (win, before, loot, expected) in [(false,31,11,5),(true,999_997,6,2),(true,70,0,0)] {
            let mut g=Game::default();
            g.start(0x1A);
            g.bank=before;
            g.loot=loot;
            g.finish(win);
            let report=serde_json::to_value(&g).unwrap();
            assert_eq!(report["result_award"],expected,"show what was actually transferred");
            assert_eq!((g.bank,g.loot),(before+expected,0));
            g.start(0x1A);
            assert_eq!(serde_json::to_value(&g).unwrap()["result_award"],0);
        }
    }
    #[test]
    fn completed_attempt_can_retry_original_map_and_clears_run_state_once() {
        let mut g = Game::default();
        g.command("retry");
        assert_eq!(g.mode,"hub");
        g.bank=18;
        g.rank=2;
        g.command("start:FC1A");
        let initial=g.map.clone();
        let first:Vec<_>=g.enemies.iter().map(|e|(e.kind,e.p.x,e.p.y)).collect();
        g.command("book");
        g.command("return");
        g.active=2;
        g.loot=13;
        g.command("retry");
        assert_eq!(g.name_fate,"return");
        assert_eq!(g.loot,13);
        g.finish(false);
        assert_eq!(g.bank,24);
        g.command("retry");
        assert_eq!(g.mode,"run","The defeat action must start the same seed immediately");
        assert_eq!(g.seed_text,"000000000000FC1A");
        assert_eq!(g.map,initial);
        assert_eq!(first,g.enemies.iter().map(|e|(e.kind,e.p.x,e.p.y)).collect::<Vec<_>>());
        assert_eq!((g.bank,g.rank,g.loot,g.active),(24,2,0,0));
        assert_eq!((g.floor,g.room,g.name_fate,g.time),(1,0,"found",0.));
        g.command("book");
        g.command("burn");
        g.loot=11;
        g.active=1;
        g.finish(true);
        assert_eq!((g.bank,g.result_award),(35,11));
        g.command("retry");
        assert_eq!(g.mode,"run","Victory must start the same seed without returning to menu");
        assert_eq!(g.seed_text,"000000000000FC1A");
        assert_eq!(g.map,initial);
        assert_eq!(first,g.enemies.iter().map(|e|(e.kind,e.p.x,e.p.y)).collect::<Vec<_>>());
        assert_eq!((g.bank,g.rank,g.loot,g.active,g.result_award),(35,2,0,0,0));
        assert_eq!((g.floor,g.room,g.name_fate,g.time,g.release_id),(1,0,"found",0.,0));
        assert!(g.hearth_shelter().is_some());
        g.command("retry");
        assert_eq!((g.bank,g.result_award),(35,0),"Repeat within a live run must do nothing");
        g.command("book");
        g.command("return");
        assert_eq!(g.name_fate,"return");
    }
}

#[cfg(test)]
mod cache_choice_tests {
    use super::*;

    #[test]
    fn cache_keeps_weapon_separate_and_never_auto_grabs_a_choice() {
        let mut g=Game::default();
        g.command("start:1A");
        let index=g.map.iter().position(|r|r.kind==TREASURE).unwrap();
        g.enter(index,V::new(410.,350.));
        assert_eq!(g.pickups.iter().filter(|p|p.weapon.is_some()).count(),1);
        assert!(g.pickups.iter().all(|p| p.kind!=2 && p.kind!=3),"Cache options cannot be walk-over drops");
        g.step(0.02,0.,0.,0.,0.,false);
        assert_eq!((g.passive,g.active),(0,0));
        g.player=V::new(480.,270.);
        let weapon=g.pickups.iter().find_map(|p|p.weapon).unwrap();
        g.command("interact");
        assert_eq!(g.weapon,weapon);
    }

    #[test]
    fn only_one_cache_reward_and_no_farming_across_revisits() {
        for (x,expected) in [(410.,(1,0)),(550.,(0,1))] {
            let mut g=Game::default();
            g.command("start:AB");
            let index=g.map.iter().position(|r|r.kind==TREASURE).unwrap();
            g.enter(index,V::new(480.,450.));
            g.command("talk_forge");
            assert_eq!((g.passive,g.active),(0,0));
            g.player=V::new(x,350.);
            g.command("talk_forge");
            assert_eq!((g.passive,g.active),expected,"F near the chosen reward grants it");
            g.player=V::new(960.-x,350.);
            g.command("talk_forge");
            assert_eq!((g.passive,g.active),expected);
            g.enter(0,V::new(480.,400.));
            g.enter(index,V::new(960.-x,350.));
            g.command("talk_forge");
            assert_eq!((g.passive,g.active),expected,"Returning cannot refill supplies");
            g.start(0xAB);
            g.enter(index,V::new(960.-x,350.));
            g.command("talk_forge");
            assert_ne!((g.passive,g.active),expected,"Fresh attempt can choose the other reward");
            assert_eq!(g.passive+g.active,1);
            g.floor=2;
            g.new_floor();
            let next_cache=g.map.iter().position(|r|r.kind==TREASURE).unwrap();
            g.enter(next_cache,V::new(x,350.));
            g.command("talk_forge");
            assert_eq!((g.passive,g.active),(1,1),"Another floor has a fresh cache");
        }
    }

    #[test]
    fn cache_preserves_existing_caps_and_does_not_consume_unusable_brew() {
        let mut g=Game::default();
        g.command("start:1A");
        let index=g.map.iter().position(|r|r.kind==TREASURE).unwrap();
        g.enter(index,V::new(550.,350.));
        g.passive=12;
        g.active=u8::MAX;
        g.command("talk_forge");
        assert_eq!(g.active,u8::MAX);
        assert_eq!(g.loot,0);
        g.player=V::new(410.,350.);
        g.command("talk_forge");
        assert_eq!(g.passive,12);
        assert_eq!(g.loot,1);
        g.command("talk_forge");
        assert_eq!(g.loot,1);
    }
}

#[cfg(test)]
mod ember_trial_tests {
    use super::*;
    const POS: V = V::new(733.,224.);

    fn cellar(floor: u8) -> (Game,usize) {
        let mut g=Game::default();
        g.command("start:1A");
        g.floor=floor;
        g.new_floor();
        let room=g.map.iter().position(|r|r.kind==TREASURE).unwrap();
        g.enter(room,V::new(480.,450.));
        (g,room)
    }

    #[test]
    fn trial_requires_explicit_nearby_start_and_keeps_cache_weapon() {
        let (mut g,room)=cellar(3);
        assert!(g.map[room].cleared);
        g.command("talk_forge");
        assert!(g.enemies.is_empty());
        g.player=POS;
        g.step(0.01,0.,0.,0.,0.,false);
        assert!(g.enemies.is_empty());
        let weapon_count=g.pickups.iter().filter(|p|p.weapon.is_some()).count();
        g.command("talk_forge");
        assert_eq!(g.enemies.len(),2,"F must open the optional fight");
        assert!(g.enemies.iter().all(|e|e.p.sub(g.player).len()>120.));
        assert!(g.enemies.iter().all(|e|e.p.sub(V::new(480.,224.)).len()>110.),"Treasure chest must not cover either warning at spawn");
        assert!(!g.map[room].cleared);
        assert_eq!(g.pickups.iter().filter(|p|p.weapon.is_some()).count(),weapon_count);
        let exit=g.map[room].doors.iter().position(|&door|door>=0).unwrap();
        g.door_delay=0.;
        assert!(!g.move_room(exit));
        g.command("talk_forge");
        assert_eq!(g.enemies.len(),2);
        let (mut early,_)=cellar(2);
        early.player=POS;
        early.command("talk_forge");
        assert!(early.enemies.is_empty());
    }

    #[test]
    fn trial_pays_eight_on_survival_once_and_persists_spent_on_revisit() {
        let (mut g,room)=cellar(3);
        g.player=POS;
        g.command("talk_forge");
        assert!(!g.map[room].cleared,"Trial never started");
        let before=g.loot;
        for e in &mut g.enemies {e.hp=0.;}
        g.step(0.01,0.,0.,0.,0.,false);
        assert_eq!(g.loot,before+8);
        assert!(g.map[room].cleared);
        assert!(!g.pickups.iter().any(|p|p.kind==0&&p.amount==3),"Do not duplicate standard room-clear loot");
        let exit=g.map[room].doors.iter().position(|&door|door>=0).unwrap();
        g.door_delay=0.;
        assert!(g.move_room(exit));
        g.enter(room,POS);
        g.command("talk_forge");
        g.step(0.01,0.,0.,0.,0.,false);
        assert_eq!(g.loot,before+8);
        assert!(g.enemies.is_empty());
    }

    #[test]
    fn brew_prize_commits_on_g_and_pays_after_survival_once() {
        let (mut g,room)=cellar(3);
        g.active=2;g.loot=9;
        g.command("tune");
        assert!(g.enemies.is_empty(),"G far from the brazier must not start anything");
        g.player=POS;g.command("tune");
        assert_eq!(g.enemies.len(),2,"G near the brazier must start its brew-prize challenge");
        assert_eq!((g.loot,g.active),(9,2),"no award before combat");
        g.command("talk_forge");g.command("tune");
        assert_eq!(g.enemies.len(),2,"don't switch or duplicate the trial while it is running");
        for e in &mut g.enemies {e.hp=0.;}
        g.step(0.01,0.,0.,0.,0.,false);
        assert_eq!((g.loot,g.active),(13,3));
        assert!(g.map[room].cleared);
        g.command("tune");g.command("talk_forge");
        g.step(0.01,0.,0.,0.,0.,false);
        assert_eq!((g.loot,g.active),(13,3));
        assert!(g.enemies.is_empty());
        let exit=g.map[room].doors.iter().position(|&door|door>=0).unwrap();
        g.door_delay=0.;assert!(g.move_room(exit));
        g.enter(room,POS);
        assert_eq!(g.ember_trial_offer().unwrap().status,"done");
        g.command("tune");
        assert_eq!((g.loot,g.active),(13,3));
        assert!(g.enemies.is_empty());
    }

    #[test]
    fn a_full_bottle_blocks_brew_start_and_never_wastes_a_locked_prize() {
        let (mut g,room)=cellar(3);
        g.player=POS;g.active=u8::MAX;g.command("tune");
        assert!(!g.ember_trial_offer().unwrap().brew_available);
        assert!(g.enemies.is_empty()&&g.map[room].cleared);
        g.command("talk_forge");
        assert_eq!(g.enemies.len(),2,"F remains available with a full bottle");
        let (mut midway,room)=cellar(3);
        midway.player=POS;midway.active=u8::MAX-1;midway.command("tune");
        assert_eq!(midway.enemies.len(),2);
        midway.active=u8::MAX;
        for e in &mut midway.enemies {e.hp=0.;}
        let before=midway.loot;
        midway.step(0.01,0.,0.,0.,0.,false);
        assert_eq!((midway.loot,midway.active),(before+8,u8::MAX));
        assert!(midway.map[room].cleared);
    }

    #[test]
    fn failure_pays_nothing_and_new_run_can_attempt_again() {
        let (mut g,room)=cellar(3);
        g.player=POS;
        g.command("talk_forge");
        assert_eq!(g.enemies.len(),2);
        for e in &mut g.enemies {e.hp=0.;}
        g.hp=0.;
        g.step(0.01,0.,0.,0.,0.,false);
        assert_eq!(g.mode,"dead");
        assert_eq!(g.bank,0);
        g.command("retry");
        g.floor=3;
        g.new_floor();
        g.enter(room,POS);
        g.command("talk_forge");
        assert_eq!(g.enemies.len(),2);
    }
}

#[cfg(test)]
mod hearth_standoff_tests {
    use super::*;

    #[test]
    fn first_hearth_waits_without_timer_and_book_preserves_it() {
        let mut g=Game::default();
        g.command("start:1A");
        let origin:Vec<(f32,f32)>=g.enemies.iter().map(|e|(e.p.x,e.p.y)).collect();
        for _ in 0..480 {g.step(1./60.,0.,0.,0.,0.,false);}
        assert_eq!(g.enemies.iter().map(|e|(e.p.x,e.p.y)).collect::<Vec<_>>(),origin,"Visible enemies must hold while the player waits");
        assert!(g.shots.is_empty() && g.hp==100. && !g.map[0].cleared && g.pickups.is_empty());
        g.command("book");
        assert!(g.book_open);
        g.command("return");
        for _ in 0..120 {g.step(1./60.,0.,0.,0.,0.,false);}
        assert_eq!(g.enemies.iter().map(|e|(e.p.x,e.p.y)).collect::<Vec<_>>(),origin);
        assert_eq!(g.name_fate,"return");
        assert_eq!(g.hp,100.);
    }

    #[test]
    fn leaving_or_attacking_ends_standoff_for_this_attempt_only() {
        for foot_exit in [true,false] {
            let mut g=Game::default();
            g.command("start:1A");
            let original=g.enemies[0].p;
            if foot_exit {
                for _ in 0..32 {g.step(1./60.,0.,-1.,0.,0.,false);}
                assert!(g.player.y<300.);
            }else{
                g.step(1./60.,0.,0.,original.x,original.y,true);
                assert!(g.attacking,"The first attack must actually swing");
            }
            assert!(g.enemies[0].p.sub(original).len()>0.);
            g.player=V::new(480.,400.);
            let moved=g.enemies[0].p;
            g.step(0.05,0.,0.,0.,0.,false);
            assert!(g.enemies[0].p.sub(moved).len()>0.,"Returning cannot suspend a live fight");
            g.start(0x1A);
            let fresh=g.enemies[0].p;
            g.step(0.05,0.,0.,0.,0.,false);
            assert!(g.enemies[0].p.sub(fresh).len()<0.001,"Only a fresh attempt restores the standoff");
        }
    }
}

#[cfg(test)]
mod frost_wand_tests {
    use super::*;

    fn fixture(kind:u8)->Game {
        let mut g=Game::default();
        g.command("start:1A");
        g.hearth_standoff=false;
        g.player=V::new(480.,455.);
        g.enemies.clear();
        g.crates.clear();
        g.spawn(kind,V::new(480.,252.));
        g.enemies[0].hp=250.;
        g.enemies[0].cd=30.;
        g
    }

    fn shot(g:&mut Game,index:usize,clip:&'static str)->f32 {
        let target=g.enemies[index].p;
        g.shots.push(Shot{clip,p:target.add(V::new(0.,1.),10.),v:V::new(0.,-490.),life:0.1,damage:8.,hostile:false,slow:true,knockback:0.,flight:BoltFlight::Normal});
        g.step(0.04,0.,0.,0.,0.,false);
        g.hits.last().map_or(0.,|h|h.damage)
    }

    #[test]
    fn frost_followup_applies_once_to_the_same_target_then_rearms() {
        let mut g=fixture(0);
        assert_eq!(shot(&mut g,0,"ice"),8.);
        assert_eq!(shot(&mut g,0,"ice"),10.,"The second ice shot on a marked enemy must shatter");
        assert_eq!(g.hits.len(),1);
        assert_eq!(shot(&mut g,0,"ice"),8.);
        assert_eq!(shot(&mut g,0,"ice"),10.);
        assert_eq!(g.enemies[0].hp,214.);
    }

    #[test]
    fn frost_is_not_generic_slow_and_does_not_cover_bosses_or_expired_marks() {
        let mut g=fixture(0);
        assert_eq!(shot(&mut g,0,"wisp"),8.);
        assert_eq!(shot(&mut g,0,"ice"),8.);
        g.step(1.28,0.,0.,0.,0.,false);
        assert_eq!(shot(&mut g,0,"ice"),8.);
        assert_eq!(shot(&mut g,0,"wisp"),8.);
        assert_eq!(shot(&mut g,0,"ice"),10.);
        for kind in [2,3] {
            let mut boss=fixture(kind);
            assert_eq!(shot(&mut boss,0,"ice"),8.);
            assert_eq!(shot(&mut boss,0,"ice"),8.);
            assert!(boss.enemies[0].slow>0.);
        }
    }

    #[test]
    fn frost_does_not_jump_targets_or_shatter_through_a_crate() {
        let mut g=fixture(0);
        g.spawn(0,V::new(640.,285.));
        g.enemies[1].cd=30.;
        assert_eq!(shot(&mut g,0,"ice"),8.);
        assert_eq!(shot(&mut g,1,"ice"),8.);
        let target=g.enemies[0].p;
        g.crates.push(CrateObj{p:target.add(V::new(0.,1.),43.),hp:100.});
        let start=target.add(V::new(0.,1.),60.);
        g.shots.push(Shot{clip:"ice",p:start,v:V::new(0.,-490.),life:0.25,damage:8.,hostile:false,slow:true,knockback:0.,flight:BoltFlight::Normal});
        g.step(0.06,0.,0.,0.,0.,false);
        assert_eq!(g.crates[0].hp,92.);
        assert!(g.hits.is_empty());
        g.crates.clear();
        assert_eq!(shot(&mut g,0,"ice"),10.);
        assert_eq!(shot(&mut g,1,"ice"),10.);
    }
}

#[cfg(test)]
mod heavy_crossbow_tests {
    use super::*;

    fn setup(variant:u8, targets:&[(u8,f32)], crate_x:Option<f32>)->Game {
        let mut g=Game::default();
        g.command("start:1A");
        g.hearth_standoff=false;
        g.player=V::new(220.,333.);
        g.enemies.clear();
        g.crates.clear();
        for &(kind,x) in targets {
            g.spawn(kind,V::new(x,333.));
            let e=g.enemies.last_mut().unwrap();
            e.hp=250.;e.max=250.;e.cd=99.;e.slow=99.;
        }
        if let Some(x)=crate_x {g.crates.push(CrateObj{p:V::new(x,333.),hp:100.});}
        let w=Weapon::new(2,variant,1);
        g.equip(w,w.magazine,0.);
        g.attack=0.;
        g.step(0.,0.,0.,880.,333.,true);
        g.step(0.17,0.,0.,880.,333.,false);
        assert_eq!(g.release_id,1);
        assert_eq!(g.ammo,w.magazine-1);
        g
    }

    fn tick(g:&mut Game,dt:f32)->Vec<(u32,f32)> {
        g.step(dt,0.,0.,880.,333.,false);
        g.hits.iter().map(|hit|(hit.id,hit.damage)).collect()
    }

    #[test]
    fn heavy_bolt_hits_two_in_flight_order_and_spends_one() {
        let mut g=setup(1,&[(1,498.),(1,430.),(1,565.)],None);
        let ids=[g.enemies[0].id,g.enemies[1].id];
        let damage=g.current_damage();
        assert_eq!(tick(&mut g,0.4),vec![(ids[1],damage),(ids[0],damage*0.55)]);
        assert_eq!(g.enemies[2].hp,250.);
        assert_eq!(g.ammo,3);
        assert!(g.shots.is_empty());
    }

    #[test]
    fn heavy_bolt_does_not_hit_the_same_surviving_enemy_again() {
        let mut g=setup(1,&[(1,430.),(1,540.)],None);
        let ids=[g.enemies[0].id,g.enemies[1].id];
        let damage=g.current_damage();
        let hits:Vec<_>=(0..42).flat_map(|_|tick(&mut g,0.011)).collect();
        assert_eq!(hits,vec![(ids[0],damage),(ids[1],damage*0.55)]);
    }

    #[test]
    fn heavy_bolt_stops_at_crates_and_armored_foes() {
        for kind in [2,3] {
            let mut g=setup(1,&[(kind,457.),(1,525.)],None);
            let id=g.enemies[0].id;
            let damage=g.current_damage();
            assert_eq!(tick(&mut g,0.4),vec![(id,damage)]);
        }
        let mut front=setup(1,&[(1,495.)],Some(455.));
        let damage=front.current_damage();
        assert!(tick(&mut front,0.4).is_empty());
        assert_eq!(front.crates[0].hp,100.-damage);
        let mut behind=setup(1,&[(1,430.),(1,555.)],Some(490.));
        let id=behind.enemies[0].id;
        assert_eq!(tick(&mut behind,0.4),vec![(id,damage)]);
        assert_eq!(behind.crates[0].hp,100.-damage*0.55);
    }

    #[test]
    fn a_released_bolt_keeps_its_behavior_across_weapon_swap() {
        for variant in [0,1] {
            let mut g=setup(variant,&[(1,447.),(1,515.)],None);
            let damage=g.current_damage();
            let original_ammo=g.ammo;
            let other=Weapon::new(2,1-variant,1);
            g.drop_item(1,g.player,1,Some(other));
            g.command("interact");
            assert_eq!(g.weapon,other);
            assert_eq!(g.ammo,other.magazine);
            let hits=tick(&mut g,0.4);
            assert_eq!(hits.iter().map(|h|h.1).collect::<Vec<_>>(),
                if variant==1 {vec![damage,damage*0.55]}else{vec![damage]});
            g.command("interact");
            assert_eq!(g.weapon.variant,variant);
            assert_eq!(g.ammo,original_ammo);
        }
    }

    #[test]
    fn other_crossbows_keep_their_single_target() {
        for variant in [0,2] {
            let mut g=setup(variant,&[(1,447.),(1,515.)],None);
            let id=g.enemies[0].id;
            let damage=g.current_damage();
            assert_eq!(tick(&mut g,0.25),vec![(id,damage)]);
            assert!(g.shots.is_empty());
        }
    }
}

#[cfg(test)]
mod floor_trap_tests {
    use super::*;

    fn fixture() -> Game {
        let mut g=Game::default();
        g.command("start:1A");
        g.hearth_standoff=false;
        g.player=V::new(640.,330.);
        g.traps=vec![g.player];
        g.enemies.clear();
        g.crates.clear();
        g
    }

    fn phase(g:&Game)->serde_json::Value {
        // Test the JSON contract and old implementation without depending
        // on the shape of the new Rust type.
        serde_json::to_value(crate::make_snapshot(g)).unwrap()["floor_trap"].clone()
    }

    #[test]
    fn warning_and_damage_use_the_same_cadence_and_radius() {
        let mut g=fixture();
        let hp=g.hp;
        g.time=0.89;
        assert_eq!(phase(&g)["phase"],"idle");
        g.step(0.02,0.,0.,0.,0.,false);
        assert_eq!(phase(&g)["phase"],"warning");
        assert_eq!(g.hp,hp);
        g.time=1.29;
        g.step(0.01,0.,0.,0.,0.,false);
        assert_eq!(phase(&g)["phase"],"warning");
        assert_eq!(g.hp,hp);
        g.step(0.015,0.,0.,0.,0.,false);
        assert_eq!(phase(&g)["phase"],"active");
        assert_eq!(phase(&g)["radius"],30.);
        assert_eq!(g.hp,hp-7.);
        g.time=2.19;
        g.step(0.02,0.,0.,0.,0.,false);
        assert_eq!(phase(&g)["phase"],"idle");
        g.traps.clear();
        assert!(phase(&g).is_null());
    }

    #[test]
    fn ash_vents_start_quiet_then_warn_and_strike_separately() {
        let mut g=Game::default();
        let (seed,room)= (0..128).find_map(|seed| dungeon::generate(seed,3).iter().enumerate()
            .find(|(id,r)| id%3==2 && r.kind==dungeon::COMBAT).map(|(id,_)|(seed,id))).unwrap();
        g.command(&format!("start:{seed:X}"));g.floor=3;g.new_floor();
        g.time=37.05;
        let at=V::new(480.,485.);
        g.enter(room,at);
        assert!(g.message.starts_with("Дымовой зал."),"ordinary ash traps need a distinct encounter");
        assert_eq!(g.traps.len(),2);
        assert!(g.traps.iter().all(|&p| (p.x-480.).abs()>60. &&
            ROOM_ARRIVALS.iter().all(|&a|p.sub(a).len()>85.)));
        let origin=g.time;
        let get=|game:&Game,idx:usize| serde_json::to_value(crate::make_snapshot(game)).unwrap()["ash_vents"][idx]["phase"].clone();
        assert_eq!(get(&g,0),"idle");assert_eq!(get(&g,1),"idle");
        g.time=origin+1.1;
        assert_eq!(get(&g,0),"warning");assert_eq!(get(&g,1),"idle");
        g.time=origin+1.45;
        assert_eq!(get(&g,0),"active");assert_eq!(get(&g,1),"idle");
        for i in 0..2 {
            g.time=origin+if i==0 {1.1}else{2.25};
            assert_eq!(get(&g,i),"warning");g.player=g.traps[i];g.invuln=0.;
            let hp=g.hp;g.step(0.01,0.,0.,0.,0.,false);assert_eq!(g.hp,hp);
            g.time=origin+if i==0 {1.47}else{2.6};
            let other=1-i;
            assert_eq!(get(&g,i),"active");assert_ne!(get(&g,other),"active");
            g.player=g.traps[other];g.step(0.01,0.,0.,0.,0.,false);assert_eq!(g.hp,hp);
            g.player=g.traps[i];g.step(0.01,0.,0.,0.,0.,false);assert_eq!(g.hp,hp-7.);
        }
        for tick in 0..360 {
            g.time=origin+tick as f32/60.;
            assert!(!(get(&g,0)=="active" && get(&g,1)=="active"));
        }
        g.save_room();g.enter(room,at);
        assert_eq!(get(&g,0),"idle");assert_eq!(get(&g,1),"idle");
    }

    #[test]
    fn active_ring_is_exact_and_book_freezes_warning() {
        let mut g=fixture();
        let hp=g.hp;
        g.traps[0]=g.player.add(V::new(1.,0.),30.);
        g.time=1.315;
        g.step(0.01,0.,0.,0.,0.,false);
        assert_eq!(phase(&g)["phase"],"active");
        assert_eq!(g.hp,hp);
        g.traps[0]=g.player.add(V::new(1.,0.),29.5);
        g.step(0.01,0.,0.,0.,0.,false);
        assert_eq!(g.hp,hp-7.);
        g.time=1.1;
        let paused=phase(&g);
        assert!(paused["progress"].as_f64().is_some_and(|p|(0.49..0.51).contains(&p)));
        g.book_open=true;
        g.step(0.5,0.,0.,0.,0.,false);
        assert_eq!(phase(&g),paused);
    }
}

#[cfg(test)]
mod expanded_topology_audit {
    use super::*;

    #[test]
    fn all_story_paths_and_floor_goals() {
        let mut checked = 0;
        for seed in (0_u64..128).chain([1<<63, u64::MAX-1, u64::MAX]) {
            for fate in ["found", "burn", "return"] {
                let mut game = Game::default();
                game.command(&format!("start:{seed:X}"));
                if fate != "found" {
                    game.command("book"); game.command(fate);
                }
                assert_eq!(game.name_fate, fate);
                for floor in 1..=3 {
                    if floor != 1 { game.floor = floor; game.new_floor(); }
                    let mut queue = std::collections::VecDeque::from([0]);
                    let mut distances = vec![None; game.map.len()];
                    distances[0] = Some(0);
                    while let Some(room) = queue.pop_front() {
                        let steps = distances[room].unwrap();
                        for (dir, &n) in game.map[room].doors.iter().enumerate() {
                            if n < 0 { continue; }
                            let next = n as usize;
                            assert_eq!(game.map[next].doors[(dir+2)%4], room as i32, "{seed:X} {floor} {fate}");
                            if game.map[next].locked || distances[next].is_some() { continue; }
                            distances[next] = Some(steps+1);
                            queue.push_back(next);
                        }
                    }
                    assert!(game.map.iter().zip(&distances).all(|(room, d)| room.locked || d.is_some()), "{seed:X} {floor} {fate}");
                    for kind in [MERCHANT, BOSS] {
                        let goal = game.map.iter().position(|r| r.kind == kind).expect("mandatory room missing");
                        assert!(distances[goal].is_some(), "{seed:X} {floor} {fate} {kind}");
                    }
                    if floor == 1 {
                        assert_eq!(distances[dungeon::PIER_JUNCTION], Some(if fate == "return" { 1 } else { 3 }), "{seed:X} {fate}");
                    }
                    checked += 1;
                }
            }
        }
        assert_eq!(checked, 1179);
        println!("topology: 131 seed codes x 3 fates x 3 floors = {checked} checked; shop and boss require no key");
    }
}

#[cfg(test)]
mod defeat_cause_tests {
    use super::*;

    fn fresh() -> Game {
        let mut game=Game::default();
        game.command("start:1A");
        game.hearth_standoff=false;
        game.player=V::new(480.,360.);
        game.hp=1.;
        game.enemies.clear();
        game.crates.clear();
        game.traps.clear();
        game
    }
    fn projectile(g:&mut Game) {
        g.shots.push(Shot{clip:"enemy_fire",p:g.player,v:V::new(215.,0.),life:1.,damage:6.,hostile:true,
            slow:false,knockback:0.,flight:BoltFlight::Normal});
    }
    fn cause(g:&Game)->serde_json::Value {
        serde_json::to_value(crate::make_snapshot(g)).unwrap()["defeat_cause"].clone()
    }

    #[test]
    fn actual_lethal_attacks_name_the_right_source() {
        for kind in ["melee","projectile","sluice_rush","bell_ring","bell_echo","furnace_fissure","floor_trap","mixed"] {
            let mut g=fresh();
            match kind {
                "melee" => {
                    g.spawn(0,V::new(455.,360.));
                    g.enemies[0].melee=Some(MeleeWindup{remaining:0.005,duration:0.34,origin:V::new(455.,360.),
                        aim:V::new(1.,0.),radius:42.,half:0.82});
                }
                "projectile" => projectile(&mut g),
                "sluice_rush" => {
                    let p=V::new(450.,360.);
                    g.spawn(2,p);
                    let mut charge=SluiceCharge::new(p,V::new(1.,0.)).unwrap();
                    charge.advance(ChargePhase::Rush,0.30);
                    g.player=p.add(V::new(1.,0.),4.);
                    g.enemies[0].charge=Some(charge);
                }
                "bell_ring" | "bell_echo" => {
                    let p=if kind=="bell_ring" {V::new(380.,360.)}else{V::new(438.,360.)};
                    g.spawn(2,p);
                    let mut ring=BellRing::new(p,g.player);
                    if kind=="bell_echo" {ring.begin_echo();}
                    ring.remaining=0.005;
                    g.enemies[0].ring=Some(ring);
                }
                "furnace_fissure" => {
                    g.spawn(3,V::new(480.,540.));
                    let mut strike=ArenaStrike::new(false,g.player,true);
                    strike.remaining=0.005;
                    assert!(strike.segments.iter().any(|r|r.contains(g.player)));
                    g.arena_strike=Some(strike);
                }
                "floor_trap" | "mixed" => {
                    g.traps.push(g.player);
                    g.time=1.6;
                    if kind=="mixed" {projectile(&mut g);}
                }
                _ => unreachable!(),
            }
            assert!(cause(&g).is_null());
            g.step(0.01,0.,0.,480.,360.,false);
            assert_eq!((g.mode.as_str(),g.hp),("dead",0.),"{kind}");
            assert_eq!(cause(&g),kind);
            g.step(0.01,1.,0.,480.,360.,false);
            assert_eq!(cause(&g),kind,"death must remain stable");
            g.command("retry");
            assert_eq!(g.mode,"run");
            assert!(cause(&g).is_null(),"retry must clear death cause");
        }
    }

    #[test]
    fn blocked_hits_and_nonlethal_hits_are_not_a_defeat() {
        let mut g=fresh();
        g.invuln=0.5;
        projectile(&mut g);
        g.step(0.01,0.,0.,480.,360.,false);
        assert_eq!(g.hp,1.);
        assert!(cause(&g).is_null());
        g.invuln=0.;
        g.hp=20.;
        projectile(&mut g); projectile(&mut g);
        g.traps.push(g.player);
        g.time=1.6;
        g.step(0.01,0.,0.,480.,360.,false);
        assert_eq!(g.hp,8.,"same total damage, still capped at 12");
        assert!(cause(&g).is_null());
        g.finish(true);
        assert!(cause(&g).is_null());
    }
}

#[cfg(test)]
mod floor_exit_contract_tests {
    use super::*;

    #[test]
    fn one_exit_contract_controls_appearance_and_transition() {
        for (floor,destination) in [(1,"salt_cellars"),(2,"undercroft"),(3,"surface")] {
            let mut g=Game::default();
            g.command("start:1A");
            g.floor=floor;
            g.new_floor();
            let exit=|g:&Game| serde_json::to_value(crate::make_snapshot(g)).unwrap()["floor_exit"].clone();
            assert!(exit(&g).is_null(),"entrance must not show a boss exit");
            let boss=g.map.iter().position(|r|r.kind==BOSS).unwrap();
            g.enter(boss,V::new(480.,250.));
            assert!(exit(&g).is_null(),"boss still alive");
            g.enemies.clear();
            g.map[boss].cleared=true;
            let marker=exit(&g);
            assert_eq!(marker["destination"],destination);
            assert_eq!(marker["p"]["x"],480.);
            assert_eq!(marker["p"]["y"],215.);
            assert_eq!(marker["radius"],35.);
            g.door_delay=0.;
            g.step(0.,0.,0.,480.,215.,false);
            assert_eq!((g.mode.as_str(),g.floor,g.room),("run",floor,boss),"strict 35-unit boundary must not transition");
            g.player=V::new(480.,249.9);
            g.door_delay=0.1;
            g.step(0.,0.,0.,480.,215.,false);
            assert_eq!(g.room,boss,"same transition delay while in range");
            g.door_delay=0.;
            g.step(0.,0.,0.,480.,215.,false);
            if floor==3 {assert_eq!(g.mode,"win");}
            else {assert_eq!((g.floor,g.room),(floor+1,0));}
            assert!(exit(&g).is_null());
        }
    }
}
