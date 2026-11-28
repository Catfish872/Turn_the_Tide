extends RefCounted
const TideField=preload("res://world/tide_field.gd")
const Fighter=preload("res://world/fighter.gd")
const Diag=preload("res://scripts/update_diagnostics.gd")
const Motion=preload("res://world/solo_motion.gd")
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
const KEYS=["hero0","hero1","hero2","raider","guard","warden"]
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
 Motion.load_packs()
 landscape(s)
 for f in s.fields:
  if f.kind=="ritual":
   var alpha: float=smoothstep(0.0,25.0,float(f.age))*(1.0-smoothstep(121.0,153.0,float(f.age)))
   s.draw_rect(Rect2(0,0,1280,720),Color(.015,.04,.075,.34*alpha))
   break
 var offset:=camera_offset(s)
 s.draw_set_transform(offset)
 if s.room<s.ROOM_NAMES.size():
  room_door(s)
 for e in s.mobs:
  if e.hp>0 and e.move in Fighter.Action and e.age<int(Fighter.Action[e.move][0]):
   telegraph(s,e)
 for field in s.fields:
  field_art(s,field,false)
 var cast: Array=[s.hero]
 cast.append_array(s.mobs)
 cast.sort_custom(func(a,b):return a.p.y<b.p.y)
 for e in cast:
  if e.hp>0 or e.slam_pending:
   shadow(s,e)
 for e in cast:
  if e.hp>0 or e.slam_pending:
   s.draw_set_transform(offset)
   person(s,e)
 s.draw_set_transform(offset)
 for e in s.mobs:
  if e.hp>0:
   strike(s,e)
 strike(s,s.hero)
 for field in s.fields:
  if field.kind=="eddy" and field.detached:
   eddy_afterimage(s,field)
  field_art(s,field,true)
 particles(s)
 s.draw_set_transform(Vector2.ZERO)
 if s.phase=="fight":
  hud(s)
  if s.banner>0:
   cutin(s)
  if s.exit_fade>0:
   var progress: float=float(s.exit_fade)/float(s.EXIT_FADE_TICKS)
   s.draw_rect(Rect2(0,0,1280,720),Color(.013,.029,.040,sin(progress*PI)*.96))
 else:
  overlay(s)
 if s.update_ui:
  updates_panel(s)

static func room_door(s)->void:
 var at:=Vector2(1201.0,float(s.EXIT_Y))
 var edge:=MINT if s.exit_open else Color("#706c69")
 # Pillars and opening share the passable lane on the pier.
 for i in range(4):
  var lane:=at+Vector2(-31+i*7,-8+i*4)
  s.draw_line(lane,lane+Vector2(77,18),Color("#2c444d"),2.0)
 poly(s,[at+Vector2(-80,30),at+Vector2(69,18),at+Vector2(66,-11),at+Vector2(-60,-7)],Color(edge,.18 if s.exit_open else .08))
 box(s,Rect2(at.x-36,at.y-153,71,152),Color("#161d27"),Color(edge,.62),5)
 box(s,Rect2(at.x-24,at.y-130,47,129),Color("#87e4ce") if s.exit_open else Color("#27333c"),Color("#353e44"),2)
 if s.exit_open:
  for x in [-18,-9,0,9,18]:
   var intensity:=.25+.17*sin(float(s.tick)*.09+float(x))
   s.draw_line(at+Vector2(x,-125),at+Vector2(x,-2),Color("#e2ffdf",intensity),2.0)
  for i in 2:
   var b:=at+Vector2(-127+i*34,26)
   poly(s,[b+Vector2(-10,-12),b+Vector2(2,-12),b+Vector2(16,0),b+Vector2(2,12),b+Vector2(-10,12),b+Vector2(4,0)],Color(MINT,.61))
  label(s,at+Vector2(-67,-164),"前往下一关",21,MINT,128,HORIZONTAL_ALIGNMENT_CENTER)
 else:
  for x in [-19,-9,0,9,19]:
   s.draw_line(at+Vector2(x,-125),at+Vector2(x,-3),Color("#718087"),3.0)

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
static func landscape(s) -> void:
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
 elif f.lock>0:
  anim="hurt"
 elif f.z>2 and hero:
  anim="air"
  at=.12 if f.vz>0 else .78
 elif f.walking:
  anim="run"
  at=fmod(s.tick/26.0,1)
 var tex: Texture2D=portrait("hero%d"%f.slot if hero else f.type)
 var light:=Color.WHITE if f.flash<=0 else Color(1.45,1.22,1.02)
 if hero and f.inv>0 and s.tick%6>=3:
  light.a=.58
 if hero and draw_solo_sprite(s,f,anim,light):
  pass
 elif not hero and tex!=null and (f.impact_age>0 or f.z>4) and (f.move=="" or f.type=="warden" and f.boss_stun>0):
  draw_reaction(s,f,tex,light)
 elif not hero and f.move in Fighter.Action and draw_enemy_attack(s,f,light):
  pass
 elif not hero and anim=="run" and draw_enemy_stride(s,f,light):
  pass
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
 if not hero and f.type!="warden" and f.hp>0:
  var q: Vector2=f.visual_p(s.render_fraction)
  var y: float=q.y-f.visual_z(s.render_fraction)-177
  s.draw_rect(Rect2(q.x-26,y,52,3),Color("#1a242b"))
  s.draw_rect(Rect2(q.x-26,y,52*float(f.hp)/f.max_hp,3),RED)
 if f.weak:
  label(s,f.p-Vector2(38,239),"破绽",17,GOLD,76,HORIZONTAL_ALIGNMENT_CENTER)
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
static func camera_offset(s) -> Vector2:
 return Vector2(sin(s.tick*1.93),cos(s.tick*1.38)*.48)*s.rumble

static func draw_solo_sprite(s,f,anim: String,light: Color) -> bool:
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
  index=clampi(floori(f.age*17.0/21.0),0,16)
 elif f.z>1 or f.vz>0:
  key="air"
  index=clampi(floori(float(f.flight_age)*15.0/maxi(1,f.flight_span)),0,14)
 elif f.ground<5 and s.tick>14:
  key="air"
  index=14+clampi(f.ground-1,0,2)
 elif anim=="run":
  key="run"
  index=mini(15,floori(f.gait(s.render_fraction,133.0)*16.0))
 elif anim=="hurt":
  index=14
 var tex:=Motion.clip_frame(key,index)
 if tex==null:
  return false
 var feet: Vector2=f.visual_p(s.render_fraction)-Vector2(0,f.visual_z(s.render_fraction))+camera_offset(s)
 var scale: float=1.09+(f.p.y-510)*.00062
 var face: int=f.face if f.move!="dodge" or absf(f.dodge_dir.x)<.22 else int(signf(f.dodge_dir.x))
 var pose:=0.0
 if f.move in Motion.MOVES:
  var row: Array=Fighter.Action[f.move]
  var active_onset: int=row[0]
  var active_length: int=row[1]
  if f.move=="rapid_thrust" and f.rapid_pulse()>=0:
   var pulse: Array=f.attack_row()
   active_onset=int(pulse[0])
   active_length=int(pulse[1])
  if f.move!="rapid_thrust" or f.rapid_pulse()>=0:
   pose=Motion.accent(f.move,f.age,active_onset,active_length)
  if f.move in ["pike3","spear_lift","pikeheavy","tide_break"]:
   pose*=1.35
  elif f.move in ["eddy_cast","ritual_cast"]:
   pose=0.0
 var angle:=pose*.105
 if f.move in ["spear_lift","sky_chase"]:
  angle=-pose*.22
 elif f.move in ["pike_dive","tide_break"]:
  angle=pose*.24
 feet.x+=face*pose*9.0
 if absf(pose)>.78 and f.move!="":
  s.draw_set_transform(feet-Vector2(face*pose*18.0,0),float(face)*angle*.60,Vector2(scale*face,scale))
  s.draw_texture_rect(tex,Rect2(-120,-194,314,208),false,Color(.39,.79,.85,.16))
 s.draw_set_transform(feet,float(face)*angle,Vector2(scale*face*(1.0+pose*.045),scale*(1.0-pose*.028)))
 s.draw_texture_rect(tex,Rect2(-120,-194,314,208),false,light)
 s.draw_set_transform(camera_offset(s))
 return true

static func draw_reaction(s,f,tex: Texture2D,col: Color)->void:
 var feet: Vector2=f.visual_p(s.render_fraction)-Vector2(0,f.visual_z(s.render_fraction))+camera_offset(s)
 var h:=226.0 if f.type=="warden" else 163.0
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
 s.draw_texture_rect(tex,Rect2(-w*.5,-h,w,h),false,col)
 s.draw_set_transform(camera_offset(s))

static func draw_enemy_attack(s,f,light: Color) -> bool:
 var row: Array=Fighter.Action[f.move]
 var index:=Motion.sampled_frame(16,f.age,row[0],row[1],row[2])
 var tex:=Motion.clip_frame(f.type+"_attack",index)
 if tex==null:
  return false
 var scale: float=(1.36 if f.type=="warden" else .99)+(f.p.y-510)*.00065
 var at: Vector2=f.visual_p(s.render_fraction)-Vector2(0,f.visual_z(s.render_fraction))+camera_offset(s)
 s.draw_set_transform(at,0,Vector2(f.face*scale,scale))
 s.draw_texture_rect(tex,Rect2(-121,-194,318,208),false,light)
 s.draw_set_transform(camera_offset(s))
 return true

static func draw_enemy_stride(s,f,light: Color) -> bool:
 var stride: float=68.0 if f.type=="warden" else (55.0 if f.type=="guard" else 74.0)
 var tex:=Motion.clip_frame(f.type+"_walk",mini(15,floori(f.gait(s.render_fraction,stride)*16.0)))
 if tex==null:
  return false
 var scale: float=(1.36 if f.type=="warden" else .99)+(f.p.y-510)*.00065
 var at: Vector2=f.visual_p(s.render_fraction)-Vector2(0,f.visual_z(s.render_fraction))+camera_offset(s)
 s.draw_set_transform(at,0,Vector2(f.face*scale,scale))
 s.draw_texture_rect(tex,Rect2(-121,-194,318,208),false,light)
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
 var h:=226.0 if f.type=="warden" else (185.0 if hero else 163.0)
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
 s.draw_texture_rect(tex,Rect2(-w*.5,-h,w,h),false,col)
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
static func telegraph(s,f)->void:
 var a: Array=Fighter.Action[f.move]
 var width: float=a[3]+15
 var box_pos:=Vector2(f.p.x-15 if f.face>0 else f.p.x-a[3],f.p.y-a[4])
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
 if f.type=="hero" and f.move in Motion.MOVES:
  solo_effect(s,f)
  return
 if not f.live():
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
static func particles(s)->void:
 for item in s.fx:
  var p: Vector2=item.p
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
   var radius:=lerpf(22.0,162.0,sqrt(progress))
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
  label(s,p+Vector2(13,-29-q*39),str(item.n),29 if strength==3 else 23,Color(c,1-q*.8))

static func hud(s)->void:
 box(s,Rect2(35,30,378,133),Color("#10212aed"),Color("#536b68"),9)
 label(s,Vector2(58,58),"开潮   /   KAI CHAO",15,MINT)
 label(s,Vector2(58,90),s.ROLE_NAMES[s.active_slot],25,TINTS[s.active_slot])
 label(s,Vector2(216,88),"生命   %d / %d"%[s.hero.hp,s.hero.max_hp],16,GOLD,172,HORIZONTAL_ALIGNMENT_RIGHT)
 s.draw_rect(Rect2(58,106,329,7),Color("#364a4a"))
 s.draw_rect(Rect2(58,106,329.0*s.hero.hp/s.hero.max_hp,7),MINT)
 label(s,Vector2(58,139),"斗气",14,GOLD)
 s.draw_rect(Rect2(108,130,277,6),Color("#3f3a46"))
 s.draw_rect(Rect2(108,130,277.0*s.hero.energy/100.0,6),GOLD)
 echo_hud(s)
 box(s,Rect2(936,30,309,89),Color("#10212aed"),Color("#536b68"),9)
 label(s,Vector2(958,58),"断灯码头   /   ACT 01",17,MINT)
 label(s,Vector2(958,92),s.ROOM_NAMES[s.room-1],22)
 label(s,Vector2(1147,92),"%02d / %02d"%[s.room,s.ROOM_NAMES.size()],17,GOLD)
 if s.room==s.ROOM_NAMES.size():
  var boss_hp: float=s.mobs[0].hp/float(s.mobs[0].max_hp)
  label(s,Vector2(490,51),"闸卫 · 铜冠",23,CREAM,300,HORIZONTAL_ALIGNMENT_CENTER)
  s.draw_rect(Rect2(503,63,274,5),Color("#3b4448"))
  s.draw_rect(Rect2(503,63,274*boss_hp,5),RED)
 if s.combo>1:
  label(s,Vector2(990,184),"%02d"%s.combo,48,GOLD,205,HORIZONTAL_ALIGNMENT_RIGHT)
  label(s,Vector2(1000,210),"浮空 %02d" % s.air_combo if s.air_combo>0 else "连击  /  CHAIN",14,MINT if s.air_combo>0 else CREAM,195,HORIZONTAL_ALIGNMENT_RIGHT)
 if s.room==1 and s.tick<840 and s.banner==0:
  box(s,Rect2(420,119,440,40),Color("#10212ad8"),Color("#526969"),4)
  label(s,Vector2(420,146),"挑空 → 穿云自动追击 · 可接断浪",18,CREAM,440,HORIZONTAL_ALIGNMENT_CENTER)
 if s.room==s.ROOM_NAMES.size() and s.tick%530<180:
  label(s,Vector2(406,129),"跃过横扫，等铜冠露出破绽。",17,GOLD,468,HORIZONTAL_ALIGNMENT_CENTER)
 var stick: Vector2=Vector2(120,596) if s.stick_id==-999 else s.stick_at
 s.draw_circle(stick,60,Color("#10232eae"))
 s.draw_arc(stick,58,0,TAU,44,Color("#687f7c"),1.5,true)
 s.draw_arc(stick,46,0,TAU,40,Color("#425b5d"),1,true)
 s.draw_circle(stick+s.stick_now*40,19,Color("#73a9a3"))
 label(s,stick+Vector2(-58,86),"移动",14,FADED,116,HORIZONTAL_ALIGNMENT_CENTER)
 if s.exit_open:
  box(s,Rect2(450,181,380,44),Color("#102b34ee"),MINT,7)
  label(s,Vector2(450,210),"出口已打开，向右走",21,MINT,380,HORIZONTAL_ALIGNMENT_CENTER)
  return
 var names: Dictionary={"attack":"普攻","lift":"连刺","skill":"破潮","jump":"跳跃","dodge":"闪避","ult":"天衡枪域","launch":"挑空","rush":"贯阵","eddy":"回潮阵","chase":"穿云","break":"断浪"}
 var cds: Dictionary={"attack":0.0,"lift":s.hero.skill_cd/112.0,"skill":s.hero.second_cd/float(s.SECOND_CD),"jump":0.0,"dodge":s.hero.dodge_cd/51.0,"ult":1.0-s.hero.energy/100.0,"launch":s.hero.lift_cd/74.0,"rush":s.hero.rush_cd/float(s.RUSH_CD),"eddy":s.hero.eddy_cd/float(s.EDDY_CD),"chase":s.hero.chase_cd/float(s.CHASE_CD),"break":s.hero.break_cd/float(s.BREAK_CD)}
 var ticks_left: Dictionary={"lift":s.hero.skill_cd,"skill":s.hero.second_cd,"dodge":s.hero.dodge_cd,"launch":s.hero.lift_cd,"rush":s.hero.rush_cd,"eddy":s.hero.eddy_cd,"chase":s.hero.chase_cd,"break":s.hero.break_cd}
 for key in s.Pad:
  var center: Vector2=s.Pad[key]
  var r: float=s.PadR[key]
  var pressed: bool=key in s.touch_pad.values()
  var tint: Color=MINT if key in ["eddy","ult","chase"] else (GOLD if key=="break" else TINTS[s.active_slot])
  s.draw_circle(center,r,Color("#276665") if pressed else Color("#0e2231ec"))
  s.draw_arc(center,r,0,TAU,42,Color(tint,.80 if cds[key]<=0 else .31),2.4,true)
  if cds[key]>0:
   s.draw_arc(center,r-1.8,-PI/2,-PI/2+TAU*clampf(cds[key],0,1),40,Color(GOLD,.91),4,true)
  if key=="ult" and s.hero.energy>=100:
   s.draw_arc(center,r+5+sin(s.tick*.12)*3,0,TAU,42,Color(GOLD,.71),2.4,true)
  var art_key: String="dive" if key=="skill" and s.hero.z>1 else key
  var art: Texture2D=Motion.clip_frame("skills",SKILL_ICONS[art_key]) if SKILL_ICONS.has(art_key) else NEW_SKILL_ICONS.get(art_key)
  if art!=null:
   var size:=r*1.09
   s.draw_texture_rect(art,Rect2(center.x-size*.5,center.y-size*.5-8,size,size),false,Color(1,1,1,.28 if cds[key]>0 else 1.0))
  else:
   icon(s,key,center+Vector2(0,-9),tint)
  var name: String=names[key]
  if key=="rush" and s.hero.rush_left>0:
   name="贯阵 %d/3"%[s.hero.rush_stage+1]
  if key=="skill" and s.hero.z>1:
   name="坠枪"

  label(s,center+Vector2(-r,22),name,16 if r<46 else 19,CREAM,r*2,HORIZONTAL_ALIGNMENT_CENTER)
  if cds[key]>0:
   var remaining: String="%d%%"%s.hero.energy if key=="ult" else "%.1f"%maxf(.1,float(ticks_left.get(key,0))*100.0/(60.0*float(s.COMBAT_SPEED_PERCENT)))
   box(s,Rect2(center.x-26,center.y-24,52,26),Color("#0a121bf0"),Color(GOLD,.43),5)
   label(s,center+Vector2(-26,-5),remaining,19,GOLD,52,HORIZONTAL_ALIGNMENT_CENTER)
  if key=="rush" and s.hero.rush_left>0:
   s.draw_arc(center,r-2.5,-PI/2,-PI/2+TAU*float(s.hero.rush_left)/float(s.RUSH_LINK_TICKS),36,MINT,3.5,true)
 label(s,Vector2(212,687),"音效 "+("关" if s.muted else "开")+"  ·  M",14,FADED)
 label(s,Vector2(341,687),"方向键  ·  F2 判定",13,FADED)
 label(s,Vector2(514,686),"战斗样片   /   %s" % s.update.local_version.get("version_name", "0.1.2"),13,FADED)
 if s.flash>0:
  s.draw_line(Vector2(0,2),Vector2(1280,2),Color(GOLD,s.flash+0.2),5,true)

static func echo_hud(s)->void:
 var at:=Vector2(35,175)
 box(s,Rect2(at.x,at.y,207,63),Color("#182137ec"),Color("#655e8f"),7)
 s.draw_texture_rect(NEW_SKILL_ICONS.echo,Rect2(at.x+8,at.y+6,45,45),false,Color(1,1,1,.96 if s.echo_charges>0 else .39))
 label(s,at+Vector2(60,24),"回潮残影 · 被动",16,CREAM)
 for i in range(int(s.ECHO_MAX)):
  var b:=Rect2(at.x+62+i*48,at.y+34,40,8)
  s.draw_rect(b,Color("#34364e"))
  var fill: float=1.0 if s.echo_charges>i else (float(s.echo_elapsed)/float(s.ECHO_REFILL_TICKS) if s.echo_charges==i else 0.0)
  s.draw_rect(Rect2(b.position,Vector2(b.size.x*fill,b.size.y)),Color("#a8efe4") if fill>=1.0 else Color("#ad92da"))
 label(s,at+Vector2(161,43),"%d/%d"%[s.echo_charges,s.ECHO_MAX],14,MINT)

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
 var title: String="天衡枪域" if ult else "斗气凝形"
 label(s,r.position+Vector2(125,(r.size.y+22)*.5),title,34 if ult else 26,Color(c,mix))
 s.draw_line(Vector2(r.position.x+125,r.end.y-13),Vector2(r.end.x-24,r.end.y-13),Color(c,mix*.7),2)
static func overlay(s)->void:
 s.draw_rect(Rect2(0,0,1280,720),Color(.015,.037,.052,.69))
 box(s,Rect2(290,145,700,459),Color("#10222dee"),Color("#597b79"),16)
 s.draw_line(Vector2(531,201),Vector2(749,201),Color("#6b9190"),1,true)
 label(s,Vector2(290,234),"潮汐之后   /   ACTION TRIAL",16,MINT,700,HORIZONTAL_ALIGNMENT_CENTER)
 var title: String={"title":"开潮","lost":"潮还没退","won":"码头见光"}[s.phase]
 label(s,Vector2(290,337),title,74,CREAM,700,HORIZONTAL_ALIGNMENT_CENTER)
 var body: String={"title":"灯熄了，石阶上的潮纹却还亮着。","lost":"别急着追刀。先看清对手动的是哪只手。","won":"铜冠已倒，码头的第一盏灯重新亮了。"}[s.phase]
 label(s,Vector2(290,400),body,23,FADED,700,HORIZONTAL_ALIGNMENT_CENTER)
 var sub: String={"title":"斗气随枪而起，潮纹能在地上成阵。","lost":"可以尝试从敌人侧面切入。","won":"用时 %d 秒"%roundi(s.time_alive)}[s.phase]
 label(s,Vector2(290,441),sub,17,GOLD,700,HORIZONTAL_ALIGNMENT_CENTER)
 box(s,Rect2(467,482,346,68),Color("#2a655d"),MINT,7)
 label(s,Vector2(467,525),{"title":"进入外堤","lost":"再次上岸","won":"再打一轮"}[s.phase],24,CREAM,346,HORIZONTAL_ALIGNMENT_CENTER)
 label(s,Vector2(290,582),"点击按钮或按 ENTER",13,FADED,700,HORIZONTAL_ALIGNMENT_CENTER)

 if s.phase=="title" and not s.preview_build:
  box(s,Rect2(1030,37,203,54),Color("#192d35ef"),Color("#587575"),6)
  label(s,Vector2(1030,71),"检查更新   /   U",17,MINT,203,HORIZONTAL_ALIGNMENT_CENTER)
 if s.phase=="title" and s.best_run>0:
  label(s,Vector2(290,638),"最快通关  %d 秒"%s.best_run,17,MINT,700,HORIZONTAL_ALIGNMENT_CENTER)
static func updates_panel(s)->void:
 s.draw_rect(Rect2(0,0,1280,720),Color(.014,.028,.035,.88))
 box(s,Rect2(316,143,649,479),Color("#10222d"),Color("#72988d"),13)
 label(s,Vector2(351,198),"GitHub 更新",31,MINT)
 label(s,Vector2(351,238),"当前版本   %s"%s.update.local_version.get("version_name","?"),18,FADED)
 var msg: String=s.update_state.get("message","尚未检查更新")
 label(s,Vector2(351,282),msg,19,CREAM,580)
 var status: String=s.update_state.get("status","")
 var lines:=Diag.lines(s.update_state.get("diag",{}))
 box(s,Rect2(351,312,578,148),Color("#142c37"),Color("#526e70"),8)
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
 box(s,Rect2(350,535,221,60),Color("#28554f"),MINT,6)
 label(s,Vector2(350,572),action,18,CREAM,221,HORIZONTAL_ALIGNMENT_CENTER)
 box(s,Rect2(590,535,208,60),Color("#1c383d"),TEAL,6)
 label(s,Vector2(590,572),"已复制" if s.report_copied else "复制诊断",18,CREAM,208,HORIZONTAL_ALIGNMENT_CENTER)
 box(s,Rect2(823,535,107,60),Color("#1c383d"),TEAL,6)
 label(s,Vector2(823,572),"关闭",18,CREAM,107,HORIZONTAL_ALIGNMENT_CENTER)
