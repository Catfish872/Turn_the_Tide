extends RefCounted
## UI only: runtime continues to own quantities, level checks, cooldowns and saves.
const ORB = preload("res://assets/hud/orb.svg")
const SLOT = preload("res://assets/hud/slot.svg")
const IVORY = Color("#f5e6c8")
const INACTIVE = Color("#a79b8e")
const SLOT_SIZE = Vector2(66, 66)
const SLOT_STEP = 78.0
const HP_CENTER = Vector2(272, 612)
const MP_CENTER = Vector2(780, 612)
const QUICK_CENTER = (HP_CENTER + MP_CENTER) / 2.0 + Vector2(0, 3)
const QUICK_KEYS = [KEY_1, KEY_2, KEY_3, KEY_4]

static func caption(canvas: CanvasItem, font: Font, point: Vector2, width: float, label: String, size: int, ink: Color = IVORY) -> void:
 canvas.draw_string_outline(font, point, label, HORIZONTAL_ALIGNMENT_CENTER, width, size, 4, Color("#150d14"))
 canvas.draw_string(font, point, label, HORIZONTAL_ALIGNMENT_CENTER, width, size, ink)

static func _cut(r: Rect2, inset: float) -> PackedVector2Array:
 var c := minf(inset, minf(r.size.x,r.size.y) * 0.48)
 var p := r.position
 var e := r.end
 return PackedVector2Array([p+Vector2(c,0),Vector2(e.x-c,p.y),Vector2(e.x,p.y+c),Vector2(e.x,e.y-c),e-Vector2(c,0),Vector2(p.x+c,e.y),Vector2(p.x,e.y-c),Vector2(p.x,p.y+c)])

## One skin for canvas-drawn action buttons; pass actual input state, not a visual state inferred from the text.
static func button(canvas: CanvasItem, font: Font, r: Rect2, label: String, enabled := true, active := false, pressed := false, focused := false, size := 19) -> void:
 var shape := _cut(r, 7.0)
 var metal := Color("#ccb080") if enabled and (active or focused) else Color("#836d54")
 var upper := Color("#524137") if active else Color("#323039")
 var lower := Color("#272025") if active else Color("#1a1924")
 if pressed and enabled:
  upper = Color("#2b2426")
  lower = Color("#211a21")
 if not enabled:
  metal = Color("#5d5148")
  upper = Color("#28262b")
  lower = Color("#1a1920")
 canvas.draw_colored_polygon(_cut(Rect2(r.position+Vector2(0,3),r.size),7),Color("#100b11dd"))
 var mid := r.get_center().y
 canvas.draw_polygon(shape, PackedColorArray([upper,upper,upper,lower,lower,lower,lower,upper]))
 shape.append(shape[0])
 canvas.draw_polyline(shape,metal,1.35,true)
 var inner := _cut(r.grow(-3),5)
 inner.append(inner[0])
 canvas.draw_polyline(inner,Color(metal,0.30),0.8,true)
 if r.size.x >= 90:
  for x in [r.position.x+12.0,r.end.x-12.0]:
   canvas.draw_line(Vector2(x-2,mid),Vector2(x+2,mid),metal,1.1,true)
   canvas.draw_line(Vector2(x,mid-2),Vector2(x,mid+2),metal,1.1,true)
 var y := mid + (font.get_ascent(size)-font.get_descent(size))*0.5 + (1 if pressed and enabled else 0)
 caption(canvas,font,Vector2(r.position.x,y),r.size.x,label,size,IVORY if enabled else INACTIVE)

static func visible_source(texture: Texture2D) -> Rect2:
 var img := texture.get_image()
 return Rect2(img.get_used_rect()) if img != null else Rect2()

## Center the character's body at an authored axis when a weapon makes the silhouette asymmetric.
## The entire opaque footprint still has to fit the viewport; no squeezing or clipping.
static func fit_figure(box: Rect2, source: Rect2, body_x: float = -1.0) -> Rect2:
 if not source.has_area() or not box.has_area():
  return Rect2()
 var axis := source.get_center().x if body_x < 0 else clampf(body_x,source.position.x,source.end.x)
 var reach := maxf(axis-source.position.x,source.end.x-axis)
 var scale_factor := minf(box.size.x/(2.0*reach), box.size.y/source.size.y)
 var drawn := source.size*scale_factor
 return Rect2(Vector2(box.get_center().x-(axis-source.position.x)*scale_factor,box.get_center().y-drawn.y/2.0),drawn)

static func orb(canvas: CanvasItem, font: Font, center: Vector2, now: float, cap: float, water: bool, delayed: float = -1.0) -> void:
 var fraction := clampf(now/maxf(1,cap),0.0,1.0)
 var trail := clampf(delayed/maxf(1,cap),fraction,1.0)
 var tint := Color("#76d6fd") if water else Color("#fa727c")
 var deep := Color("#104992") if water else Color("#87162c")
 var empty := Color("#182539") if water else Color("#372129")
 var r := 46.0
 canvas.draw_circle(center+Vector2(0,2),r+5,Color("#100d15"),true,-1,true)
 canvas.draw_circle(center,r,empty,true,-1,true)
 for row in range(-45,46):
  var y := float(row)
  var edge := sqrt(maxf(0,r*r-y*y))
  var height := (r-y)/(r*2.0)
  if height > trail:
   continue
  var ink := tint.lerp(deep,clampf((y+r)/(r*2.0),0,1)) if height <= fraction else Color("#976c69")
  if absf(height-fraction) < 0.023 and height <= fraction:
   ink = ink.lerp(tint,0.65)
  canvas.draw_line(center+Vector2(-edge,y),center+Vector2(edge,y),ink,1.2)
 canvas.draw_texture_rect(ORB,Rect2(center-Vector2(64,64),Vector2(128,128)),false)
 caption(canvas,font,center+Vector2(-44,0),88,str(roundi(now)),24)
 caption(canvas,font,center+Vector2(-44,20),88,"/ %d"%roundi(cap),14,tint.lightened(0.3))

## Stable 4-position bank. Unbound slots return the index for managing equipment,
## but the gameplay caller must use its existing validation before consuming anything.
static func quick_rect(index: int) -> Rect2:
 var center := QUICK_CENTER + Vector2((index-1.5)*SLOT_STEP,0)
 return Rect2(center-SLOT_SIZE*0.5,SLOT_SIZE)

static func quick_at(point: Vector2) -> int:
 for i in QUICK_KEYS.size():
  if quick_rect(i).has_point(point):
   return i
 return -1

static func quick_slot(canvas: CanvasItem, font: Font, index: int, icon: Texture2D, count: int, cooldown: float, available: bool) -> void:
 var r := quick_rect(index)
 var c := r.get_center()
 canvas.draw_texture_rect(SLOT,r,false,Color.WHITE if available else Color("#b6aeb5"))
 if icon != null:
  canvas.draw_texture_rect(icon,r.grow(-11),false,Color.WHITE if available and count>0 else Color("#827f8b"))
 else:
  canvas.draw_line(c-Vector2(5,0),c+Vector2(5,0),INACTIVE,1.2,true)
  canvas.draw_line(c-Vector2(0,5),c+Vector2(0,5),INACTIVE,1.2,true)
 if cooldown>0 and icon!=null:
  var cover:=r.grow(-8)
  canvas.draw_colored_polygon(_cut(cover,7),Color("#11101bb4"))
  caption(canvas,font,c+Vector2(-25,7),50,"%.1f"%cooldown,19)
 if icon != null:
  caption(canvas,font,r.position+Vector2(25,54),29,str(count),15)
 caption(canvas,font,r.position+Vector2(5,17),14,str(index+1),13,INACTIVE)
