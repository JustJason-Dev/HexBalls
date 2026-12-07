Config = {
 PreviewBone = 57005, -- SKEL_R_Hand (preview smoke)
 CastBone = 39317, -- SKEL_Neck_1 (throat/neck)

 Command = 'shadowball', SelfDamage = true, VerticalTolerance = 1.5, Damage = 150, DamageDiameter = 2.0, Range = 40.0, Speed = 20.0,
 HomingTimeout = 12000, -- Maximum entity-lock flight time in milliseconds
 Cooldown = 1500, RenderDistance = 100.0, RequireAce = false,
 TargetColor = {150, 50, 230, 43}, -- RGBA targeting orb
 Asset = 'core', Effect = 'exp_grd_bzgas_smoke',
 PreviewScale = 0.18, ProjectileScale = 0.35, ImpactScale = 0.65,
 ImpactDuration = 700, Alpha = 0.85, Color = {0.08, 0.08, 0.12}
}

-- Spell-specific visual overrides; Damage is HP per target; DamageDiameter is in meters. Controls are shared. Global values above are fallbacks.
-- Set Enabled=false to disable a spell command and reject its casts on the server.
-- TargetingMode: 'free' (original aim) or 'entity' (arrow-key lock).
-- AllowTargetingModeSwitch=false locks the spell to TargetingMode (including command arguments).
-- When enabled, players can switch with Z or /spell free or /spell entity.
Config.Spells = {
 shadowball = {Enabled=true, TargetingMode='free', AllowTargetingModeSwitch=true, Damage=150, DamageDiameter=2.0, ImpactScale=5.0, ProjectileScale=0.60, Command=Config.Command, Asset=Config.Asset, Effect=Config.Effect, Color=Config.Color, Alpha=Config.Alpha, TargetColor=Config.TargetColor},
 fireball = {Enabled=true, TargetingMode='free', AllowTargetingModeSwitch=true, Damage=150, DamageDiameter=2.0, Command='fireball', Asset='core', Effect='exp_grd_grenade', Burst=true, PreviewSpell='shadowball', Scale=0.11, Interval=200, Alpha=1.0, TargetColor={255,125,20,43}},
 waterball = {Enabled=true, TargetingMode='free', AllowTargetingModeSwitch=true, Damage=150, DamageDiameter=2.0, Command='waterball', Asset='core', Effect='water_splash_ped', Burst=true, Scale=0.55, Interval=60, PreviewScale=0.18, PreviewInterval=150, ImpactScale=5.0, ProjectileOrbSize=0.20, ProjectileOrbColor={35,145,255,145}, HandBone=64017, HandOffsetX=0.025, HandOffsetY=0.0, HandOffsetZ=0.0, HandOrbSize=0.06, HandOrbColor={35,145,255,90}, ImpactOrbSize=2.5, ImpactOrbDuration=450, Alpha=1.0, TargetColor={35,145,255,43}},
 bloodball = {Enabled=true, TargetingMode='free', AllowTargetingModeSwitch=true, Damage=150, DamageDiameter=2.0, Command='bloodball', Asset='core', Effect='blood_stab', Burst=true, Scale=0.55, Interval=80, PreviewScale=0.22, PreviewInterval=150, ImpactScale=2.0, Alpha=1.0, TargetColor={230,25,35,43}},
 zapball = {Enabled=true, TargetingMode='free', AllowTargetingModeSwitch=true, Damage=150, DamageDiameter=2.0, Command='zapball', Asset='core', Effect='ent_dst_elec_fire_sp', Burst=true, Scale=0.55, Interval=65, PreviewScale=0.18, PreviewInterval=120, ImpactScale=1.6, Alpha=1.0, TargetColor={255,255,255,43}},
 lightball = {Enabled=true, TargetingMode='free', AllowTargetingModeSwitch=true, Damage=150, DamageDiameter=2.0, Command='lightball', Glow=true, TargetColor={255,255,255,43}, HandBone=64017, HandOffsetX=0.025, HandOffsetY=0.0, HandOffsetZ=0.0, HandSize=0.06, HandAlpha=64, HandLightRange=1.0, HandLightIntensity=0.5, ProjectileSize=0.55, ImpactSize=1.4, LightRange=4.0, LightIntensity=2.0, FlashDuration=250, FlashRange=12.0, FlashIntensity=12.0},
 leafball = {Enabled=true, TargetingMode='free', AllowTargetingModeSwitch=true, Damage=150, DamageDiameter=2.0, Command='leafball', Leaf=true, Asset='core', Effect='ent_dst_plant_leaves', ImpactEffect='ent_amb_wind_leaves_swirl', HandBone=64017, Alpha=1.0, TargetColor={55,200,75,43}, PreviewScale=0.2, PreviewInterval=120, Scale=0.55, Interval=80, ImpactScale=1.5, SwirlScale=1.0, ImpactRadius=1.0, ImpactInterval=200, LeafDuration=3000, LightRange=2.0, LightIntensity=0.6},
 rockball = {Enabled=true, TargetingMode='free', AllowTargetingModeSwitch=true, Damage=150, DamageDiameter=2.0, Command='rockball', Rock=true, HandScale=0.15, ProjectileScale=0.50, Models={'prop_rock_4_cl_2','prop_rock_4_cl_1','prop_rock_5_smash3'}, HandBone=57005, HandOffset={0.10,0.02,0.0}, TargetColor={139,90,43,43}, FragmentCount=4, FragmentDuration=650, FragmentRadius=1.0, Asset='core', Effect='ent_dst_rocks', ImpactScale=1.0},
 voidball = {Enabled=true, TargetingMode='free', AllowTargetingModeSwitch=true, Damage=150, DamageDiameter=2.0, Command='voidball', Void=true, Glow=true, Asset='core', Effect='exp_grd_bzgas_smoke', Color={0.08,0.03,0.12}, Alpha=0.85, TargetColor={105,25,190,43}, HandBone=64017, HandOffsetX=0.025, HandOffsetY=0.0, HandOffsetZ=0.0, HandSize=0.06, HandAlpha=220, HandLightRange=0.6, HandLightIntensity=0.25, ProjectileSize=0.55, ProjectileSmokeScale=0.25, LightRange=3.0, LightIntensity=2.5, ImpactScale=3.0, VoidImpactDuration=1800, FlashDuration=450, FlashRange=14.0, FlashIntensity=18.0},
 iceball = {Enabled=true, TargetingMode='free', AllowTargetingModeSwitch=true, Damage=150, DamageDiameter=2.0, Command='iceball', Asset='core_snow', Effect='bang_snow', Burst=true, Scale=1.10, Interval=65, PreviewScale=0.18, PreviewInterval=120, ImpactScale=6.0, Alpha=1.0, TargetColor={165,229,255,43}}
}
