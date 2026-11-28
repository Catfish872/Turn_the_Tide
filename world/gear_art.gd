extends RefCounted
## Equipment icons from original object sheets, packed in named order.
const PATH:="res://assets/equipment/gear_rework.webp"
const SIZE:=112
const BASE_KEYS:=[
 "dock_spear","watch_spear","leather_coat","watch_coat",
 "dock_boots","brass_ring","heron_spear","warden_clasp",
 "trapper_band","iron_spear","iron_coat","forge_boots",
 "","monk_chain","front_legs","oath_shoulder",
 "ranger_spear","trail_coat","frost_spear","frost_coat",
 "vow_spear","vow_coat","front_spear","front_coat",
 "veteran_spear","veteran_coat","rift_belt","rift_ring",
 "bulwark_coat","bulwark_ring","bulwark_belt","crosswind_spear",
 "rift_cuirass","moon_spear"]
const EXPANSION_PATH:="res://assets/equipment/regional_gear.webp"
const EXPANSION_KEYS:=[
 "dock_tunic","trail_ring","rail_belt","beacon_bracelet",
 "abyss_dock_belt","abyss_forest_ring","abyss_iron_shoulder","abyss_frost_boots",
 "abyss_abbey_chain","abyss_banner_greaves"]
const KEYS:=BASE_KEYS+EXPANSION_KEYS
static var atlas:Texture2D
static var expansion:Texture2D

static func draw(s,key:String,r:Rect2,tint:Color=Color.WHITE)->bool:
 var extra:=EXPANSION_KEYS.find(key)
 if extra>=0:
  if expansion==null and ResourceLoader.exists(EXPANSION_PATH):expansion=load(EXPANSION_PATH)
  if expansion==null:return false
  s.draw_texture_rect_region(expansion,r,Rect2((extra%4)*SIZE,(extra/4)*SIZE,SIZE,SIZE),tint,false,true)
  return true
 var index:=BASE_KEYS.find(key)
 if index<0 or not ResourceLoader.exists(PATH):return false
 if atlas==null:atlas=load(PATH)
 if atlas==null:return false
 var src:=Rect2((index%8)*SIZE,(index/8)*SIZE,SIZE,SIZE)
 s.draw_texture_rect_region(atlas,r,src,tint,false,true)
 return true
