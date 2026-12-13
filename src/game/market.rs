use super::*;

const FLOOR_CHEST:V=V::new(286.,382.);
const RELIC:V=V::new(320.,270.);
const SHOP:V=V::new(653.,317.);
const CAP:i32=999_999;

#[derive(Default,Serialize)]
pub(super) struct Market {
    pub(super) purse:u8,
    pub(super) stalls:u8,
    pub(super) loss:i32,
    pub(super) keep:i32,
    pub(super) home_prices:[i32;3],
    prices:[i32;3],
    stock:[usize;3],
    sold:[bool;4],
    chest:bool,
    found:bool,
    chest_yield:i32,
}

#[derive(Serialize)]
pub(crate) struct Stall {
    p:V, kind:&'static str, near:bool, used:bool,
}

impl Market { pub(super) fn new() -> Self { Self {keep:50,home_prices:[10,12,8],..Default::default()} } }
impl Game {
    pub(crate) fn restore_home(&mut self, purse:i32, stalls:i32) {
        if self.mode!="hub" {return}
        self.market.purse=purse.clamp(0,4) as u8;
        self.market.stalls=stalls.clamp(0,3) as u8;
        self.price_home();
    }
    pub(crate) fn price_home(&mut self){
        let m=&mut self.market;
        m.keep=50+10*i32::from(m.purse);
        m.home_prices=[
            if m.purse==4 {0} else {10+10*i32::from(m.purse)},
            if m.stalls==3 {0} else {12+12*i32::from(m.stalls)},
            if self.rank>=10 {0} else {8+4*self.rank},
        ];
    }
    pub(super) fn invest(&mut self,i:usize){
        self.price_home();
        let Some(&price)=self.market.home_prices.get(i) else {return};
        if price==0 || self.bank<price {return}
        self.bank-=price;
        match i {0=>self.market.purse+=1,1=>self.market.stalls+=1,_=>self.rank+=1}
        self.price_home();
    }
    pub(super) fn settle(&mut self,win:bool){
        let available=if win {self.loot}else{self.loot*self.market.keep/100};
        self.result_award=available.min(CAP-self.bank);
        self.market.loss=self.loot-self.result_award;
        self.bank+=self.result_award;
        self.loot=0;
    }
    pub(super) fn stock_floor(&mut self){
        let m=&mut self.market;
        let mut rng=Rng(self.seed ^ (u64::from(self.floor)<<39) ^ 0x756fe118a3cf7595);
        let mut pool:Vec<_>=(0..12).filter(|&i| self.rites.levels[i]<2).collect();
        for entry in &mut m.stock {
            *entry=if pool.is_empty(){12}else{pool.swap_remove(rng.index(pool.len()))};
        }
        m.found=false;
        m.chest=false;
        m.sold=[false;4];
        m.chest_yield=4+rng.index(5) as i32;
        m.prices=[10+i32::from(self.floor)*2-i32::from(m.stalls)*2,5,4];
    }
    pub(crate) fn stall(&self)->Option<Stall>{
        if self.mode!="run" || self.book_open || !self.map.get(self.room)?.cleared {return None}
        let (kind,p,used)=match self.map[self.room].kind {
            MERCHANT=>("shop",SHOP,false),
            TREASURE=>("relic",RELIC,self.market.found),
            dungeon::COMBAT if self.room==0=>("chest",FLOOR_CHEST,self.market.chest),
            _=>return None,
        };
        Some(Stall{p,kind,near:self.player.sub(p).len()<=72.,used})
    }
    pub(super) fn trade(&mut self,slot:usize){
        let Some(stall)=self.stall().filter(|s|s.near && !s.used) else {return};
        match stall.kind{
            "chest" if slot==0 && self.keys>0=>{
                self.keys-=1;
                self.market.chest=true;
                self.loot+=self.market.chest_yield;
                self.active=self.active.saturating_add(1);
            }
            "relic" if slot==0=>{
                if !self.grant_relic(self.market.stock[0]) {return}
                self.market.found=true;
            }
            "shop" if slot<4 && !self.market.sold[slot]=>{
                if slot==3 {
                    if self.max_hp<=12. || !self.grant_relic(self.market.stock[2]) {return}
                    self.max_hp-=12.;
                    let excess=(self.hp-self.max_hp).max(0.);
                    self.hp-=excess;
                    self.floor_stats[usize::from(self.floor-1)].lost_hp+=excess;
                }else{
                    let cost=self.market.prices[slot];
                    if self.loot<cost {return}
                    match slot{
                        0=>if !self.grant_relic(self.market.stock[1]) {return},
                        1 if self.active<255=>self.active+=1,
                        2 if self.keys<255=>self.keys+=1,
                        _=>return,
                    }
                    self.loot-=cost;
                }
                self.market.sold[slot]=true;
            }
            _=>{}
        }
    }
}

#[cfg(test)]
mod tests{
    use super::*;
    fn run()->Game{
        let mut g=Game::default();
        g.command("start:1A");
        g
    }
    #[test] fn chest_key_competes_with_door_and_no_duplicate_on_return(){
        let mut g=run();
        g.player=FLOOR_CHEST;
        g.keys=1;
        g.command("trade:0");
        assert_eq!(g.keys,1,"blocked in combat");
        g.enemies.clear();g.map[0].cleared=true;
        g.player=NAME_HEARTH;g.command("trade:0");assert_eq!(g.keys,1);
        g.player=FLOOR_CHEST;g.command("trade:0");
        assert_eq!((g.keys,g.active,g.loot),(0,1,g.market.chest_yield));
        g.save_room();g.enter(1,NAME_HEARTH);g.enter(0,FLOOR_CHEST);
        g.keys=1;g.command("trade:0");
        assert_eq!(g.keys,1);assert!(g.stall().unwrap().used);
    }
    #[test] fn separate_wallet_and_exact_cost_on_return(){
        let mut g=run();
        let smith=g.map.iter().position(|r|r.kind==MERCHANT).unwrap();
        g.enter(smith,SHOP);g.bank=300;
        let prices=g.market.prices;
        g.command("trade:2");assert_eq!(g.keys,0);
        g.loot=prices.iter().sum();
        for i in [2,0,1,1,2,3,3,0] {g.command(&format!("trade:{i}"));}
        assert_eq!((g.keys,g.active,g.loot,g.bank),(1,1,0,300));
        assert_eq!((g.hp,g.max_hp),(88.,88.));
        assert_eq!(g.rites.levels.iter().sum::<u8>(),2);
        g.save_room();g.enter(0,NAME_HEARTH);g.enter(smith,SHOP);
        assert!(g.market.sold.iter().all(|sold|*sold));
        g.finish(false);g.command("retry");
        assert_eq!(g.max_hp,100.);
        assert!(g.market.sold.iter().all(|sold|!*sold));
        assert_eq!(g.rites.levels,[0;12]);
    }
    #[test] fn useful_relic_once_even_after_backtracking(){
        let mut g=run();
        let treasure=g.map.iter().position(|r|r.kind==TREASURE).unwrap();
        g.enter(treasure,RELIC);
        g.command("trade:0");g.command("trade:0");
        assert_eq!(g.rites.levels.iter().sum::<u8>(),1);
        assert!(g.stall().unwrap().used);
        assert_eq!(g.keys,0);
    }
    #[test] fn settlement_and_home_caps(){
        for n in 0..=4 {
            let mut g=Game::default();
            g.restore_home(n,3);
            g.bank=40;g.command("start:0");g.loot=19;
            g.command("invest:2");assert_eq!(g.rank,0);
            g.finish(false);
            let reward=19*(50+10*n)/100;
            assert_eq!((g.bank,g.market.loss),(40+reward,19-reward));
            g.command("hub");g.command("invest:0");
            assert_eq!(g.market.purse,(n+1).min(4) as u8);
            let before=g.bank;
            g.command("invest:1");assert_eq!(g.bank,before);
            g.command("invest:2");assert_eq!(g.bank,before-8);
            g.command("start:0");
            assert_eq!(g.max_hp,102.);
            assert_eq!(g.market.prices[0],6);
            g.loot=19;g.finish(true);assert_eq!(g.result_award,19);
        }
    }
}
