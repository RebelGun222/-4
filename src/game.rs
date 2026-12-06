use serde::Serialize;
use std::hash::{BuildHasher,Hasher};
use crate::dungeon::{self,Room,Rng,TREASURE,MERCHANT,BOSS};
use crate::weapon::Weapon;

#[derive(Clone,Copy,Debug,Serialize,Default)]
pub struct V {pub x:f32,pub y:f32}
impl V {
    fn new(x:f32,y:f32)->Self {Self{x,y}}
    fn sub(self,b:Self)->Self {Self::new(self.x-b.x,self.y-b.y)}
    fn len(self)->f32 {self.x.hypot(self.y)}
    fn unit(self)->Self {let l=self.len().max(0.0001);Self::new(self.x/l,self.y/l)}
    fn add(self,b:Self,k:f32)->Self {Self::new(self.x+b.x*k,self.y+b.y*k)}
    fn dot(self,b:Self)->f32 {self.x*b.x+self.y*b.y}
    fn bound(self)->Self {Self::new(self.x.clamp(54.,906.),self.y.clamp(124.,546.))}
}
#[derive(Clone,Serialize)]
pub struct Enemy {pub id:u32,pub p:V,pub hp:f32,pub max:f32,pub kind:u8,pub cd:f32,pub slow:f32,pub hit:f32,pub windup:f32,pub windup_total:f32,pub attack_dir:V,pub pattern:u8,pub attack_id:u32}
#[derive(Clone,Serialize)]
pub struct Shot {pub p:V,pub v:V,pub life:f32,pub damage:f32,pub hostile:bool,pub slow:bool,pub knockback:f32}
#[derive(Clone,Serialize)]
pub struct CrateObj {pub p:V,pub hp:f32}
#[derive(Clone,Serialize)]
pub struct Pickup {pub p:V,pub kind:u8,pub amount:i32,pub weapon:Option<Weapon>}
#[derive(Clone,Serialize)]
pub struct Hit {pub id:u32,pub p:V,pub damage:f32,pub killed:bool}
#[derive(Clone,Default)]
struct Memory {enemies:Vec<Enemy>,crates:Vec<CrateObj>,traps:Vec<V>,pickups:Vec<Pickup>}
#[derive(Serialize)]
pub struct Game {
    pub mode:String,pub floor:u8,pub room:usize,pub map:Vec<Room>,pub player:V,pub hp:f32,pub max_hp:f32,
    pub bank:i32,pub loot:i32,pub rank:i32,pub keys:u8,pub weapon:Weapon,pub passive:u8,pub active:u8,
    pub ammo:u8,pub reload:f32,pub attack:f32,pub invuln:f32,pub enemies:Vec<Enemy>,pub shots:Vec<Shot>,
    pub crates:Vec<CrateObj>,pub traps:Vec<V>,pub pickups:Vec<Pickup>,pub hits:Vec<Hit>,
    pub time:f32,pub message:String,pub next_enemy_id:u32,pub aim:V,pub swing:f32,pub boost:f32,pub dash:f32,
    pub seed_text:String,pub merchant_cost:i32,
    pub attacking:bool,pub attack_phase:f32,pub attack_aim:V,pub strike_origin:V,pub strike_aim:V,pub release_id:u32,
    pub move_aim:V,pub dash_aim:V,pub combo:u8,pub strike_combo:u8,pub strike_range:f32,pub strike_half:f32,
    pub combo_window:bool,pub combo_buffered:bool,
    #[serde(skip)] pending_attack:bool,
    #[serde(skip)] seed:u64,#[serde(skip)] rng:Rng,#[serde(skip)] memories:Vec<Option<Memory>>,
    #[serde(skip)] door_delay:f32,
}
impl Default for Game {
    fn default()->Self {
        Self{mode:"hub".into(),floor:1,room:0,map:vec![],player:V::new(480.,320.),hp:100.,max_hp:100.,
            bank:0,loot:0,rank:0,keys:0,weapon:Weapon::new(0,0,1),passive:0,active:0,ammo:0,reload:0.,attack:0.,invuln:0.,
            enemies:vec![],shots:vec![],crates:vec![],traps:vec![],pickups:vec![],hits:vec![],time:0.,
            message:"Дозорный, уничтожь Темногоба. Enter — в проклятый мир.".into(),next_enemy_id:0,
            aim:V::new(1.,0.),swing:0.,boost:0.,dash:0.,seed_text:String::new(),merchant_cost:8,
            attacking:false,attack_phase:0.,attack_aim:V::new(1.,0.),strike_origin:V::default(),strike_aim:V::new(1.,0.),release_id:0,pending_attack:false,
            move_aim:V::new(1.,0.),dash_aim:V::new(1.,0.),combo:0,strike_combo:0,strike_range:0.,strike_half:0.,combo_window:false,combo_buffered:false,
            seed:0,rng:Rng(0),memories:vec![],door_delay:0.}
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
        *self=Self::default();self.bank=bank;self.rank=rank;self.seed=seed;self.seed_text=format!("{seed:016X}");
        self.mode="run".into();self.max_hp=100.+rank.min(10) as f32*2.;self.hp=self.max_hp;
        self.rng=Rng(seed);self.new_floor();
    }
    fn new_floor(&mut self) {
        self.map=dungeon::generate(self.seed,self.floor);self.memories=vec![None;self.map.len()];
        self.merchant_cost=6+i32::from(self.floor)*2;self.enter(0,V::new(480.,400.));
    }
    fn spawn(&mut self,kind:u8,p:V) {
        let hp=match kind {3=>350.,2=>150.,1=>30.,_=>32.}+f32::from(self.floor-1)*match kind {3=>50.,2=>45.,_=>7.};
        let id=self.next_enemy_id;self.next_enemy_id+=1;
        self.enemies.push(Enemy{id,p,hp,max:hp,kind,cd:0.8,slow:0.,hit:0.,windup:0.,windup_total:0.,attack_dir:V::new(1.,0.),pattern:0,attack_id:0});
    }
    fn drop_item(&mut self,kind:u8,p:V,amount:i32,weapon:Option<Weapon>) {
        self.pickups.push(Pickup{p:p.bound(),kind,amount,weapon});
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
    fn enter(&mut self,id:usize,position:V) {
        self.room=id;self.player=position.bound();self.shots.clear();self.hits.clear();self.cancel_attack();self.door_delay=0.25;
        self.enemies.clear();self.crates.clear();self.traps.clear();self.pickups.clear();
        let kind=self.map[id].kind;self.map[id].visited=true;
        self.message=match kind {TREASURE=>"Кладовая. Подбери оружие клавишей E.",MERCHANT=>"Кузнец. Подойди и нажми E.",BOSS=>"Страж этажа.",_=>"Зачисти комнату. Двери откроются."}.into();
        if let Some(m)=self.memories[id].take() {
            self.enemies=m.enemies;self.crates=m.crates;self.traps=m.traps;self.pickups=m.pickups;
            return
        }
        // Every room has its own RNG; exploration order does not change initial room contents.
        self.rng=Rng(self.seed^u64::from(self.floor).wrapping_mul(0xA0761D6478BD642F)^(id as u64).wrapping_mul(0xE7037ED1A0B428DB));
        if kind==TREASURE||kind==MERCHANT {
            self.map[id].cleared=true;
            if kind==TREASURE {
                let w=self.roll_weapon();self.drop_item(1,V::new(480.,270.),1,Some(w));
                self.drop_item(2,V::new(420.,310.),1,None);self.drop_item(3,V::new(540.,310.),1,None);
            }
            return
        }
        if kind==BOSS {
            self.spawn(if self.floor==3 {3}else{2},V::new(480.,225.));
        }else {
            for i in 0..(2+self.floor+(id%2) as u8) {
                let x=190.+self.rng.float()*580.;let y=175.+self.rng.float()*105.;
                self.spawn(i%2,V::new(x,y));
            }
        }
        // Stable, room-local layouts: keep doors, spawn and central passage clear.
        let layout=self.rng.index(4);
        let anchors=match layout {
            0=>vec![V::new(165.,235.),V::new(795.,365.)],
            1=>vec![V::new(245.,210.),V::new(715.,210.),V::new(245.,460.)],
            2=>vec![V::new(155.,410.),V::new(805.,245.),V::new(805.,450.)],
            _=>vec![V::new(300.,235.),V::new(660.,430.)],
        };
        for p in anchors {self.crates.push(CrateObj{p,hp:18.});}
        if kind==BOSS {self.traps=vec![V::new(330.,330.),V::new(630.,330.)];}
        else if id%3==2 {self.traps=match layout {
            0=>vec![V::new(310.,260.),V::new(650.,405.)],
            1=>vec![V::new(335.,405.),V::new(625.,405.)],
            2=>vec![V::new(350.,245.),V::new(610.,245.)],
            _=>vec![V::new(290.,340.),V::new(670.,340.)],
        };}
    }
    fn finish(&mut self,win:bool) {
        self.cancel_attack();
        self.bank=self.bank.saturating_add(self.loot).min(999999);self.loot=0;
        self.mode=if win {"win"}else{"dead"}.into();
        self.message=if win {"Темногоб повержен."}else{"Дозорный пал. Собранные осколки сохранены."}.into();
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
        let arrival=match dir {0=>V::new(480.,485.),1=>V::new(115.,333.),2=>V::new(480.,185.),_=>V::new(845.,333.)};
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
    fn cancel_attack(&mut self) {
        self.attack=0.;self.swing=0.;self.attacking=false;self.pending_attack=false;self.attack_phase=0.;self.combo=0;self.combo_buffered=false;self.combo_window=false;
    }
    fn equip(&mut self,w:Weapon) {
        self.cancel_attack();self.weapon=w;self.ammo=w.magazine;self.reload=0.;self.attack=0.15;
        self.message=format!("{} • T{} • {:.1} урон",w.name,w.tier,w.damage);
    }
    fn interact(&mut self) {
        if self.map[self.room].kind==MERCHANT&&self.player.sub(V::new(480.,260.)).len()<82. {
            if self.map[self.room].upgraded {self.message="Кузнец уже помог на этом этаже.".into();return}
            if self.loot+self.bank<self.merchant_cost {self.message=format!("Нужно {} осколков.",self.merchant_cost);return}
            let spend=self.loot.min(self.merchant_cost);self.loot-=spend;self.bank-=self.merchant_cost-spend;
            self.map[self.room].upgraded=true;self.rank=(self.rank+1).min(20);
            self.equip(self.weapon.upgrade());self.hp=(self.hp+12.).min(self.max_hp);
            self.message="Кузнец улучшил оружие и восстановил здоровье.".into();return
        }
        let candidate=self.pickups.iter().enumerate().filter(|(_,p)|p.kind==1&&p.weapon.is_some()&&p.p.sub(self.player).len()<62.)
            .min_by(|(_,a),(_,b)|a.p.sub(self.player).len().total_cmp(&b.p.sub(self.player).len())).map(|(i,_)|i);
        if let Some(i)=candidate {
            let item=self.pickups.remove(i);
            let old=self.weapon;self.equip(item.weapon.unwrap());
            self.drop_item(1,item.p.add(V::new(1.,0.),22.),1,Some(old));
        }
    }
    // Input direction is sampled at the key event, independent of aim.
    fn evade(&mut self,m:V) {
        if self.dash>0. {return}
        if m.len()>0.01 {self.move_aim=m.unit();}
        let remaining=self.attack;
        let released=self.attacking&&!self.pending_attack;
        if self.pending_attack||self.weapon.kind==0 {
            self.cancel_attack();
            if released {self.attack=remaining;}
        }
        self.dash=1.5;self.invuln=self.invuln.max(0.25);
        let old=self.player;
        self.player=self.player.add(self.move_aim,92.).bound();
        let delta=self.player.sub(old);
        self.dash_aim=if delta.len()>0.01 {delta.unit()}else{self.move_aim};
        self.door_check(self.move_aim);
    }
    // Damage, duration, reach, half-angle, knockback, release fraction.
    fn combo_params(w:Weapon,stage:u8)->(f32,f32,f32,f32,f32,f32) {
        match (w.kind,stage) {
            (0,2)=>(0.9,w.cooldown*0.9,w.range*0.95,w.arc_half*0.95,w.knockback*0.85,0.44),
            (0,3)=>(1.5,w.cooldown*1.35,w.range*1.08,w.arc_half*0.82,w.knockback*1.65,0.48),
            _=>(1.,w.cooldown,w.range,w.arc_half,w.knockback,w.release_phase),
        }
    }
    pub fn command(&mut self,a:&str) {
        if self.mode=="hub" {
            if a=="start" {self.start(Self::random_seed());return}
            if let Some(s)=a.strip_prefix("start:") {if let Ok(seed)=u64::from_str_radix(s,16){self.start(seed);return}}
        }
        if a=="hub"&&(self.mode=="dead"||self.mode=="win") {self.mode="hub".into();return}
        if self.mode!="run" {return}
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
            "active"=>if self.active>0 {self.active-=1;self.hp=(self.hp+20.).min(self.max_hp);self.boost=4.;},
            "interact"=>self.interact(),
            _=>{}
        }
    }
    fn apply_hit(e:&mut Enemy,damage:f32,dir:V,knockback:f32,slow:bool,hits:&mut Vec<Hit>) {
        if e.hp<=0. {return}
        e.hp-=damage;e.hit=0.15;
        let kb=if e.kind>=2 {knockback*0.2}else{knockback};
        e.p=e.p.add(dir,kb).bound();
        if slow {e.slow=1.35;}
        hits.push(Hit{id:e.id,p:e.p,damage,killed:e.hp<=0.});
    }
    fn in_attack_sector(d:V,aim:V,radius:f32,half:f32)->bool {
        let distance=d.len();distance<=radius&&(distance<0.001||d.unit().dot(aim)>=half.cos())
    }
    fn segment_dist(a:V,b:V,p:V)->f32 {
        let d=b.sub(a);let t=p.sub(a).dot(d)/d.dot(d).max(0.0001);
        p.sub(a.add(d,t.clamp(0.,1.))).len()
    }
    pub fn step(&mut self,dt:f32,mx:f32,my:f32,ax:f32,ay:f32,fire:bool) {
        if self.mode!="run" {return}
        self.hits.clear();self.time+=dt;
        self.attack=(self.attack-dt).max(0.);self.invuln=(self.invuln-dt).max(0.);
        self.swing=(self.swing-dt).max(0.);self.boost=(self.boost-dt).max(0.);self.dash=(self.dash-dt).max(0.);
        self.door_delay=(self.door_delay-dt).max(0.);
        if self.reload>0. {self.reload-=dt;if self.reload<=0. {self.ammo=self.weapon.magazine;}}
        let m=V::new(mx,my);if m.len()>0.01 {self.move_aim=m.unit();}self.player=self.player.add(if m.len()>1. {m.unit()}else{m},dt*210.).bound();
        if self.door_check(m) {return}
        if self.map[self.room].kind==BOSS&&self.map[self.room].cleared&&self.player.sub(V::new(480.,215.)).len()<35.&&self.door_delay<=0. {
            if self.floor==3 {self.finish(true)}else{self.floor+=1;self.new_floor();}
            return
        }
        let aim=V::new(ax,ay).sub(self.player);if aim.len()>1. {self.aim=aim.unit();}
        for e in &mut self.enemies {e.hit=(e.hit-dt).max(0.);}
        let w=self.weapon;
        let (mult,duration,reach,half,knockback,release)=Self::combo_params(w,self.combo);
        let mut next_stage=1;
        if self.attacking {
            self.attack_phase=(1.-self.attack/duration).clamp(0.,1.);
            self.combo_window=w.kind==0&&self.combo<3&&self.attack_phase>=0.35;
            if self.combo_window&&fire {self.combo_buffered=true;}
            if self.pending_attack&&self.attack_phase>=release {
                self.pending_attack=false;self.release_id=self.release_id.wrapping_add(1);
                self.strike_origin=self.player;self.strike_aim=self.attack_aim;
                let damage=w.damage*mult*(1.+0.045*f32::from(self.passive.min(12))+0.01*self.rank.min(10) as f32)*if self.boost>0. {1.20}else{1.};
                if w.kind==0 {
                    self.swing=0.13;self.strike_combo=self.combo;self.strike_range=reach;self.strike_half=half;
                    for e in &mut self.enemies {
                        let d=e.p.sub(self.strike_origin);
                        if Self::in_attack_sector(d,self.strike_aim,reach,half) {
                            Self::apply_hit(e,damage,if d.len()>0.01 {d.unit()}else{self.strike_aim},knockback,false,&mut self.hits);
                        }
                    }
                    for c in &mut self.crates {
                        if Self::in_attack_sector(c.p.sub(self.strike_origin),self.strike_aim,reach,half) {c.hp-=damage;}
                    }
                } else {
                    if w.magazine>0 {self.ammo-=1;if self.ammo==0 {self.reload=w.reload_time;}}
                    let muzzle=self.strike_origin.add(self.strike_aim,24.);
                    self.shots.push(Shot{p:muzzle,v:V::new(self.strike_aim.x*w.speed,self.strike_aim.y*w.speed),life:w.range/w.speed,damage,hostile:false,slow:w.kind==1&&w.variant!=2,knockback:w.knockback});
                }
            }
            if self.attack<=0. {
                if w.kind==0&&self.combo<3&&self.combo_buffered {next_stage=self.combo+1;}
                self.attacking=false;self.pending_attack=false;self.combo_window=false;
                self.combo=0;
            }
        }
        if (fire||next_stage>1)&&self.attack<=0.&&(w.magazine==0||(self.ammo>0&&self.reload<=0.)) {
            self.combo=if w.kind==0 {next_stage}else{0};
            self.combo_buffered=false;self.combo_window=false;
            self.attack=Self::combo_params(w,self.combo).1;self.attacking=true;self.pending_attack=true;self.attack_phase=0.;self.attack_aim=self.aim;
        } else if !self.attacking {self.combo_buffered=false;}
        let mut hurt=0.;
        for e in &mut self.enemies {
            if e.hp<=0. {continue}
            e.cd=(e.cd-dt).max(0.);e.slow=(e.slow-dt).max(0.);
            let d=self.player.sub(e.p);let dist=d.len();let v=d.unit();
            // A stagger interrupts a telegraph, not merely its animation.
            if e.hit>0. {
                if e.windup>0. {e.windup=0.;e.cd=0.45;}
                continue
            }
            if e.windup>0. {
                e.windup=(e.windup-dt).max(0.);
                if e.windup>0. {continue}
                e.attack_id=e.attack_id.wrapping_add(1);
                match e.pattern {
                    1|3=>{
                        for k in if e.pattern==3 {-1..=1}else{0..=0} {
                            let angle=k as f32*0.28;let dir=V::new(e.attack_dir.x*angle.cos()-e.attack_dir.y*angle.sin(),e.attack_dir.x*angle.sin()+e.attack_dir.y*angle.cos());
                            self.shots.push(Shot{p:e.p,v:V::new(dir.x*215.,dir.y*215.),life:3.,damage:if e.kind==3{8.}else{6.},hostile:true,slow:false,knockback:0.});
                        }
                        e.cd=if e.kind==3 {1.15}else{1.9};
                    }
                    2=>{
                        let start=e.p;e.p=e.p.add(e.attack_dir,92.).bound();
                        if Self::segment_dist(start,e.p,self.player)<31. {hurt+=10.;}
                        e.cd=1.35;
                    }
                    4=>{
                        if dist<88. {hurt+=11.;}
                        e.cd=1.35;
                    }
                    _=>{
                        if Self::in_attack_sector(d,e.attack_dir,48.,0.92) {hurt+=7.;}
                        e.cd=0.95;
                    }
                }
                continue
            }
            if e.cd<=0. {
                let pattern=match e.kind {1=>Some(1),2 if dist<135.=>Some(2),3 if dist<110.=>Some(4),3=>Some(3),0 if dist<45.=>Some(0),_=>None};
                if let Some(pattern)=pattern {
                    e.pattern=pattern;e.attack_dir=if dist>0.01 {v}else{V::new(1.,0.)};
                    e.windup_total=match pattern {0=>0.34,1=>0.48,2=>0.57,3=>0.65,_=>0.72};
                    e.windup=e.windup_total;
                    continue
                }
            }
            let speed=match e.kind {0=>86.,1=>61.,2=>99.,_=>73.}*if e.slow>0. {0.5}else{1.};
            if e.kind==1&&dist<115. {
                e.p=e.p.add(v,-speed*0.65*dt).bound();
            }else if dist>if e.kind==1 {175.}else{23.} {
                e.p=e.p.add(v,speed*dt).bound();
            }
        }
        for s in &mut self.shots {
            let old=s.p;s.p=s.p.add(s.v,dt);s.life-=dt;
            if s.life<=0. {continue}
            if s.hostile {
                if Self::segment_dist(old,s.p,self.player)<17. {hurt+=s.damage;s.life=0.;}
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
                    Self::apply_hit(&mut self.enemies[i],s.damage,s.v.unit(),s.knockback,s.slow,&mut self.hits);s.life=0.;
                }}
            }
            if s.p.x<35.||s.p.x>925.||s.p.y<105.||s.p.y>565. {s.life=0.;}
        }
        self.shots.retain(|s|s.life>0.);
        let dead:Vec<V>=self.enemies.iter().filter(|e|e.hp<=0.).map(|e|e.p).collect();
        self.enemies.retain(|e|e.hp>0.);
        for p in dead {
            self.drop_item(0,p,2,None);
            let r=self.rng.index(100);
            if r<9 {self.drop_item(3,p.add(V::new(1.,0.),24.),1,None);}
            else if r<16 {self.drop_item(2,p.add(V::new(1.,0.),24.),1,None);}
        }
        let destroyed:Vec<V>=self.crates.iter().filter(|c|c.hp<=0.).map(|c|c.p).collect();
        self.crates.retain(|c|c.hp>0.);
        for p in destroyed {self.drop_item(0,p,1,None);}
        if self.time%2.2>1.3&&self.traps.iter().any(|t|t.sub(self.player).len()<30.) {hurt+=7.;}
        if hurt>0.&&self.invuln<=0. {self.hp-=hurt.min(12.);self.invuln=1.0;}
        if self.hp<=0. {self.hp=0.;self.finish(false);return}
        if self.enemies.is_empty()&&!self.map[self.room].cleared {
            self.map[self.room].cleared=true;
            self.drop_item(0,V::new(480.,335.),3,None);
            if self.room==0 {self.drop_item(4,V::new(450.,335.),1,None);}
            if self.map[self.room].kind==BOSS||self.rng.index(100)<30 {
                let w=self.roll_weapon();self.drop_item(1,V::new(520.,335.),1,Some(w));
            }
            self.message=if self.map[self.room].kind==BOSS {"Этаж зачищен. Подойди к лестнице."}else{"Зачищено. Пройди через открытую дверь."}.into();
        }
        let mut i=0;
        while i<self.pickups.len() {
            if self.pickups[i].kind!=1&&self.pickups[i].p.sub(self.player).len()<34. {
                let item=self.pickups.remove(i);
                match item.kind {
                    0=>self.loot+=item.amount,
                    2=>self.passive=self.passive.saturating_add(item.amount as u8),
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
    #[test] fn doors_lock_in_battle_and_return_to_saved_room() {
        let mut g=Game::default();g.command("start:AB");
        let d=g.map[0].doors.iter().position(|&n|n>=0&&!g.map[n as usize].locked).unwrap();
        g.door_delay=0.;assert!(!g.move_room(d));g.enemies.clear();g.step(0.,0.,0.,0.,0.,false);
        assert!(g.map[0].cleared);assert!(g.move_room(d));
        let next=g.room;g.enemies.clear();g.map[next].cleared=true;g.door_delay=0.;
        assert!(g.move_room((d+2)%4));assert_eq!(g.room,0);assert!(g.enemies.is_empty());
        assert!(g.pickups.iter().any(|p|p.kind==4));
    }
    #[test] fn pickup_replaces_weapon_not_class_and_drops_old() {
        let mut g=Game::default();g.command("start:123");assert_eq!(g.weapon.kind,0);
        g.command("bow");assert_eq!(g.weapon.kind,0);
        let p=g.player;let w=Weapon::new(2,1,2);g.drop_item(1,p,1,Some(w));
        g.command("interact");assert_eq!(g.weapon,w);assert_eq!(g.ammo,4);
        assert!(g.pickups.iter().any(|p|p.weapon.is_some_and(|w|w.kind==0)));
    }
    #[test] fn merchant_is_once_per_floor() {
        let mut g=Game::default();g.command("start:123");
        let shop=g.map.iter().position(|r|r.kind==MERCHANT).unwrap();
        g.enter(shop,V::new(480.,260.));g.loot=50;g.command("interact");
        assert_eq!(g.weapon.tier,2);assert_eq!(g.loot,42);g.command("interact");assert_eq!(g.loot,42);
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
        g.equip(Weapon::new(2,0,1));g.attack=0.;g.player=V::new(480.,400.);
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
    #[test] fn dash_uses_movement_and_normalizes_all_eight_directions() {
        for (x,y) in [(1.,0.),(-1.,0.),(0.,1.),(0.,-1.),(1.,1.),(-1.,1.),(1.,-1.),(-1.,-1.)] {
            let mut g=Game::default();g.command("start:123");
            g.player=V::new(480.,335.);g.aim=V::new(-x,-y);
            let start=g.player;g.command(&format!("dash:{x}:{y}"));
            let displacement=g.player.sub(start);
            assert!((displacement.len()-92.).abs()<0.001);
            assert!(displacement.unit().dot(V::new(x,y).unit())>0.999);
            assert_eq!(g.dash,1.5);
            assert!(g.invuln>=0.25);
        }
    }
    #[test] fn stationary_dash_remembers_movement_and_respects_bounds() {
        let mut g=Game::default();g.command("start:123");g.player=V::new(480.,335.);
        g.step(0.,-1.,0.,800.,335.,false);
        g.command("dash");assert_eq!(g.player.x,388.);
        g.dash=0.;g.player=V::new(62.,300.);
        g.command("dash");assert_eq!(g.player.x,54.);
    }
    #[test] fn buffered_axe_combo_releases_three_times_and_resets() {
        let mut g=Game::default();g.command("start:123");
        g.player=V::new(480.,400.);g.enemies.clear();g.crates.clear();
        g.spawn(2,V::new(530.,400.));
        g.enemies[0].hp=1000.;g.enemies[0].max=1000.;g.enemies[0].cd=100.;
        g.step(0.,0.,0.,600.,400.,true);assert_eq!(g.combo,1);
        g.step(0.20,0.,0.,600.,400.,true);assert!(g.combo_buffered);
        g.step(0.29,0.,0.,600.,400.,false);
        assert_eq!(g.release_id,1);assert_eq!(g.combo,2);assert_eq!(g.strike_combo,1);
        g.step(0.20,0.,0.,600.,400.,true);
        assert_eq!(g.release_id,2);assert!(g.combo_buffered);assert_eq!(g.strike_combo,2);
        g.step(0.25,0.,0.,600.,400.,false);assert_eq!(g.combo,3);
        g.step(0.33,0.,0.,600.,400.,false);
        assert_eq!(g.release_id,3);assert_eq!(g.strike_combo,3);
        assert!((g.strike_range-g.weapon.range*1.08).abs()<0.001);
        g.step(0.35,0.,0.,600.,400.,false);
        assert_eq!(g.combo,0);assert!(!g.attacking);assert_eq!(g.release_id,3);
    }
    #[test] fn dodge_cancels_pending_axe_release_and_buffer() {
        let mut g=Game::default();g.command("start:123");
        g.step(0.,0.,0.,600.,400.,true);
        g.step(0.20,0.,0.,600.,400.,true);assert!(g.combo_buffered);
        g.command("dash:0:1");
        assert!(!g.attacking);assert!(!g.combo_buffered);assert_eq!(g.combo,0);
        g.step(0.30,0.,0.,600.,400.,false);assert_eq!(g.release_id,0);
    }

    #[test] fn melee_telegraph_gives_time_to_evade_and_hits_once() {
        let mut g=Game::default();g.command("start:123");g.enemies.clear();g.crates.clear();g.traps.clear();
        g.player=V::new(480.,400.);g.spawn(0,V::new(445.,400.));g.enemies[0].cd=0.;
        let hp=g.hp;
        g.step(0.01,0.,0.,600.,400.,false);
        assert!(g.enemies[0].windup>0.);assert_eq!(g.hp,hp);
        assert_eq!(g.enemies[0].attack_id,0);
        g.player=V::new(445.,460.);
        g.step(0.35,0.,0.,600.,400.,false);
        assert_eq!(g.hp,hp);assert_eq!(g.enemies[0].attack_id,1);
        g.player=V::new(480.,400.);g.enemies[0].cd=0.;
        g.step(0.01,0.,0.,600.,400.,false);assert!(g.enemies[0].windup>0.);
        g.step(0.35,0.,0.,600.,400.,false);
        assert_eq!(g.hp,hp-7.);assert_eq!(g.enemies[0].attack_id,2);
        g.step(0.1,0.,0.,600.,400.,false);assert_eq!(g.hp,hp-7.);
    }
    #[test] fn ranged_telegraph_locks_direction_and_does_not_fire_early() {
        let mut g=Game::default();g.command("start:123");g.enemies.clear();g.crates.clear();g.traps.clear();
        g.player=V::new(480.,400.);g.spawn(1,V::new(300.,400.));g.enemies[0].cd=0.;
        g.step(0.01,0.,0.,600.,400.,false);
        assert_eq!(g.enemies[0].pattern,1);assert!(g.shots.is_empty());
        assert!(g.enemies[0].attack_dir.x>0.99);
        g.player=V::new(300.,500.);
        g.step(0.49,0.,0.,600.,400.,false);
        assert_eq!(g.enemies[0].attack_id,1);assert_eq!(g.shots.len(),1);
        assert!(g.shots[0].v.x>210.);assert!(g.shots[0].v.y.abs()<0.01);
    }
    #[test] fn hit_interrupts_enemy_windup() {
        let mut g=Game::default();g.command("start:123");g.enemies.clear();g.crates.clear();g.traps.clear();
        g.player=V::new(480.,400.);g.spawn(0,V::new(520.,400.));g.enemies[0].cd=0.;
        g.step(0.01,0.,0.,600.,400.,true);
        assert!(g.enemies[0].windup>0.);
        g.step(0.25,0.,0.,600.,400.,false);
        assert_eq!(g.enemies[0].windup,0.);assert_eq!(g.enemies[0].attack_id,0);
        assert!(g.enemies[0].hp<g.enemies[0].max);
        assert_eq!(g.hp,g.max_hp);
    }
    #[test] fn boss_and_lieutenant_choose_distinct_patterns() {
        for (kind,position,pattern) in [(2,V::new(390.,400.),2),(3,V::new(420.,400.),4),(3,V::new(300.,400.),3)] {
            let mut g=Game::default();g.command("start:123");g.enemies.clear();g.crates.clear();g.traps.clear();
            g.player=V::new(480.,400.);g.spawn(kind,position);g.enemies[0].cd=0.;
            g.step(0.01,0.,0.,600.,400.,false);
            assert_eq!(g.enemies[0].pattern,pattern);assert!(g.enemies[0].windup>0.);assert_eq!(g.hp,g.max_hp);
        }
    }
    #[test] fn room_layout_is_seeded_and_stays_clear_of_spawn_and_doors() {
        let mut a=Game::default();let mut b=Game::default();
        a.command("start:123");b.command("start:123");
        assert_eq!(a.crates.len(),b.crates.len());
        for (x,y) in a.crates.iter().zip(b.crates.iter()) {
            assert_eq!((x.p.x,x.p.y),(y.p.x,y.p.y));
            assert!(x.p.sub(V::new(480.,400.)).len()>90.);
        }
    }

}
