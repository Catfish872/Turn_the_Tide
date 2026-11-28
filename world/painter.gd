extends RefCounted
const TideField=preload("res://world/tide_field.gd")
const Fighter=preload("res://world/fighter.gd")
const Diag=preload("res://scripts/update_diagnostics.gd")
const Motion=preload("res://world/solo_motion.gd")
const HarborUI=preload("res://world/harbor_menu.gd")
const SalvageUI=preload("res://world/salvage_ui.gd")
const Forest=preload("res://world/forest_rework.gd")
const Layout=preload("res://world/corridor_layout.gd")
const End=preload("res://world/end_rework.gd")
const RegionalAbyss=preload("res://world/regional_abyss.gd")
const Front=preload("res://world/front_rework.gd")
const Abbey=preload("res://world/abbey_rework.gd")
const Snow=preload("res://world/snow_rework.gd")
const Forge=preload("res://world/forge_rework.gd")
const HUD=preload("res://world/battle_hud.gd")
const Awakening=preload("res://world/awakening_cutin.gd")
const INK=Color("#101e28")
const CREAM=Color("#e8e6d2")
const MINT=Color("#a9edda")
const FADED=Color("#a1b8b2")
const GOLD=Color("#f3bb7f")
const RED=Color("#f37760")
const TEAL=Color("#62b4a8")
const W=1280
static var sprites: Dictionary={}
static var crew: Dictionary={}
const KEYS=["hero0","hero1","hero2","raider","guard","warden","sentry","crusher"]
const ROOM_ART=["outer","warehouse","bell","forge","yard","archive","sluice"]
static var door_checked:=false
static var door_art: Texture2D
const TINTS=[MINT,Color("#ff9e77"),Color("#f6d685")]
const TILES=["浪","枪","铃"]
const NEW_SKILL_ICONS={
 "chase":preload("res://assets/skills/pierce_cloud.svg"),
 "break":preload("res://assets/skills/break_tide.svg"),
 "echo":preload("res://assets/skills/tide_echo.svg"),
}
const SKILL_ICONS={"attack":0,"lift":1,"skill":2,"launch":3,"jump":4,"dodge":5,"rush":6,"eddy":7,"ult":8,"dive":9}
static func portrait(key: String)->Texture2D:
 return crew.get(key,null)
static func loaded() -> void:
 if not sprites.is_empty():
  return
 for key in KEYS:
  var asset: String="res://assets/crew/%s.png"%key
  if ResourceLoader.exists(asset):
   crew[key]=load(asset)
  var active_asset: String="res://assets/crew/%s_strike.png"%key
  if ResourceLoader.exists(active_asset):
   crew[key+"_strike"]=load(active_asset)
 for spec in [["hero",["idle",4,"run",6,"cut",7,"lift",7,"air",6,"dive",6,"hurt",1,"dodge",2]],["raider",["idle",2,"run",4,"cut",4,"hurt",1]],["warden",["idle",2,"run",4,"cut",4,"hurt",1]]]:
  for j in range(0,spec[1].size(),2):
   var key: String=spec[0]+"_"+spec[1][j]
   var strip: Array[Texture2D]=[]
   for i in int(spec[1][j+1]):
    # This load resolves to the verified mounted pack when an update is active.
    var rel: String="sprites/%s_%d.png"%[key,i]
    strip.append(load("res://assets/"+rel))
   sprites[key]=strip
static func paint(s) -> void:
 loaded()
 if s.phase=="harbor":
  if s.harbor_tab<0:
   HarborUI.street(s)
   draw_ground_player(s,s.hero,Color.WHITE)
   HarborUI.street_people(s,true)
   HarborUI.street_props(s,true)
   HarborUI.npc_labels(s)
  else:
   HarborUI.town(s)
  if s.journal_page>=0:
   SalvageUI.journal(s)
  return
 Motion.load_packs()
 landscape(s)
 for f in s.fields:
  if f.kind=="ritual":
   var alpha: float=smoothstep(0.0,25.0,float(f.age))*(1.0-smoothstep(121.0,153.0,float(f.age)))
   s.draw_rect(Rect2(0,0,1280,720),Color(.015,.04,.075,.34*alpha))
   break
 var offset:=camera_offset(s)
 s.draw_set_transform(offset)
 room_door(s)
 if s.is_abyss_room():
  RegionalAbyss.draw(s)
 elif s.journey_route in Snow.ROUTES:
  snow_scene(s)
 elif s.journey_route in ["priory","cathedral"]:
  abbey_scene(s)
 elif s.journey_route in Front.ROUTES:
  front_scene(s)
 elif s.journey_route=="rift":
  end_scene(s)
 else:
  adventure_warning(s)
 forest_props(s)
 forge_props(s)
 var salvage_props:=SalvageUI.world_props(s)
 for e in s.mobs:
  if e.hp>0 and e.move in Fighter.Action and e.age<int(Fighter.Action[e.move][0]):
   if e.move=="sentry_fire":
    crossbow_guide(s,e)
   elif not ((s.journey_route=="aerie" and e.move=="warden_sky") or (s.journey_route=="cathedral" and e.move=="warden_bell")):
    telegraph(s,e)
 for field in s.fields:
  field_art(s,field,false)
 var cast: Array=[s.hero]
 cast.append_array(s.mobs)
 for e in s.echoes:
  if not (e.move=="eddy_cast" and e.landed_effect):
   cast.append(e)
 cast.sort_custom(func(a,b):return a.p.y<b.p.y)
 for e in cast:
  if e.hp>0 or e.slam_pending:
   shadow(s,e)
 var prop_index:=0
 for e in cast:
  if e.hp>0 or e.slam_pending:
   s.draw_set_transform(offset)
   while prop_index<salvage_props.size() and salvage_props[prop_index].p.y<=e.p.y:
    SalvageUI.draw_prop(s,salvage_props[prop_index])
    prop_index+=1
   person(s,e)
   if e.move=="abyss_lance":
    # Draw the elevated beam on the same depth layer as its source.
    # A hero who sidesteps toward the foreground must occlude it.
    s.draw_set_transform(offset)
    abyss_lane(s,e,true)
 s.draw_set_transform(offset)
 while prop_index<salvage_props.size():
  SalvageUI.draw_prop(s,salvage_props[prop_index])
  prop_index+=1
 for e in s.mobs:
  if e.hp>0:
   strike(s,e)
 strike(s,s.hero)
 for e in s.echoes:
  strike(s,e)
 for field in s.fields:
  if field.kind=="eddy" and field.detached:
   eddy_afterimage(s,field)
  field_art(s,field,true)
 draw_bolts(s)
 particles(s)
 s.draw_set_transform(Vector2.ZERO)
 if s.phase=="fight":
  hud(s)
  var forest_hint:=""
  if s.is_abyss_room():
   forest_hint="深渊裂隙 · 躲开落印" if not s.exit_open else "渊门行刑者已击败 · 通关结算深渊战利品"
  else:
   forest_hint=Forest.stage_hint(s)
   if forest_hint.is_empty(): forest_hint=Forge.hint(s)
   if forest_hint.is_empty(): forest_hint=Snow.hint(s)
   if forest_hint.is_empty(): forest_hint=Abbey.hint(s)
   if forest_hint.is_empty(): forest_hint=Front.hint(s)
   if forest_hint.is_empty(): forest_hint=End.hint(s)
  if s.corridor_variant>0:
   HUD.write(s,Vector2(1120,110),Layout.TAGS[s.corridor_variant],17,HUD.BONE,112,HORIZONTAL_ALIGNMENT_CENTER,4)
  if not s.is_abyss_room() and Snow.cold_fire(s)>=0:
   HarborUI.action(s,Snow.RELIGHT_BUTTON,"点燃火盆",true,true)
  if Forge.near_valve(s):
   HarborUI.action(s,Forge.VALVE_BUTTON,"转动冷却阀",true,true)
  if not forest_hint.is_empty():
   HUD.write(s,Vector2(393,128),forest_hint,19,HUD.IVORY,453,HORIZONTAL_ALIGNMENT_CENTER,5)
  HarborUI.search_hud(s)
  if s.journey_route.is_empty():HarborUI.action(s,HarborUI.RETURN_BUTTON,"返回城镇")
  if s.banner>0:
   cutin(s)
  if s.exit_fade>0:
   var progress: float=float(s.exit_fade)/float(s.EXIT_FADE_TICKS)
   s.draw_rect(Rect2(0,0,1280,720),Color(.013,.029,.040,sin(progress*PI)*.96))
 elif str(s.phase).begins_with("journey_"):
  HarborUI.result(s)
 else:
  overlay(s)
 if s.update_ui:
  updates_panel(s)

static func forest_props(s)->void:
 for node in s.forest_props:
  var at: Vector2=node.p
  var active: bool=node.hp>0
  if node.kind=="snare":
   var amber:=Color("#f1bb69") if active else Color("#8f827a")
   oval(s,at,31,13,Color("#241b22",.83))
   # Highlight the tooth pattern, while keeping the actual footprint visible.
   for i in 7:
    var v:=Vector2.from_angle(float(i)*TAU/7.0)
    var u:=Vector2(v.x,v.y*.42)
    poly(s,[at+u*22.0,at+u*31.0+v.orthogonal()*4.0,at+u*31.0-v.orthogonal()*4.0],amber)
   s.draw_arc(at,12,0,TAU,20,Color("#f0c879",.68 if active else .23),1.4,true)
  elif node.kind=="pod":
   var tone:=Color("#a7ea6d") if active else Color("#5b5342")
   oval(s,at,34,14,Color("#131e19",.89))
   if active:
    for i in 3:
     var p:=at+Vector2(float(i-1)*14.0,-20.0-float(i%2)*11.0)
     s.draw_line(at+Vector2(float(i-1)*7.0,0),p,Color("#5d7741"),4.5,true)
     s.draw_circle(p,10.0,Color("#32482d"))
     s.draw_arc(p,10.0,PI*.93,TAU*.91,15,Color(tone,.86),2.1,true)
     s.draw_circle(p+Vector2(-1,-2),3.5,tone)
    for i in int(node.hp):
     s.draw_rect(Rect2(at+Vector2(-13.0+15.0*i,-48),Vector2(11,4)),tone)
   else:
    s.draw_line(at-Vector2(18,7),at+Vector2(10,0),tone,2.4,true)
 if s.area_pattern=="roots":
  var giver:=Forest.source_for_room(s)
  if giver!=null:
   for m in s.mobs:
    if Forest.active_root(s,m):
     var a: Vector2=giver.visual_p(s.render_fraction)-Vector2(0,34.0)
     var b: Vector2=m.visual_p(s.render_fraction)-Vector2(0,31.0)
     var c:=Color("#97f5ae",.31+.19*sin(s.area_tick*.074))
     s.draw_line(a,b,Color(c,.19),6.3,true)
     s.draw_line(a,b,c,1.65,true)
     var glint:=a.lerp(b,fposmod(s.area_tick*.012,1.0))
     s.draw_circle(glint,4.0,Color("#c6ffd0",.74))

static var furnace_atlas: Dictionary={}

static func machinery(s,key: String,at: Vector2,dimensions: Vector2,tint:=Color.WHITE)->void:
 if not furnace_atlas.has(key):
  var path: String="res://assets/rooms/iron_prop_%s.webp"%key
  furnace_atlas[key]=load(path) if ResourceLoader.exists(path) else null
 var tex: Texture2D=furnace_atlas[key]
 var bounds:=Rect2(at-Vector2(dimensions.x*.5,dimensions.y),dimensions)
 if tex!=null:
  s.draw_texture_rect(tex,bounds,false,tint)
 else:
  HUD.bevel(s,bounds.grow(-5.0),4,Color("#36323a",tint.a),Color("#a28773",tint.a),2)

static func heat_link(s,a: Vector2,b: Vector2)->void:
 var pulse:=.35+.19*sin(s.area_tick*.097)
 s.draw_line(a,b,Color("#ef9654",pulse*.4),7.0,true)
 s.draw_line(a,b,Color("#ffd088",pulse),1.5,true)
 var mark:=a.lerp(b,fposmod(s.area_tick*.023,1.0))
 s.draw_circle(mark,3.8,Color("#ffe9b0",.81))

static func forge_props(s)->void:
 var info: Dictionary=s.forge_props
 if info.has("cart"):
  var cart: Dictionary=info.cart
  if cart.active or s.area_warning>0:
   var y: float=cart.y
   for offset in [-34.0,34.0]:
    s.draw_line(Vector2(25,y+offset),Vector2(1252,y+offset),Color("#bc9070",.6),1.5,true)
   if s.area_warning>0:
    var timer: float=1.0-float(s.area_warning)/51.0
    for i in range(8):
     var x:=145.0+float(i)*139.0
     var dir: float=cart.dir
     var depth: float=12.0+4.0*sin(i*1.34-s.tick*.12)
     s.draw_polyline(PackedVector2Array([Vector2(x-dir*9.0,y-depth),Vector2(x+dir*11.0,y),Vector2(x-dir*9.0,y+depth)]),Color("#ffce99",.42+timer*.50),2.3,true)
  if cart.active:
   var p:=Vector2(cart.x,cart.y)
   oval(s,p,70,19,Color("#1b1020",.68))
   machinery(s,"cart",p,Vector2(148,89))
   if not furnace_atlas.has("wheel"):
    var wheel_path: String="res://assets/rooms/iron_prop_wheel.webp"
    furnace_atlas.wheel=load(wheel_path) if ResourceLoader.exists(wheel_path) else null
   var wheel: Texture2D=furnace_atlas.wheel
   if wheel!=null:
    for x in [-33.0,32.0]:
     s.draw_set_transform(p+camera_offset(s)+Vector2(x,-18.0),float(cart.x)/22.0)
     s.draw_texture_rect(wheel,Rect2(-16.0,-13.0,32.0,26.0),false)
    s.draw_set_transform(camera_offset(s))
   for i in range(6):
    var offset:=Vector2(-cart.dir*(43.0+float(i)*13.0),sin(s.area_tick*.41+i)*9.0)
    s.draw_line(p+offset,p+offset-Vector2(cart.dir*18.0,-5.0),Color("#ffa85a",.58-float(i)*.067),2.1,true)
 elif info.has("valve"):
  var p: Vector2=info.valve
  oval(s,p,33,12,Color("#1c1420",.82))
  machinery(s,"valve",p,Vector2(61,68),Color("#8a8c88") if info.vented else Color.WHITE)
  if not info.vented:
   s.draw_circle(p-Vector2(0,46),5.0+.8*sin(s.tick*.15),Color("#fac780",.77))
   for enemy in s.mobs:
    var carrier:=Forge.foundry_link(s,enemy)
    if carrier!=null:
     heat_link(s,carrier.p-Vector2(0,63),enemy.p-Vector2(0,40))
 elif info.has("kilns"):
  var lit:=Forge.lit_kiln(s)
  for k in info.kilns:
   var p: Vector2=k.p
   var lit_here: bool=not lit.is_empty() and k.id==lit.id
   oval(s,p,47,15,Color("#1e1320",.84))
   if k.hp>0:
    machinery(s,"kiln",p,Vector2(92,103),Color.WHITE if lit_here else Color("#756f72"))
    for i in int(k.hp):
     s.draw_rect(Rect2(p+Vector2(-14.0+16.0*i,-111.0),Vector2(13,4)),Color("#ffc285") if lit_here else Color("#b4a4a4"))
   else:
    s.draw_line(p-Vector2(23,7),p+Vector2(16,2),Color("#82656a"),3.75,true)
  if not lit.is_empty():
   for enemy in s.mobs:
    if Forge.protected_target(s,enemy):
     heat_link(s,lit.p-Vector2(0,72),enemy.p-Vector2(0,62))

static func snow_ring(s,p:Vector2,r:Vector2,tone:Color,alpha:float)->void:
 oval(s,p,r.x,r.y,Color(tone,alpha*.29))
 var arc:=PackedVector2Array()
 for i in range(49):
  var a:=TAU*float(i)/48.0
  arc.append(p+Vector2(cos(a),sin(a))*r)
 s.draw_polyline(arc,Color(tone,alpha),2.3,true)

static func snow_scene(s)->void:
 if s.snow_props.is_empty():
  return
 var state: Dictionary=s.snow_props
 var frost:=Color("#a9efff")
 var danger:=Color("#eeaa7a")
 var warning: float=.45+.33*(1.0-float(s.area_warning)/float(Snow.WARN))
 match s.journey_route:
  "bridge":
   if s.area_warning>0 or s.area_hit_life>0:
    var y:float=state.laney
    s.draw_rect(Rect2(45,y-31,1190,62),Color(danger,.20 if s.area_warning>0 else .40*s.area_hit_life/23.0))
    for edge in [-31.0,31.0]:
     s.draw_line(Vector2(56,y+edge),Vector2(1220,y+edge),Color(danger,warning),2.5,true)
    for i in range(12):
     var x:=60.0+fposmod(float(i*99)+state.dir*s.area_tick*4.0,1185.0)
     s.draw_polyline(PackedVector2Array([Vector2(x-11.0*state.dir,y-7),Vector2(x,y),Vector2(x-11.0*state.dir,y+7)]),Color(frost,.8),2.2,true)
  "beacon":
   if s.area_warning>0 or s.area_hit_life>0:
    s.draw_rect(Rect2(40,408,1200,185),Color("#64b1d5",.08+.12*warning))
    for i in range(42):
     var x:=70.0+fposmod(float(i*193)-s.area_tick*10.0,1160.0)
     var y:=395.0+fposmod(float(i*27)+s.area_tick*1.5,191.0)
     s.draw_line(Vector2(x,y),Vector2(x+14.0,y-4.0),Color(frost,.21+.30*warning),1.6,true)
   for i in Snow.FIRES.size():
    var p:Vector2=Snow.FIRES[i]
    var lit:bool=state.fires[i]
    if lit:
     snow_ring(s,p,Snow.WARM_RADII,Color("#ffd487"),.59)
    oval(s,p,25,9,Color("#222936",.95))
    s.draw_polyline(PackedVector2Array([p+Vector2(-20,-24),p+Vector2(-10,-2),p+Vector2(10,-2),p+Vector2(20,-24)]),Color("#9aa4af"),3.7,true)
    s.draw_line(p+Vector2(-21,-24),p+Vector2(21,-24),Color("#453e49"),6.0,true)
    if lit:
     var sway:=sin(s.area_tick*.16+i)*4.0
     poly(s,[p+Vector2(-15,-26),p+Vector2(-10,-43),p+Vector2(sway,-59),p+Vector2(13,-39),p+Vector2(17,-25)],"#f39242")
     poly(s,[p+Vector2(-8,-26),p+Vector2(sway,-46),p+Vector2(9,-26)],"#ffe6a0")
  "aerie":
   for center in state.rings:
    var p:Vector2=center
    snow_ring(s,p,Snow.LAND_RADII,danger,.76 if s.area_hit_life==0 else float(s.area_hit_life)/23.0)
    for i in range(7):
     var ray:=Vector2(cos(i*.9),sin(i*.9))*Snow.LAND_RADII
     s.draw_polyline(PackedVector2Array([p,p+ray*.34+Vector2(-5,7),p+ray*.6+Vector2(11,-4),p+ray*.77]),Color(frost,.74),1.8,true)
  "avalanche":
   if s.area_warning>0:
    s.draw_rect(Rect2(50,404,1180,192),Color(danger,.15*warning))
    var edge:float=59.0 if state.dir>0 else 1221.0
    for i in range(7):
     var y:=417.0+float(i)*26.0
     s.draw_polyline(PackedVector2Array([Vector2(edge,y-9),Vector2(edge+state.dir*27.0,y),Vector2(edge,y+9)]),Color(danger,.88),2.4,true)
   if state.sweep:
    for i in range(40):
     var y:=397.0+float(i)*4.7
     var x:float=state.front+sin(i*.37+s.area_tick*.23)*20.0
     var length:=35.0+fposmod(float(i*23),111.0)
     s.draw_line(Vector2(x,y),Vector2(x-state.dir*length,y+float(i%5)*1.5),Color(frost,.3+float(i%6)*.095),4.0,true)
   for center in Snow.BANKS:
    var p:Vector2=center
    snow_ring(s,p,Snow.BANK_RADII,Color("#92e7d7"),.52)
    poly(s,[p+Vector2(-43,2),p+Vector2(-34,-29),p+Vector2(-12,-41),p+Vector2(9,-30),p+Vector2(20,3)],"#4e5e71")
    poly(s,[p+Vector2(-36,-25),p+Vector2(-32,-34),p+Vector2(-12,-43),p+Vector2(11,-31),p+Vector2(-5,-29),p+Vector2(-16,-23)],"#d4e1e5")

static func abbey_scene(s)->void:
 if s.abbey_props.is_empty():
  return
 var state:Dictionary=s.abbey_props
 if s.journey_route=="priory":
  for i in Abbey.POSTS.size():
   var p:Vector2=Abbey.POSTS[i]
   var charge:float=float(state.posts[i])/float(Abbey.CLAIM)
   var lit:=charge<1.0
   oval(s,p,30,12,Color("#191825",.88))
   poly(s,[p+Vector2(-24,0),p+Vector2(-15,-15),p+Vector2(-15,-62),p+Vector2(15,-62),p+Vector2(15,-15),p+Vector2(24,0)],"#5c4c43")
   HUD.bevel(s,Rect2(p+Vector2(-15,-70),Vector2(30,29)),5,Color("#f4aa5a") if lit else Color("#333544"),Color("#958371"),2)
   if lit:
    var wave:=.54+.13*sin(s.area_tick*.08+i)
    var obstructed:=Abbey.wardens_near(s,p)
    var tone:=Color("#e9ac68") if obstructed else Color("#9ee8d2")
    snow_ring(s,p,Vector2(Abbey.RANGE,Abbey.RANGE),tone,wave)
    if charge>0.0:
     s.draw_arc(p,Abbey.RANGE+2.0,-PI/2,-PI/2+TAU*charge,36,Color("#e7ffec",.95),3.1,true)
    var pulse:float=clampf(1.0-float(s.area_tick%146-109)/24.0,0.0,1.0)
    if s.area_tick%146>=109 and pulse>0:
     snow_ring(s,p,Vector2(280.0*maxf(.05,1.0-pulse),280.0*maxf(.05,1.0-pulse)),Color("#ffca87"),.44*pulse)
 elif s.journey_route=="cathedral":
  var p:Vector2=state.origin
  if state.tell:
   var warm:=.48+.26*sin(s.area_tick*.19)
   snow_ring(s,p,Vector2(107,42),Color("#ffbc8e"),warm)
   for i in range(3):
    s.draw_arc(p-Vector2(0,37),45+i*13,PI+.56,TAU-.56,22,Color("#ffc9a8",warm*.86),2.4,true)
  var radius:float=state.wave
  if radius>0.0:
   var aspect:=Vector2(radius,radius)/Abbey.WAVE_SCALE
   for j in range(3):
    var line:=PackedVector2Array()
    var band:Vector2=aspect*(1.0-.035*j)
    for i in range(73):
     var angle:=TAU*i/72.0
     line.append(p+Vector2(cos(angle),sin(angle))*band)
    s.draw_polyline(line,Color("#ffe0a5",.81-j*.21),4.6-j*.9,true)

static func front_scene(s)->void:
 if s.front_props.is_empty():
  return
 var state:Dictionary=s.front_props
 match s.journey_route:
  "supply":
   if not state.resolved:
    for e in s.mobs:
     if e.id==state.runner and e.hp>0:
      var p:Vector2=e.p-Vector2(0,112+e.z)
      s.draw_polyline(PackedVector2Array([p+Vector2(-10,-4),p+Vector2(-10,-16),p+Vector2(10,-16),p+Vector2(10,-4),p+Vector2(0,4),p+Vector2(-10,-4)]),Color("#ffd594"),2.8,true)
      if state.retreat:
       s.draw_line(p+Vector2(14,-6),p+Vector2(31,-6),Color("#ffd594"),2.8,true)
      break
   if state.retreat and not state.resolved:
    snow_ring(s,Front.GOAL,Vector2(29,29),Color("#e5b58c"),.65)
  "citadel":
   var p:Vector2=state.horn
   var live:bool=state.horn_hp>0
   oval(s,p,29,11,Color("#171321",.87))
   s.draw_line(p+Vector2(-14,0),p+Vector2(-11,-57 if live else -19),Color("#ad9477"),6.2,true)
   s.draw_line(p+Vector2(-22,-17),p+Vector2(4,-17),Color("#57403b"),6.1,true)
   if live:
    poly(s,[p+Vector2(-25,-39),p+Vector2(-13,-38),p+Vector2(12,-62),p+Vector2(27,-59),p+Vector2(24,-31),p+Vector2(-7,-29)],"#b98150")
    s.draw_line(p+Vector2(26,-63),p+Vector2(24,-30),Color("#ffc688"),4.1,true)
    for i in state.horn_hp:
     s.draw_rect(Rect2(p+Vector2(-15.0+16.0*i,-76),Vector2(13,4)),Color("#ffd396"))
  "tomb":
   for i in Front.PEDESTALS.size():
    var p:Vector2=Front.PEDESTALS[i]
    var active:bool=i==state.curse and (s.area_warning>0 or s.area_hit_life>0)
    var c:=Color("#62e6aa") if active else Color("#5a796c")
    oval(s,p,29,10,Color("#1b1a31",.89))
    poly(s,[p+Vector2(-22,-3),p+Vector2(-13,-42),p+Vector2(6,-57),p+Vector2(17,-45),p+Vector2(24,-3)],"#514862")
    s.draw_line(p+Vector2(-4,-31),p+Vector2(10,-42),c,3.0,true)
    s.draw_line(p+Vector2(10,-42),p+Vector2(5,-17),c,3.0,true)
    if active:
     var alpha:float=.48+.18*sin(s.area_warning*.35) if s.area_warning>0 else float(s.area_hit_life)/23.0
     snow_ring(s,p,Front.CROSS,c,alpha)
     for j in range(6):
      var offset:=Vector2.from_angle(TAU*j/6.0)*Front.CROSS*.74
      s.draw_line(p+offset,p+offset-Vector2(0,11+5*sin(j+s.area_tick*.16)),Color(c,alpha*.86),2.0,true)

static func end_scene(s)->void:
 if s.end_props.is_empty():
  return
 var state:Dictionary=s.end_props
 var active:bool=s.area_warning>0 or s.area_hit_life>0
 for i in End.PRISMS.size():
  var p:Vector2=End.PRISMS[i]
  var energised:bool=active and state.index==i
  var tone:=Color("#81f0c7") if state.reflected and energised else (Color("#ffa179") if energised else Color("#5b909e"))
  oval(s,p,30,11,Color("#171d29",.90))
  poly(s,[p+Vector2(-29,-3),p+Vector2(-15,-20),p+Vector2(17,-20),p+Vector2(29,-3)],"#6f6573")
  poly(s,[p+Vector2(-21,-46),p+Vector2(0,-80),p+Vector2(22,-48),p+Vector2(0,-21)],tone.to_html())
  s.draw_line(p+Vector2(0,-77),p+Vector2(5,-48),Color("#cbfde1",.78),2.8,true)
  if not energised:continue
  var end:float=1234.0 if state.face>0 else 48.0
  var a:float=.41+.24*sin(s.area_tick*.24)
  if s.area_warning>0:
   s.draw_rect(Rect2(minf(p.x,end),p.y-End.LINE_HALF,absf(end-p.x),End.LINE_HALF*2.0),Color(tone,.21))
   for y in [-End.LINE_HALF,End.LINE_HALF]:
    s.draw_line(p+Vector2(0,y),Vector2(end,p.y+y),Color(tone,a),2.5,true)
   var d:=absf(p.x-end)
   for j in range(4):
    var x:float=p.x+state.face*(30.0+fposmod(float(j*135)+s.area_tick*5.0,maxf(40.0,d-34.0)))
    s.draw_polyline(PackedVector2Array([Vector2(x-10*state.face,p.y-10),Vector2(x,p.y),Vector2(x-10*state.face,p.y+10)]),Color(tone,a+.20),2.0,true)
  else:
   var f:float=float(s.area_hit_life)/float(End.LINE_TIME)
   s.draw_line(p,Vector2(end,p.y),Color(tone,f*.38),17.0*f+2.0,true)
   s.draw_line(p-Vector2(0,35),Vector2(end,p.y-35),Color(tone,f*.36),22.0*f+3.0,true)
   s.draw_line(p-Vector2(0,35),Vector2(end,p.y-35),Color("#fff1d9",f*.75),10.0*f+2.0,true)

static func adventure_warning(s)->void:
 if s.journey_route.is_empty() or (s.area_warning==0 and s.area_hit_life==0):
  return
 var p: Vector2=s.area_target
 var bright: float=.50+.20*sin(s.area_warning*.34)
 var impact: bool=s.area_warning==0
 var tone:=Color("#9aeb77") if s.area_pattern=="poison" else Color("#f2a671")
 if s.area_pattern in ["rift","abyss","ordeal"]:
  tone=Color("#e682ff")
 if s.area_pattern in ["rail","bridge"]:
  s.draw_rect(Rect2(95,p.y-42,1090,84),Color(tone,.19 if not impact else .39*s.area_hit_life/20.0))
  s.draw_line(Vector2(95,p.y-42),Vector2(1185,p.y-42),Color(tone,bright),2,true)
  s.draw_line(Vector2(95,p.y+42),Vector2(1185,p.y+42),Color(tone,bright),2,true)
 else:
  oval(s,p,s.area_radius,s.area_radius*.54,Color(tone,.17 if not impact else .51*s.area_hit_life/20.0))
  rings(s,p,s.area_radius*2.0,tone,bright if not impact else s.area_hit_life/20.0)

static func room_door(s)->void:
 if not door_checked:
  door_checked=true
  var path:="res://assets/rooms/door.webp"
  if ResourceLoader.exists(path):
   door_art=load(path)
 var at:=Vector2(1199.0,float(s.EXIT_Y))
 var base:=at+Vector2(0,18)
 var color:=MINT if s.exit_open else Color("#637481")
 oval(s,base,91,17,Color(.01,.02,.035,.62))
 if s.exit_open:
  for i in range(7):
   var wave:=fposmod(float(s.tick)*.019+float(i)*.146,1.0)
   var x: float=32.0*sin(float(i)*1.64)
   var dot:=at+Vector2(x,-15.0-wave*125.0)
   s.draw_circle(dot,1.0+float(i%3)*.52,Color("#b0ffda",sin(wave*PI)*.56))
  oval(s,base,71,13,Color("#80d5c6",.20))
  for i in range(2):
   var b:=at+Vector2(-128+i*25,24)
   s.draw_polyline(PackedVector2Array([b+Vector2(-6,-8),b+Vector2(4,0),b+Vector2(-6,8)]),Color(MINT,.85-float(i)*.16),2.2,true)
 else:
  box(s,Rect2(at.x-25,at.y-145,52,158),Color("#162532"),Color("#64717b"),2)
 if door_art!=null:
  var h:=205.0
  var w:=h*float(door_art.get_width())/float(door_art.get_height())
  s.draw_texture_rect(door_art,Rect2(at.x-w*.5,base.y-h,w,h),false,Color.WHITE if s.exit_open else Color(.73,.78,.86))
 else:
  s.draw_arc(at+Vector2(0,-120),41,PI,TAU,24,color,6.0,true)
  for side in [-1.0,1.0]:
   s.draw_line(at+Vector2(side*41.0,-120),base+Vector2(side*41.0,0),color,7.0,true)
 if s.exit_open:
  HUD.write(s,at+Vector2(-69,-190),"结算" if s.room==s.route_length() else "下一关",18,HUD.IVORY,100,HORIZONTAL_ALIGNMENT_CENTER,4)

static func crossbow_guide(s,f)->void:
 var t:=clampf(float(f.age)/38.0,0.0,1.0)
 if f.shot_lanes().size()>1:
  var x0:float=f.p.x+float(f.face)*(Abbey.EMBER_REACH if f.adventure_art==11 else 28.0)
  var x1:=clampf(x0+659.6*float(f.face),41.0,1239.0)
  for lane in f.shot_lanes():
   var y:float=f.p.y+lane
   if y<s.MIN_Y-20.0 or y>s.MAX_Y+20.0:continue
   s.draw_rect(Rect2(minf(x0,x1),y-29.0,absf(x0-x1),58.0),Color("#d65135",.06+t*.14))
   for side in [-29.0,29.0]:
    s.draw_line(Vector2(x0,y+side),Vector2(x1,y+side),Color("#ff996e",.26+t*.43),1.4,true)
 if f.adventure_art==11:
  var feet:Vector2=f.p+Vector2(f.face*Abbey.EMBER_REACH,0.0)
  var limit:float=clampf(feet.x+660.0*f.face,41.0,1239.0)
  var lane:=Rect2(minf(feet.x,limit),feet.y-29.0,absf(limit-feet.x),58.0)
  s.draw_rect(lane,Color("#cf7661",.10+t*.14))
  for k in [-29.0,29.0]:
   s.draw_line(feet+Vector2(0,k),Vector2(limit,feet.y+k),Color("#efad93",.31+t*.47),1.6,true)
  var crown:Vector2=f.p+Vector2(f.face*lerpf(39.0,Abbey.EMBER_REACH,t),-lerpf(137.0,Abbey.EMBER_HEIGHT,t))
  s.draw_circle(crown,4.0+t*8.0,Color("#ffdba0",.44+t*.5))
  s.draw_arc(crown,15.0+t*5.0,-1.12+t*TAU,2.6+t*TAU,22,Color("#ffb484",.39+t*.47),1.9,true)
  return
 var muzzle: Vector2=f.p+Vector2(f.face*29.0,-36)
 var end:=Vector2(1225.0 if f.face>0 else 55.0,muzzle.y)
 s.draw_line(muzzle,end,Color("#ffc483",.20+t*.32),1.5,true)
 s.draw_circle(muzzle,4.0+t*3.0,Color("#ffdf9c",.46+t*.45))

static func draw_bolts(s)->void:
 for b in s.bolts:
  if bool(b.get("ember",false)):
   var source:Vector2=b.p-Vector2(0,Abbey.EMBER_HEIGHT)
   var energy:=float(b.life)*.20
   for i in range(6):
    var dx:float=(12.0+i*8.0)*b.face
    var y:=sin(energy+float(i)*.7)*11.0
    var node:=source-Vector2(dx,y)
    s.draw_line(node,node-Vector2(b.face*13.0,-y*.32),Color("#ed8053",.77-float(i)*.09),2.2,true)
   s.draw_circle(source,15.0,Color("#c95443",.43))
   s.draw_circle(source,10.0,Color("#faad67",.77))
   s.draw_circle(source,5.2,Color("#fff2ba"))
   continue
  var at: Vector2=b.p-Vector2(0,36)
  var line:=Vector2(b.face*46.0,0)
  s.draw_line(at-line,at,Color("#c66b43",.42),6.0,true)
  s.draw_line(at-line*.58,at,Color("#ffe1a4"),2.3,true)
  s.draw_circle(at,3.0,Color("#fff7d2"))

static func poly(s,points: Array,color: Color)->void:
 s.draw_colored_polygon(PackedVector2Array(points),color)
static func box(s,r: Rect2,fill: Color,outline: Color=Color.TRANSPARENT,rad: int=8)->void:
 var style:=StyleBoxFlat.new()
 style.bg_color=fill
 style.set_corner_radius_all(rad)
 if outline.a>0:
  style.set_border_width_all(1)
  style.border_color=outline
 s.draw_style_box(style,r)
static func label(s,at: Vector2,t: String,size: int,col: Color=CREAM,width: float=-1,align: HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT)->void:
 s.draw_string(s.FontR,at,t,align,width,size,col)
static func land_fill(s,points: Array,color: String)->void:
 poly(s,points,Color(color))
static func room_plate_path(s,room_number: int)->String:
 if s.is_abyss_room(room_number) and ResourceLoader.exists(RegionalAbyss.PLATE):return RegionalAbyss.PLATE
 var art_id: int=s.room_art(room_number)
 var path: String="res://assets/rooms/%s.webp"%ROOM_ART[clampi(art_id-1,0,ROOM_ART.size()-1)]
 if art_id>=8:
  var alt: bool=s.area_pattern in ["poison","rail","beacon","clergy","supply","rift"] if room_number==1 or room_number==s.route_length() else posmod(s.journey_seed+room_number,2)==0
  path="res://assets/rooms/region_%d%s.webp"%[art_id,"_alt" if alt else ""]
  if not ResourceLoader.exists(path):
   path="res://assets/rooms/region_%d.webp"%art_id
 var focus_path:=Forest.plate_for(s,room_number)
 if focus_path.is_empty(): focus_path=Forge.plate_for(s,room_number)
 if focus_path.is_empty(): focus_path=Snow.plate_for(s,room_number)
 if focus_path.is_empty(): focus_path=Abbey.plate_for(s,room_number)
 if focus_path.is_empty(): focus_path=Front.plate_for(s,room_number)
 if focus_path.is_empty(): focus_path=End.plate_for(s,room_number)
 return focus_path if not focus_path.is_empty() and ResourceLoader.exists(focus_path) else path

static func landscape(s) -> void:
 var art_id: int=s.room_art()
 var plate: Texture2D=s.room_plates.current_texture()
 if plate!=null:
  s.draw_texture_rect(plate,Rect2(0,0,1280,720),false)
  if art_id>=8 and s.room>1:
   var atmosphere:=Color("#265b4c") if art_id==8 else (Color("#5f3055") if art_id>=11 else Color("#365274"))
   s.draw_rect(Rect2(0,0,1280,720),Color(atmosphere,.08*float(s.room-1)))
  # Fade only the HUD edge, leaving the rendered fighting plane visible.
  for i in range(10):
   s.draw_rect(Rect2(0,608+i*12,1280,12),Color("#0c1821",float(i)*.019))
  return
 for i in 32:
  var pct:=i/31.0
  s.draw_rect(Rect2(0,i*14,1280,15),Color("#132838").lerp(Color("#91785a"),pct))
 if s.room==3:
  s.draw_rect(Rect2(0,0,1280,384),Color("#234e52"))
  for i in 6:
   var x:=i*256.0
   s.draw_rect(Rect2(x,0,30,386),Color("#162f3f"))
   s.draw_arc(Vector2(x+128,186),122,PI,TAU,28,Color("#173644"),25,true)
   s.draw_line(Vector2(x+134,104),Vector2(x+134,291),Color("#667761"),3,true)
 elif s.room==4:
  s.draw_rect(Rect2(0,0,1280,386),Color("#4f3035"))
  for i in 4:
   var x:=i*358.0+108
   s.draw_rect(Rect2(x-84,184,168,201),Color("#272a30"))
   s.draw_rect(Rect2(x-63,220,126,153),Color("#a74932"))
   s.draw_rect(Rect2(x-52,237,104,132),Color("#c57042"))
   s.draw_line(Vector2(x-65,272),Vector2(x+65,272),Color("#29232a"),14,true)
 var shift:=float(s.room-1)*197.0
 for i in 9:
  s.draw_arc(Vector2(963-shift*.29,163),63+i*7,PI,TAU,48,Color(1,.76,.53,.11-i*.009),1,true)
 s.draw_circle(Vector2(963-shift*.29,163),62,Color("#c69466"))
 land_fill(s,[Vector2(0,205),Vector2(190,165),Vector2(300,233),Vector2(419,185),Vector2(588,255),Vector2(795,226),Vector2(1030,246),Vector2(1280,216),Vector2(1280,365),Vector2(0,365)],"#304755")
 land_fill(s,[Vector2(0,252),Vector2(132,219),Vector2(309,296),Vector2(520,245),Vector2(633,306),Vector2(823,240),Vector2(1000,283),Vector2(1190,247),Vector2(1280,270),Vector2(1280,374),Vector2(0,374)],"#243a46")
 s.draw_rect(Rect2(0,307,1280,95),Color("#2d5360"))
 for i in 48:
  var xx:=posmod(i*131,1283)
  var yy:=312+posmod(i*41,78)
  s.draw_line(Vector2(xx,yy),Vector2(xx+25+i%7*10,yy),Color(.56,.76,.76,.09+i%3*.05),1,true)
 for index in 4:
  var x:=fposmod(176+index*362-shift,1448)-96
  var y:=120+index%3*31
  var leg:=Color("#172e38")
  s.draw_line(Vector2(x,374),Vector2(x+28,y),leg,10,true)
  s.draw_line(Vector2(x+62,374),Vector2(x+38,y),leg,8,true)
  s.draw_line(Vector2(x-72,y+21),Vector2(x+173,y-27),leg,9,true)
  s.draw_line(Vector2(x+32,y+72),Vector2(x+172,y-27),leg,3,true)
  s.draw_line(Vector2(x+148,y-20),Vector2(x+148,y+89+index*11),Color("#24313a"),2,true)
  s.draw_circle(Vector2(x+148,y+91+index*11),3,GOLD)
  for k in 6:
   s.draw_line(Vector2(x+10+k*5,y+37+k*29),Vector2(x+55-k*2,y+56+k*29),leg,4,true)
 for i in 11:
  var x:=i*141.0-40+shift*.08
  var h:=24.0+(i*37)%45
  s.draw_rect(Rect2(x,390-h,97,h),Color("#192f39").lightened((i%3)*.04))
  for j in 4:
   s.draw_line(Vector2(x+j*21+12,396-h),Vector2(x+j*21+12,384),Color("#30424a"),1)
  s.draw_line(Vector2(x,390-h),Vector2(x+97,390-h),Color("#64706b"),2)
 s.draw_rect(Rect2(0,387,1280,333),Color("#223d45" if s.room==3 else ("#423534" if s.room==4 else "#223741")))
 for line in 9:
  var y:=389.0+line*line*5.3
  s.draw_line(Vector2(0,y),Vector2(1280,y),Color("#3b535a"),1)
  for x in 11:
   var lx:=x*145.0+(line%2)*73.0-shift*.2
   s.draw_line(Vector2(lx,y),Vector2(lx+(lx-640)*.015,y+17+line*6),Color("#354b51"),1)
 s.draw_rect(Rect2(0,388,1280,12),Color("#3f5558"))
 s.draw_line(Vector2(0,404),Vector2(1280,404),Color("#798474"),2)
 s.draw_line(Vector2(0,608),Vector2(1280,608),Color("#8d8271"),2)
 s.draw_rect(Rect2(0,612,1280,108),Color("#17272f"))
 for i in 27:
  var xx:=i*55.0-17
  s.draw_line(Vector2(xx,608),Vector2(xx-16,631),Color("#6e695a"),4,true)
 for i in 90:
  var xx:=posmod(i*113+ 32+s.room*191,1274)
  var yy:=416+posmod(i*61,184)
  s.draw_line(Vector2(xx,yy),Vector2(xx+4+i%12,yy-.3),Color(.61,.69,.59,.11),1,true)
 for i in [1,3,6,8,10]:
  var x: float=i*119.0-28
  var post:=Vector2(x,395)
  s.draw_rect(Rect2(post-Vector2(5,68),Vector2(10,68)),Color("#14242c"))
  s.draw_rect(Rect2(post-Vector2(10,75),Vector2(20,12)),Color("#33474a"))
  s.draw_circle(post-Vector2(0,72),2.8,GOLD)
  if i!=10:
   var end_x: float=[0,3,0,6,0,0,8,0,10][i]*119.0-28
   for segment in 10:
    var a:=segment/10.0
    var b:=(segment+1)/10.0
    s.draw_line(Vector2(lerpf(x,end_x,a),331+sin(a*PI)*14),Vector2(lerpf(x,end_x,b),331+sin(b*PI)*14),Color("#576162"),2,true)
 for i in 11:
  var px:=fposmod(i*203.0+46+shift*.11,1280)
  oval(s,Vector2(px,455+(i*71)%131),15+i%4*7,2+i%2,Color(.20,.44,.47,.14))
 for i in 13:
  var dx:=fposmod(i*159.3+s.tick*(.20+(i%3)*.22),1312)
  var y:=396.0-posmod(i*119,197)+sin(s.tick*.02+i)*13
  s.draw_circle(Vector2(dx,y),1+i%2,Color(1,.70,.43,.17+(i%3)*.11))

static func oval(s,at: Vector2,rx: float,ry: float,c: Color)->void:
 var pts:=PackedVector2Array()
 for k in 24:
  var a:=k*TAU/24
  pts.append(at+Vector2(cos(a)*rx,sin(a)*ry))
 s.draw_colored_polygon(pts,c)
static func shadow(s,f)->void:
 var big:=1.30 if f.type=="warden" else 1.0
 var h: float=f.visual_z(s.render_fraction)
 var feet: Vector2=f.visual_p(s.render_fraction)
 oval(s,feet+Vector2(0,2),big*(32+h*.10),big*(9+h*.02),Color(.002,.012,.017,maxf(.17,.52-h*.002)))
 if f.type=="hero":
  s.draw_arc(feet,18,0,TAU,36,Color(TINTS[f.slot],.54),1.4,true)

static func person(s,f)->void:
 var hero: bool=f.type=="hero"
 var kind: String="hero" if hero else ("warden" if f.type=="warden" else "raider")
 var anim: String="idle"
 var at: float=fmod(s.tick/(25.0 if hero else 37.0),1)
 if f.move in Fighter.Action and f.move not in ["lift","air","dive","pikeair","bellair"]:
  anim="cut"
  var row: Array=Fighter.Action[f.move]
  at=pow(clampf(float(f.age)/row[2],0.0,.999),1.55) if not hero else clampf(float(f.age)/row[2],0.0,.999)
 elif f.move in ["lift","air","dive","dodge","pikeair","bellair"]:
  anim="air" if f.move in ["pikeair","bellair"] else f.move
  at=clampf(float(f.age)/f.total(),0.0,.999)
 elif f.move=="hurt" or f.lock>0:
  anim="hurt"
 elif f.z>2 and hero:
  anim="air"
  at=.12 if f.vz>0 else .78
 elif f.walking:
  anim="run"
  at=fmod(s.tick/26.0,1)
 var tex: Texture2D=portrait("hero%d"%f.slot if hero else f.type)
 var light:=Color.WHITE if f.flash<=0 else Color(1.45,1.22,1.02)
 if f.echo_actor:
  light=Color(.55,.83,1.0,clampf(float(f.total()-f.age)*.06,.0,.56))
 elif hero and f.move=="dodge" and f.invulnerable():
  light=Color(.61,.88,1.12,.80)
 if not hero and f.adventure_art>=8 and draw_adventure_foe(s,f,light):
  pass
 elif hero and draw_solo_sprite(s,f,anim,light):
  pass
 elif not hero and tex!=null and (f.impact_age>0 or f.z>4) and (f.move=="" or f.is_broken()):
  draw_reaction(s,f,tex,light)
 elif not hero and f.move in Fighter.Action and draw_enemy_attack(s,f,light):
  pass
 elif not hero and anim in ["idle","run"] and tex!=null and f.visual_walk(s.render_fraction)>.001:
  var w: float=f.visual_walk(s.render_fraction)
  if w<1.0:
   draw_crew_sprite(s,f,tex,"idle",0.0,Color(light,light.a*(1.0-w)))
  draw_enemy_stride(s,f,Color(light,light.a*w))
 elif tex!=null:
  draw_crew_sprite(s,f,tex,anim,at,light)
 else:
  var strip: Array=sprites[kind+"_"+anim]
  var frame: Texture2D=strip[mini(strip.size()-1,int(at*strip.size()))]
  var scale: float=(1.43 if f.type=="warden" else (1.09 if hero else .99))+(f.p.y-510)*.00094
  var p: Vector2=f.p-Vector2(0,f.z+90*scale)
  if hero and f.slot!=0:
   light=TINTS[f.slot].lerp(Color.WHITE,.35)
  s.draw_set_transform(p,0,Vector2(scale*f.face,scale))
  s.draw_texture_rect(frame,Rect2(-171,-171,342,342),false,light)
  s.draw_set_transform(Vector2.ZERO)
 if not hero and f.basic_guard>0:
  var point: Vector2=f.visual_p(s.render_fraction)-Vector2(0,f.visual_z(s.render_fraction)+169)
  s.draw_arc(point,16,PI,TAU,16,Color(1,.62,.29,.86),2.2,true)
 if s.debug_boxes:
  var feet: Vector2=f.p-Vector2(0,f.z)
  s.draw_rect(Rect2(feet-Vector2(15,60),Vector2(30,60)),Color(0.6,1,.6,.42),false,1.0)
  if f.move in Fighter.Action:
   var a: Array=f.attack_row()
   var reach: float=f.strike_reach()
   var x: float=f.p.x if f.face>0 else f.p.x-reach
   s.draw_rect(Rect2(x,feet.y-float(a[6]),reach,a[6]-a[5]),Color(1,.30,.27,.7) if f.live() else Color(1,.65,.24,.42),false,2)
static func draw_thornhound(s,f,light: Color)->bool:
 var tex:=Motion.clip_frame("bramble_bite",0)
 if f.move in ["wolf_lunge","alpha_bite"]:
  var age: float=f.visual_age(s.render_fraction)
  var row: Array=Fighter.Action[f.move]
  var onset: float=row[0]
  var active: float=row[1]
  var end: float=row[2]
  var pose:=floori(age*11.0/onset) if age<onset else (11+floori((age-onset)*3.0/active) if age<onset+active else 14+floori((age-onset-active)*6.0/(end-onset-active-1.0)))
  tex=Motion.clip_frame("bramble_bite",pose)
 elif f.walking:
  var stride:=Motion.clip_frame("bramble_run",Motion.loop_index(f.gait(s.render_fraction,124.0)+.17))
  if stride!=null:
   tex=stride
 if tex==null:
  return false
 var foot: Vector2=f.visual_p(s.render_fraction)+camera_offset(s)-Vector2(0,f.visual_z(s.render_fraction))
 var lean:=0.0
 if f.impact_age>0 and f.move=="":
  lean=-float(f.impact_age)*.005
 s.draw_set_transform(foot,float(f.face)*lean,Vector2(-f.face,1.0))
 var size:=1.50 if f.forest_alpha else 1.0
 var bounds:=Rect2(Vector2(-110,-132)*size,Vector2(219,146)*size)
 for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:
  s.draw_texture_rect(tex,Rect2(bounds.position+dir*1.5,bounds.size),false,Color(.055,.039,.063,.76))
 if f.forest_alpha and f.super_armor():
  for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
   s.draw_texture_rect(tex,Rect2(bounds.position+dir*2.1,bounds.size),false,Color(1.3,1.07,.63,.43))
 s.draw_texture_rect(tex,bounds,false,light*Color(1.10,1.07,1.03,1.0))
 s.draw_set_transform(camera_offset(s))
 return true

static func draw_abyss_duelist(s,f,light: Color)->bool:
 var pose:=Motion.abyss_lance_pose(f.visual_age(s.render_fraction)) if f.move=="abyss_lance" else 0
 var tex:=Motion.clip_frame("abyss_lance",pose)
 if tex==null:
  return false
 var p: Vector2=f.visual_p(s.render_fraction)+camera_offset(s)-Vector2(0,f.visual_z(s.render_fraction))
 var sway: float=f.visual_walk(s.render_fraction)*sin(f.gait(s.render_fraction,112.0)*TAU)*2.8 if f.move=="" else 0.0
 s.draw_set_transform(p+Vector2(0,sway),0.0,Vector2(-f.face,1.0))
 var box_at:=Rect2(-168,-226,336,249)
 for side in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
  s.draw_texture_rect(tex,Rect2(box_at.position+side*2.0,box_at.size),false,Color(.04,.03,.07,.8))
 if f.super_armor():
  for side in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
   s.draw_texture_rect(tex,Rect2(box_at.position+side*2.15,box_at.size),false,Color(1.33,1.01,.61,.38))
 s.draw_texture_rect(tex,box_at,false,light)
 s.draw_set_transform(camera_offset(s))
 return true

static func draw_chapel_caster(s,f,light:Color)->bool:
 var age:float=f.visual_age(s.render_fraction)
 var index:=Motion.chapel_cast_pose(age) if f.move=="sentry_fire" else 0
 var tex:=Motion.clip_frame("chapel_cast",index)
 if tex==null:return false
 var p:Vector2=f.visual_p(s.render_fraction)+camera_offset(s)-Vector2(0,f.visual_z(s.render_fraction))
 var gait_shift:float=sin(f.gait(s.render_fraction,128.0)*TAU)*f.visual_walk(s.render_fraction) if f.move=="" else 0.0
 var box:=Rect2(-142,-172,284,190)
 s.draw_set_transform(p+Vector2(0,gait_shift*1.7),0.0,Vector2(-f.face,1.0))
 for side in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:
  s.draw_texture_rect(tex,Rect2(box.position+side*1.6,box.size),false,Color(.038,.029,.064,.81))
 if f.super_armor():
  for side in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
   s.draw_texture_rect(tex,Rect2(box.position+side*1.85,box.size),false,Color(1.20,.90,.54,.37))
 s.draw_texture_rect(tex,box,false,light)
 s.draw_set_transform(camera_offset(s))
 return true

static func draw_stone_gargoyle(s,f,light:Color)->bool:
 var age:float=f.visual_age(s.render_fraction)
 var frame:=Motion.stone_stoop_pose(age) if f.move=="gargoyle_stoop" else 0
 var tex:=Motion.clip_frame("stone_stoop",frame)
 if f.walking and f.move=="":
  var stride:=Motion.clip_frame("stone_walk",Motion.loop_index(f.gait(s.render_fraction,121.0)+.15))
  if stride!=null:tex=stride
 if tex==null:return false
 var p:Vector2=f.visual_p(s.render_fraction)+camera_offset(s)-Vector2(0,f.visual_z(s.render_fraction))
 var box:=Rect2(-142,-170,284,189)
 s.draw_set_transform(p,0.0,Vector2(-f.face,1.0))
 for side in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
  s.draw_texture_rect(tex,Rect2(box.position+side*1.5,box.size),false,Color(.04,.055,.11,.82))
 s.draw_texture_rect(tex,box,false,light*Color(1.10,1.10,1.10,1.0))
 s.draw_set_transform(camera_offset(s))
 return true

static func draw_frost_dragon(s,f,light:Color)->bool:
 var age:float=f.visual_age(s.render_fraction)
 var frame:=Motion.frost_dive_pose(age) if f.move=="warden_sky" else 0
 var tex:=Motion.clip_frame("frost_dive",frame)
 if tex==null:return false
 var p:Vector2=f.visual_p(s.render_fraction)+camera_offset(s)-Vector2(0,f.visual_z(s.render_fraction))
 var step:float=sin(f.gait(s.render_fraction,176.0)*TAU)*f.visual_walk(s.render_fraction) if f.move=="" else 0.0
 var box:=Rect2(-216,-264,432,289)
 s.draw_set_transform(p+Vector2(0,step*.85),0.0,Vector2(-f.face,1.0))
 for side in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
  s.draw_texture_rect(tex,Rect2(box.position+side*2.0,box.size),false,Color(.04,.055,.11,.79))
 if f.super_armor():
  for side in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
   s.draw_texture_rect(tex,Rect2(box.position+side*2.1,box.size),false,Color(1.28,1.05,.54,.44))
 s.draw_texture_rect(tex,box,false,light)
 s.draw_set_transform(camera_offset(s))
 return true

static var adventure_figures: Dictionary={}
static func draw_adventure_foe(s,f,light: Color)->bool:
 if f.adventure_art==8 and (f.type=="raider" or f.forest_alpha) and draw_thornhound(s,f,light):
  return true
 var code: int=f.adventure_art
 if code==11 and f.type=="sentry" and draw_chapel_caster(s,f,light):
  return true
 if code==10 and f.type=="raider" and f.move in ["gargoyle_stoop",""] and draw_stone_gargoyle(s,f,light):
  return true
 if code==10 and f.type=="warden" and f.move in ["warden_sky",""] and draw_frost_dragon(s,f,light):
  return true
 if code==13 and f.type=="warden" and f.move in ["abyss_lance",""] and draw_abyss_duelist(s,f,light):
  return true
 if not adventure_figures.has(code):
  var path:="res://assets/crew/region_%d.webp"%code
  adventure_figures[code]=load(path) if ResourceLoader.exists(path) else null
 var variant: int=code+100 if f.type in (["guard","crusher","warden"] if code in [8,10,11] else (["raider"] if code==13 else ["sentry","raider"])) else code
 if not adventure_figures.has(variant):
  var alternate:="res://assets/crew/region_%d_alt.webp"%code
  adventure_figures[variant]=load(alternate) if ResourceLoader.exists(alternate) else adventure_figures[code]
 var art: Texture2D=adventure_figures[variant]
 if art==null:
  return false
 var height: float=(168.0 if variant>=100 else 105.0) if code==8 else (232.0 if f.type=="warden" else (168.0 if f.type=="crusher" else 148.0))
 var width: float=height*art.get_width()/float(art.get_height())
 var p: Vector2=f.visual_p(s.render_fraction)+camera_offset(s)-Vector2(0,f.visual_z(s.render_fraction))
 var lean:=0.0
 if f.move in Fighter.Action:
  var row: Array=Fighter.Action[f.move]
  lean=Motion.support_transfer(f.visual_age(s.render_fraction),float(row[0]),14.0,4.0,float(row[2])-1.0)*.12
 elif f.impact_age>0:
  lean=float(f.impact_age)/15.0*-.12
 var lift: float=absf(sin(f.gait(s.render_fraction,115.0)*TAU))*5.0*f.visual_walk(s.render_fraction)
 s.draw_set_transform(p-Vector2(0,lift),float(f.face)*lean,Vector2(-f.face,1.0))
 var bounds:=Rect2(-width*.52,-height,width,height)
 for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:
  s.draw_texture_rect(art,Rect2(bounds.position+direction*1.5,bounds.size),false,Color(.055,.039,.068,.75))
 if f.super_armor():
  for i in range(8):
   s.draw_texture_rect(art,Rect2(bounds.position+Vector2.from_angle(i*TAU/8.0)*1.7,bounds.size),false,Color(1.35,1.08,.65,.31))
 var body_light:=light
 if code==8 and light==Color.WHITE:
  body_light=Color(1.13,1.10,1.06)
 s.draw_texture_rect(art,bounds,false,body_light)
 s.draw_set_transform(camera_offset(s))
 return true

static func armor_edge(s,f,key: String,pose: int,destination: Rect2,opacity:=1.0)->void:
 if f.hp<=0 or f.echo_actor or not f.super_armor():
  return
 for curve in Motion.armor_contours(key,pose):
  var local:=PackedVector2Array()
  for node in curve:
   local.append(destination.position+node*destination.size)
  if local.size()>3:
   s.draw_polyline(local,Color("#b57b33",.23*opacity),4.0,true)
   s.draw_polyline(local,Color("#f6d38d",.74*opacity),1.55,true)

static func camera_offset(s) -> Vector2:
 return Vector2(sin(s.tick*1.93),cos(s.tick*1.38)*.48)*s.rumble

static func draw_solo_sprite(s,f,anim: String,light: Color) -> bool:
 if f.move=="" and f.z<.5 and f.vz<=0 and (f.ground>=5 or (f.ground_gait!=null and f.ground_gait.ready)) and anim!="hurt":
  return draw_ground_player(s,f,light)
 var key := "thrust"
 var index := 0
 if f.move in Motion.MOVES:
  key=Motion.MOVES[f.move][0]
  var row: Array=Fighter.Action[f.move]
  index=Motion.pose_index(f.move,f.age,row[0],row[1],row[2])
  if f.move=="sky_chase" and f.chase_link and f.age>=22:
   key="sweep"
   index=mini(16,5+floori(float(f.age-22)*.72))
 elif f.move=="dodge":
  key="dodge"
  index=clampi(floori(f.age*17.0/Fighter.DODGE_TOTAL),0,16)
 elif f.move=="hurt":
  key="hero_recoil" if Motion.frames.has("hero_recoil") else "thrust"
  index=clampi(floori(f.age*16.0/f.total()),0,15) if key=="hero_recoil" else mini(16,8+f.age/2)
 elif f.z>1 or f.vz>0:
  key="air"
  index=clampi(floori(float(f.flight_age)*15.0/maxi(1,f.flight_span)),0,14)
 elif f.ground<5 and s.tick>14:
  key="air"
  index=14+clampi(f.ground-1,0,2)
 elif anim=="hurt":
  index=14
 var tex:=Motion.clip_frame(key,index)
 if tex==null:
  return false
 var feet: Vector2=f.visual_p(s.render_fraction)-Vector2(0,f.visual_z(s.render_fraction))+camera_offset(s)
 var scale: float=1.09+(f.p.y-510)*.00062
 feet.y+=Motion.walk_sole_offset(key,index)*scale
 var face: int=f.face if f.move!="dodge" or absf(f.dodge_dir.x)<.22 else int(signf(f.dodge_dir.x))
 var weight_shift:=Vector2.ZERO
 if f.move in Motion.MOVES:
  var row: Array=Fighter.Action[f.move]
  weight_shift=Motion.body_pose(f.move,f.visual_age(s.render_fraction),row[0],row[1],row[2])
 var angle:=weight_shift.y
 if f.move=="hurt":
  var settle:=1.0-smoothstep(.18,.96,float(f.age)/float(f.hurt_length))
  angle=-float(f.impact_face*face)*settle*.12
 if f.move=="dodge" and f.age<18:
  var blur:=1.0-float(f.age)/19.0
  for n in range(1,4):
   s.draw_set_transform(feet-f.dodge_dir*(n*14.0+blur*5),0,Vector2(scale*face,scale))
   s.draw_texture_rect(tex,Rect2(-120,-194,314,208),false,Color(.42,.76,1.0,blur*.23/float(n)))
 feet.x+=face*weight_shift.x
 s.draw_set_transform(feet,float(face)*angle,Vector2(scale*face,scale))
 var sprite_bounds:=Rect2(-120,-194,314,208)
 if f.move in ["pike1","pike2","pike3","pikeheavy","spear_lift","rapid_thrust"] and f.z<.5:
  var elapsed: float=f.visual_age(s.render_fraction)
  var rest: float=maxf(1.0-smoothstep(0.0,4.0,elapsed),smoothstep(float(f.total())-7.0,float(f.total())-1.0,elapsed))
  # Standing and attack templates share a ground line, but their atlas boxes differ.
  sprite_bounds=Rect2(sprite_bounds.position.lerp(Vector2(-137,-180),rest),sprite_bounds.size.lerp(Vector2(314,194),rest))
 s.draw_texture_rect(tex,sprite_bounds,false,light)
 armor_edge(s,f,key,index,sprite_bounds)
 s.draw_set_transform(camera_offset(s))
 return true

static func draw_ground_player(s,f,light: Color) -> bool:
 var torso:=Motion.clip_frame("hero_ground_rig",0)
 var thigh:=Motion.clip_frame("hero_ground_rig",1)
 var shin:=Motion.clip_frame("hero_ground_rig",2)
 var boot:=Motion.clip_frame("hero_ground_rig",3)
 if torso==null or thigh==null or shin==null or boot==null or f.ground_gait==null:
  return false
 var alpha:float=s.render_fraction
 var camera:=camera_offset(s)
 var root:Vector2=f.visual_p(alpha)
 var scale:float=1.09+(root.y-510.0)*.00062
 var art_scale:=scale*208.0/256.0
 var weight:float=f.visual_walk(alpha)
 var gait=f.ground_gait
 # Both feet share this body pose, not its rotation. Planted soles stay in
 # stage coordinates even while the body leans, steers or reverses.
 var swing:float=gait.lift(0,alpha)-gait.lift(1,alpha)
 var bounce:=maxf(gait.lift(0,alpha),gait.lift(1,alpha))*.15
 var hip:Vector2=root+camera+Vector2((5.0+swing*.04)*f.face*weight,(-lerpf(82.0,77.0,weight)-bounce)*scale)
 for index in [1,0]:
  var landing:Vector2=gait.foot(index,alpha)
  var height:float=gait.lift(index,alpha)
  var sole:=landing+camera-Vector2(0.0,height*scale)
  var foot_scale:float=(1.09+(landing.y-510.0)*.00062)*208.0/256.0
  var bearing:float=gait.bearing(index,alpha)
  var facing:=1 if bearing>=0.0 else -1
  var ankle:=sole+Vector2(-6.0*bearing,-15.0)*foot_scale
  var leg_hip:=hip+Vector2((3.0 if index==0 else -4.0)*f.face,0.0)*scale
  var knee:=Motion.hero_run_knee(leg_hip,ankle,scale,bearing,weight)
  var tint:=light if index==0 else light*Color(.77,.78,.80,1.0)
  s.draw_set_transform_matrix(Motion.hero_rig_segment(leg_hip,knee,Motion.RUN_THIGH_ROOT,Motion.RUN_THIGH_KNEE,art_scale,facing))
  s.draw_texture(thigh,Vector2.ZERO,tint)
  s.draw_set_transform_matrix(Motion.hero_rig_segment(knee,ankle,Motion.RUN_SHIN_KNEE,Motion.RUN_SHIN_ANKLE,art_scale,facing))
  s.draw_texture(shin,Vector2.ZERO,tint)
  s.draw_set_transform_matrix(Motion.hero_rig_boot(sole,foot_scale,bearing))
  s.draw_texture(boot,Vector2.ZERO,tint)
 # The hands, shaft and spear tip are one painted piece; no warping or crossfade.
 s.draw_set_transform_matrix(Motion.hero_rig_torso(hip,art_scale,f.face,weight,swing))
 s.draw_texture(torso,Vector2.ZERO,light)
 s.draw_set_transform(camera)
 return true

static func draw_reaction(s,f,tex: Texture2D,col: Color)->void:
 var feet: Vector2=f.visual_p(s.render_fraction)-Vector2(0,f.visual_z(s.render_fraction))+camera_offset(s)
 var h:=226.0 if f.type=="warden" else (206.0 if f.type=="crusher" else 163.0)
 h*=1.0+(float(f.p.y)-510.0)*.00095
 var w:=h*float(tex.get_width())/float(tex.get_height())
 var impulse:=smoothstep(0.0,15.0,float(f.impact_age))
 var tilt:=float(f.impact_face)*impulse*(.10+float(f.impact_strength)*.048)
 if f.z>4.0:
  tilt+=float(f.impact_face)*clampf(-float(f.vz)/870.0,-.25,.48)
 if f.impact_blocked:
  tilt*=.4
 var squash:=1.0-(.05 if f.z>4.0 else .12)*impulse
 s.draw_set_transform(feet,tilt,Vector2(float(f.face)*(2.0-squash),squash))
 var dest:=Rect2(-w*.5,-h,w,h)
 s.draw_texture_rect(tex,dest,false,col)
 if f.type=="warden":
  armor_edge(s,f,"warden_portrait",0,dest)
 s.draw_set_transform(camera_offset(s))

static func draw_enemy_attack(s,f,light: Color) -> bool:
 var row: Array=Fighter.Action[f.move]
 var index:=Motion.sampled_frame(16,f.age,row[0],row[1],row[2])
 var tex:=Motion.clip_frame(f.type+"_attack",index)
 if tex==null:
  return false
 var scale: float=(1.36 if f.type=="warden" else (1.18 if f.type=="crusher" else .99))+(f.p.y-510)*.00065
 var at: Vector2=f.visual_p(s.render_fraction)-Vector2(0,f.visual_z(s.render_fraction))+camera_offset(s)
 s.draw_set_transform(at,0,Vector2(f.face*scale,scale))
 var dest:=Rect2(-121,-194,318,208)
 s.draw_texture_rect(tex,dest,false,light)
 armor_edge(s,f,f.type+"_attack",index,dest)
 s.draw_set_transform(camera_offset(s))
 return true

static func draw_enemy_stride(s,f,light: Color) -> bool:
 var stride: float={"warden":68.0,"guard":55.0,"raider":74.0,"sentry":61.0,"crusher":77.0}.get(f.type,70.0)
 var key: String=f.type+"_walk"
 var index:=Motion.loop_index(f.gait(s.render_fraction,stride))
 var tex:=Motion.clip_frame(key,index)
 if tex==null:
  return false
 var scale: float=(1.36 if f.type=="warden" else (1.18 if f.type=="crusher" else .99))+(f.p.y-510)*.00065
 var at: Vector2=f.visual_p(s.render_fraction)-Vector2(0,f.visual_z(s.render_fraction))+camera_offset(s)
 s.draw_set_transform(at,0,Vector2(f.face*scale,scale))
 var dest:=Rect2(-121+Motion.walk_anchor_x(key,index),-194,318,208)
 s.draw_texture_rect(tex,dest,false,light)
 armor_edge(s,f,key,index,dest,light.a)
 s.draw_set_transform(camera_offset(s))
 return true

static func field_art(s,field: TideField,front: bool) -> void:
 var c:=field.center
 var dimensions: Vector2=field.config.size
 var age:=field.age
 var total: int=field.config.duration
 var fade:=smoothstep(0.0,12.0,float(age))*(1.0-smoothstep(total-18.0,float(total),float(age)))
 if not front:
  oval(s,c,dimensions.x,dimensions.y,Color(.018,.32,.36,fade*.21))
  var points:=PackedVector2Array()
  for i in 79:
   var arc:=TAU*i/78.0
   points.append(c+Vector2(cos(arc)*dimensions.x,sin(arc)*dimensions.y))
  s.draw_polyline(points,Color(.39,.94,.86,.74*fade),2.0,true)
  return
 var is_ritual:=field.kind=="ritual"
 var index:=Motion.field_frame(field.kind,age)
 var tex:=Motion.clip_frame(field.kind,index)
 if tex==null:
  return
 var tall: float=dimensions.y*(3.1 if is_ritual else 2.15)
 var w:=dimensions.x*2.08*lerpf(.95,1.0,smoothstep(0.0,31.0,float(age)))
 var bottom:=c.y+dimensions.y*.70
 var alpha: float=maxf(.10,fade)
 s.draw_texture_rect(tex,Rect2(c.x-w*.5,bottom-tall,w,tall),false,Color(1,1,1,alpha))
 if s.debug_boxes:
  s.draw_rect(Rect2(c-dimensions,dimensions*2),Color(.58,1,.95,.68),false,1.0)

static func eddy_afterimage(s,field: TideField) -> void:
 var a: Array=Fighter.Action["eddy_cast"]
 var pose:=Motion.pose_index("eddy_cast",field.age+int(a[0]),a[0],a[1],a[2])
 var tex:=Motion.clip_frame("eddy_body",pose)
 if tex==null:
  return
 var fade:=1.0-smoothstep(77.0,96.0,float(field.age))
 s.draw_set_transform(field.actor_p+camera_offset(s),0.0,Vector2(field.actor_face,1))
 s.draw_texture_rect(tex,Rect2(-122,-188,319,209),false,Color(.40,1.0,.91,.68*fade))
 s.draw_set_transform(camera_offset(s))

static func rapid_effect(s,f) -> void:
 var at: Vector2=f.visual_p(s.render_fraction)-Vector2(0,f.visual_z(s.render_fraction))+camera_offset(s)
 for pulse in Fighter.RAPID_IMPACTS.size():
  var row: Array=Fighter.RAPID_IMPACTS[pulse]
  var elapsed: int=f.age-int(row[0])
  if elapsed< -2 or elapsed>7:
   continue
  var tex:=Motion.clip_frame("thrust_fx",1 if elapsed<0 else (2 if elapsed<=1 else (3 if elapsed<=3 else 5)))
  if tex==null:
   continue
  var height: float=[60.0,68.0,99.0][pulse]
  var y: float=[-94.0,-71.0,-107.0][pulse]
  var reach:=float(row[3])*Motion.reach_scale(f.age,row[0],row[1])
  var fade:=.50 if elapsed<0 else (1.0 if elapsed<4 else (8-elapsed)*.15)
  s.draw_set_transform(at+Vector2(0,y),float([-.032,.048,-.066][pulse])*f.face,Vector2(f.face,1))
  s.draw_texture_rect(tex,Rect2(16,-height*.49,reach-16,height),false,Color(1,1,1,fade))
  s.draw_set_transform(camera_offset(s))

static func solo_effect(s,f) -> void:
 if f.move=="rapid_thrust":
  rapid_effect(s,f)
  return
 if f.move in ["eddy_cast","ritual_cast"]:
  var tex:=Motion.clip_frame("eddy",0)
  if tex!=null and not f.landed_effect:
   var at: Vector2=f.visual_p(s.render_fraction)+Vector2(f.face*60,-34)
   var width:=100.0+float(f.age)*4.0
   s.draw_texture_rect(tex,Rect2(at.x-width*.5,at.y-39,width,78),false,Color(1,1,1,clampf(f.age*.085,.1,.84)))
  return
 var a: Array=Fighter.Action[f.move]
 var local: int=f.age-a[0]
 var end: int=int(a[1])+Motion.FX_END
 var follow: bool=f.move=="sky_chase" and f.chase_link and f.age>=22
 if follow:
  local=f.age-24
  end=17
 if local < -5 or local>=end:
  return
 var info: Array=Motion.MOVES[f.move]
 var idx:=0
 if local<0:
  idx=0 if local<-2 else 1
 elif local<int(a[1]):
  idx=2 if local<maxi(2,int(a[1])/2) else 3
 else:
  idx=4 if local<int(a[1])+5 else 5
 if info[1]=="rush_fx":
  idx=0 if local<0 else (1 if local<int(a[1]) else 2)
 var tex:=Motion.clip_frame(info[1],idx)
 if tex==null:
  return
 var reach: float=f.strike_reach()
 var height:=68.0 if info[1] in ["thrust_fx","rush_fx"] else (144.0 if info[1]=="sweep_fx" else 182.0)
 if f.move=="pike_ult":
  height=248.0
 elif f.move=="tide_break":
  height=255.0
 elif f.move=="sky_chase":
  height=96.0
 elif f.move=="spear_lift":
  height*=2.0
 if follow:
  idx=1 if local<0 else (3 if local<5 else (4 if local<9 else 5))
  tex=Motion.clip_frame("sweep_fx",idx)
  height=147.0
  reach=315.0
 var opacity:=1.0
 if local<0:
  opacity=.48+.11*(local+5)
 elif local>=int(a[1]):
  opacity=clampf(1.0-(local-int(a[1]))/float(Motion.FX_END),0.0,1.0)
 var x0:=maxf(12,reach*.095)
 var position: Vector2=f.visual_p(s.render_fraction)
 var center_y: float=position.y-f.visual_z(s.render_fraction)-(62 if info[1]=="thrust_fx" else height*.36)
 var origin:=Vector2(position.x,center_y)+camera_offset(s)
 var slope:=0.0
 if f.move in ["spear_lift","sky_chase"]:
  slope=-.21 if f.move=="spear_lift" else (-.14 if follow else -.34)
 elif f.move=="tide_break":
  slope=.41
 s.draw_set_transform(origin,float(f.face)*slope,Vector2(f.face,-1.0 if info[2] else 1.0))
 s.draw_texture_rect(tex,Rect2(x0,-height*.56,reach-x0,height),false,Color(1,1,1,opacity))
 if f.move=="sky_chase" and local>=0 and local<8:
  var light:=1.0-float(local)/8.0
  for i in range(3):
   var tip:=Vector2(reach-9.0-float(i)*15.0,-10.0+float(i)*15.0)
   s.draw_line(Vector2(30.0+float(i)*27.0,tip.y+18.0),tip,Color(MINT,light*(.63-float(i)*.10)),3.3-float(i)*.5,true)
 s.draw_set_transform(camera_offset(s))
 if f.move=="tide_break" and local>=0 and local<14:
  var growth:=float(local)/14.0
  var floor_point:=position+Vector2(float(f.face)*reach*.62,0)
  rings(s,floor_point,reach*(.31+.38*growth),Color("#fac78d"),(1.0-growth)*.84)
 if s.debug_boxes and f.live():
  var d: float=a[4]
  s.draw_rect(Rect2(f.p.x if f.face>0 else f.p.x-reach,f.p.y-d,reach,d*2),Color(1,.58,.36,.72),false,2)

static func draw_crew_sprite(s,f,tex: Texture2D,anim: String,at: float,col: Color)->void:
 var hero: bool=f.type=="hero"
 var h:=226.0 if f.type=="warden" else (185.0 if hero else (206.0 if f.type=="crusher" else 163.0))
 h*=1.0+(f.p.y-510)*.00095
 var use_strike: bool=anim in ["cut","lift","air","dive"] and (f.live() or at>=.34 and at<=.79)
 if use_strike:
  var k: String="hero%d_strike"%f.slot if hero else f.type+"_strike"
  var alternate: Texture2D=portrait(k)
  if alternate!=null:
   tex=alternate
   h*=.79
 var w:=h*float(tex.get_width())/tex.get_height()
 var feet: Vector2=f.visual_p(s.render_fraction)-Vector2(0,f.visual_z(s.render_fraction))+camera_offset(s)
 var lean:=0.0
 var scale:=Vector2(float(f.face),1)
 if anim=="run":
  lean=0.0
 elif anim=="hurt":
  lean=-.18
  scale.y=.91
 elif anim=="dodge":
  lean=.34
  scale.y=.76
 elif anim in ["cut","lift","air","dive"]:
  var active: bool=f.live()
  lean=lerpf(-.13,.17,smoothstep(.1,.70,at))
  if anim=="lift":
   lean=-lean
  if anim=="dive":
   lean=.23
  if active:
   scale.x*=1.055
   feet.x+=f.face*5.5
 else:
  scale.y=1.0
 s.draw_set_transform(feet,lean*f.face,scale)
 # At rest the alpha crop is anchored to the feet. A soft impact silhouette stays legible at phone scale.
 if f.live() and hero:
  s.draw_texture_rect(tex,Rect2(-w*.5-11,-h+3,w,h),false,Color(TINTS[f.slot],.20))
 var idle_center: float={"raider":.48,"guard":.46,"warden":.43,"sentry":.51,"crusher":.51}.get(f.type,.50)
 var dest:=Rect2(-w*(idle_center if anim=="idle" else .50),-h,w,h)
 s.draw_texture_rect(tex,dest,false,col)
 if f.type=="warden":
  armor_edge(s,f,"warden_portrait",0,dest,col.a)
 s.draw_set_transform(camera_offset(s))

static func sweep_ribbon(s,p: Vector2,face: int,reach: float,span: float,c: Color,opacity: float)->void:
 var rim:=PackedVector2Array()
 var bright:=PackedVector2Array()
 for i in 25:
  var t:=i/24.0
  var envelope:=sin(t*PI)
  var o:=Vector2(face*t*reach,-envelope*span+sin(t*PI*2.0)*span*.21)
  rim.append(p+o)
  bright.append(p+o)
 for i in range(24,-1,-1):
  var t:=i/24.0
  var envelope:=sin(t*PI)
  rim.append(p+Vector2(face*t*reach,-envelope*span+sin(t*PI*2.0)*span*.21+envelope*span*.66))
 s.draw_colored_polygon(rim,Color(c,opacity*.63))
 s.draw_polyline(bright,Color(c,opacity*.92),6,true)
 s.draw_polyline(bright,Color(Color.WHITE,opacity*.74),2,true)

static func rings(s,p: Vector2,width: float,c: Color,opacity: float)->void:
 for i in 4:
  var line:=PackedVector2Array()
  var r: float=width*(.54+i*.15)
  for n in 49:
   var a:=TAU*n/48.0
   line.append(p+Vector2(cos(a)*r,sin(a)*r*.33))
  s.draw_polyline(line,Color(c,opacity*(.72-i*.11)),4.1-i*.75,true)
static func abyss_lane(s,f,active: bool)->void:
 var data: Array=Fighter.Action.abyss_lance
 var head: Vector2=f.p
 var face: float=f.face
 var far: float=data[3]
 var half: float=data[4]
 var size_x: float=far+15.0
 var x_min: float=head.x-15.0 if face>0.0 else head.x-far
 var plane:=Rect2(x_min,head.y-half,size_x,half*2.0)
 var outer:=Color("#bf61fa")
 var thin:=Color("#ead3ff")
 if not active:
  var pct:=clampf(float(f.age)/float(data[0]),0.0,1.0)
  s.draw_rect(plane,Color(outer,.12+.12*pct))
  s.draw_rect(plane,Color(outer,.71),false,2.4,true)
  for i in range(4):
   var at:=head+Vector2(face*(45.0+85.0*i),0.0)
   var shine:=.18+.59*smoothstep(float(i)*.20,float(i)*.20+.26,pct)
   s.draw_polyline(PackedVector2Array([at-Vector2(face*7,-12),at+Vector2(face*8,0),at-Vector2(face*7,12)]),Color(thin,shine),2.8,true)
  return
 var time:=float(f.age)-float(data[0])
 if time<0 or time>float(data[1])+9.0:
  return
 var fade:=1.0-smoothstep(2.0,float(data[1])+9.0,time)
 if fade<=.001:
  return
 var end:=head+Vector2(face*far,0)
 s.draw_rect(plane,Color(outer,fade*.17))
 var a:=head-Vector2(0,53.0+f.z)
 var b:=end-Vector2(0,53.0+f.z)
 poly(s,[a+Vector2(0,16.0*fade),b+Vector2(-face*23.0,8.0*fade),b+Vector2(face*7.0,0),b+Vector2(-face*21.0,-9.0*fade),a-Vector2(0,16.0*fade)],Color(outer,.79*fade))
 s.draw_line(a,b,Color(thin,fade*.97),maxf(1.0,6.0*fade),true)
 for i in range(8):
  var tip:=a.lerp(b,float(i)/8.0)+Vector2(face*time*2.1,(i%2*2-1)*(time*2.4+6.0))
  s.draw_line(tip-Vector2(face*(12.0+i%3*6.0),0),tip,Color(outer,.71*fade),2,true)

static func telegraph(s,f)->void:
 var a: Array=Fighter.Action[f.move]
 var width: float=a[3]+15
 if f.move=="furnace_step":
  rings(s,f.p,63.0,Color("#e8ac72"),.63)
  label(s,f.p+Vector2(-62,-215),"转向炉心",18,GOLD,124,HORIZONTAL_ALIGNMENT_CENTER)
  return
 if f.move=="abyss_lance":
  abyss_lane(s,f,false)
  return
 if f.move=="alpha_howl":
  var progress:=clampf(float(f.age)/43.0,0.0,1.0)
  rings(s,f.p,45.0+86.0*progress,Color("#efb189"),.48+.32*progress)
  label(s,f.p+Vector2(-60,-215),"召唤狼群",18,GOLD,120,HORIZONTAL_ALIGNMENT_CENTER)
  return
 if f.move in ["wolf_lunge","alpha_bite"]:
  width+=79.0 if f.move=="wolf_lunge" else 144.0
 if f.move in ["warden_stomp","warden_bell"]:
  var amount:=clampf(float(f.age)/38.0,0.0,1.0)
  oval(s,f.p,float(a[3]),float(a[4]),Color("#db644c",.16+.15*amount))
  var loop:=PackedVector2Array()
  for i in range(49):
   var t:=float(i)*TAU/48.0
   loop.append(f.p+Vector2(float(a[3])*cos(t),float(a[4])*sin(t)))
  s.draw_polyline(loop,Color("#ffc193",.78),2.4,true)
  rings(s,f.p,224.0*(1.0-.54*amount),Color("#f6aa72"),.75)
  return
 if f.move=="warden_charge":
  width=319.0
 var box_pos:=Vector2(f.p.x-15 if f.face>0 else f.p.x-width+15,f.p.y-a[4])
 var r:=Rect2(box_pos,Vector2(width,a[4]*2))
 var pulse: float=f.age/float(a[0])
 s.draw_rect(r,Color(.96,.30,.19,.07+.16*pulse))
 s.draw_rect(r,Color(1,.52,.32,.5+.35*pulse),false,1)
 var fill:=Rect2(r.position,Vector2(r.size.x*pulse,2))
 s.draw_rect(fill,Color(1,.64,.35,.83))
 for i in 5:
  var x: float=r.position.x+12+i*(width-18)/5
  s.draw_line(Vector2(x,r.end.y-5),Vector2(x+7,r.end.y-12),Color(1,.68,.5,.52),1,true)
 if f.move.ends_with("_counter"):
  label(s,Vector2(f.p.x-64,f.p.y-247),"反击",18,GOLD,128,HORIZONTAL_ALIGNMENT_CENTER)
 if f.move=="sweep":
  label(s,Vector2(f.p.x-89,f.p.y-246),"跳过横扫",21,GOLD,178,HORIZONTAL_ALIGNMENT_CENTER)
static func strike(s,f)->void:
 if f.move=="abyss_lance":
  return
 if f.move in ["wolf_lunge","alpha_bite","alpha_howl"]:
  return
 if f.type=="hero" and f.move in Motion.MOVES:
  solo_effect(s,f)
  return
 if not f.live() or f.move=="warden_stomp":
  return
 var a: Array=Fighter.Action[f.move]
 var p: Vector2=f.p-Vector2(0,f.z+62)
 var pct: float=(f.age-a[0])/float(a[1])
 var col: Color=TINTS[f.slot] if f.type=="hero" else GOLD
 var reach: float=a[3]
 if f.move in ["bell_ring","bell_ult"]:
  rings(s,f.p-Vector2(0,f.z),reach*.70,col,.92)
 elif f.move=="lift":
  sweep_ribbon(s,p+Vector2(0,36),f.face,reach,92.0,col,.95-pct*.4)
 elif f.move in ["pike_ult","pikeheavy","dive"]:
  sweep_ribbon(s,p,f.face,reach,74.0,col,.99-pct*.4)
  sweep_ribbon(s,p+Vector2(0,25),f.face,reach*.96,50.0,Color.WHITE,.37)
 else:
  sweep_ribbon(s,p,f.face,reach,44.0,col,.94-pct*.43)
 if s.debug_boxes:
  var body_depth: float=a[4]
  s.draw_rect(Rect2(f.p.x if f.face>0 else f.p.x-reach,f.p.y-body_depth,reach,body_depth*2),Color(col,.75),false,2)
static func boss_break_fx(s,feet: Vector2,z: float,t: float)->void:
 # One fracture, then flying armor fragments and a readable world-space cue.
 var center:=feet-Vector2(0,83+z)
 var fade:=1.0-smoothstep(.22,1.0,t)
 var blast:=1.0-smoothstep(.04,.42,t)
 var radius:=lerpf(29.0,227.0,1.0-pow(1.0-t,2.7))
 rings(s,feet,radius,Color("#76e4ea"),.88*fade)
 if blast>0.0:
  var reach:=lerpf(39.0,156.0,1.0-pow(1.0-t,4.0))
  for i in 6:
   var axis:=Vector2.from_angle(.19+float(i)*TAU/6.0)
   var side:=axis.orthogonal()
   poly(s,[center+side*6.0,center+axis*reach,center-side*6.0,center-axis*18.0],Color("#a5ffff",blast*.68))
  oval(s,center,35.0*blast,20.0*blast,Color("#fff5ce",blast*.75))
 for i in 12:
  var direction:=Vector2.from_angle(.17+float(i)*2.4)
  var point:=center+direction*(19.0+sqrt(t)*(80.0+float(i%4)*24.0))+Vector2(0,58.0*t*t)
  var spin:=direction.rotated(t*float(3+i%4))
  var side:=spin.orthogonal()
  var extent:=8.0+float(i%3)*3.0
  poly(s,[point+spin*extent,point+side*4.0,point-spin*extent*.75,point-side*3.0],Color("#e5b871" if i%3==0 else "#95f1eb",fade*.91))
 var title_pos:=Vector2(clampf(feet.x,113,1167),feet.y-z-174.0-22.0*smoothstep(0.0,.7,t))
 var title_alpha:=1.0-smoothstep(.60,1.0,t)
 var width:=172.0+38.0*blast
 var title_center:=title_pos-Vector2(0,14)
 poly(s,[title_center-Vector2(width*.5,0),title_center-Vector2(width*.40,24),
  title_center+Vector2(width*.40,-24),title_center+Vector2(width*.5,0),
  title_center+Vector2(width*.40,19),title_center+Vector2(-width*.40,19)],Color("#12252c",title_alpha*.88))
 s.draw_line(title_center+Vector2(-width*.31,19),title_center+Vector2(width*.31,19),Color("#7bd9d8",title_alpha*.89),1.7,true)
 HUD.write(s,title_pos-Vector2(95.0,2.0),"已击破",34,Color("#d8fffa",title_alpha),190,HORIZONTAL_ALIGNMENT_CENTER,6)

static func particles(s)->void:
 for item in s.fx:
  var p: Vector2=item.p
  if item.kind=="armor":
   rings(s,p,52,Color("#ffbe69"),float(item.life)/12.0*.67)
   continue
  if item.kind=="boss_break":
   boss_break_fx(s,p,float(item.z),1.0-float(item.life)/float(s.BREAK_FX_TICKS))
   continue
  if item.kind=="search_reveal":
   var t:=clampf(1.0-float(item.life)/44.0,0.0,1.0)
   var rank:int=item.tier
   var tint:Color=SalvageUI.COLORS[rank]
   var fade:=1.0-smoothstep(.12,1.0,t)
   var height:=lerpf(24.0,135.0,smoothstep(0.0,.46,t))
   var core:=p+Vector2(0,-43)
   rings(s,p,lerpf(15.0,92.0,sqrt(t)),tint,fade*.7)
   if rank>=2:
    poly(s,[core+Vector2(-16,0),core+Vector2(-6,-height),core+Vector2(6,-height),core+Vector2(16,0)],Color(tint,fade*.19))
    s.draw_line(core,core-Vector2(0,height),Color(tint,fade*.72),rank*.75,true)
   for i in (17 if rank>=4 else 8):
    var axis:=Vector2.from_angle(PI*(.08+.84*float(i%9)/8.0))
    var tip:=core-Vector2(axis.x,axis.y*.92)*float(24+i%4*19)*sqrt(t)
    s.draw_line(tip,tip+Vector2(axis.x,axis.y)*6.0,Color(tint,fade*.88),1.7,true)
   continue
  if item.kind=="halo":
   rings(s,p,float(item.width),TINTS[item.slot],minf(1,item.life/15.0))
   continue
  if item.kind=="tail":
   var tex:=Motion.clip_frame(item.texture,5)
   if tex!=null:
    var w: float=item.width*.88
    var h: float=107.0 if item.texture!="rush_fx" else 58.0
    s.draw_set_transform(p+camera_offset(s),0,Vector2(item.face,1))
    s.draw_texture_rect(tex,Rect2(18,-h*.59,w,h),false,Color(1,1,1,.45*float(item.life)/18.0))
    s.draw_set_transform(camera_offset(s))
   continue
  if item.kind=="heal":
   label(s,p+Vector2(-28,-float(26-item.life)*1.25),"+"+str(item.n),27,Color("#c4ffd8"))
   continue
  if item.kind=="dust":
   for i in 6:
    oval(s,p+Vector2((17-item.life)*(i-3)*1.22,-sin(i+1.0)*8),3+i%3,2,Color(.65,.75,.71,.36*item.life/17.0))
   continue
  if item.kind=="land":
   var progress:=1.0-float(item.life)/20.0
   var radius:=lerpf(22.0,float(item.get("width",162.0)),sqrt(progress))
   rings(s,p,radius,Color("#9befea"),(1.0-progress)*.64)
   for i in range(7):
    var side:=float(i-3)
    var shard:=p+Vector2(side*radius*.23,-sin(progress*PI)*(18.0+float(i%3)*13.0))
    s.draw_line(shard,shard+Vector2(side*4.0,-4),Color(GOLD,(1.0-progress)*.72),2.2,true)
   continue
  var q: float=1.0-float(item.life)/25.0
  var strength: int=item.get("strength",1)
  var blocked: bool=item.get("blocked",false)
  var c:=RED if item.enemy else (Color("#a9d6e9") if blocked else (Color("#fce2ae") if strength==3 else (MINT if item.get("airborne",false) else GOLD)))
  if q<.30:
   var bloom:=1.0-q/.30
   var span: float=(12.0+strength*12.0)*bloom
   var direction:=Vector2(float(item.face),.14)
   var across:=Vector2(-.20,1.0)
   if blocked:
    s.draw_arc(p,span,0,TAU,24,Color(c,.78*bloom),2.8,true)
   else:
    poly(s,[p-direction*span*.75,p-across*span*.32,p+direction*span*1.95,p+across*span*.24],Color(c,bloom*.91))
    s.draw_line(p-direction*span*.42,p+direction*span*1.20,Color(1,1,1,bloom),3.2,true)
    s.draw_line(p-across*span*.83,p+across*span*.72,Color(c,bloom*.74),2.2,true)
  for i in range(5+strength*4):
   var ray:=Vector2.from_angle(i*2.4+.29)
   var d: float=(15.0+(i%4)*8.0+strength*6.0)*sqrt(q)
   var center:=p+Vector2(float(item.face)*q*(8.0+strength*8.0),-q*10.0)
   s.draw_line(center+ray*(d+4),center+ray*(d+(10.0+(i%4)*4.0)*(1-q)+8),Color(c,1-q),2.6 if i%3==0 else 1.3,true)
  if strength>=2 and not blocked and q>.06 and q<.66:
   var r: float=(24.0+strength*23.0)*sqrt(q)
   s.draw_arc(p,r,-2.7,.5,28,Color(c, (.66-q)*.64),2.0,true)
  HUD.write(s,p+Vector2(13,-29-q*39),str(item.n),29 if strength==3 else 23,Color(c,1-q*.8),-1.0,HORIZONTAL_ALIGNMENT_LEFT,4)

static func hud(s)->void:
 var foe: Fighter=s.hud_enemy()
 if foe!=null:
  var mug: Texture2D=portrait(foe.type)
  if foe.adventure_art==8 and (foe.forest_alpha or foe.type=="raider"):
   if not adventure_figures.has(8):
    adventure_figures[8]=load("res://assets/crew/region_8.webp")
   mug=adventure_figures[8]
  elif foe.adventure_art>=8 and adventure_figures.get(foe.adventure_art)!=null:
   mug=adventure_figures[foe.adventure_art]
  HUD.health_target(s,foe,mug)
 HUD.write(s,Vector2(881,47),s.ROOM_NAMES[s.room-1] if s.journey_route.is_empty() else s.adventure_title(),23,HUD.IVORY,269,HORIZONTAL_ALIGNMENT_RIGHT)
 HUD.write(s,Vector2(1154,47),"%02d/%02d"%[s.room,s.route_length()],15,HUD.GOLD,50,HORIZONTAL_ALIGNMENT_CENTER)
 var sound_origin:=Vector2(1230,38)
 poly(s,[sound_origin+Vector2(-11,-4),sound_origin+Vector2(-5,-4),sound_origin+Vector2(2,-10),sound_origin+Vector2(2,10),sound_origin+Vector2(-5,4),sound_origin+Vector2(-11,4)],HUD.BONE)
 if s.muted:
  s.draw_line(sound_origin+Vector2(5,-6),sound_origin+Vector2(14,6),HUD.BONE,2.2,true)
  s.draw_line(sound_origin+Vector2(14,-6),sound_origin+Vector2(5,6),HUD.BONE,2.2,true)
 else:
  for i in range(2):
   s.draw_arc(sound_origin,8+i*5,-.85,.85,15,HUD.BONE,1.6,true)
 if s.combo>1:
  HUD.write(s,Vector2(933,128),"%02d"%s.combo,40,HUD.GOLD,264,HORIZONTAL_ALIGNMENT_RIGHT,6)
  HUD.write(s,Vector2(933,146),"浮空 %02d"%s.air_combo if s.air_combo>0 else "连击",13,HUD.BONE,261,HORIZONTAL_ALIGNMENT_RIGHT)
 var stick: Vector2=Vector2(120,596) if s.stick_id==-999 else s.stick_at
 HUD.dial(s,stick,s.stick_now*37.0,s.stick_id!=-999)
 s.Supply.hud(s)
 s.ForgedUI.button(s,s.FontR,s.StatsPanel.OPEN,"属性",true,s.stat_page>=0,false,false,16)
 HUD.echo(s)
 var ticks_left: Dictionary={"lift":s.hero.skill_cd,"skill":s.hero.second_cd,"dodge":s.hero.dodge_cd,"launch":s.hero.lift_cd,"rush":s.hero.rush_cd,"eddy":s.hero.eddy_cd,"chase":s.hero.chase_cd,"break":s.hero.break_cd,"ult":s.hero.ult_cd}
 var full_cd: Dictionary={"lift":s.RAPID_CD,"skill":s.SECOND_CD,"dodge":s.DODGE_CD,"launch":s.LIFT_CD,"rush":s.RUSH_CD,"eddy":s.EDDY_CD,"chase":s.CHASE_CD,"break":s.BREAK_CD,"ult":s.ULT_CD}
 for key in s.Pad:
  if not s.action_unlocked(key):
   continue
  var art_key: String="dive" if key=="skill" and s.hero.z>1.0 else key
  var tex: Texture2D=Motion.clip_frame("skills",SKILL_ICONS[art_key]) if SKILL_ICONS.has(art_key) else NEW_SKILL_ICONS.get(art_key)
  var ticks: float=float(ticks_left.get(key,0))
  var ratio: float=ticks/float(full_cd.get(key,1))
  HUD.skill(s,key,tex,ticks*100.0/(60.0*float(s.COMBAT_SPEED_PERCENT)),clampf(ratio,0.0,1.0))

static func icon(s,key: String,p: Vector2,c: Color)->void:
 var points: Array
 match key:
  "attack": points=[Vector2(-11,12),Vector2(11,-13),Vector2(14,-12),Vector2(10,-2),Vector2(-6,12)]
  "lift","launch": points=[Vector2(-12,9),Vector2(0,-14),Vector2(12,9),Vector2(0,2)]
  "skill": points=[Vector2(-13,-5),Vector2(1,-11),Vector2(14,0),Vector2(1,11),Vector2(-13,5),Vector2(2,0)]
  "jump": points=[Vector2(-12,2),Vector2(0,-12),Vector2(12,2),Vector2(5,2),Vector2(5,13),Vector2(-5,13),Vector2(-5,2)]
  "dodge": points=[Vector2(-13,-8),Vector2(12,-8),Vector2(5,-2),Vector2(-2,-2),Vector2(6,4),Vector2(-5,12),Vector2(0,3),Vector2(-12,3)]
  _: points=[Vector2(0,-16),Vector2(5,-5),Vector2(15,0),Vector2(5,5),Vector2(0,16),Vector2(-5,5),Vector2(-15,0),Vector2(-5,-5)]
 var arr:=PackedVector2Array()
 for point in points:
  arr.append(p+point)
 s.draw_colored_polygon(arr,c)

static func cutin(s)->void:
 if s.banner_kind=="ult":
  Awakening.paint(s)
  return
 var c: Color=Color("#b6ede3")
 var mix: float=minf(s.banner/9.0,clampf((59.0-s.banner)/7.0,0.0,1.0))
 var ult: bool=s.banner_kind=="ult"
 var slide: float=pow(1.0-mix,2.0)*43.0
 var r:=Rect2(385+slide,133,465,88)
 box(s,r,Color(.033,.024,.031,mix*.77),Color(c,mix*.62),3)
 var tex:=portrait("hero%d"%s.banner_slot)
 if tex!=null:
  var w:=float(tex.get_width())
  var h:=float(tex.get_height())
  var sz:=r.size.y-12
  s.draw_texture_rect_region(tex,Rect2(r.position.x+6,r.position.y+6,sz,sz),Rect2(w*.11,0,w*.78,minf(h*.52,w*.78)),Color(1,1,1,mix))
 var title: String="天衡枪域" if ult else "潮纹成阵"
 label(s,r.position+Vector2(125,(r.size.y+22)*.5),title,34 if ult else 26,Color(c,mix))
 s.draw_line(Vector2(r.position.x+125,r.end.y-13),Vector2(r.end.x-24,r.end.y-13),Color(c,mix*.7),2)
static func overlay(s)->void:
 s.draw_rect(Rect2(0,0,1280,720),Color("#100c17b2"))
 var title: String={"title":"开潮","lost":"潮还没退","won":"码头见光"}[s.phase]
 var sub: String={"title":"断灯码头","lost":"","won":"通关用时  %d 秒"%roundi(s.time_alive)}[s.phase]
 HUD.write(s,Vector2(310,215),sub,22,HUD.GOLD,660,HORIZONTAL_ALIGNMENT_CENTER,4)
 HUD.write(s,Vector2(260,343),title,92,HUD.IVORY,760,HORIZONTAL_ALIGNMENT_CENTER,10)
 s.draw_line(Vector2(464,380),Vector2(816,380),Color("#aa805066"),1.3,true)
 HUD.badge(s,Vector2(640,380),9.0,Color("#6b5347"),HUD.GOLD)
 var destination:String=HarborUI.HUB_NAMES[HarborUI.current_hub(s.harbor_region)]
 s.ForgedUI.button(s,s.FontR,Rect2(453,478,374,91),("前往" if s.phase=="title" else "回到")+destination,true,true,false,false,25)
 if s.phase=="title" and not s.preview_build:
  s.ForgedUI.button(s,s.FontR,Rect2(1030,37,203,54),"检查更新")
 if s.phase=="title" and s.best_run>0:
  HUD.write(s,Vector2(290,597),"最快通关  %d 秒"%s.best_run,17,HUD.BONE,700,HORIZONTAL_ALIGNMENT_CENTER)
static func updates_panel(s)->void:
 s.draw_rect(Rect2(0,0,1280,720),Color(.014,.028,.035,.88))
 HUD.bevel(s,Rect2(316,143,649,479),13,Color("#211921"),HUD.BRASS,2.0)
 label(s,Vector2(351,198),"GitHub 更新",31,MINT)
 label(s,Vector2(351,238),"当前版本   %s"%s.update.local_version.get("version_name","?"),18,FADED)
 var msg: String=s.update_state.get("message","尚未检查更新")
 label(s,Vector2(351,282),msg,19,CREAM,580)
 var status: String=s.update_state.get("status","")
 var lines:=Diag.lines(s.update_state.get("diag",{}))
 box(s,Rect2(351,312,578,148),Color("#2a222b"),Color("#7b6756"),8)
 if lines.is_empty():
  label(s,Vector2(370,348),"暂无本次请求详情",17,FADED)
 else:
  for i in lines.size():
   label(s,Vector2(370,348+34*i),lines[i],17,FADED if i!=2 else (GOLD if status=="download_error" else MINT),542)
 if status in ["downloading","content_ready"]:
  s.draw_rect(Rect2(351,484,578,5),Color("#324b4d"))
  s.draw_rect(Rect2(351,484,578*float(s.update_state.get("progress",0.0)),5),MINT)
 var action: String={"available":"下载内容更新","downloading":"暂停下载","checking":"正在检查","content_ready":"重启后应用"}.get(status,"重新检查")
 if status=="available" and (s.update_state.get("requires_apk",false) or str(s.update_state.get("content_manifest","")).is_empty()):
  action="打开发布页"
 s.ForgedUI.button(s,s.FontR,Rect2(350,535,221,60),action,status!="checking",true)
 s.ForgedUI.button(s,s.FontR,Rect2(590,535,208,60),"已复制" if s.report_copied else "复制诊断")
 s.ForgedUI.button(s,s.FontR,Rect2(823,535,107,60),"关闭")
