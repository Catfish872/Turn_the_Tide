extends RefCounted
## Shared armor indicator based on the alpha of the sprite actually drawn.
## Tinting copies of a dark sprite cannot make a bright gold silhouette.
const RIM:=Color("#ffe29d")
const BORDER:=Color("#64380c")
static var contours:Dictionary={}
static var last_sheet:Texture2D
static var last_image:Image

static func paths(texture:Texture2D)->Array:
 var atlas:=texture as AtlasTexture
 var source:Texture2D=atlas.atlas if atlas!=null else texture
 var area:=Rect2i(atlas.region) if atlas!=null else Rect2i(Vector2i.ZERO,Vector2i(texture.get_size()))
 var source_key:=source.resource_path
 if source_key.is_empty():source_key=str(source.get_instance_id())
 var key:=source_key+":"+str(area)
 if contours.has(key):return contours[key]
 if source!=last_sheet:
  last_sheet=source
  last_image=source.get_image()
  if last_image!=null and last_image.is_compressed():last_image.decompress()
 if last_image==null or last_image.is_empty():return []
 var pixels:=last_image if atlas==null else last_image.get_region(area)
 var mask:=BitMap.new()
 mask.create_from_image_alpha(pixels,.43)
 var result:Array[PackedVector2Array]=[]
 for polygon in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO,pixels.get_size()),1.35):
  if polygon.size()<4 or absf(polygon_area(polygon))<24.0:continue
  for j in polygon.size():
   polygon[j]/=Vector2(pixels.get_size())
  polygon.append(polygon[0])
  result.append(polygon)
 contours[key]=result
 return result

static func polygon_area(polygon:PackedVector2Array)->float:
 var sum:=0.0
 for i in polygon.size():
  sum+=polygon[i].cross(polygon[(i+1)%polygon.size()])
 return sum*.5

static func visible(fighter)->bool:
 return fighter.hp>0 and not fighter.echo_actor and fighter.super_armor()

static func draw_outline(canvas,texture:Texture2D,destination:Rect2,opacity:float)->void:
 for curve in paths(texture):
  var points:=PackedVector2Array()
  points.resize(curve.size())
  for j in curve.size():
   points[j]=destination.position+curve[j]*destination.size
  canvas.draw_polyline(points,Color(BORDER,.93*opacity),7.0,true)
  canvas.draw_polyline(points,Color(RIM,.96*opacity),4.5,true)

static func draw_actor(canvas,fighter,texture:Texture2D,destination:Rect2,light:Color)->void:
 if visible(fighter) and light.a>0.0:
  draw_outline(canvas,texture,destination,light.a)
 canvas.draw_texture_rect(texture,destination,false,light)
