extends RefCounted
## Mine machinery updates in combat time and shares the same hurt/armor rules.
const Fighter=preload("res://world/fighter.gd")
const PLATES:={"rail":"rail","forge":"foundry","furnace":"kiln"}
const VALVE_BUTTON:=Rect2(469,600,249,53)

static func plate_for(s,room_number: int=0)->String:
 if room_number==0: room_number=s.room
 if not PLATES.has(s.journey_route):
  return ""
 var file: String=PLATES[s.journey_route]
 if room_number>1 and room_number<s.route_length() and posmod(s.journey_seed+room_number,2)==0:
  file="side"
 return "res://assets/rooms/iron_%s.webp"%file

static func create(route: String,seed: int,room: int)->Dictionary:
 var state: Dictionary={}
 match route:
  "rail":
   state.cart={"active":false,"x":0.0,"y":0.0,"dir":1,"touched":{}}
  "forge":
   state.valve=Vector2(618,476.0 if posmod(seed+room,2)==0 else 554.0)
   state.vented=false
  "furnace":
   state.kilns=[{"p":Vector2(608,449),"hp":2,"id":-501},{"p":Vector2(1063,552),"hp":2,"id":-502}]
   state.lit=posmod(seed+room,2)
 return state

static func foundry_link(s,target: Fighter)->Fighter:
 if s.journey_route!="forge" or s.forge_props.get("vented",true) or target.hp<=0 or target.type!="crusher":
  return null
 for item in s.mobs:
  var e: Fighter=item
  if e.hp>0 and e.type=="sentry" and e.p.distance_to(target.p)<320.0:
   return e
 return null

static func near_valve(s)->bool:
 return s.journey_route=="forge" and not s.exit_open and not s.forge_props.get("vented",true) and s.hero.z<8.0 and s.hero.p.distance_to(s.forge_props.valve)<108.0 and s.hero.move==""

static func pull_valve(s)->void:
 if not near_valve(s):
  return
 s.forge_props.vented=true
 s.fx.append({"kind":"land","p":s.forge_props.valve,"life":20,"face":1,"strength":2,"width":125})
 s.play("surge")
 s.record("forge_vent",s.hero,null)

static func lit_kiln(s)->Dictionary:
 var items: Array=s.forge_props.get("kilns",[])
 var index: int=s.forge_props.get("lit",-1)
 return items[index] if index>=0 and index<items.size() and items[index].hp>0 else {}

static func protected_target(s,e: Fighter)->bool:
 if s.journey_route=="forge":
  return foundry_link(s,e)!=null
 if s.journey_route=="furnace" and e.type=="warden":
  var source:=lit_kiln(s)
  return not source.is_empty() and e.p.distance_to(source.p)<220.0 and not e.is_broken()
 return false

static func hit_kiln(s,f: Fighter)->void:
 if s.journey_route!="furnace" or not f.live():
  return
 var row:=f.attack_row()
 var hot:=lit_kiln(s)
 for kiln in s.forge_props.get("kilns",[]):
  if kiln.hp<=0 or f.hit_ids.has(kiln.id):
   continue
  var delta: Vector2=kiln.p-f.p
  if delta.x*f.face< -16.0 or delta.x*f.face>f.strike_reach()+22.0 or absf(delta.y)>float(row[4])+12.0 or not f.vertical_reach(0.0,row):
   continue
  f.hit_ids[kiln.id]=true
  kiln.hp-=1
  if kiln.hp<=0:
   if not hot.is_empty() and kiln.id==hot.id:
    for target in s.mobs:
     if target.type=="warden" and target.hp>0:
      s.damage_poise(target,36)
    s.forge_props.lit=-1
   s.fx.append({"kind":"land","p":kiln.p,"life":20,"face":f.face,"strength":3,"width":102})
   s.play("impact_heavy")
   s.record("kiln_down",f,null)
  else:
   s.play("impact_guard")

static func near_cart(s,cart: Dictionary,e: Fighter)->bool:
 return e.hp>0 and not cart.touched.has(e.id) and e.z<49.0 and absf(e.p.x-cart.x)<=56.0 and absf(e.p.y-cart.y)<=42.0

static func update(s)->bool:
 match s.journey_route:
  "rail":
   update_cart(s)
   return true
  "forge":
   return true
  "furnace":
   if s.area_tick%201==162:
    var items: Array=s.forge_props.kilns
    var old: int=s.forge_props.lit
    for index in [1-maxi(0,old),maxi(0,old)]:
     if items[index].hp>0:
      s.forge_props.lit=index
      return true
    s.forge_props.lit=-1
   return true
 return false

static func update_cart(s)->void:
 var c: Dictionary=s.forge_props.cart
 if c.active:
  c.x+=float(c.dir)*26.0
  for item in s.mobs:
   var e: Fighter=item
   if near_cart(s,c,e):
    c.touched[e.id]=true
    var prior:=e.hp
    e.hp=maxi(0,e.hp-35)
    e.flash=7
    if not e.super_armor():
     e.start("")
     e.lock=maxi(e.lock,15)
     e.speed=Vector2(float(c.dir)*175.0,0)
    s.fx.append({"kind":"hit","p":e.p-Vector2(0,49),"life":25,"n":prior-e.hp,"face":c.dir,"enemy":false,"strength":2})
    s.record("mine_cart_enemy",s.hero,e)
  if near_cart(s,c,s.hero):
   c.touched[s.hero.id]=true
   if not s.hero.invulnerable():
    s.hurt_hero(19,int(c.dir),true)
    s.rumble=maxf(s.rumble,5.0)
    s.play("impact_heavy")
   else:
    s.reward_dodge()
  if c.x< -85.0 or c.x>1365.0:
   c.active=false
  return
 if s.area_warning>0:
  s.area_warning-=1
  if s.area_warning==0:
   c.active=true
   c.x=-44.0 if c.dir==1 else 1324.0
   c.touched={}
   s.play("windup")
  return
 if s.area_tick%246==96:
  c.dir=1 if posmod(s.journey_seed+s.room+s.area_tick/246,2)==0 else -1
  c.y=492.0 if s.hero.p.y<521.0 else 551.0
  s.area_target=Vector2(640,c.y)
  s.area_warning=51

static func hint(s)->String:
 if s.exit_open:
  return ""
 match s.journey_route:
  "rail": return "矿车也会撞到怪物"
  "forge": return "转动冷却阀可切断护甲供能" if not s.forge_props.get("vented",true) else "锻炉供能已切断"
  "furnace": return "摧毁亮起的炉心，削减首领架势值" if not lit_kiln(s).is_empty() else "炉火暂熄"
 return ""
