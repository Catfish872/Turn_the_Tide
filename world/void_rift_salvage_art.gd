extends RefCounted
## Original art from the owner's Void Rift release, packed without the source game's UI.
const ITEMS_PATH:="res://assets/salvage/void_rift_items.webp"
const INDEX_PATH:="res://data/void_rift_art_index.json"
const CONTAINERS_PATH:="res://assets/salvage/void_rift_containers.webp"
const ITEMS:=[
 "seal","relic","compass","mandate","truce","astrolabe",
 "copper_token","tinned_cup","dock_rope","canvas_roll","trade_compass","oracle_slate",
 "porcelain_vase","ivory_idol","jade_pendant","silver_moon","ruby_necklace","sunken_diadem",
]
const CONTAINERS:=["wooden","iron","treasury","vault"]
# Buckets per region, in order: ordinary, sealed, boss reward, Abyss reward.
# Keep a container's silhouette stable when it is searched or reopened.
const REGION_CONTAINERS:=[
 [["wooden","old_urn","windpass_mailbox","thunder_city_supply"],["iron","ruins_royal_coffer","lantern_chain_coffer","windpass_chart_case"],["treasury","thunder_city_treasury"],["vault","sanctum_astral_casket"]],
 [["herb_basket","forest_root_hollow","forest_spore_pod","windpass_herb_basket"],["wooden","lantern_chain_coffer"],["treasury","golem_case"],["vault","crystal_cache"]],
 [["lantern_tool_cabinet","thunder_city_tools","windpass_tool_cabinet","weapon_rack"],["lantern_core_vault","iron","golem_case"],["lantern_core_vault","ruins_royal_coffer","lantern_amber_chest"],["vault","lantern_core_vault"]],
 [["windpass_mailbox","windpass_tool_cabinet","windpass_herb_basket","thunder_city_medicine"],["windpass_chart_case","thunder_city_archive"],["treasury","sanctum_astral_casket"],["vault","crystal_cache"]],
 [["bookcase","alchemy_cabinet","lantern_medicine","sanctum_prayer_cabinet"],["offering_altar","lantern_ash_altar","windpass_chime_altar","thunder_city_altar"],["sanctum_astral_casket","iron"],["vault","sanctum_astral_casket"]],
 [["weapon_rack","thunder_city_supply","ruins_ember_urn","thunder_city_medicine"],["iron","sarcophagus","thunder_city_archive"],["ruins_royal_coffer","thunder_city_treasury","sarcophagus"],["vault","sanctum_astral_casket"]],
 [["ruins_ember_urn","crystal_cache","sarcophagus","golem_case"],["vault","thunder_city_archive","sanctum_prayer_cabinet"],["lantern_core_vault","thunder_city_treasury"],["sanctum_astral_casket","vault","crystal_cache"]],
]
static var extra_index:Dictionary={}
static var extra_textures:Dictionary={}
static var extra_ready:=false

static func load_index()->void:
 if extra_ready:return
 extra_ready=true
 var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
 if data is Dictionary:extra_index=data

static func extra_record(group:String,key:String)->Array:
 load_index()
 var rows:Dictionary=extra_index.get(group,{})
 return rows.get(key,[])

static func all_items()->Array:
 load_index()
 return ITEMS+extra_index.get("items",{}).keys()

static func all_containers()->Array:
 load_index()
 return CONTAINERS+extra_index.get("containers",{}).keys()

static func extra_texture(name:String)->Texture2D:
 if not extra_textures.has(name):
  var path:="res://assets/salvage/%s.webp"%name
  extra_textures[name]=load(path) if ResourceLoader.exists(path) else null
 return extra_textures[name]

static func extra_region(record:Array)->Rect2:
 return atlas_region(int(record[3]),int(record[1]),int(record[2]))

static var item_atlas:Texture2D
static var container_atlas:Texture2D

static func atlas_region(index:int,columns:int,edge:int)->Rect2:
 if index<0:return Rect2()
 return Rect2(float(index%columns)*edge,floorf(float(index)/columns)*edge,edge,edge)

static func item_region(key:String)->Rect2:
 return atlas_region(ITEMS.find(key),6,128)

static func container_region(key:String)->Rect2:
 return atlas_region(CONTAINERS.find(key),4,272)

static func container_key(risky:bool,boss:bool,abyss:bool)->String:
 if abyss:return "vault"
 if boss:return "treasury"
 return "iron" if risky else "wooden"

static func stage_container_key(s,index:int)->String:
 if index<0:return "wooden"
 var route:String=s.journey_route
 if route.is_empty():return "wooden"
 var region:int=clampi(int(s.Harbor.ROUTES.get(route,{}).get("region",0)),0,REGION_CONTAINERS.size()-1)
 var role:=3 if s.abyss_cache() else (2 if s.boss_cache() else (1 if s.search_risky_at(index) else 0))
 var choices:Array=REGION_CONTAINERS[region][role]
 return str(choices[posmod(hash([route,s.journey_seed,s.room,index]),choices.size())])

static func draw_icon(s,key:String,rect:Rect2,modulate:Color=Color.WHITE)->bool:
 var source:=item_region(key)
 var texture:Texture2D
 if source.size==Vector2.ZERO:
  var expansion:=extra_record("items",key)
  if expansion.is_empty():return false
  texture=extra_texture(str(expansion[0]))
  source=extra_region(expansion)
 else:
  if item_atlas==null and ResourceLoader.exists(ITEMS_PATH):item_atlas=load(ITEMS_PATH)
  texture=item_atlas
 if texture==null:return false
 var edge:=minf(rect.size.x,rect.size.y)
 var target:=Rect2(rect.get_center()-Vector2.ONE*edge*.5,Vector2.ONE*edge)
 s.draw_texture_rect_region(texture,target,source,modulate,false,true)
 return true

static func draw_chest(s,key:String,rect:Rect2,opened:=false,modulate:Color=Color.WHITE)->bool:
 var source:=container_region(key)
 var texture:Texture2D
 if source.size==Vector2.ZERO:
  var expansion:=extra_record("containers",key)
  if expansion.is_empty():return false
  texture=extra_texture(str(expansion[0]))
  source=extra_region(expansion)
 else:
  if container_atlas==null and ResourceLoader.exists(CONTAINERS_PATH):container_atlas=load(CONTAINERS_PATH)
  texture=container_atlas
 if texture==null:return false
 # Only one source state exists, so opening dims the same silhouette instead of changing boxes.
 var tint:=modulate*Color(.74,.73,.71,.87) if opened else modulate
 s.draw_texture_rect_region(texture,rect,source,tint,false,true)
 return true
