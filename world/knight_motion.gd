extends RefCounted

const Armor=preload("res://world/armor_outline.gd")
# Each listed index is a complete painted pose, keyed to the combat impact;
# the number of unique paintings is recorded alongside the atlas dimensions.
const CLIPS:={
 "knight_one":["sweep",3],"knight_two":["sweep_alt",3],"knight_three":["drop",3],
 "knight_air":["aircut",3],"knight_guard":["guard",2],"knight_counter":["counter",3],
 "knight_rise":["rise",4],"knight_sweep":["sweep",3],"knight_drop":["drop",3],
 "knight_drive":["drive",3],"knight_fold":["sweep_alt",3],"knight_pursuit":["aircut",3],
 "knight_break":["drop",3],"knight_ult":["ult",3],"hurt":["hurt",1]
}
# Ordered whole-body poses. Each section has its own preparation and contact,
# rather than replaying the same clip or returning to idle between strikes.
const CHOREOGRAPHY:={
 "knight_fold":[
  [0,"sweep",0],[4,"sweep_alt",1],[8,"sweep",1],[12,"sweep_alt",2],[16,"sweep",2],[19,"sweep",3],[24,"sweep",4],[29,"sweep",5],[33,"sweep",6],
  [36,"sweep_alt",3],[41,"sweep_alt",4],[45,"rise",1],[49,"rise",3],[53,"rise",4],[57,"rise",5],[62,"drop",1],[67,"drop",2],[73,"drop",3],
  [79,"drop",4],[86,"drop",5],[92,"drop",6]],
 "knight_break":[
  [0,"drive",0],[4,"drive",1],[9,"drive",2],[14,"rise",2],[18,"drive",3],[23,"drive",4],[28,"rise",1],[32,"rise",2],[35,"rise",3],[38,"rise",4],
  [42,"rise",5],[47,"drop",1],[52,"drop",2],[58,"ult",5],[62,"ult",6],[69,"ult",7],[76,"drop",5],[83,"drop",6]],
 "knight_ult":[
  [0,"ult",0],[4,"ult",1],[10,"sweep_alt",1],[15,"sweep_alt",2],[20,"ult",2],[24,"ult",3],[30,"ult",4],[35,"drive",2],[40,"drive",3],
  [45,"drive",4],[50,"sweep_alt",2],[53,"sweep",2],[56,"sweep_alt",3],[62,"sweep_alt",4],[67,"rise",2],[70,"rise",3],[73,"rise",4],[78,"rise",5],
  [84,"drop",1],[89,"drop",2],[94,"ult",5],[98,"ult",6],[107,"ult",7],[116,"drop",5],[124,"ult",8]],
}

const BOUNDS_PATH:="res://data/knight_motion_bounds.json"
const KnightCombat=preload("res://world/knight_combat.gd")
const ROOT_HEIGHT:=195.0
static var bounds:Dictionary={}
static var atlases:Dictionary={}
static var used:Array[String]=[]

static func clip_spec(name:String)->Array:
 if bounds.is_empty():
  var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(BOUNDS_PATH))
  if data is Dictionary:bounds=data
 return bounds.get(name,[0,0,0,0,0,0])

static func rect_for(name:String)->Rect2:
 var r:=clip_spec(name)
 return Rect2(r[0],r[1],r[2],r[3])

static func frame(name:String,index:int)->AtlasTexture:
 var spec:=clip_spec(name)
 if int(spec[4])<=0:return null
 used.erase(name)
 used.append(name)
 if used.size()>6:atlases.erase(used.pop_front())
 if not atlases.has(name):
  var sheet:=load("res://assets/knight/"+name+".webp") as Texture2D
  if sheet==null:return null
  var list:Array[AtlasTexture]=[]
  var cell:=rect_for(name).size
  var columns:=int(spec[5])
  for i in int(spec[4]):
   var atlas:=AtlasTexture.new()
   atlas.atlas=sheet
   atlas.region=Rect2(Vector2(i%columns,floori(i/float(columns)))*cell,cell)
   atlas.filter_clip=true
   list.append(atlas)
  atlases[name]=list
 return atlases[name][clampi(index,0,int(spec[4])-1)]

static func timed(age:float,impact:float,active:float,total:float,contact_pose:int,count:int)->int:
 if age<impact:return mini(contact_pose-1,floori(contact_pose*age/maxf(1.0,impact)))
 if age<impact+active:return contact_pose
 var tail:=count-contact_pose-1
 return mini(count-1,contact_pose+1+floori(tail*(age-impact-active)/maxf(1.0,total-impact-active)))

static func cursor(f,alpha:float,_tick:int)->Array:
 if CLIPS.has(f.move):
  var clip:Array=CLIPS[f.move]
  var name:String=clip[0]
  var count:=int(clip_spec(name)[4])
  var age:float=f.visual_age(alpha)
  if f.move=="knight_guard":
   return [name,0 if age<2 else (1 if age<5 else (2 if age<KnightCombat.GUARD_ACTIVE else (4 if age<KnightCombat.GUARD_ACTIVE+2 else 5)))]
  if f.move=="hurt":
   return [name,timed(age,2,4,float(f.total()),1,count)]
  if CHOREOGRAPHY.has(f.move):
   var frames:Array=CHOREOGRAPHY[f.move]
   for i in range(frames.size()-1,-1,-1):
    if age>=float(frames[i][0]):return [frames[i][1],frames[i][2]]
   return [frames[0][1],frames[0][2]]
  var row:Array=f.attack_row()
  return [name,timed(age,float(row[0]),minf(float(row[1]),5.0),float(row[2]),int(clip[1]),count)]
 if f.z>1.0:
  return ["jump",0 if f.vz>135.0 else (1 if f.vz>-115.0 else 2)]
 if f.knight_stop_ticks>0:
  if f.knight_stop_ticks>7:
   return ["run",posmod(f.knight_stop_phase,int(clip_spec("run")[4]))]
  return ["run_exit",0 if f.knight_stop_ticks>6 else (1 if f.knight_stop_ticks>4 else (2 if f.knight_stop_ticks>2 else 3))]
 if f.visual_walk(alpha)>.022:
  var stride:float=f.visual_run_distance(alpha)
  if stride<KnightCombat.RUN_LEAD:return ["run_entry",0 if stride<5.0 else (1 if stride<14.0 else 2)]
  return ["run",KnightCombat.run_pose(stride)]
 return ["idle",0]

static func draw(s,f,light:Color)->bool:
 var alpha:float=s.render_fraction
 var spec:=cursor(f,alpha,s.tick)
 var name:String=spec[0]
 var index:=floori(spec[1])
 var tex:=frame(name,index)
 if tex==null:return false
 var feet:Vector2=f.visual_p(alpha)-Vector2(0,f.visual_z(alpha))
 # The two atlases have different native sizes. At y=510 the knight's
 # painted body matches the lancer's scale without stretching individual cels.
 var scale:float=1.0+(f.p.y-510)*.00094
 # The painter issues its own camera transform; use the same offset when
 # drawing actors in the fight, then restore it for the remaining actors.
 var offset:Vector2=s.knight_camera_offset
 s.draw_set_transform(feet+offset,0.0,Vector2(scale*f.face,scale))
 Armor.draw_actor(s,f,tex,rect_for(name),light)
 s.draw_set_transform(offset)
 return true

static var art:Dictionary={}
static func painted(category:String,key:String)->Texture2D:
 var id:=category+"_"+key
 if not art.has(id):
  var path:="res://assets/knight/paint_"+id+".webp"
  art[id]=load(path) if ResourceLoader.exists(path) else null
 return art[id]

static func icon(key:String)->Texture2D:
 return painted("icon",key)

static func passive_hud(s)->void:
 var p:=Vector2(525,548)
 var n:float=1.0-float(s.hero.knight_charge)/float(s.Knight.REFILL)
 var hud=preload("res://world/battle_hud.gd")
 hud.badge(s,p,21.0,Color("#251c20"),hud.BRASS)
 var image:=icon("passive")
 if image!=null:s.draw_texture_rect(image,Rect2(p-Vector2(14,14),Vector2(28,28)),false,Color(1,1,1,1 if s.hero.knight_ready else .44))
 if n>.001:s.draw_arc(p,20,-PI/2,-PI/2+TAU*n,32,Color("#ffb86c"),2.5,true)

static func strike(s,f)->void:
 if not f.live():
  if KnightCombat.finisher(f.move,f.age):
   var last:Array=f.attack_row()
   var after:int=f.age-int(last[0])-int(last[1])
   if after>=0 and after<16:finisher_wake(s,f,last,after)
  return
 var row:Array=f.attack_row()
 var elapsed:float=(f.age-int(row[0]))/maxf(1.0,float(row[1]))
 var high:=false
 var key: String={
  "knight_one":"sweep","knight_two":"sweep","knight_three":"drop","knight_air":"sweep",
  "knight_counter":"sweep","knight_rise":"rise","knight_sweep":"sweep",
  "knight_drop":"drop","knight_drive":"drive","knight_fold":"sweep",
  "knight_pursuit":"rise","knight_break":"break"
 }.get(f.move,"sweep")
 if KnightCombat.CHAIN_FX.has(f.move):
  key=KnightCombat.CHAIN_FX[f.move][KnightCombat.pulse(f.move,f.age)]
  high=f.move=="knight_ult"
 var width:=float(row[3])
 var back:float=width*.20 if f.move in ["knight_sweep","knight_fold","knight_ult"] else 0.0
 var foot:Vector2=f.visual_p(s.render_fraction)-Vector2(0,f.visual_z(s.render_fraction))
 var region:=Rect2(-back,-132.0,width+back,111.0)
 if f.move=="knight_counter":
  region=Rect2(0.0,-160.0,width,173.0)
 elif f.move=="knight_sweep":
  region=Rect2(-back,-154.0,width+back,149.0)
 elif key=="rise":
  region=Rect2(-back,-195.0,width+back,165.0)
 elif key=="drop" or key=="ult_burst":
  region=Rect2(-back,-204.0,width+back,211.0)
 elif key=="break" or key=="drive":
  region=Rect2(-back,-63.0,width+back,78.0)
 elif high:
  region=Rect2(-back,-163.0,width+back,153.0)
 var effect:=painted("fx",key)
 if effect==null:return
 var fade:=maxf(.10,1.0-elapsed*.88)
 var offset:Vector2=s.knight_camera_offset
 s.draw_set_transform(foot+offset,0,Vector2(f.face,1.0))
 s.draw_texture_rect(effect,region,false,Color(1,1,1,fade))
 s.draw_set_transform(offset)

static func finisher_wake(s,f,row:Array,after:int)->void:
 var image:=painted("fx","falloff")
 if image==null:return
 var t:=float(after)/16.0
 var half_width:float=float(row[3])*.36*lerpf(.68,1.13,sqrt(t))
 var depth:float=float(row[4])*.42*lerpf(.88,1.20,t)
 var center:Vector2=f.visual_p(s.render_fraction)+s.knight_camera_offset+Vector2(f.face*float(row[3])*.55,-7)
 s.draw_set_transform(center)
 s.draw_texture_rect(image,Rect2(-half_width,-depth,half_width*2.0,depth*2.0),false,Color(1.0,.87,.63,.66*(1.0-t)*(1.0-t)))
 s.draw_set_transform(s.knight_camera_offset)

static func pull_fx(s,fx:Dictionary)->void:
 var elapsed:=1.0-float(fx.life)/25.0
 var facing:=Vector2(float(fx.rx),float(fx.ry))
 var center:Vector2=fx.p
 var image:=painted("fx","gather_in" if elapsed<.51 else "gather_end")
 if image==null:return
 var size:=2.0*facing*lerpf(1.0,.32,elapsed)
 s.draw_texture_rect(image,Rect2(center-size*.5,size),false,Color(1,1,1,(1.0-elapsed)*.81))

static func parry_fx(s,fx:Dictionary)->void:
 var image:=painted("fx","guard")
 if image==null:return
 var p:Vector2=fx.p
 var t:=1.0-float(fx.life)/18.0
 var size:=Vector2(150,132)*(1.0+t*.29)
 s.draw_texture_rect(image,Rect2(p-size*.5,size),false,Color(1,1,1,1.0-t))

static func cutin(s)->void:
 var t:=float(s.banner)/50.0
 var a:=smoothstep(0.0,.18,t)*(1.0-smoothstep(.91,1.0,t))
 var slide:=(1.0-a)*75.0
 var box:=Rect2(694+slide,102,522,162)
 var art:Texture2D=preload("res://assets/knight/portrait.webp")
 s.draw_rect(box,Color("#1a101a",a*.88))
 s.draw_texture_rect_region(art,Rect2(box.position,Vector2(220,162)),Rect2(150,14,540,398),Color(1,1,1,a))
 s.draw_line(box.position+Vector2(0,160),box.end,Color("#d1a36e",a),2.5,true)
 var hud=preload("res://world/battle_hud.gd")
 hud.write(s,box.position+Vector2(207,96),"黑炉落日",37,Color("#fff0d2",a),302,HORIZONTAL_ALIGNMENT_CENTER,4)
