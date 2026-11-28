extends RefCounted
const Fighter=preload("res://world/fighter.gd")
## Original forged-metal mobile HUD. Artwork and input geometry are independent.
const ORB=preload("res://assets/hud/orb.svg")
const SLOT=preload("res://assets/hud/slot.svg")
const ECHO_ICON=preload("res://assets/skills/tide_echo.svg")
const IVORY=Color("#f5e6c8")
const BONE=Color("#b8a994")
const GOLD=Color("#e9c68b")
const BRASS=Color("#91714d")
const JADE=Color("#a6e2ce")
const INK=Color("#161319")
const BLACK=Color("#0b0b10")
const ENEMY_NAMES={"raider":"窃潮者","guard":"港卫","sentry":"弩哨兵","crusher":"重锤手","warden":"闸卫 · 铜冠"}
const SKILL_NAMES={"attack":"普攻","lift":"连刺","skill":"破潮","jump":"跳跃","dodge":"闪避","ult":"天衡枪域","launch":"挑空","rush":"贯阵","eddy":"回潮阵","chase":"穿云","break":"断浪"}

static func write(s,p: Vector2,t: String,size: int,c: Color=IVORY,w: float=-1.0,align:=HORIZONTAL_ALIGNMENT_LEFT,stroke:=3)->void:
 s.draw_string_outline(s.FontR,p,t,align,w,size,stroke,Color(.035,.026,.025,.94))
 s.draw_string(s.FontR,p,t,align,w,size,c)

static func bevel(s,r: Rect2,corner: float,fill: Color,outline: Color,weight:=1.2)->void:
 var p:=r.position
 var e:=r.end
 var c:=minf(corner,minf(r.size.x,r.size.y)*.49)
 var q:=PackedVector2Array([p+Vector2(c,0),Vector2(e.x-c,p.y),Vector2(e.x,p.y+c),Vector2(e.x,e.y-c),e-Vector2(c,0),Vector2(p.x+c,e.y),Vector2(p.x,e.y-c),Vector2(p.x,p.y+c)])
 s.draw_colored_polygon(q,fill)
 if outline.a>0.0:
  q.append(q[0])
  s.draw_polyline(q,outline,weight,true)

static func badge(s,at: Vector2,r: float,col: Color,edge: Color)->void:
 var g:=PackedVector2Array([at+Vector2(0,-r),at+Vector2(r*.75,0),at+Vector2(0,r),at+Vector2(-r*.75,0)])
 s.draw_colored_polygon(g,col)
 g.append(g[0])
 s.draw_polyline(g,edge,1.4,true)

static func dial(s,stick: Vector2,nub: Vector2,active: bool)->void:
 s.draw_circle(stick,57.0,Color("#12141bc7"))
 s.draw_arc(stick,57,0,TAU,64,Color("#6e6456"),1.7,true)
 s.draw_arc(stick,44,0,TAU,48,Color("#89817566"),1.1,true)
 for i in range(8):
  var u:=Vector2.from_angle(float(i)*PI/4)
  s.draw_line(stick+u*47,stick+u*(54 if i%2==0 else 51),Color(BRASS,.89 if i%2==0 else .36),2.0,true)
 s.draw_circle(stick+nub+Vector2(0,2),20,Color("#0e1018dc"))
 s.draw_circle(stick+nub,18,Color("#59696b") if active else Color("#3c4d55"))
 s.draw_arc(stick+nub,18,0,TAU,34,Color("#b6b89a" if active else "#777d73"),1.4,true)

static func orb(s)->void:
 var c: Vector2=s.HP_ORB
 var r:=47.0
 var fraction:=clampf(float(s.hero.hp)/maxf(1,s.hero.max_hp),0,1)
 var trailing:=clampf(float(s.hero.hp_trail)/maxf(1,s.hero.max_hp),fraction,1.0)
 s.draw_circle(c+Vector2(0,2),r+5,Color("#140d14"))
 s.draw_circle(c,r,Color("#1e151f"))
 # Horizontal arcs are clipped to the glass, not a pie wedge.
 for row in range(-46,47,2):
  var y:=float(row)
  var edge:=sqrt(maxf(0.0,r*r-y*y))
  var depth: float=(r-y)/(r*2)
  var color:=Color("#382024")
  if depth<=fraction:
   color=Color("#ff5860").lerp(Color("#880e20"),clampf(y/r*.5+.5,0,1))
  elif depth<=trailing:
   color=Color("#905144")
  s.draw_line(c+Vector2(-edge,y),c+Vector2(edge,y),color,2.05)
 s.draw_texture_rect(ORB,Rect2(c-Vector2(64,64),Vector2(128,128)),false)
 write(s,c+Vector2(-43,7),"%d"%s.hero.hp,24,IVORY,86,HORIZONTAL_ALIGNMENT_CENTER,4)
static func echo(s)->void:
 var o:=Vector2(369,584)
 s.draw_texture_rect(ECHO_ICON,Rect2(o-Vector2(16,18),Vector2(34,34)),false,Color.WHITE if s.echo_charges>0 else Color(1,1,1,.60))
 for i in range(int(s.ECHO_MAX)):
  var p:=o+Vector2(-12+i*29,28)
  var full: bool=s.echo_charges>i
  badge(s,p,11,Color("#43887e") if full else Color("#262630"),JADE if full else BRASS)
  if full:
   badge(s,p,5,Color("#b7f2d8"),Color.TRANSPARENT)
  elif s.echo_charges==i and s.echo_elapsed>0:
   s.draw_arc(p,13,-PI*.5,-PI*.5+TAU*float(s.echo_elapsed)/float(s.ECHO_REFILL_TICKS),23,JADE,2.0,true)

static func health_target(s,f,portrait: Texture2D)->void:
 if f==null:
  return
 var boss: bool=f.type=="warden"
 var width:=424.0 if boss else 330.0
 var origin:=Vector2(86,53)
 var kick: float=float(f.hp_kick)
 origin.x+=sin(float(s.tick)*1.96)*kick
 var h:=23.0 if boss else 17.0
 var track:=Rect2(origin,Vector2(width,h))
 var frame:=track.grow(4)
 bevel(s,frame.grow(2),8,Color("#100e14de"),Color("#261c20"))
 bevel(s,frame,6,Color("#211821"),BRASS)
 var hp:=clampf(float(f.hp)/maxf(1,f.max_hp),0,1)
 var trail:=clampf(float(f.hp_trail)/maxf(1,f.max_hp),hp,1)
 s.draw_rect(track,Color("#3b2330"))
 if trail>0:
  s.draw_rect(Rect2(origin,Vector2(width*trail,h)),Color("#cb8460"))
 if hp>0:
  var bottom:=Color("#972d2b") if hp>.25 else Color("#a93225")
  for i in range(int(h)):
   var t:=float(i)/h
   s.draw_rect(Rect2(origin+Vector2(0,i),Vector2(width*hp,1)),Color("#f29d69").lerp(bottom,t))
  s.draw_line(origin+Vector2(0,1),origin+Vector2(width*hp,1),Color("#ffe0a4",.60),1.1,true)
 var segments:=12 if boss else 8
 for i in range(1,segments):
  var x:=origin.x+width*float(i)/float(segments)
  s.draw_line(Vector2(x,origin.y+1),Vector2(x,origin.y+h-1),Color("#5a3032",.86),1.3,true)
 var portrait_rect:=Rect2(origin-Vector2(47,18),Vector2(40,40))
 bevel(s,portrait_rect.grow(3),9,Color("#1a1420"),GOLD if boss else BRASS)
 if portrait!=null:
  var w:=float(portrait.get_width())
  var p_h:=float(portrait.get_height())
  var source:=Rect2(w*.24,p_h*.015,w*.48,p_h*.44)
  if f.adventure_art==8 and (f.type=="raider" or f.forest_alpha):
   source=Rect2(w*.005,p_h*.36,w*.37,p_h*.56)
  s.draw_texture_rect_region(portrait,portrait_rect,source,Color.WHITE)
 var campaign_name: String=s.foe_name(f)
 write(s,origin-Vector2(0,12),str(ENEMY_NAMES.get(f.type,"敌人")) if campaign_name.is_empty() else campaign_name,21 if boss else 18,IVORY)
 write(s,origin+Vector2(0,h-3),"%d%%"%roundi(hp*100.0),17 if boss else 14,IVORY,width,HORIZONTAL_ALIGNMENT_CENTER,4)
 if boss:
  var bar:=Rect2(origin+Vector2(1,h+12),Vector2(width-1,7))
  bevel(s,bar.grow(2),3,Color("#251722"),BRASS)
  var broken: bool=f.is_broken()
  var level: float=float(f.broken_ticks)/Fighter.BREAK_TICKS if broken else float(f.poise)/Fighter.BREAK_MAX
  if broken:
   var pulse:=1.0-smoothstep(0.0,32.0,float(Fighter.BREAK_TICKS-f.broken_ticks))
   if pulse>0.0:
    s.draw_rect(bar.grow(4.0+pulse*3.0),Color("#91eddf",pulse*.93),false,2.0,true)
  if level>0.0:
   s.draw_rect(Rect2(bar.position,Vector2(bar.size.x*level,bar.size.y)),Color("#8ad9c9") if broken else Color("#cda666"))
  for i in range(1,6):
   var x:=bar.position.x+bar.size.x*float(i)/6.0
   s.draw_line(Vector2(x,bar.position.y),Vector2(x,bar.end.y),Color("#322725",.7),1.0,true)
  write(s,bar.position+Vector2(0,24),"已击破  %.1f 秒"%(float(f.broken_ticks)*100/(60*s.COMBAT_SPEED_PERCENT)) if broken else "击破",14,JADE if broken else GOLD)
 if f.weak:
  write(s,origin+Vector2(width-47,-11),"破绽",15,GOLD,49,HORIZONTAL_ALIGNMENT_RIGHT)
 elif f.super_armor() and not boss:
  write(s,origin+Vector2(width-47,-11),"霸体",15,GOLD,49,HORIZONTAL_ALIGNMENT_RIGHT)
 elif f.basic_guard>0:
  write(s,origin+Vector2(width-47,-11),"反击",15,GOLD,49,HORIZONTAL_ALIGNMENT_RIGHT)

static func skill(s,key: String,icon: Texture2D,remaining: float,ratio: float)->void:
 var at: Vector2=s.Pad[key]
 var r: float=s.PadR[key]
 var pressed: bool=key in s.touch_pad.values()
 var c:=GOLD if key=="ult" or key=="break" else BRASS
 var q:=Rect2(at-Vector2(r,r),Vector2(r*2,r*2))
 bevel(s,q.grow(-3),13,Color("#5d3f2c") if pressed else Color("#16141add"),Color.TRANSPARENT)
 var size:=r*(1.44 if key=="ult" else 1.34)
 if icon!=null:
  s.draw_texture_rect(icon,Rect2(at-Vector2(size*.5,size*.5+6),Vector2(size,size)),false,Color(1,1,1,.62 if ratio>0 else 1.0))
 if ratio>0:
  var band:=q.grow(-7)
  band.position.y+=band.size.y*(1.0-ratio)
  band.size.y*=ratio
  s.draw_rect(band,Color("#100c1693"))
 if pressed:
  bevel(s,q.grow(-5),12,Color("#dd995333"),Color(GOLD,.50))
 s.draw_texture_rect(SLOT,q,false,Color.WHITE if ratio==0 else Color(.77,.69,.62))
 if key=="ult" and ratio==0:
  bevel(s,q.grow(-2),13,Color.TRANSPARENT,Color(GOLD,.78),1.8)
 if key=="rush" and s.hero.rush_left>0:
  var frac: float=float(s.hero.rush_left)/float(s.RUSH_LINK_TICKS)
  s.draw_line(q.position+Vector2(16,6),q.position+Vector2(16+(q.size.x-32)*frac,6),JADE,3.0,true)
 var name:=str(SKILL_NAMES[key])
 if key=="rush" and s.hero.rush_left>0:
  name="贯阵 %d/3"%[s.hero.rush_stage+1]
 if key=="skill" and s.hero.z>1.0:
  name="坠枪"
 write(s,at+Vector2(-r,33.0),name,17,IVORY,r*2,HORIZONTAL_ALIGNMENT_CENTER,3)
 if ratio>0:
  var value: String="%.1f"%maxf(.1,remaining) if remaining<3.0 else "%d"%ceili(remaining)
  write(s,at+Vector2(-r,7),value,23,c.lightened(.30),r*2,HORIZONTAL_ALIGNMENT_CENTER,5)
