extends RefCounted
## Equipment icons from original object sheets, packed in named order.
const PATH:="res://assets/equipment/gear_rework.webp"
const SIZE:=112
const KEYS:=[
 "dock_spear","watch_spear","leather_coat","watch_coat",
 "dock_boots","brass_ring","heron_spear","warden_clasp",
 "trapper_band","iron_spear","iron_coat","forge_boots",
 "","monk_chain","front_legs","oath_shoulder",
 "ranger_spear","trail_coat","frost_spear","frost_coat",
 "vow_spear","vow_coat","front_spear","front_coat",
 "veteran_spear","veteran_coat","rift_belt","rift_ring",
 "bulwark_coat","bulwark_ring","bulwark_belt","crosswind_spear",
 "rift_cuirass","moon_spear"]
static var atlas:Texture2D

static func draw(s,key:String,r:Rect2)->bool:
 var index:=KEYS.find(key)
 if index<0 or not ResourceLoader.exists(PATH):return false
 if atlas==null:atlas=load(PATH)
 if atlas==null:return false
 var src:=Rect2((index%8)*SIZE,(index/8)*SIZE,SIZE,SIZE)
 s.draw_texture_rect_region(atlas,r,src,Color.WHITE,false,true)
 return true
