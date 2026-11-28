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
   if f.knight_counter>0 and age<19:return [name,3]
   return [name,0 if age<2 else (1 if age<5 else (2 if age<19 else (4 if age<23 else 5)))]
  if f.move=="hurt":
   return [name,timed(age,2,4,float(f.total()),1,count)]
  if f.move=="knight_ult":
   if age<25.0:return [name,mini(2,floori(age*3.0/25.0))]
   if age<34.0:return [name,3]
   if age<52.0:return [name,4 if age<43.0 else 5]
   if age<62.0:return [name,6]
   return [name,7 if age<71.0 else 8]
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
 var scale:float=.83+(f.p.y-510)*.00094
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
 if not f.live():return
 var row:Array=f.attack_row()
 var elapsed:float=(f.age-int(row[0]))/maxf(1.0,float(row[1]))
 var high:=false
 var key: String={
  "knight_one":"sweep","knight_two":"sweep","knight_three":"drop","knight_air":"sweep",
  "knight_counter":"sweep","knight_rise":"rise","knight_sweep":"sweep",
  "knight_drop":"drop","knight_drive":"drive","knight_fold":"sweep",
  "knight_pursuit":"rise","knight_break":"break"
 }.get(f.move,"sweep")
 if f.move=="knight_ult":
  key="ult_wave" if int(row[0])==25 else "ult_burst"
  high=true
 var width:=float(row[3])
 var back:float=width*.20 if f.move in ["knight_sweep","knight_fold","knight_ult"] else 0.0
 var foot:Vector2=f.visual_p(s.render_fraction)-Vector2(0,f.visual_z(s.render_fraction))
 var region:=Rect2(-back,-132.0,width+back,111.0)
 if f.move=="knight_counter":
  region=Rect2(0.0,-133.0,width,140.0)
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
