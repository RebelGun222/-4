use super::*;

// Slots are permanent save-independent IDs. Their text and atlas coordinates live in rites.gd.
const TRAIL:usize=0;
const WIND:usize=1;
const ROOT:usize=2;
const GUARD:usize=3;
const FORK:usize=4;
const ASH:usize=5;
const SUN:usize=6;
const SAND:usize=7;
const CLAW:usize=8;
const TIDE:usize=9;
const ICE:usize=10;
const RAVEN:usize=11;
const COUNT:usize=12;

#[derive(Clone,Serialize)]
struct Ripple { origin:V, end:V, radius:f32, kind:&'static str }

#[derive(Default,Serialize)]
pub(super) struct Rites {
    pub(super) kit:u8,
    pub(super) night:bool,
    charge:u8,
    pub(super) levels:[u8;COUNT],
    offer:Vec<usize>,
    clears:u16,
    kills:u16,
    streak:u16,
    best:u16,
    chain_left:f32,
    guard:bool,
    rush:f32,
    radius:f32,
    power:f32,
    seal:Option<V>,
    timer:f32,
    waves:Vec<Ripple>,
    #[serde(skip)] cast:bool,
    #[serde(skip)] trail:Option<V>,
    #[serde(skip)] strikes:usize,
}

impl Rites {
    fn level(&self,id:usize)->f32 {f32::from(self.levels[id])}

    pub(super) fn bonus(&self)->f32 {
        if self.rush>0. {1.+self.level(CLAW)*0.25} else {1.}
    }

    pub(super) fn reset_room(&mut self){
        self.offer.clear();
        self.waves.clear();
        self.trail=None;
        self.cast=false;
        self.rush=0.;
        self.streak=0;
        self.chain_left=0.;
        self.seal=None;
        self.timer=4.2;
    }

    pub(super) fn dash(&mut self,from:V){
        if self.levels[TRAIL]>0 {self.trail=Some(from);}
        if self.levels[CLAW]>0 {self.rush=1.1;}
    }

    fn tune(&mut self) {
        self.radius=164.+32.*self.level(SUN);
        self.power=20.+6.*self.level(SUN);
    }

    fn draft(&mut self,seed:u64){
        // A separate RNG stream keeps the map and physical drops identical on a retry.
        let mut rng=Rng(seed^0x7d9168e759abeb32);
        let mut pool:Vec<_>=(0..COUNT).filter(|&i| self.levels[i]<2).collect();
        self.offer.clear();
        for _ in 0..3.min(pool.len()){
            self.offer.push(pool.swap_remove(rng.index(pool.len())));
        }
    }

    pub(super) fn guard_damage(&mut self,dmg:f32)->f32 {
        self.streak=0;
        if !self.guard {return dmg}
        self.guard=false;
        (dmg-4.*self.level(GUARD)).max(0.)
    }
}

impl Game {
    pub(super) fn init_rites(&mut self,kit:u8,night:bool){
        self.rites=Rites {kit,night,charge:100,..Default::default()};
        self.rites.tune();
        self.weapon=Weapon::new(kit,if kit==1 {1}else{0},1);
        self.ammo=self.weapon.magazine;
    }

    pub(super) fn choose_rite(&mut self,index:usize){
        if self.rites.offer.is_empty() || !self.map[self.room].cleared {return}
        if index==3 {
            self.heal_player(16.);
        } else {
            let Some(&id)=self.rites.offer.get(index) else {return};
            if !self.grant_relic(id) {return}
        }
        self.rites.offer.clear();
    }

    pub(super) fn grant_relic(&mut self,id:usize)->bool{
        if id>=COUNT || self.rites.levels[id]>=2 {return false}
        self.rites.levels[id]+=1;
        if id==ROOT {self.max_hp+=12.;self.heal_player(12.);}
        if id==GUARD {self.rites.guard=true;}
        self.rites.tune();
        true
    }

    pub(super) fn request_cast(&mut self){
        if self.rites.charge==100 && !self.enemies.is_empty() {
            self.rites.cast=true;
            self.hearth_standoff=false;
        }
    }

    // One telegraph locks its location before damage. Shelter, a cleared room,
    // a modal book or a room transition must never leave a live mark behind.
    pub(super) fn night_tick(&mut self,dt:f32,sheltered:bool)->bool{
        if !self.rites.night || self.enemies.is_empty() || sheltered {return false}
        let r=&mut self.rites;
        r.timer-=dt;
        if r.timer<=1.15 && r.seal.is_none(){r.seal=Some(self.player);}
        if r.timer>0. {return false}
        let p=r.seal.take().unwrap();
        r.waves.push(Ripple{origin:p,end:p,radius:66.,kind:"seal"});
        r.timer=4.2;
        self.player.sub(p).len()<=66.
    }

    pub(super) fn tick_rites(&mut self,dt:f32){
        let r=&mut self.rites;
        r.waves.clear();
        r.rush=(r.rush-dt).max(0.);
        r.chain_left=(r.chain_left-dt).max(0.);
        if r.chain_left==0. {r.streak=0;}
        if let Some(from)=r.trail.take() {
            let dmg=7.*r.level(TRAIL);
            r.waves.push(Ripple{origin:from,end:self.player,radius:38.,kind:"trail"});
            for e in &mut self.enemies {
                if Self::segment_dist(from,self.player,e.p)<=38.{
                    Self::apply_hit(e,dmg,self.move_aim,4.,false,&mut self.hits);
                }
            }
        }
        if std::mem::take(&mut r.cast) && !self.enemies.is_empty(){
            r.charge=0;
            r.waves.push(Ripple{origin:self.player,end:self.player,radius:r.radius,kind:"lamp"});
            self.shots.retain(|s|!s.hostile || s.p.sub(self.player).len()>r.radius);
            let mut count=0;
            for e in &mut self.enemies {
                let d=e.p.sub(self.player);
                if d.len()<=r.radius && e.hp>0.{
                    Self::apply_hit(e,r.power,d.unit(),23.,true,&mut self.hits);
                    count+=1;
                }
            }
            if count>0 && r.levels[ICE]>0 {
                self.invuln=self.invuln.max(0.45*r.level(ICE));
            }
        }
    }

    pub(super) fn finish_contacts(&mut self,primary:usize){
        let r=&mut self.rites;
        // Only weapon contacts feed lightning. Secondary kills never cascade recursively.
        for i in primary..self.hits.len() {
            let hit=&self.hits[i];
            r.charge=r.charge.saturating_add(9+3*r.levels[SAND]).min(100);
            self.dash=(self.dash-0.12*r.level(WIND)).max(0.);
            r.strikes+=1;
            if r.levels[FORK]==0 || !r.strikes.is_multiple_of(3) {continue}
            let p=hit.p;
            if let Some(e)=self.enemies.iter_mut()
                .filter(|e|e.hp>0. && e.id!=hit.id && e.p.sub(p).len()<=240.)
                .min_by(|a,b|a.p.sub(p).len().total_cmp(&b.p.sub(p).len())) {
                r.waves.push(Ripple{origin:p,end:e.p,radius:0.,kind:"fork"});
                Self::apply_hit(e,7.*r.level(FORK),e.p.sub(p).unit(),2.,true,&mut self.hits);
            }
        }
        if r.levels[ASH]>0 {
            for i in 0..self.hits.len(){
                if !self.hits[i].killed {continue}
                let p=self.hits[i].p;
                r.waves.push(Ripple{origin:p,end:p,radius:104.,kind:"ash"});
                for e in &mut self.enemies{
                    let d=e.p.sub(p);
                    if d.len()<=104. {Self::apply_hit(e,8.*r.level(ASH),d.unit(),6.,false,&mut self.hits);}
                }
            }
        }
        if !self.hits.is_empty() {
            r.chain_left=2.2;
            r.streak=r.streak.saturating_add(self.hits.len() as u16);
            r.best=r.best.max(r.streak);
        }
        let kills=self.hits.iter().filter(|h|h.killed).count() as u16;
        r.kills+=kills;
        let heal=f32::from(kills)*r.level(RAVEN);
        if heal>0. {self.heal_player(heal);}
    }

    pub(super) fn on_clear(&mut self){
        let r=&mut self.rites;
        r.clears+=1;
        r.seal=None;
        r.timer=4.2;
        r.guard=r.levels[GUARD]>0;
        if self.floor==3 || self.map[self.room].kind!=BOSS {return}
        r.draft(self.seed ^ (u64::from(self.floor)<<48) ^ (self.room as u64));
    }

    pub(super) fn pull_loot(&mut self,dt:f32){
        let level=self.rites.level(TIDE);
        if level<=0. {return}
        for item in &mut self.pickups {
            if item.kind==1 {continue}
            let delta=self.player.sub(item.p);
            if delta.len()<34.+level*100. {item.p=item.p.add(delta.unit(),(dt*390.).min(delta.len()));}
        }
    }
}
