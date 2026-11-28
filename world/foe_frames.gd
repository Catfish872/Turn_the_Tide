extends RefCounted
## Full-body enemy exposures. Authored hit frames read the actual simulation window.
const Armor=preload("res://world/armor_outline.gd")
const DATA:="res://data/foe_frames.json"
static var specs:Dictionary={}
static var atlas_cache:Dictionary={}
static var recent:Array[String]=[]

static func atlas(key:String,index:int)->AtlasTexture:
 if specs.is_empty():
  var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string(DATA)) if FileAccess.file_exists(DATA) else null
  if raw is Dictionary:specs=raw
 if not specs.has(key):return null
 recent.erase(key)
 recent.append(key)
 if recent.size()>9:atlas_cache.erase(recent.pop_front())
 var bounds:Array=specs[key]
 if not atlas_cache.has(key):
  var texture:=load("res://assets/foes/"+key+".webp") as Texture2D
  if texture==null:return null
  var bank:Array[AtlasTexture]=[]
  var w:=int(bounds[2])
  var h:=int(bounds[3])
  var cols:=int(bounds[5])
  for i in int(bounds[4]):
   var clip:=AtlasTexture.new()
   clip.atlas=texture
   clip.region=Rect2(i%cols*w,floori(float(i)/cols)*h,w,h)
   clip.filter_clip=true
   bank.append(clip)
  atlas_cache[key]=bank
 return atlas_cache[key][clampi(index,0,int(bounds[4])-1)]

static func pose(f,alpha:float,full:bool)->int:
 if f.move!="" and f.total()>0 and f.move!="hurt":
  var row:Array=f.attack_row()
  var age:float=f.visual_age(alpha)
  if age<float(row[0])*.25:return 4 if full else 0
  if age<float(row[0]):return 5 if full else 2
  if age<float(row[0])+maxi(6,int(row[1])):return 6 if full else 3
  if age<float(row[2])*.87:return 7 if full else 2
 if f.visual_walk(alpha)>.06 and f.move=="":
  var phase:float=f.gait(alpha,95.0 if f.abyss_species in ["shard","cinder"] else 114.0)
  return floori(phase*(4.0 if full else 2.0))
 return 4 if full else 0

static func paint(s,f,key:String,height:float,light:Color,offset:Vector2)->bool:
 var frame:=atlas(key,pose(f,s.render_fraction,not f.abyss_species.is_empty()))
 if frame==null:return false
 var row:Array=specs[key]
 var scale:=height/195.0
 var feet:Vector2=f.visual_p(s.render_fraction)-Vector2(0,f.visual_z(s.render_fraction))+offset
 s.draw_set_transform(feet,0.0,Vector2(f.face*scale,scale))
 Armor.draw_actor(s,f,frame,Rect2(row[0],row[1],row[2],row[3]),light)
 s.draw_set_transform(offset)
 return true
