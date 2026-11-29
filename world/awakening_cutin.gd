extends RefCounted
## Presentation only. Never changes the combat clock, inputs, or hit frames.
const PATH:="res://assets/crew/reckoning_cutin.webp"
const KNIGHT_PATH:="res://assets/knight/awakening_cutin.webp"
const HOLD_TICKS:=50
static var illustrations:Dictionary={}

static func timing(age:float)->Vector2:
 # Keep the original knight fade envelope for both ult portraits.
 var remaining:=1.0-clampf(age/float(HOLD_TICKS),0.0,1.0)
 var fade:=smoothstep(0.0,.18,remaining)*(1.0-smoothstep(.91,1.0,remaining))
 return Vector2(fade,-75.0*(1.0-fade))

static func paint(s)->void:
 var age:=float(HOLD_TICKS-s.banner)
 var motion:=timing(age)
 var a:=motion.x
 if a<=0.0:return
 var knight:bool=s.using_knight()
 var onyx:=Color("#2b1621") if knight else Color("#10262c")
 var tide:=Color("#f1a365") if knight else Color("#9ae6d2")
 var gold:=Color("#f7cf8e")
 var slide:=motion.y
 var stripe:=PackedVector2Array([Vector2(slide-45,97),Vector2(slide+648,84),Vector2(slide+586,307),Vector2(slide-66,344)])
 s.draw_polygon(stripe,PackedColorArray([Color(onyx,a*.75),Color(onyx,0.0),Color(onyx,a*.24),Color(onyx,a*.90)]))
 s.draw_line(Vector2(slide-12,341),Vector2(slide+610,284),Color(tide,a*.47),2.0,true)
 s.draw_line(Vector2(slide+10,331),Vector2(slide+530,287),Color(gold,a*.47),1.0,true)
 var path:=KNIGHT_PATH if knight else PATH
 if not illustrations.has(path) and ResourceLoader.exists(path):
  illustrations[path]=load(path)
 var illustration:Texture2D=illustrations.get(path)
 if illustration!=null:
  var target_h:=248.0
  var w:=target_h*illustration.get_width()/float(illustration.get_height())
  s.draw_texture_rect(illustration,Rect2(slide+5,87,w,target_h),false,Color(1,1,1,a))
 var title:="黑炉落日" if knight else "天衡枪域"
 var titlep:=Vector2(slide+(402.0 if knight else 267.0),234)
 s.draw_string_outline(s.FontR,titlep,title,HORIZONTAL_ALIGNMENT_LEFT,-1,38,7,Color("#10161f",a*.95))
 s.draw_string(s.FontR,titlep,title,HORIZONTAL_ALIGNMENT_LEFT,-1,38,Color(gold,a))
 s.draw_line(titlep+Vector2(-2,13),titlep+Vector2(168,13),Color(tide,a*.75),1.2,true)
