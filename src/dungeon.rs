use serde::Serialize;

pub const DIRS:[(i32,i32);4]=[(0,-1),(1,0),(0,1),(-1,0)];
pub const COMBAT:u8=0;
pub const TREASURE:u8=1;
pub const MERCHANT:u8=2;
pub const BOSS:u8=3;
pub const PIER_HEARTH:usize=0;
pub const PIER_JUNCTION:usize=3;

pub fn lower_pier_bridge(rooms:&mut [Room]) {
    rooms[PIER_HEARTH].doors[1]=PIER_JUNCTION as i32;
    rooms[PIER_JUNCTION].doors[3]=PIER_HEARTH as i32;
}

#[derive(Clone, Debug, PartialEq, Serialize)]
pub struct Room {
    pub x:i32,pub y:i32,pub doors:[i32;4],pub kind:u8,
    pub visited:bool,pub cleared:bool,pub locked:bool,pub upgraded:bool,pub cache_used:bool,
}
impl Room {
    fn new(x:i32,y:i32)->Self {
        Self{x,y,doors:[-1;4],kind:COMBAT,visited:false,cleared:false,locked:false,upgraded:false,cache_used:false}
    }
}
#[derive(Clone)]
pub struct Rng(pub u64);
impl Rng {
    pub fn next(&mut self)->u64 {
        // SplitMix64: deterministic across platforms and valid for seed zero.
        self.0=self.0.wrapping_add(0x9E3779B97F4A7C15);
        let mut z=self.0;
        z=(z^(z>>30)).wrapping_mul(0xBF58476D1CE4E5B9);
        z=(z^(z>>27)).wrapping_mul(0x94D049BB133111EB);
        z^(z>>31)
    }
    pub fn index(&mut self,n:usize)->usize {(self.next()%(n as u64)) as usize}
    pub fn float(&mut self)->f32 {((self.next()>>40) as f32)/16777216.0}
}

pub fn generate(seed:u64,floor:u8)->Vec<Room> {
    let mut rng=Rng(seed^u64::from(floor).wrapping_mul(0xD6E8FEB86659FD93));
    let target=6+usize::from(floor);
    let mut rooms=vec![Room::new(0,0)];
    let mut depths=vec![0usize];
    // Keep a predictable choice at the hearth; the rest of the floor varies by seed.
    // The missing edge from the hearth to the junction is the raised bridge.
    let grown_from=if floor==1 {
        rooms.extend([Room::new(0,-1),Room::new(1,-1),Room::new(1,0)]);
        for (from,dir,to) in [(0,0,1),(1,1,2),(2,2,3)] {
            rooms[from].doors[dir]=to as i32;
            rooms[to].doors[(dir+2)%4]=from as i32;
        }
        depths.extend([1,2,3]);
        PIER_JUNCTION
    } else {0};
    while rooms.len()<target {
        let mut candidates=Vec::new();
        for (i,r) in rooms.iter().enumerate().skip(grown_from) {
            for (d,(dx,dy)) in DIRS.iter().enumerate() {
                let x=r.x+dx;let y=r.y+dy;
                if !rooms.iter().any(|q|q.x==x&&q.y==y) && x.abs()<=4 && y.abs()<=4 {
                    candidates.push((i,d,x,y));
                }
            }
        }
        let (p,d,x,y)=candidates[rng.index(candidates.len())];
        let id=rooms.len();let mut r=Room::new(x,y);
        r.doors[(d+2)%4]=p as i32;
        rooms[p].doors[d]=id as i32;
        rooms.push(r);depths.push(depths[p]+1);
    }
    let boss=(1..rooms.len()).max_by_key(|&i|(depths[i],i)).unwrap();
    rooms[boss].kind=BOSS;
    let mut special:Vec<usize>=((grown_from+1)..rooms.len()).filter(|&i|i!=boss).collect();
    // Prefer dead-end special rooms, but never block the boss route with a lock.
    let shop_candidates:Vec<_>=special.iter().copied().filter(|&i|rooms[i].doors.iter().filter(|&&d|d>=0).count()==1).collect();
    let shop=if shop_candidates.is_empty(){special[rng.index(special.len())]}else{shop_candidates[rng.index(shop_candidates.len())]};
    rooms[shop].kind=MERCHANT;
    special.retain(|&i|i!=shop);
    let leaves:Vec<_>=special.iter().copied().filter(|&i|rooms[i].doors.iter().filter(|&&d|d>=0).count()==1).collect();
    let treasure=if leaves.is_empty(){special[rng.index(special.len())]}else{leaves[rng.index(leaves.len())]};
    rooms[treasure].kind=TREASURE;
    rooms[treasure].locked=rooms[treasure].doors.iter().filter(|&&d|d>=0).count()==1;
    rooms
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn seeded_layouts_are_connected_and_reciprocal() {
        for seed in 0..128 {
            for floor in 1..=3 {
                let rooms=generate(seed,floor);assert_eq!(rooms,generate(seed,floor));
                assert_eq!(rooms.len(),6+floor as usize);
                for kind in [TREASURE,MERCHANT,BOSS] {assert_eq!(rooms.iter().filter(|r|r.kind==kind).count(),1);}
                let mut seen=vec![false;rooms.len()];let mut stack=vec![0usize];
                while let Some(i)=stack.pop() {
                    if seen[i] {continue} seen[i]=true;
                    for (d,&n) in rooms[i].doors.iter().enumerate() {
                        if n<0 {continue}
                        let n=n as usize;assert_eq!(rooms[n].doors[(d+2)%4],i as i32);
                        assert_eq!((rooms[n].x-rooms[i].x,rooms[n].y-rooms[i].y),DIRS[d]);
                        stack.push(n);
                    }
                }
                assert!(seen.iter().all(|v|*v));
                assert!(rooms.iter().all(|r|!r.locked||r.doors.iter().filter(|&&d|d>=0).count()==1));
            }
        }
        assert_ne!(generate(1,1),generate(2,1));
    }
}
