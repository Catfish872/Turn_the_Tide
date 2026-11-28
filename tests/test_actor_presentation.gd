extends SceneTree
const Armor=preload("res://world/armor_outline.gd")
const Fighter=preload("res://world/fighter.gd")
const Gear=preload("res://world/gear_art.gd")
const Painter=preload("res://world/painter.gd")
const Loot=preload("res://world/loot_panel.gd")
const Menu=preload("res://world/harbor_menu.gd")

class CanvasProbe:
 func using_knight()->bool:return false
 var render_fraction:=1.0
 var tick:=21
 var rumble:=0.0
 var debug_boxes:=false
 var lines:Array[Color]=[]
 var textures:Array[Texture2D]=[]
 var icon_source:=Rect2i()
 func draw_set_transform(_p:Vector2,_r:=0.0,_scale:=Vector2.ONE)->void:pass
 func draw_polyline(path:PackedVector2Array,hue:Color,_width:float,_aa:bool)->void:
  assert(path.size()>4 and path[0]==path[-1])
  lines.append(hue)
 func draw_texture_rect(texture:Texture2D,_rect:Rect2,_tile:bool,_tint:Color)->void:textures.append(texture)
 func draw_texture_rect_region(texture:Texture2D,_rect:Rect2,source:Rect2,_tint:Color,_transpose:bool,_clip:bool)->void:
  textures.append(texture)
  icon_source=Rect2i(source)

var failures:=0
var checks:=0
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL: ",label)

func actor(canvas:CanvasProbe,f:Fighter,active:bool,label:String)->void:
 canvas.lines.clear()
 canvas.textures.clear()
 Painter.person(canvas,f)
 check(not canvas.textures.is_empty(),label+" displays a body")
 check(canvas.lines.any(func(tint):return tint.is_equal_approx(Color(Armor.RIM,.96)))==active,label+" draws gold in the right state")
 if active:
  var frame:Texture2D=canvas.textures.back()
  var shape:=Armor.paths(frame)
  check(not shape.is_empty() and shape.size()*2==canvas.lines.size(),label+" uses the exact rendered frame alpha")

func _initialize()->void:call_deferred("run")

func run()->void:
 var canvas:=CanvasProbe.new()
 Painter.loaded()
 var f:=Fighter.new(1,"guard",Vector2(684,510),100)
 f.start("guard")
 f.age=28
 actor(canvas,f,false,"enemy before its armor window")
 f.age=31
 actor(canvas,f,true,"enemy during armor")
 f.age=48
 actor(canvas,f,true,"guard armor covers the last live attack frame")
 f.age=49
 actor(canvas,f,false,"enemy after armor")
 for spec in [["gargoyle_stoop","raider",10,22,38],["crusher_slam","crusher",0,29,51],["raider_counter","raider",0,18,30],["guard_counter","guard",0,19,37],["sentry_fire","sentry",11,35,40]]:
  var enemy:=Fighter.new(7,spec[1],Vector2(678,510),100)
  enemy.adventure_art=spec[2]
  enemy.start(spec[0])
  for step in [[spec[3]-1,false],[spec[3],true],[spec[4]-1,true],[spec[4],false]]:
   enemy.age=step[0]
   actor(canvas,enemy,step[1],"%s at tick %d"%[enemy.move,enemy.age])
 var raider:=Fighter.new(8,"raider",Vector2(678,510),100)
 raider.start("enemy")
 raider.age=34
 actor(canvas,raider,false,"ordinary raider strike stays interruptible")
 for code in [0,8,9,10,11,12,13]:
  var boss:=Fighter.new(code,"warden",Vector2(760,550),4000)
  boss.adventure_art=code
  actor(canvas,boss,true,"warden region %d"%code)
  boss.impact_age=9
  actor(canvas,boss,true,"warden hit region %d"%code)
  boss.broken_ticks=10
  actor(canvas,boss,false,"broken boss region %d"%code)
  boss.broken_ticks=0
  boss.hp=0
  actor(canvas,boss,false,"dead boss region %d"%code)
 for spec in [["raider",8,"alpha_bite"],["raider",10,"gargoyle_stoop"],["sentry",11,"sentry_fire"],["warden",10,"warden_sky"],["warden",13,"abyss_lance"],["crusher",0,"crusher_slam"]]:
  var foe:=Fighter.new(29,spec[0],Vector2(650,530),1700)
  foe.adventure_art=spec[1]
  foe.forest_alpha=spec[1]==8
  foe.promoted_boss=true
  foe.start(spec[2])
  foe.age=Fighter.Action[spec[2]][0]
  actor(canvas,foe,true,"special/promoted sprite "+spec[2])
  foe.broken_ticks=10
  actor(canvas,foe,false,"broken special/promoted sprite "+spec[2])
 var wolf:=Fighter.new(39,"raider",Vector2(650,530),150)
 wolf.adventure_art=8
 actor(canvas,wolf,false,"ordinary thornhound at rest")
 wolf.start("wolf_lunge")
 var wolf_window:=Fighter.ARMOR_WINDOWS.wolf_lunge as Vector2i
 for step in [[wolf_window.x-1,false],[wolf_window.x,true],[20,true],[wolf_window.y-1,true],[wolf_window.y,false]]:
  wolf.age=step[0]
  actor(canvas,wolf,step[1],"ordinary thornhound pounce tick %d"%wolf.age)
 var alpha:=Fighter.new(38,"warden",Vector2(650,530),500)
 alpha.adventure_art=8
 alpha.forest_alpha=true
 alpha.start("alpha_bite")
 alpha.age=Fighter.Action.alpha_bite[0]
 actor(canvas,alpha,true,"unbroken thornhound alpha bites with armor")
 alpha.broken_ticks=10
 actor(canvas,alpha,false,"broken thornhound alpha loses the rim")
 var walker:=Fighter.new(40,"warden",Vector2(650,530),500)
 walker.walking=true
 walker.walk_weight=1.0
 actor(canvas,walker,true,"warden stride")
 Painter.crew.erase("warden")
 walker.walking=false
 actor(canvas,walker,true,"fallback sprite")
 for source in [["brass","warden","abyss_maul"],["cinder","crusher","abyss_cinder_claw"],["mirror","warden","abyss_glass_cross"],["shard","raider","abyss_shard_lunge"]]:
  var staged:=Fighter.new(55,source[1],Vector2(683,530),1700)
  staged.adventure_art=13
  staged.abyss_species=source[0]
  staged.start(source[2])
  staged.age=int(Fighter.Action[staged.move][0]*.8)
  actor(canvas,staged,staged.super_armor(),"unique body before "+staged.move)
  var wind:=canvas.textures.back() as AtlasTexture
  staged.age=Fighter.Action[staged.move][0]
  actor(canvas,staged,staged.super_armor(),"unique body on impact "+staged.move)
  var impact:=canvas.textures.back() as AtlasTexture
  check(wind!=null and impact!=null and wind.region!=impact.region and wind.atlas==impact.atlas,"wind-up and hit use different painted cels "+staged.abyss_species)
 var hero:=Fighter.new(41,"hero",Vector2(330,510),100)
 hero.start("pikeheavy")
 hero.age=19
 actor(canvas,hero,true,"player armor still visible")
 hero.echo_actor=true
 actor(canvas,hero,false,"player echo gets no armor rim")
 for key:String in Gear.KEYS:
  if key.is_empty():continue
  canvas.textures.clear()
  Loot.icon(canvas,Menu,Rect2(0,0,48,48),{"kind":"gear","key":key})
  if canvas.textures.is_empty():
   check(false,"loot renders equipment icon "+key)
   continue
  var tile:Image=canvas.textures.back().get_image().get_region(canvas.icon_source)
  var mask:=BitMap.new()
  mask.create_from_image_alpha(tile,.5)
  var covered:=mask.get_true_bit_count()
  var corners:=[Vector2i.ZERO,Vector2i(0,111),Vector2i(111,0),Vector2i(111,111)]
  var visible_corners:=corners.filter(func(at:Vector2i):return tile.get_pixelv(at).a>.001)
  check(tile.get_size()==Vector2i(112,112) and covered>260 and covered<9400 and visible_corners.size()<=1,"loot atlas cell has a transparent margin and an opaque item: "+key)
 print("ACTOR PRESENTATION ",checks," checks; ",failures," failures")
 quit(int(failures>0))
