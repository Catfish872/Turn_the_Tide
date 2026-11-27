extends RefCounted
const Fighter=preload("res://world/fighter.gd")
const INK=Color("#101e28")
const CREAM=Color("#e8e6d2")
const MINT=Color("#a9edda")
const FADED=Color("#a1b8b2")
const GOLD=Color("#f3bb7f")
const RED=Color("#f37760")
const TEAL=Color("#62b4a8")
const W=1280
static var sprites: Dictionary={}
static func loaded() -> void:
 if not sprites.is_empty():
  return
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
 landscape(s)
 var offset: Vector2 =Vector2(sin(s.tick*2.93),cos(s.tick*1.88))*s.rumble
 s.draw_set_transform(offset)
 for e in s.mobs:
  if e.hp>0 and e.move in ["enemy","guard","boss","sweep"] and e.age<int(Fighter.Action[e.move][0]):
   telegraph(s,e)
 var cast: Array=[s.hero]
 cast.append_array(s.mobs)
 cast.sort_custom(func(a,b):return a.p.y<b.p.y)
 for e in cast:
  if e.hp>0:
   shadow(s,e)
 for e in cast:
  if e.hp>0:
   person(s,e)
 for e in s.mobs:
  if e.hp>0:
   strike(s,e)
 strike(s,s.hero)
 particles(s)
 s.draw_set_transform(Vector2.ZERO)
 if s.phase=="fight":
  hud(s)
 else:
  overlay(s)
 if s.update_ui:
  updates_panel(s)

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
 s.draw_rect(Rect2(0,387,1280,333),Color("#223741"))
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
 var h: float=f.z
 oval(s,f.p+Vector2(0,2),big*(32+h*.10),big*(9+h*.02),Color(.002,.012,.017,maxf(.17,.52-h*.002)))
 if f.type=="hero":
  s.draw_arc(f.p,18,0,TAU,36,Color(TEAL,.45),1.4,true)
static func person(s,f)->void:
 var hero: bool=f.type=="hero"
 var kind: String="hero" if hero else ("warden" if f.type=="warden" else "raider")
 var anim: String="idle"
 var at: float=fmod(s.tick/(25.0 if hero else 37.0),1)
 if f.move in ["cut1","cut2","cut3","dashcut","enemy","guard","boss","sweep"]:
  anim="cut"
  var row: Array=Fighter.Action[f.move]
  at=pow(clampf(float(f.age)/row[2],0.0,.999),1.55) if not hero else clampf(float(f.age)/row[2],0.0,.999)
 elif f.move in ["lift","air","dive","dodge"]:
  anim=f.move
  at=clampf(float(f.age)/f.total(),0.0,.999)
 elif f.lock>0:
  anim="hurt"
 elif f.z>2 and hero:
  anim="air"
  at=.12 if f.vz>0 else .78
 elif (hero and s.input_vec.length()>.15) or (not hero and f.walking):
  anim="run"
  at=fmod(s.tick/26.0,1)
 var strip: Array=sprites[kind+"_"+anim]
 var tex: Texture2D=strip[mini(strip.size()-1,int(at*strip.size()))]
 var scale: float=(1.43 if f.type=="warden" else (1.09 if hero else .99))+(f.p.y-510)*.00094
 var p: Vector2=f.p-Vector2(0,f.z+90*scale)
 var flip: int=f.face
 var col:=CREAM if f.flash<=0 else Color("#ffe0a4")*1.32
 if f.type=="guard":
  col=Color("#bbdbed") if f.flash<=0 else col
 if hero and f.inv>0 and s.tick%6>=3:
  col.a=.67
 s.draw_set_transform(p,0,Vector2(scale*flip,scale))
 s.draw_texture_rect(tex,Rect2(-171,-171,342,342),false,col)
 s.draw_set_transform(Vector2.ZERO)
 if f.type=="guard":
  var sh: Vector2=f.p-Vector2(-12*f.face,65+f.z)
  poly(s,[sh+Vector2(-15,-21),sh+Vector2(13,-19),sh+Vector2(16,1),sh+Vector2(0,22),sh+Vector2(-13,10)],Color("#385e72"))
  s.draw_arc(sh,16,-2.65,.55,12,Color("#acd8d0"),2,true)
 if not hero and f.type!="warden":
  var y: float=f.p.y-f.z-200*scale
  s.draw_rect(Rect2(f.p.x-26,y,52,3),Color("#1a242b"))
  s.draw_rect(Rect2(f.p.x-26,y,52*float(f.hp)/f.max_hp,3),RED)
 if f.weak:
  label(s,f.p-Vector2(38,239),"破绽",17,GOLD,76,HORIZONTAL_ALIGNMENT_CENTER)
 if s.debug_boxes:
  var feet: Vector2=f.p-Vector2(0,f.z)
  s.draw_rect(Rect2(feet-Vector2(15,60),Vector2(30,60)),Color(0.6,1,.6,.42),false,1.0)
  if f.move in Fighter.Action:
   var a: Array=Fighter.Action[f.move]
   var x: float=f.p.x if f.face>0 else f.p.x-a[3]
   s.draw_rect(Rect2(x,feet.y-float(a[6]),a[3],a[6]-a[5]),Color(1,.30,.27,.7) if f.live() else Color(1,.65,.24,.42),false,2)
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
 if f.move=="sweep":
  label(s,Vector2(f.p.x-89,f.p.y-246),"跳过横扫",21,GOLD,178,HORIZONTAL_ALIGNMENT_CENTER)
static func strike(s,f)->void:
 if not f.live():
  return
 var a: Array=Fighter.Action[f.move]
 var p: Vector2=f.p-Vector2(0,f.z+62)
 var pct: float=(f.age-a[0])/float(a[1])
 var col:=MINT if f.type=="hero" else GOLD
 var range_x: float=a[3]*.93
 var points:=PackedVector2Array()
 for i in 17:
  var rad:=lerpf(-1.33,.83,i/16.0)
  if f.move=="lift":
   rad=lerpf(.51,-1.37,i/16.0)
  points.append(p+Vector2(f.face*cos(rad)*range_x,sin(rad)*(64 if f.move=="lift" else 44)))
 for i in range(16,-1,-1):
  var rad:=lerpf(-1.33,.83,i/16.0)
  if f.move=="lift":
   rad=lerpf(.51,-1.37,i/16.0)
  points.append(p+Vector2(f.face*cos(rad)*(range_x-17-sin(i*PI/16)*10),sin(rad)*(48 if f.move=="lift" else 29)))
 s.draw_colored_polygon(points,Color(col,.62*(1-pct)))
 for i in 13:
  s.draw_line(points[i],points[i+1],Color(col,.90*(1-pct)),3-i*.14,true)
static func particles(s)->void:
 for item in s.fx:
  var p: Vector2=item.p
  if item.kind=="dust":
   for i in 6:
    oval(s,p+Vector2((17-item.life)*(i-3)*1.22,-sin(i+1.0)*8),3+i%3,2,Color(.65,.75,.71,.36*item.life/17.0))
   continue
  var q: float=1-item.life/25.0
  var c: Color=RED if item.enemy else GOLD
  for i in 13:
   var ray:=Vector2.from_angle(i*2.4+.29)
   var d: float=(13+i%4*8)*q
   s.draw_line(p+ray*(d+4),p+ray*(d+(9+i%4*4)*(1-q)+8),Color(c,1-q),2 if i%3==0 else 1,true)
  if q<.40:
   s.draw_circle(p,10*(1-q),Color(c,.48*(1-q)))
  label(s,p+Vector2(12,-30-q*37),str(item.n),25,Color(c,1-q*.8))

static func hud(s)->void:
 box(s,Rect2(35,30,378,107),Color("#10212aed"),Color("#536b68"),9)
 label(s,Vector2(58,58),"开潮   /   KAI CHAO",15,MINT)
 label(s,Vector2(58,90),"巡潮人 · 砚汐",25)
 label(s,Vector2(291,86),"%d / %d"%[s.hero.hp,s.hero.max_hp],17,GOLD,98,HORIZONTAL_ALIGNMENT_RIGHT)
 s.draw_rect(Rect2(58,106,329,7),Color("#364a4a"))
 s.draw_rect(Rect2(58,106,329.0*s.hero.hp/s.hero.max_hp,7),MINT)
 if s.route!="":
  label(s,Vector2(59,159),"潮刻 · "+s.route,16,MINT)
 box(s,Rect2(936,30,309,89),Color("#10212aed"),Color("#536b68"),9)
 label(s,Vector2(958,58),"断灯码头   /   ACT 01",17,MINT)
 label(s,Vector2(958,92),["外堤","货栈","锁潮门"][s.room-1],22)
 label(s,Vector2(1147,92),"0%d / 03"%s.room,17,GOLD)
 if s.room==3:
  var boss_hp: float=s.mobs[0].hp/float(s.mobs[0].max_hp)
  label(s,Vector2(490,51),"闸卫 · 铜冠",23,CREAM,300,HORIZONTAL_ALIGNMENT_CENTER)
  s.draw_rect(Rect2(503,63,274,5),Color("#3b4448"))
  s.draw_rect(Rect2(503,63,274*boss_hp,5),RED)
 if s.combo>1:
  label(s,Vector2(990,184),"%02d"%s.combo,48,GOLD,205,HORIZONTAL_ALIGNMENT_RIGHT)
  label(s,Vector2(1000,210),"连击  /  CHAIN",14,CREAM,195,HORIZONTAL_ALIGNMENT_RIGHT)
 if s.room==1 and s.tick<840:
  box(s,Rect2(420,119,440,40),Color("#10212ad8"),Color("#526969"),4)
  label(s,Vector2(420,146),"挑斩命中后，起跳接空斩。",18,CREAM,440,HORIZONTAL_ALIGNMENT_CENTER)
 if s.room==3 and s.tick%530<180:
  label(s,Vector2(406,129),"跃过横扫，等铜冠露出破绽。",17,GOLD,468,HORIZONTAL_ALIGNMENT_CENTER)
 var stick: Vector2=Vector2(120,596) if s.stick_id==-999 else s.stick_at
 s.draw_circle(stick,60,Color("#10232eae"))
 s.draw_arc(stick,58,0,TAU,44,Color("#687f7c"),1.5,true)
 s.draw_arc(stick,46,0,TAU,40,Color("#425b5d"),1,true)
 s.draw_circle(stick+s.stick_now*40,19,Color("#73a9a3"))
 label(s,stick+Vector2(-58,86),"移动",14,FADED,116,HORIZONTAL_ALIGNMENT_CENTER)
 var names: Dictionary={"attack":"普攻","lift":"挑斩","skill":"踏浪","jump":"跳跃","dodge":"闪避"}
 var keys: Dictionary={"attack":"J","lift":"K","skill":"L","jump":"SPACE","dodge":"SHIFT"}
 var cds: Dictionary={"attack":0.0,"lift":s.hero.skill_cd/74.0,"skill":s.hero.second_cd/112.0,"jump":0.0,"dodge":s.hero.dodge_cd/51.0}
 for key in s.Pad:
  var center: Vector2=s.Pad[key]
  var r:=45.0 if key=="attack" else 33.5
  var pressed: bool=key in s.touch_pad.values()
  var tint:=MINT if key in ["attack","jump"] else GOLD
  s.draw_circle(center,r,Color("#276665") if pressed else Color("#10202be4"))
  s.draw_arc(center,r,0,TAU,42,Color(tint,.80 if cds[key]<=0 else .28),1.6,true)
  if cds[key]>0:
   s.draw_arc(center,r-.8,-PI/2,-PI/2+TAU*cds[key],36,Color(tint,.78),3,true)
  var name: String="落斩" if key=="skill" and s.hero.z>1 else names[key]
  label(s,center+Vector2(-r,5),name,21 if r>40 else 16,CREAM,r*2,HORIZONTAL_ALIGNMENT_CENTER)
  label(s,center+Vector2(-r,22),keys[key],10,FADED,r*2,HORIZONTAL_ALIGNMENT_CENTER)
 label(s,Vector2(212,687),"音效 "+("关" if s.muted else "开")+"  ·  M",14,FADED)
 label(s,Vector2(341,687),"WASD  ·  F2 判定",13,FADED)
 label(s,Vector2(514,686),"战斗样片   /   %s" % s.update.local_version.get("version_name", "0.1.1"),13,FADED)
 if s.flash>0:
  s.draw_line(Vector2(0,2),Vector2(1280,2),Color(GOLD,s.flash+0.2),5,true)

static func overlay(s)->void:
 s.draw_rect(Rect2(0,0,1280,720),Color(.015,.037,.052,.69))
 if s.phase=="reward":
  label(s,Vector2(216,229),"歇一口气，再往里走。",40)
  label(s,Vector2(219,277),"选一道潮刻，只影响本次关卡。",22,FADED)
  for i in 3:
   var r:=Rect2(216+i*289,335,264,167)
   box(s,r,Color("#172c31ed"),TEAL,9)
   label(s,r.position+Vector2(24,39),["01  返锋","02  乘风","03  裹甲"][i],23,GOLD)
   label(s,r.position+Vector2(24,90),["刀招追加 5 点伤害","延长敌人浮空时间","立刻多恢复 21 点生命"][i],17)
   label(s,r.position+Vector2(24,129),"点击卡片或按 %d"%[i+1],14,FADED)
  return
 box(s,Rect2(290,145,700,459),Color("#10222dee"),Color("#597b79"),16)
 s.draw_line(Vector2(531,201),Vector2(749,201),Color("#6b9190"),1,true)
 label(s,Vector2(290,234),"潮汐之后   /   ACTION TRIAL",16,MINT,700,HORIZONTAL_ALIGNMENT_CENTER)
 var title: String={"title":"开潮","lost":"潮还没退","won":"码头见光","gate":"锁潮门"}[s.phase]
 label(s,Vector2(290,337),title,74,CREAM,700,HORIZONTAL_ALIGNMENT_CENTER)
 var body: String={"title":"码头的灯灭了。砚汐提刀上岸。","lost":"别急着追刀。先看清对手动的是哪只手。","won":"铜冠已倒，码头的第一盏灯重新亮了。","gate":"闸卫在门后。等铜冠先挥刀。"}[s.phase]
 label(s,Vector2(290,400),body,23,FADED,700,HORIZONTAL_ALIGNMENT_CENTER)
 var sub: String={"title":"纵深走位  ·  浮空追击  ·  横屏单机","lost":"可以尝试从敌人侧面切入。","won":"用时 %d 秒   ·   潮刻 %s"%[roundi(s.time_alive),s.route],"gate":"进门前恢复 36 点生命。"}[s.phase]
 label(s,Vector2(290,441),sub,17,GOLD,700,HORIZONTAL_ALIGNMENT_CENTER)
 box(s,Rect2(467,482,346,68),Color("#2a655d"),MINT,7)
 label(s,Vector2(467,525),{"title":"进入外堤","lost":"再次上岸","won":"再打一轮","gate":"推开闸门"}[s.phase],24,CREAM,346,HORIZONTAL_ALIGNMENT_CENTER)
 label(s,Vector2(290,582),"点击按钮或按 ENTER",13,FADED,700,HORIZONTAL_ALIGNMENT_CENTER)

 if s.phase=="title":
  box(s,Rect2(1030,37,203,54),Color("#192d35ef"),Color("#587575"),6)
  label(s,Vector2(1030,71),"检查更新   /   U",17,MINT,203,HORIZONTAL_ALIGNMENT_CENTER)
  if s.best_run>0:
   label(s,Vector2(290,638),"最快通关  %d 秒"%s.best_run,17,MINT,700,HORIZONTAL_ALIGNMENT_CENTER)
static func updates_panel(s)->void:
 s.draw_rect(Rect2(0,0,1280,720),Color(.014,.028,.035,.83))
 box(s,Rect2(358,219,564,338),Color("#10222d"),Color("#72988d"),13)
 label(s,Vector2(404,283),"GitHub 更新",31,MINT)
 label(s,Vector2(404,332),"当前版本   %s"%s.update.local_version.get("version_name","0.1.1"),18,FADED)
 var msg: String=s.update_state.get("message","尚未检查更新")
 label(s,Vector2(404,383),msg,17,CREAM,478)
 var status: String=s.update_state.get("status","")
 if status in ["downloading","content_ready"]:
  s.draw_rect(Rect2(404,415,466,4),Color("#324b4d"))
  s.draw_rect(Rect2(404,415,466*float(s.update_state.get("progress",0.0)),4),MINT)
 var action: String={"available":"下载内容更新","downloading":"暂停下载","checking":"正在检查","content_ready":"重启后应用"}.get(status,"重新检查")
 if status=="available" and (s.update_state.get("requires_apk",false) or str(s.update_state.get("content_manifest","")).is_empty()):
  action="打开发布页"
 box(s,Rect2(403,465,301,53),Color("#28554f"),MINT,6)
 label(s,Vector2(403,499),action,18,CREAM,301,HORIZONTAL_ALIGNMENT_CENTER)
 box(s,Rect2(755,465,116,53),Color("#1c383d"),TEAL,6)
 label(s,Vector2(755,499),"关闭",18,CREAM,116,HORIZONTAL_ALIGNMENT_CENTER)
