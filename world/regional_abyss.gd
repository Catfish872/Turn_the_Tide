extends RefCounted
## Regional side encounter. The boss and floor attack are separate threats.
const PLATE:="res://assets/rooms/end_abyss_vault.webp"
const NAME:="渊门行刑者"
const WARN_TICKS:=48
const HIT_TICKS:=21
const RADIUS:=108.0
const RADIUS_Y:=46.0
const RUNE := Color("#ff995c")
const EDGE := Color("#edc37b")

static func tick_room(s)->void:
 var boss_alive:bool=s.mobs.any(func(foe):return foe.type=="warden" and foe.hp>0 and not foe.is_broken())
 s.area_tick+=1
 if s.area_hit_life>0:s.area_hit_life-=1
 if s.area_warning>0:
  s.area_warning-=1
  if s.area_warning==0 and boss_alive:
   s.area_hit_life=HIT_TICKS
   var d:Vector2=s.hero.p-s.area_target
   if Vector2(d.x/RADIUS,d.y/RADIUS_Y).length_squared()<1.0 and s.hero.z<32.0 and not s.hero.invulnerable():
    s.hurt_hero(23,1,false,0.0,"magical","dark",true)
   s.play("surge")
 elif boss_alive and s.area_tick%158==83:
  s.area_target=s.hero.p
  s.area_warning=WARN_TICKS
  s.play("windup")

static func ellipse(center:Vector2,rx:float,ry:float)->PackedVector2Array:
 var ring:=PackedVector2Array()
 for i in range(33):
  var phase:=TAU*float(i)/32.0
  ring.append(center+Vector2(cos(phase)*rx,sin(phase)*ry))
 return ring

static func draw(s)->void:
 var mark:=Vector2(639,533)
 var near_floor:=ellipse(mark,240,55)
 s.draw_polyline(near_floor,Color(EDGE,.31),2.0,true)
 s.draw_polyline(ellipse(mark,218,50),Color(EDGE,.18),1.0,true)
 for i in range(8):
  var a:=TAU*float(i)/8.0
  var p:=mark+Vector2(cos(a)*229,sin(a)*52)
  s.draw_line(p-Vector2(6,0),p+Vector2(6,0),Color(EDGE,.45),1.8,true)
 if s.area_warning<=0 and s.area_hit_life<=0:return
 var center:Vector2=s.area_target
 var points:=ellipse(center,RADIUS,RADIUS_Y)
 var burning:bool=s.area_warning<=0
 var heat:float=float(s.area_hit_life)/HIT_TICKS if burning else 1.0-float(s.area_warning)/WARN_TICKS
 s.draw_colored_polygon(points.slice(0,points.size()-1),Color(RUNE,(.5*heat) if burning else (.15+.16*heat)))
 s.draw_polyline(points,Color(RUNE,.48+.35*heat),2.4,true)
 if not burning:
  s.draw_line(center-Vector2(18,0),center+Vector2(18,0),Color(EDGE,.77),1.7,true)
  s.draw_line(center-Vector2(0,11),center+Vector2(0,11),Color(EDGE,.77),1.7,true)
 else:
  for i in range(8):
   var x:=center.x-66.0+float(i)*18
   s.draw_line(Vector2(x,center.y+10),Vector2(x+8,center.y-37.0*heat),Color(EDGE,.8*heat),2.1,true)
