extends RefCounted
const Body=preload("res://world/fighter.gd")
const ROUTES:=["rift","abyss"]
const PRISMS:=[Vector2(511,459),Vector2(937,554)]
const PRISM_WARN:=60
const LINE_HALF:=29.0
const LINE_TIME:=26

static func create(route:String)->Dictionary:
 if route!="rift":
  return {}
 return {"index":-1,"last":-1,"reflected":false,"face":1}

static func plate_for(s,room_number: int=0)->String:
 if room_number==0: room_number=s.room
 var last:bool=room_number==s.route_length()
 match s.journey_route:
  "rift":return "res://assets/rooms/end_rift_engine.webp" if last or (room_number>1 and posmod(room_number+s.journey_seed,2)==0) else "res://assets/rooms/end_rift_entry.webp"
  "abyss":return "res://assets/rooms/end_abyss_vault.webp" if last else "res://assets/rooms/end_abyss_path.webp"
 return ""

static func in_beam(p:Vector2,z:float,from:Vector2,face:int)->bool:
 return (p.x-from.x)*face>=-12.0 and absf(p.y-from.y)<=LINE_HALF and z<48.0

static func hit_prism(s,f:Body)->void:
 if s.journey_route!="rift" or s.area_warning<=0 or not f.live() or s.end_props.index<0 or s.end_props.reflected:
  return
 var p:Vector2=PRISMS[s.end_props.index]
 var d:=p-f.p
 var reach:=f.strike_reach()
 if d.x*f.face< -13.0 or d.x*f.face>reach+19.0 or absf(d.y)>float(f.attack_row()[4])+14.0 or not f.vertical_reach(0.0,f.attack_row()):
  return
 s.end_props.reflected=true
 s.record("prism_reflected",f,null)
 s.play("impact_guard")

static func beam(s,p:Vector2)->void:
 var state:Dictionary=s.end_props
 s.area_hit_life=LINE_TIME
 s.play("surge")
 if state.reflected:
  for foe in s.mobs:
   if foe.hp<=0 or not in_beam(foe.p,foe.z,p,state.face):
    continue
   var before:int=foe.hp
   foe.hp=maxi(0,foe.hp-(124 if foe.type=="warden" else 96))
   foe.flash=8
   if foe.type=="warden":
    s.damage_poise(foe,26)
   elif not foe.super_armor():
    foe.start("")
    foe.lock=maxi(foe.lock,19)
   s.fx.append({"kind":"hit","p":foe.p-Vector2(0,52),"life":25,"n":before-foe.hp,"face":state.face,"enemy":false,"strength":3})
   s.record("prism_hit",s.hero,foe)
 elif in_beam(s.hero.p,s.hero.z,p,state.face):
  if s.hero.invulnerable():
   s.reward_dodge()
  else:
   s.hurt_hero(33,state.face,true)

static func update(s)->bool:
 if s.journey_route!="rift":
  return false
 var state:Dictionary=s.end_props
 if s.area_hit_life>0:
  s.area_hit_life-=1
 if s.area_warning>0:
  s.area_warning-=1
  if s.area_warning==0:
   beam(s,PRISMS[state.index])
  return true
 if s.area_tick%229==105:
  state.index=(0 if s.hero.p.y<503.0 else 1) if state.last<0 else 1-state.last
  state.last=state.index
  state.face=1 if state.index==0 else -1
  state.reflected=false
  s.area_target=PRISMS[state.index]
  s.area_warning=PRISM_WARN
 return true

static func hint(s)->String:
 if s.exit_open:return ""
 if s.journey_route=="rift":
  if s.area_warning>0:
   return "折射完成，光束将伤到怪物" if s.end_props.reflected else "打击亮起的棱镜，可用光束打敌人"
  return "留意两侧棱镜的预警"
 if s.journey_route=="abyss" and s.room==s.route_length():
  return "看清带箭头的枪路，向侧面让开"
 return ""
