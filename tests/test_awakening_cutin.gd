extends SceneTree
const Towns=preload("res://world/town_catalog.gd")
const Cutin=preload("res://world/awakening_cutin.gd")
func _initialize()->void:
 for path in [Cutin.PATH,Cutin.KNIGHT_PATH]:
  assert(ResourceLoader.exists(path))
  var art:Texture2D=load(path)
  var image:=art.get_image()
  assert(image.get_size()==Vector2i(1050,525))
  assert(image.get_pixel(0,0).a==0.0 and image.get_pixel(1049,524).a==0.0)
 assert(Cutin.HOLD_TICKS==50 and is_zero_approx(Cutin.timing(0).x))
 assert(Cutin.timing(3).x>0.0 and Cutin.timing(3).x<1.0)
 assert(is_equal_approx(Cutin.timing(10).x,1.0) and is_equal_approx(Cutin.timing(40).x,1.0))
 assert(Cutin.timing(44).x>0.0 and Cutin.timing(44).x<1.0)
 assert(is_zero_approx(Cutin.timing(50).x) and is_zero_approx(Cutin.timing(51).x))
 var paths:Dictionary={}
 for region in Towns.NAMES.size():
  for role in 3:
   var path:=Towns.body_path(region,role)
   assert(not paths.has(path) and ResourceLoader.exists(path))
   paths[path]=true
   var tex:Texture2D=load(path)
   var img:=tex.get_image()
   assert(img!=null and img.get_height()>300)
   for xy in [Vector2i.ZERO,Vector2i(img.get_width()-1,0),Vector2i(0,img.get_height()-1),img.get_size()-Vector2i.ONE]:
    assert(img.get_pixelv(xy).a==0.0,"No opaque square corner in the town illustration")
 assert(paths.size()==21)
 print("AWAKENING_CUTIN: asset, short entrance/exit, independent timing PASS")
 quit()
