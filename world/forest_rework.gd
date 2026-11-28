extends RefCounted
## Per-room mechanics only; no progression or saved state is mutated here.
const Fighter=preload("res://world/fighter.gd")
const PLATES:={"hunt":"trail","marsh":"fen","altar":"shrine","wolf_den":"den"}

static func stage_hint(s)->String:
 if s.exit_open:
  return ""
 match s.journey_route:
  "hunt":
   return "把猎犬引上地面的猎夹" if s.forest_props.any(func(p):return p.hp>0) else ""
  "marsh":
   return "打碎毒囊可阻止毒雾" if s.forest_props.any(func(p):return p.hp>0) else "这间的毒囊已毁"
  "altar":
   return "先击倒供能的根须祭司" if source_for_room(s)!=null else ""
  "wolf_den":
   return "听见长嚎时留意洞口" if s.room==s.route_length() else ""
 return ""

static func plate_for(s,room_number: int=0)->String:
 if room_number==0: room_number=s.room
 if not PLATES.has(s.journey_route):
  return ""
 var feature: String=PLATES[s.journey_route]
 # The landmark is stable at the entrance and the boss, the mid path varies.
 if room_number>1 and room_number<s.route_length():
  if s.journey_detour and room_number==2:
   feature="den"
  elif posmod(s.journey_seed+room_number,2)==0:
   feature={"trail":"fen","fen":"trail","shrine":"trail","den":"fen"}[feature]
 return "res://assets/rooms/forest_%s.webp"%feature

static func make_props(route: String,room: int,seed: int)->Array[Dictionary]:
 var out: Array[Dictionary]=[]
 if route not in ["hunt","marsh"]:
  return out
 var parity:=1 if posmod(seed+room,2)==0 else -1
 var kind: String="snare" if route=="hunt" else "pod"
 var primary:=533.0 if kind=="snare" else 622.0
 for i in 2:
  var anchor:=Vector2(primary+i*218.0,511.0+float(parity*(i*2-1))*32.0)
  out.append({"kind":kind,"p":anchor,"hp":1 if kind=="snare" else 2,"id":-401-i})
 return out

static func source_for_room(s)->Fighter:
 for item in s.mobs:
  var candidate: Fighter=item
  if candidate.hp>0 and candidate.type=="sentry":
   return candidate
 return null

static func active_root(s,enemy: Fighter)->bool:
 if s.area_pattern!="roots" or enemy.type=="sentry" or enemy.hp<=0:
  return false
 var supplier:=source_for_room(s)
 return supplier!=null and enemy.p.distance_to(supplier.p)<378.0

static func strike_props(s,f: Fighter)->void:
 if s.area_pattern!="poison" or not f.live():
  return
 for node in s.forest_props:
  if node.hp<=0 or f.hit_ids.has(node.id):
   continue
  var row:=f.attack_row()
  var point: Vector2=node.p
  var along: float=(point.x-f.p.x)*f.face
  if along< -16.0 or along>f.strike_reach()+23.0 or absf(point.y-f.p.y)>float(row[4])+17.0 or not f.vertical_reach(0.0,row):
   continue
  f.hit_ids[node.id]=true
  node.hp-=1
  if node.hp<=0:
   if s.area_warning>0 and s.area_target==point:
    s.area_warning=0
   s.fx.append({"kind":"land","p":point,"life":20,"face":f.face,"strength":2,"width":72})
   s.play("surge")
   s.record("poison_pod",f,null)
  else:
   s.play("hit")

static func stand_on_snares(s)->void:
 if s.area_pattern!="wolves":
  return
 for node in s.forest_props:
  if node.hp<=0:
   continue
  for candidate in s.mobs:
   var e: Fighter=candidate
   var d: Vector2=e.p-node.p
   if e.hp<=0 or e.type!="raider" or e.z>16 or absf(d.x)>37.0 or absf(d.y)>32.0:
    continue
   e.start("")
   e.lock=maxi(e.lock,46)
   e.wait=maxi(e.wait,52)
   e.locomotion=Vector2.ZERO
   e.speed=Vector2.ZERO
   node.hp=0
   s.fx.append({"kind":"halo","p":node.p,"life":18,"slot":0,"width":68})
   s.play("impact_guard")
   s.record("forest_snare",s.hero,e)
   break

static func poison_source(s)->Vector2:
 var aim:=Vector2.ZERO
 var distance:=INF
 for node in s.forest_props:
  if node.hp<=0:
   continue
  var at: Vector2=node.p
  var d: float=s.hero.p.distance_squared_to(at)
  if d<distance and d<290.0*290.0:
   distance=d
   aim=at
 return aim
