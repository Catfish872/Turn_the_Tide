extends RefCounted
## Shared trim, trays and sockets for town storage and field inventory.
const HUD=preload("res://world/battle_hud.gd")
const SLOT_IDLE:=Color("#384153")

static func window(s,r:Rect2)->void:
 s.draw_rect(Rect2(0,0,1280,720),Color("#080d17bc"))
 HUD.bevel(s,r,15,Color("#141c29"),Color("#ac875d"),1.45)
 HUD.bevel(s,r.grow(-6),11,Color.TRANSPARENT,Color("#5d4a3e"),1)

static func tray(s,r:Rect2)->void:
 HUD.bevel(s,r,10,Color("#1b2432"),Color("#6c5946"))

static func socket(s,r:Rect2,hue:Color=SLOT_IDLE,selected:=false)->void:
 var base:=Color("#152131").lerp(hue,.20 if selected else .07)
 HUD.bevel(s,r,5,base,HUD.GOLD if selected else hue.darkened(.33),2.0 if selected else 1.0)

static func header_rule(s,from:Vector2,to:Vector2)->void:
 s.draw_line(from,to,Color("#5d4a3e"),1.0,true)
