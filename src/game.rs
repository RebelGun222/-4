use serde::Serialize;

#[derive(Clone, Copy, Serialize, Default)]
pub struct V { pub x: f32, pub y: f32 }
impl V {
    fn new(x:f32,y:f32)->Self { Self{x,y} }
    fn sub(self,b:Self)->Self { Self::new(self.x-b.x,self.y-b.y) }
    fn len(self)->f32 { self.x.hypot(self.y) }
    fn unit(self)->Self { let l=self.len().max(0.0001); Self::new(self.x/l,self.y/l) }
    fn add(self,b:Self,k:f32)->Self { Self::new(self.x+b.x*k,self.y+b.y*k) }
}
#[derive(Clone, Serialize)]
pub struct Enemy { pub id:u32, pub p:V, pub hp:f32, pub max:f32, pub kind:u8, pub cd:f32, pub slow:f32 }
#[derive(Clone, Serialize)]
pub struct Shot { pub p:V, pub v:V, pub life:f32, pub damage:f32, pub hostile:bool, pub slow:bool }
#[derive(Clone, Serialize)]
pub struct CrateObj { pub p:V, pub hp:f32 }
#[derive(Serialize)]
pub struct Game {
    pub mode:String, pub floor:u8, pub room:u8, pub player:V, pub hp:f32, pub max_hp:f32,
    pub bank:i32, pub loot:i32, pub rank:i32, pub keys:u8, pub weapon:u8, pub tier:[u8;3],
    pub passive:u8, pub active:u8, pub ammo:u8, pub reload:f32, pub attack:f32, pub invuln:f32,
    pub enemies:Vec<Enemy>, pub shots:Vec<Shot>, pub crates:Vec<CrateObj>, pub traps:Vec<V>,
    pub cleared:[bool;5], pub reward:[bool;5], pub irreversible:bool, pub time:f32, pub message:String,
    pub next_enemy_id:u32, pub aim:V, pub swing:f32, pub boost:f32, pub dash:f32, pub seed:u64,
}
impl Default for Game {
    fn default()->Self {
        Self{ mode:"hub".into(),floor:1,room:0,player:V::new(480.,320.),hp:100.,max_hp:100.,
            bank:0,loot:0,rank:0,keys:0,weapon:0,tier:[1;3],passive:0,active:0,ammo:6,reload:0.,attack:0.,invuln:0.,
            enemies:vec![],shots:vec![],crates:vec![],traps:vec![],cleared:[false;5],reward:[false;5],
            irreversible:false,time:0.,message:"Дозорный, уничтожь Темногоба. Enter — в проклятый мир.".into(),
            next_enemy_id:0,aim:V::new(1.,0.),swing:0.,boost:0.,dash:0.,seed:29381429 }
    }
}
impl Game {
    fn random(&mut self)->f32 { self.seed=self.seed.wrapping_mul(6364136223846793005).wrapping_add(1); ((self.seed>>40) as f32)/16777216. }
    fn spawn(&mut self,kind:u8,p:V) {
        let hp=match kind {3=>280.,2=>100.,1=>36.,_=>26.} + self.floor as f32*9.;
        let id=self.next_enemy_id; self.next_enemy_id+=1;
        self.enemies.push(Enemy{id,p,hp,max:hp,kind,cd:0.6,slow:0.});
    }
    fn enter(&mut self,room:u8) {
        self.room=room; self.player=V::new(480.,400.); self.shots.clear();self.enemies.clear();self.crates.clear();self.traps.clear();
        if self.cleared[room as usize] {self.message="Комната зачищена.".into();return}
        self.message=match room {0=>"Вход: зачисти комнату, получи ключ.",1=>"Святилище: бонус и путь назад.",2=>"Запертая кладовая: ключ потрачен.",3=>"Путь без возврата.",_=>"Приспешник или Темногоб."}.into();
        if room==1 || room==2 {self.cleared[room as usize]=true;return}
        if room==4 {self.spawn(if self.floor==3 {3}else{2},V::new(480.,220.));}
        else {
            for i in 0..(2+self.floor+room/2) {
                let x=180.+self.random()*600.;let y=150.+self.random()*135.;
                self.spawn(i%2,V::new(x,y));
            }
        }
        for i in 0..3 {let y=160.+self.random()*230.;self.crates.push(CrateObj{p:V::new(135.+i as f32*340.,y),hp:18.});}
        if room>=3 {self.traps=vec![V::new(320.,300.),V::new(640.,300.)];}
    }
    fn start(&mut self) {
        let bank=self.bank;let rank=self.rank;let seed=self.seed.wrapping_add(1);
        *self=Self::default();self.bank=bank;self.rank=rank;self.seed=seed;self.mode="run".into();
        self.max_hp=100.+rank as f32*10.;self.hp=self.max_hp;self.enter(0);
    }
    fn finish(&mut self,win:bool) {
        self.bank=self.bank.saturating_add(self.loot).min(999999);self.loot=0;
        self.mode=if win {"win"}else{"dead"}.into();
        self.message=if win {"Темногоб повержен. Проклятие отступает."}else{"Дозорный пал. Собранные ресурсы сохранены."}.into();
    }
    pub fn command(&mut self,a:&str) {
        if a=="start" && self.mode=="hub" {self.start();return}
        if a=="hub" && (self.mode=="dead"||self.mode=="win") {self.mode="hub".into();self.message="Торговец: U — улучшить здоровье и урон за 15 осколков.".into();return}
        if a=="upgrade" && self.mode=="hub" {
            if self.bank>=15 && self.rank<20 {self.bank-=15;self.rank+=1;self.message="Кузнец укрепил дозорного.".into();}
            else {self.message="Не хватает осколков или достигнут предел.".into();}
            return
        }
        if self.mode!="run" {return}
        match a {
            "axe"=>self.weapon=0,"staff"=>self.weapon=1,"bow"=>self.weapon=2,
            "reload"=>if self.ammo<6 && self.reload<=0. {self.reload=1.1;},
            "dash"=>if self.dash<=0. {self.dash=1.2;self.invuln=0.25;self.player=self.player.add(self.aim,100.);},
            "active"=>if self.active>0 {self.active-=1;self.hp=(self.hp+30.).min(self.max_hp);self.boost=5.;},
            "reward"=>if self.cleared[self.room as usize] && !self.reward[self.room as usize] && (self.room==1||self.room==2) {
                self.reward[self.room as usize]=true;
                if self.room==1 {self.passive+=1;self.active+=1;self.message="Оберег: +урон и расходуемый отвар.".into();}
                else {let i=self.weapon as usize;self.tier[i]=(self.tier[i]+1).min(3);self.message="Оружие улучшено.".into();}
            },
            "left"=>if self.room==0 && self.cleared[0] && !self.irreversible {self.enter(1);},
            "right"=>if self.room==0 && self.cleared[0] && !self.irreversible {
                if self.cleared[2] {self.enter(2);} else if self.keys>0 {self.keys-=1;self.enter(2);} else {self.message="Нужен ключ.".into();}
            },
            "back"=>if (self.room==1||self.room==2) && !self.irreversible {self.enter(0);},
            "forward"=>if self.cleared[self.room as usize] {
                match self.room {0=>{self.irreversible=true;self.enter(3);},3=>self.enter(4),
                    4=>if self.floor==3 {self.finish(true)}else{self.floor+=1;self.room=0;self.cleared=[false;5];self.reward=[false;5];self.irreversible=false;self.enter(0);},
                    _=>{}}
            },
            _=>{}
        }
    }
    pub fn step(&mut self,dt:f32,mx:f32,my:f32,ax:f32,ay:f32,fire:bool) {
        if self.mode!="run" {return}
        self.time+=dt;self.attack=(self.attack-dt).max(0.);self.invuln=(self.invuln-dt).max(0.);
        self.swing=(self.swing-dt).max(0.);self.boost=(self.boost-dt).max(0.);self.dash=(self.dash-dt).max(0.);
        if self.reload>0. {self.reload-=dt;if self.reload<=0. {self.ammo=6;}}
        let m=V::new(mx,my);self.player=self.player.add(if m.len()>1. {m.unit()}else{m},dt*210.);
        self.player.x=self.player.x.clamp(54.,906.);self.player.y=self.player.y.clamp(124.,546.);
        let aim=V::new(ax,ay).sub(self.player);if aim.len()>1. {self.aim=aim.unit();}
        let damage=(15.+self.rank as f32*1.5+self.passive as f32*3.)*(1.+0.5*(self.tier[self.weapon as usize]-1) as f32)*if self.boost>0. {1.5}else{1.};
        if fire && self.attack<=0. && (self.weapon!=2 || (self.ammo>0 && self.reload<=0.)) {
            self.attack=match self.weapon {0=>0.37,1=>0.48,_=>0.16};self.swing=0.15;
            if self.weapon==0 {
                for e in &mut self.enemies {let d=e.p.sub(self.player);if d.len()<105. && (d.len()<30.||d.unit().x*self.aim.x+d.unit().y*self.aim.y>0.15) {e.hp-=damage*1.65;}}
                for c in &mut self.crates {if c.p.sub(self.player).len()<90. {c.hp-=damage*1.65;}}
            } else {
                if self.weapon==2 {self.ammo-=1;if self.ammo==0 {self.reload=1.1;}}
                let speed=if self.weapon==1 {400.}else{730.};
                self.shots.push(Shot{p:self.player,v:V::new(self.aim.x*speed,self.aim.y*speed),life:1.6,damage:damage*if self.weapon==1 {1.25}else{0.78},hostile:false,slow:self.weapon==1});
            }
        }
        let mut hurt=0.;
        for e in &mut self.enemies {
            if e.hp<=0. {continue}
            e.cd-=dt;e.slow=(e.slow-dt).max(0.);
            let d=self.player.sub(e.p);let dist=d.len();let v=d.unit();
            let speed=match e.kind {0=>100.,1=>68.,2=>120.,_=>85.}*if e.slow>0. {0.5}else{1.};
            if dist>if e.kind==1 {190.}else{23.} {e.p=e.p.add(v,speed*dt);}
            if e.cd<=0. {
                if e.kind==1 || e.kind==3 {
                    for k in if e.kind==3 { -1..=1 }else{0..=0} {
                        let angle=k as f32*0.28;let dir=V::new(v.x*angle.cos()-v.y*angle.sin(),v.x*angle.sin()+v.y*angle.cos());
                        self.shots.push(Shot{p:e.p,v:V::new(dir.x*250.,dir.y*250.),life:3.,damage:12.,hostile:true,slow:false});
                    }
                    e.cd=if e.kind==3 {0.85}else{1.6};
                } else if dist<38. {hurt+=if e.kind==2 {20.}else{10.};e.cd=0.8;}
            }
        }
        for s in &mut self.shots {
            s.p=s.p.add(s.v,dt);s.life-=dt;
            if s.p.x<35.||s.p.x>925.||s.p.y<105.||s.p.y>565. {s.life=0.;}
            if s.life<=0. {continue}
            if s.hostile {if s.p.sub(self.player).len()<20. {hurt+=s.damage;s.life=0.;}}
            else {
                for e in &mut self.enemies {if e.hp>0. && s.p.sub(e.p).len()<if e.kind>=2 {32.}else{18.} {e.hp-=s.damage;if s.slow {e.slow=1.8;}s.life=0.;break}}
                if s.life>0. {for c in &mut self.crates {if c.hp>0. && s.p.sub(c.p).len()<20. {c.hp-=s.damage;s.life=0.;break}}}
            }
        }
        self.shots.retain(|s|s.life>0.);
        let n=self.enemies.len();self.enemies.retain(|e|e.hp>0.);self.loot+=(n-self.enemies.len()) as i32*3;
        let n=self.crates.len();self.crates.retain(|c|c.hp>0.);self.loot+=(n-self.crates.len()) as i32*2;
        if self.time%2.2>1.3 && self.traps.iter().any(|t|t.sub(self.player).len()<32.) {hurt+=14.;}
        if hurt>0. && self.invuln<=0. {self.hp-=hurt;self.invuln=0.7;}
        if self.hp<=0. {self.hp=0.;self.finish(false);return}
        if self.enemies.is_empty() && !self.cleared[self.room as usize] {
            self.cleared[self.room as usize]=true;self.loot+=5;
            if self.room==0 {self.keys=self.keys.saturating_add(1);}
            self.message="Зачищено. Выбери путь.".into();
        }
    }
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn enemy_visual_ids_are_unique_across_rooms() {
        let mut g=Game::default();g.command("start");
        let ids:Vec<u32>=g.enemies.iter().map(|e|e.id).collect();
        assert_eq!(ids.len(),ids.iter().collect::<std::collections::HashSet<_>>().len());
        g.enemies.clear();g.step(0.,0.,0.,0.,0.,false);g.command("forward");
        assert!(g.enemies.iter().all(|e|!ids.contains(&e.id)));
    }
    #[test] fn lock_and_backtracking() {
        let mut g=Game::default();g.command("start");g.command("right");assert_eq!(g.room,0);
        g.enemies.clear();g.step(0.,0.,0.,0.,0.,false);assert_eq!(g.keys,1);
        g.command("right");assert_eq!(g.room,2);assert_eq!(g.keys,0);
        g.command("reward");g.command("reward");assert_eq!(g.tier[0],2);
        g.command("back");g.command("forward");g.command("back");assert_eq!(g.room,3);
    }
    #[test] fn three_floors_and_victory() {
        let mut g=Game::default();g.command("start");
        for floor in 1..=3 {assert_eq!(g.floor,floor);for _ in 0..3 {g.enemies.clear();g.step(0.,0.,0.,0.,0.,false);g.command("forward");}}
        assert_eq!(g.mode,"win");assert!(g.bank>0);
    }
    #[test] fn merchant_and_death() {
        let mut g=Game::default();g.bank=15;g.command("upgrade");g.command("start");
        assert_eq!(g.hp,110.);g.loot=7;g.hp=0.;g.step(0.,0.,0.,0.,0.,false);
        assert_eq!(g.mode,"dead");assert_eq!(g.bank,7);g.command("hub");assert_eq!(g.mode,"hub");
    }
}
