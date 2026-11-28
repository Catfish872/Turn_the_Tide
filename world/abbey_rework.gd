extends RefCounted
## Occupation and moving pressure wave use the same positions as their artwork.
const EMBER_REACH:=96.0
const EMBER_HEIGHT:=90.0
const POSTS:=[Vector2(430,464),Vector2(961,546)]
const CLAIM:=48
const RANGE:=83.0
const WAVE_SPEED:=13.0
const WAVE_WIDTH:=23.0
const WAVE_SCALE:=Vector2(1.0,2.55)
const WAVE_JUMP:=32.0

static func create(route:String)->Dictionary:
 if route=="priory":
  return {"posts":[0,0]}
 if route=="cathedral":
  return {"wave":0.0,"origin":Vector2.ZERO,"spent":false,"tell":false}
 return {}

static func plate_for(s,room_number: int=0)->String:
 if room_number==0: room_number=s.room
 if s.journey_route=="priory":
  return "res://assets/rooms/abbey_crypt.webp" if room_number>1 and room_number<s.route_length() and posmod(room_number+s.journey_seed,2)==0 else "res://assets/rooms/abbey_cloister.webp"
 if s.journey_route=="cathedral":
  return "res://assets/rooms/abbey_bell.webp" if room_number==s.route_length() else "res://assets/rooms/abbey_nave.webp"
 return ""

static func wardens_near(s,p:Vector2)->bool:
 for enemy in s.mobs:
  if enemy.hp>0 and enemy.type=="sentry" and enemy.p.distance_to(p)<148.0:
   return true
 return false

static func hint(s)->String:
 if s.exit_open:
  return ""
 if s.journey_route=="priory":
  if s.abbey_props.posts.all(func(value):return value>=CLAIM):
   return "灯阵已熄灭"
  for i in POSTS.size():
   if s.abbey_props.posts[i]<CLAIM and s.hero.p.distance_to(POSTS[i])<=RANGE and wardens_near(s,POSTS[i]):
    return "祭司正在守住这盏灯"
  return "站进灯阵熄灯，打断敌人的治疗"
 if s.journey_route=="cathedral" and (s.abbey_props.get("tell",false) or float(s.abbey_props.get("wave",0.0))>0.0):
  return "钟声沿地面扩散，跳过震波"
 return ""

static func update(s)->bool:
 match s.journey_route:
  "priory":
   update_posts(s)
   return true
  "cathedral":
   update_bell(s)
   return true
 return false

static func update_posts(s)->void:
 var posts:Array=s.abbey_props.posts
 for i in POSTS.size():
  if posts[i]>=CLAIM:
   continue
  var center:Vector2=POSTS[i]
  if s.hero.z<10.0 and s.hero.p.distance_to(center)<=RANGE and not wardens_near(s,center):
   posts[i]+=1
   if posts[i]==CLAIM:
    s.fx.append({"kind":"land","p":center,"life":20,"face":1,"strength":2,"width":135})
    s.play("good")
    s.record("abbey_snuff",s.hero,null)
  else:
   posts[i]=maxi(0,posts[i]-2)
 if s.area_tick%146!=109 or posts.all(func(value):return value>=CLAIM):
  return
 for enemy in s.mobs:
  if enemy.hp<=0 or enemy.hp==enemy.max_hp:
   continue
  var in_light:=false
  for i in POSTS.size():
   if posts[i]<CLAIM and enemy.p.distance_to(POSTS[i])<=280.0:
    in_light=true
  if in_light:
   var add:int=mini(enemy.max_hp-enemy.hp,roundi(enemy.max_hp*.075))
   enemy.hp+=add
   s.fx.append({"kind":"heal","p":enemy.p-Vector2(0,83),"life":26,"n":add})

static func update_bell(s)->void:
 var a:Dictionary=s.abbey_props
 if a.wave>0.0:
  a.wave+=WAVE_SPEED
  var radius:float=((s.hero.p-a.origin)*WAVE_SCALE).length()
  if not a.spent and absf(radius-a.wave)<=WAVE_WIDTH:
   a.spent=true
   if s.hero.z<WAVE_JUMP:
    if s.hero.invulnerable():
     s.reward_dodge()
    else:
     s.hurt_hero(31,1 if s.hero.p.x>=a.origin.x else -1,true)
     s.play("impact_heavy")
   else:
    s.reward_dodge()
  if a.wave>1280.0:
   a.wave=0.0
  return
 a.tell=false
 for enemy in s.mobs:
  if enemy.hp<=0 or enemy.move!="warden_bell" or enemy.is_broken():
   continue
  if enemy.age>=15 and enemy.age<47:
   a.origin=enemy.p
   a.tell=true
  elif enemy.age==47:
   a.wave=1.0
   a.origin=enemy.p
   a.spent=false
   if ((s.hero.p-a.origin)*WAVE_SCALE).length()<=WAVE_WIDTH:
    a.spent=true
    if s.hero.z<WAVE_JUMP and not s.hero.invulnerable():
     s.hurt_hero(31,1 if s.hero.p.x>=a.origin.x else -1,true)
  break
