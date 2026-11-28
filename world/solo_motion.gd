extends RefCounted
## Sprite templates and their visual timing, separate from input and cooldowns.
const PACKS := {
 "thrust": [17, 4], "sweep": [17, 4], "air": [17, 4], "dodge": [17, 4], "run": [16, 4],
 "thrust_fx": [6, 3], "sweep_fx": [6, 3], "heavy_fx": [6, 3],
 "raider_walk":[8,4], "guard_walk":[8,4], "warden_walk":[8,4],
 "rush_fx":[3,3], "eddy":[3,3], "ritual":[6,3], "skills":[12,4],
}
# [pose template, effect template, reverse arc in the vertical plane]
const MOVES := {
 "pike1":["thrust","thrust_fx",false],
 "pike2":["sweep","sweep_fx",true],
 "pike3":["sweep","heavy_fx",false],
 "thrust1":["thrust","thrust_fx",false],
 "thrust2":["thrust","thrust_fx",false],
 "thrust3":["thrust","heavy_fx",false],
 "spear_lift":["sweep","sweep_fx",false],
 "pikeheavy":["sweep","heavy_fx",false],
 "pikeair":["air","sweep_fx",false],
 "pike_dive":["air","heavy_fx",true],
 "pike_ult":["sweep","heavy_fx",false],
 "tide_dash":["thrust","rush_fx",false],
 "eddy_cast":["sweep","eddy",false],
 "ritual_cast":["sweep","ritual",false],
}
const FX_END := 12
static var frames := {}
static func load_packs() -> void:
 if not frames.is_empty():
  return
 for key: String in PACKS:
  var path := "res://assets/motion/%s.png" % key
  if not ResourceLoader.exists(path):
   continue
  var texture: Texture2D = load(path)
  var spec: Array = PACKS[key]
  var cell := Vector2(texture.get_width()/float(spec[1]),texture.get_height()/ceilf(float(spec[0])/spec[1]))
  var clip: Array[AtlasTexture] = []
  for i in spec[0]:
   var a:=AtlasTexture.new()
   a.atlas=texture
   a.region=Rect2(Vector2(i%int(spec[1]),floorf(float(i)/spec[1]))*cell,cell)
   a.filter_clip=true
   clip.append(a)
  frames[key]=clip

static func clip_frame(key: String,index: int) -> Texture2D:
 return frames[key][clampi(index,0,frames[key].size()-1)] if frames.has(key) else null

static func pose_index(move: String, age: int, onset: int, duration: int, total: int) -> int:
 # Vary time spent per key pose; the strike frame always matches the hit window.
 if move=="pikeair":
  return clampi(4+floori(float(age)*7.0/maxi(1,total)),4,10)
 if move=="pike_dive":
  if age<onset:
   return clampi(8+floori(3.0*age/maxi(1,onset)),8,10)
  return clampi(11+floori(6.0*(age-onset)/maxi(1,total-onset)),11,16)
 if age<onset:
  return clampi(floori(8.0*age/maxi(1,onset)),0,7)
 if age<onset+duration:
  return 8+clampi(floori(5.0*(age-onset)/maxi(1,duration)),0,4)
 return 13+clampi(floori(4.0*(age-onset-duration)/maxi(1,total-onset-duration)),0,3)

static func reach_scale(age: int, onset: int, duration: int) -> float:
 return lerpf(.78,1.0,clampf(float(age-onset+1)/maxi(1,mini(4,duration)),0,1))
