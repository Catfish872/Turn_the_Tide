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

const GROUPS:=[
 {"boss":"","escort":"","name":NAME,"aid":"渊门斥候","rx":108.0,"ry":46.0,"period":158,"tone":RUNE},
 {"boss":"brass","escort":"cinder","name":"熔狱执锤者","aid":"余烬铁侍","rx":97.0,"ry":61.0,"period":171,"tone":Color("#ff794f")},
 {"boss":"mirror","escort":"shard","name":"裂镜双刃","aid":"镜骸猎犬","rx":155.0,"ry":31.0,"period":149,"tone":Color("#82c7ff")}
]

static func group_for(seed_value:int)->int:
 # Use its own stream: encounter selection cannot change loot rolls.
 var random:=RandomNumberGenerator.new()
 random.seed=seed_value ^ 1330239707
 return random.randi_range(0,GROUPS.size()-1)

static func species_name(species:String)->String:
 return {"brass":"熔狱执锤者","cinder":"余烬铁侍","mirror":"裂镜双刃","shard":"镜骸猎犬"}.get(species,"")

static func lineup(seed_value:int,level:int)->Array:
 var g: Dictionary=GROUPS[group_for(seed_value)]
 if g.boss=="":return [["warden",848,510,1100+level*22,""],["sentry",1060,459,300+level*5,""]]
 if g.boss=="brass":return [["warden",848,515,1170+level*22,g.boss],["crusher",1040,464,306+level*5,g.escort]]
 return [["warden",840,505,1025+level*22,g.boss],["raider",1028,564,327+level*5,g.escort]]

static func intent(species:String,offset:Vector2,pattern:int)->String:
 var x:=absf(offset.x)
 var y:=absf(offset.y)
 match species:
  "brass":
   if y<=76 and x<=208:return "abyss_maul"
   if y<=41 and x<=345 and pattern%3==0:return "abyss_maul_advance"
  "cinder":
   if y<=47 and x<=146:return "abyss_cinder_claw"
  "mirror":
   if y<=35 and x<=318 and (pattern%2==0 or x>181):return "abyss_glass_cross"
   if y<=59 and x<=188:return "abyss_glass_cut"
  "shard":
   if y<=35 and x<=193:return "abyss_shard_lunge"
 return ""

static func tick_room(s)->void:
 var g:Dictionary=GROUPS[group_for(s.journey_seed)]
 var boss_alive:bool=s.mobs.any(func(foe):return foe.type=="warden" and foe.hp>0 and not foe.is_broken())
 s.area_tick+=1
 if s.area_hit_life>0:s.area_hit_life-=1
 if s.area_warning>0:
  s.area_warning-=1
  if s.area_warning==0 and boss_alive:
   s.area_hit_life=HIT_TICKS
   var d:Vector2=s.hero.p-s.area_target
   if Vector2(d.x/float(g.rx),d.y/float(g.ry)).length_squared()<1.0 and s.hero.z<32.0 and not s.hero.invulnerable():
    s.hurt_hero(23,1,false,0.0,"magical","dark",true)
   s.play("surge")
 elif boss_alive and s.area_tick%int(g.period)==83:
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
 var g:Dictionary=GROUPS[group_for(s.journey_seed)]
 var center:Vector2=s.area_target
 var points:=ellipse(center,float(g.rx),float(g.ry))
 var rune:Color=g.tone
 var burning:bool=s.area_warning<=0
 var heat:float=float(s.area_hit_life)/HIT_TICKS if burning else 1.0-float(s.area_warning)/WARN_TICKS
 s.draw_colored_polygon(points.slice(0,points.size()-1),Color(rune,(.5*heat) if burning else (.15+.16*heat)))
 s.draw_polyline(points,Color(rune,.48+.35*heat),2.4,true)
 if not burning:
  s.draw_line(center-Vector2(18,0),center+Vector2(18,0),Color(EDGE,.77),1.7,true)
  s.draw_line(center-Vector2(0,11),center+Vector2(0,11),Color(EDGE,.77),1.7,true)
 else:
  for i in range(8):
   var x:=center.x-66.0+float(i)*18
   s.draw_line(Vector2(x,center.y+10),Vector2(x+8,center.y-37.0*heat),Color(EDGE,.8*heat),2.1,true)
