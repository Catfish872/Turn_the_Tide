extends RefCounted
## Four cold routes share combat time, but not collision or avoidance rules.
const ROUTES:=["bridge","beacon","aerie","avalanche"]
const RELIGHT_BUTTON:=Rect2(469,600,249,53)
const WARN:=52
const BANKS:=[Vector2(357,459),Vector2(923,548)]
const FIRES:=[Vector2(408,485),Vector2(974,539)]
const WARM_RADII:=Vector2(116,45)
const LAND_RADII:=Vector2(145,55)
const BANK_RADII:=Vector2(103,47)

static func plate_for(s,room_number: int=0)->String:
 if room_number==0: room_number=s.room
 if not s.journey_route in ROUTES:
  return ""
 if s.journey_route=="avalanche" and s.journey_detour and room_number==2:
  return "res://assets/rooms/snow_bridge.webp"
 return "res://assets/rooms/snow_%s.webp"%s.journey_route

static func create(route: String, seed: int, room: int)->Dictionary:
 if not route in ROUTES:
  return {}
 return {"dir":1 if posmod(seed+room,2)==0 else -1,"laney":500.0,"front":0.0,"sweep":false,
  "fires":[true,true] if room==1 else [posmod(seed+room,2)==0,posmod(seed+room,2)!=0],
  "touched":false,"rings":[]}

static func inside(p: Vector2,c: Vector2,r: Vector2)->bool:
 return ((p-c)/r).length_squared()<=1.0

static func sheltered(p: Vector2)->bool:
 return BANKS.any(func(c):return inside(p,c,BANK_RADII))

static func warm(s,p: Vector2)->bool:
 for i in FIRES.size():
  if s.snow_props.fires[i] and inside(p,FIRES[i],WARM_RADII):
   return true
 return false

static func cold_fire(s)->int:
 if s.journey_route!="beacon" or s.exit_open or s.hero.z>=8.0 or s.hero.move!="":
  return -1
 for i in FIRES.size():
  if not s.snow_props.fires[i] and s.hero.p.distance_to(FIRES[i])<=87:
   return i
 return -1

static func relight(s)->void:
 var i:=cold_fire(s)
 if i<0:
  return
 s.snow_props.fires[i]=true
 s.fx.append({"kind":"land","p":FIRES[i],"life":20,"face":1,"strength":2,"width":109})
 s.play("good")
 s.record("beacon_relight",s.hero,null)

static func hero_hit(s,amount:int,dir:int,heavy:bool)->bool:
 if s.hero.invulnerable():
  s.reward_dodge()
  return false
 s.hurt_hero(amount,dir,heavy)
 s.rumble=maxf(s.rumble,6.0 if heavy else 3.0)
 return true

static func update(s)->bool:
 if not s.journey_route in ROUTES:
  return false
 var state: Dictionary=s.snow_props
 if s.area_hit_life>0:
  s.area_hit_life-=1
 if s.journey_route=="aerie":
  update_aerie(s,state)
  return true
 if state.sweep:
  state.front+=28.0*float(state.dir)
  if not state.touched and absf(s.hero.p.x-state.front)<48.0:
   state.touched=true
   if not sheltered(s.hero.p) and s.hero.z<45.0:
    hero_hit(s,28,state.dir,true)
  if state.front< -120.0 or state.front>1400.0:
   state.sweep=false
  return true
 if s.area_warning>0:
  s.area_warning-=1
  if s.area_warning==0:
   s.area_hit_life=23
   if s.journey_route=="bridge" and absf(s.hero.p.y-state.laney)<=31.0:
    if hero_hit(s,16,state.dir,false) and not s.hero.super_armor():
     s.hero.speed.x=float(state.dir)*282.0
   elif s.journey_route=="beacon" and not warm(s,s.hero.p):
    hero_hit(s,21,state.dir,false)
   elif s.journey_route=="avalanche":
    state.sweep=true
    state.front=-57.0 if state.dir>0 else 1337.0
    state.touched=false
   s.play("surge")
  return true
 var cycle:=236 if s.journey_route=="beacon" else 207
 if s.area_tick%cycle==110:
  s.area_warning=WARN
  state.dir=-state.dir
  state.laney=471.0 if s.hero.p.y<511.0 else 550.0
 return true

static func update_aerie(s,state: Dictionary)->void:
 # Timings are checked against the falling boss, not a free-running damage clock.
 var boss: FighterBody=null
 for enemy in s.mobs:
  if enemy.type=="warden" and enemy.hp>0 and not enemy.is_broken() and enemy.move=="warden_sky":
   boss=enemy
   break
 if boss==null:
  if s.area_hit_life<=0:
   state.rings.clear()
  return
 if boss.age==19:
  var p:=Vector2(clampf(boss.p.x+boss.face*209.0,100,1188),boss.p.y)
  state.rings=[p]
 if boss.age==42 and not state.rings.is_empty():
  state.rings=[boss.p]
  s.area_hit_life=23
  s.fx.append({"kind":"land","p":boss.p,"life":20,"face":boss.face,"strength":3,"width":LAND_RADII.x*2.0})
  if s.hero.z<33.0 and inside(s.hero.p,boss.p,LAND_RADII):
   hero_hit(s,25,boss.face,true)
  s.play("surge")
 if boss.age>65:
  state.rings.clear()

const FighterBody=preload("res://world/fighter.gd")

static func hint(s)->String:
 if s.exit_open:
  return ""
 match s.journey_route:
  "bridge":return "风从桥上扫过，离开亮起的桥面"
  "beacon":return "暴雪将至，靠近点燃的火盆" if s.area_warning>0 else "熄灭的火盆可以重新点燃"
  "aerie":return "霜牙落地前，退出冰面裂纹" if not s.snow_props.get("rings",[]).is_empty() else ""
  "avalanche":return "雪浪扫过时，躲到背风石后"
 return ""
