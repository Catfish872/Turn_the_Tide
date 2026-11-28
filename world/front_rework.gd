extends RefCounted
const Body=preload("res://world/fighter.gd")
const ROUTES:=["citadel","supply","tomb"]
const GOAL:=Vector2(1166,516)
const PEDESTALS:=[Vector2(463,460),Vector2(961,546)]
const TELL:=43
const CROSS:=Vector2(154,56)

static func create(route:String)->Dictionary:
 if route=="supply":
  return {"runner":-1,"retreat":false,"resolved":false,"escaped":false}
 if route=="citadel":
  return {"horn":Vector2(985,449),"horn_hp":2,"strikes":{},"patrol":false}
 if route=="tomb":
  return {"curse":-1,"cycle":0}
 return {}

static func plate_for(s,_room_number: int=0)->String:
 var key:String={"citadel":"wall","supply":"supply","tomb":"tomb","ordeal":"fracture"}.get(s.journey_route,"")
 return "" if key.is_empty() else "res://assets/rooms/front_%s.webp"%key

static func hint(s)->String:
 if s.exit_open:
  return ""
 match s.journey_route:
  "supply":
   if s.front_props.escaped: return "信使已逃走，继续清剿护卫"
   if s.front_props.resolved: return "已经截获军资"
   if s.front_props.retreat: return "信使正在逃跑，拦住他"
   return "伤重时信使会逃跑，优先截住他"
  "citadel":
   return "先毁号角，阻止守军增援" if s.front_props.horn_hp>0 and not s.front_props.patrol else ""
  "tomb":
   return "墓纹会在两侧交替亮起，离开它的范围"
 return ""

static func bind(s)->void:
 if s.journey_route=="supply":
  for enemy in s.mobs:
   if enemy.type=="raider":
    s.front_props.runner=enemy.id
    return
  if not s.mobs.is_empty():
   s.front_props.runner=s.mobs[0].id

static func retreating(s,enemy:Body)->bool:
 return s.journey_route=="supply" and not s.front_props.resolved and enemy.id==s.front_props.runner and enemy.hp*100<=enemy.max_hp*65

static func attack(s,f:Body)->void:
 if s.journey_route!="citadel" or not f.live() or s.front_props.horn_hp<=0:
  return
 var stamp:Vector3i=Vector3i(f.id,s.tick-f.age,maxi(0,f.rapid_pulse()) if f.move=="rapid_thrust" else 0)
 if s.front_props.strikes.has(stamp): return
 var delta:Vector2=s.front_props.horn-f.p
 if delta.x*f.face< -18.0 or delta.x*f.face>f.strike_reach()+18.0 or absf(delta.y)>float(f.attack_row()[4])+16.0 or not f.vertical_reach(0.0,f.attack_row()):
  return
 s.front_props.strikes[stamp]=true
 s.front_props.horn_hp-=1
 s.play("impact_guard" if s.front_props.horn_hp>0 else "impact_heavy")
 if s.front_props.horn_hp==0:
  s.record("broken_horn",f,null)
  s.fx.append({"kind":"land","p":s.front_props.horn,"life":20,"face":f.face,"strength":3,"width":94})

static func update(s)->bool:
 match s.journey_route:
  "supply":
   return true
  "citadel":
   if s.room<s.route_length() and not s.front_props.patrol and s.front_props.horn_hp>0 and s.area_tick>=344:
    s.front_props.patrol=true
    var guard:Body=s.add_mob("guard",Vector2(1098,486),298)
    guard.adventure_art=s.room_art()
    s.play("bell")
   return true
  "tomb":
   update_tomb(s)
   return true
 return false

static func update_runner(s)->void:
 if s.front_props.resolved:
  return
 for enemy in s.mobs:
  if enemy.id!=s.front_props.runner: continue
  if enemy.hp<=0:
   s.front_props.resolved=true
   s.journey_captures+=1
   s.record("captured_runner",s.hero,enemy)
  elif retreating(s,enemy):
   s.front_props.retreat=true
   if enemy.p.distance_to(GOAL)<29.0 and not enemy.live() and enemy.z<12.0 and enemy.lock==0:
    enemy.hp=0
    s.front_props.resolved=true
    s.front_props.escaped=true
    s.record("runner_escaped",s.hero,enemy)
  break

static func update_tomb(s)->void:
 if s.area_hit_life>0:
  s.area_hit_life-=1
 if s.area_warning>0:
  s.area_warning-=1
  if s.area_warning==0:
   s.area_hit_life=23
   var center:Vector2=PEDESTALS[s.front_props.curse]
   if s.hero.z<35.0 and ((s.hero.p-center)/CROSS).length_squared()<=1.0:
    if s.hero.invulnerable():
     s.reward_dodge()
    else:
     s.hurt_hero(26,1 if s.hero.p.x>=center.x else -1,true)
   s.play("surge")
  return
 if s.area_tick%168==105:
  s.front_props.curse=posmod(s.room+s.journey_seed+s.front_props.cycle,2)
  s.front_props.cycle+=1
  s.area_warning=TELL
