use serde::Serialize;

#[derive(Clone, Copy, Debug, PartialEq, Serialize)]
pub struct Weapon {
    pub kind:u8,pub variant:u8,pub tier:u8,pub name:&'static str,pub damage:f32,
    pub cooldown:f32,pub range:f32,pub speed:f32,pub magazine:u8,pub reload_time:f32,pub knockback:f32,pub arc_half:f32,pub release_phase:f32,
}
impl Weapon {
    pub fn new(kind:u8,variant:u8,tier:u8)->Self {
        let kind=kind.min(2);let variant=variant.min(2);let tier=tier.clamp(1,3);
        let (name,damage,cooldown,range,speed,mag,reload,knockback)=match (kind,variant) {
            (0,0)=>("Походный топор",10.,0.48,92.,0.,0,0.,20.),
            (0,1)=>("Секира дозора",14.,0.72,111.,0.,0,0.,28.),
            (0,_)=>("Лесной топор",8.,0.34,76.,0.,0,0.,15.),
            (1,0)=>("Ивовый посох",8.,0.48,510.,390.,0,0.,9.),
            (1,1)=>("Морозный жезл",6.,0.36,455.,490.,0,0.,7.),
            (1,_)=>("Посох углей",13.,0.68,620.,330.,0,0.,14.),
            (2,0)=>("Самострел",7.,0.32,620.,660.,6,1.30,11.),
            (2,1)=>("Тяжёлый арбалет",13.,0.60,720.,570.,4,1.55,20.),
            _=>("Скорострел",5.,0.22,500.,740.,9,1.65,7.),
        };
        let damage=damage*(1.+0.25*f32::from(tier-1));
        let arc_half=if kind==0 {match variant {1=>1.15,2=>0.82,_=>0.98}}else{0.};
        let release_phase=match kind {0=>0.5,1=>0.42,_=>0.25};
        Self{kind,variant,tier,name,damage,cooldown,range,speed,magazine:mag,reload_time:reload,knockback,arc_half,release_phase}
    }
    pub fn upgrade(self)->Self {Self::new(self.kind,self.variant,(self.tier+1).min(3))}
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn weapon_tiers_and_tradeoffs() {
        for kind in 0..3 {for variant in 0..3 {
            let w=Weapon::new(kind,variant,1);let higher=w.upgrade();
            assert!(higher.damage>w.damage);assert_eq!(higher.cooldown,w.cooldown);
            assert_eq!(higher.upgrade().upgrade().tier,3);
        }}
        assert!(Weapon::new(0,1,1).damage>Weapon::new(0,2,1).damage);
        assert!(Weapon::new(0,1,1).cooldown>Weapon::new(0,2,1).cooldown);
    }
}
