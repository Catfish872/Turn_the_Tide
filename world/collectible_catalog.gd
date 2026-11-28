extends RefCounted
## Ported relics are alternate identities for an existing rarity/footprint
## roll. Adding a row cannot change the probability of a high-tier draw.
## Row: stable ID, localized name, description, reward family, base value, region mask.
const ENTRIES:=[
 # stone: 16 original Void Rift v3.0.0 icons.
 ["general_wire_2","旧门闩扣","门闩上拆下的铁扣，锈层下还能看见铆孔。","stone",20,109],
 ["lantern_wick","旧驿灯芯","浸过松脂的旧灯芯，还留着一点暖意。","stone",20,20],
 ["general_spark_plug_2","铁柄固定销","粗短铁销的一端弯成圆环，可以用细绳拴住。","stone",21,4],
 ["general_spark_plug_1","铜制滑轮芯","小铜轮中间留着轴孔，轮缘磨出一道光亮的凹槽。","stone",21,4],
 ["thunder_city_ferry_tokens","雨季渡船筹","一束用麻绳串起来的木筹。河道涨水时，城里的渡船凭这些木筹接送居民。","stone",21,1],
 ["general_wire_3","石制墨碟","浅浅的石碟边缘留着干涸墨迹。","stone",21,50],
 ["general_lucky_coin_1","旧城粮票牌","带孔铜牌刻着粮仓标志，边缘有使用留下的磨痕。","stone",22,34],
 ["general_memory_card_1","铜线接续扣","两枚小铜扣夹着绝缘衬片，适合接续断开的导线。","stone",22,4],
 ["general_lucky_coin_2","古商行印章","短柄木章嵌着铜制印面，底部留有干燥朱砂。","stone",22,97],
 ["general_memory_card_2","折光晶垫","薄晶片被铜环包住，倾斜时会出现清晰的光带。","stone",22,64],
 ["general_lens_1","兽牙纽扣","磨平的兽牙打出两个穿线孔，边缘触感光滑。","stone",23,6],
 ["windpass_wax","封蜡匣","封信蜡块收在小匣中，印面是驿站的叶纹。","stone",23,8],
 ["lantern_lens","琥珀灯镜","琥珀色灯镜，将微弱火光聚成一束。","stone",23,28],
 ["general_lens_2","青瓷香插","小瓷座中心留着插香孔，底部印有窑口标记。","stone",23,16],
 ["general_lucky_coin_3","旧历纪年钱","薄铜钱两侧分别铸着年份与谷穗图案。","stone",24,64],
 ["general_lens_3","铜雕鸟哨","鸟形哨子背面开有气孔，尾部可以系绳。","stone",24,4],
 # thread: 7 original Void Rift v3.0.0 icons.
 ["windpass_rope","麻绳卷","巡路者随身携带的麻绳，磨损处重新打过绳结。","thread",16,105],
 ["general_wire_1","黄铜顶针","缝衣用的黄铜顶针，外侧压着防滑的小凹点。","thread",17,60],
 ["general_tape_1","蜂蜡封口块","方形蜡块包着油纸，边角留有熔化后重新凝固的痕迹。","thread",17,99],
 ["general_tape_3","木制绕线板","狭长木板两端开着缺口，上面缠有结实的棉线。","thread",18,6],
 ["thunder_city_ginger_tea","姜蜜茶砖","夜班岗亭常备的姜蜜茶砖，切下一小块就能煮出一壶热茶。油纸包装还没有拆开。","thread",19,24],
 ["windpass_canvas","旧帆布","导风帆换下的帆布，边缘仍留着整齐的针脚。","thread",19,33],
 ["lantern_mantle","灰灯罩布","一块熏灰的灯罩布，边角绣着驿名。","thread",20,92],
 # plate: 18 original Void Rift v3.0.0 icons.
 ["general_bolts_1","木柄锉刀","短锉刀的齿面磨损不均，木柄被握得发亮。","plate",33,2],
 ["general_bolts_2","竹骨扇","扇骨完好，粗布扇面上有几处修补。","plate",33,2],
 ["lantern_chain","断裂铜链","铜链上的磨痕，记着守灯人的脚步。","plate",34,101],
 ["windpass_pins","木销盒","桥匠按长短分格收好的木销。","plate",34,10],
 ["general_bolts_3","铜制鞋拔","弯曲铜片的一端开有挂孔，表面带着细小划痕。","plate",34,16],
 ["general_tape_2","皮柄刮刀","短刀面宽而钝，适合清理旧胶与表面污垢。","plate",35,2],
 ["lantern_pitch_tube","松脂封管","封存松脂的细管，炉边常见的引火料。","plate",35,4],
 ["windpass_clapper","磨损铃舌","被山风磨圆的铃舌，还能辨出旧驿的刻字。","plate",35,8],
 ["general_circuit_1","榫接木盒","不用铁钉拼合的小盒，盖板仍能顺畅抽出。","plate",36,35],
 ["windpass_herbs","干燥草药包","细绳扎紧的干草药包，附着采药人的标签。","plate",36,18],
 ["lantern_regulator","灯流调节板","调节引火渠流量的旧铜板。","plate",37,20],
 ["lantern_tongs","守灯铜钳","长柄铜钳，夹过无数滚烫灯芯。","plate",37,20],
 ["windpass_bushing","铜轴套","转轴外换下的铜套，内壁被细砂打磨得发亮。","plate",37,8],
 ["thunder_city_wading_boots","高筒涉水靴","排水工穿过的高筒皮靴，靴口加了一圈防水油布，鞋底还粘着干掉的淤泥。","plate",38,105],
 ["lantern_bellows","手摇炉风箱","转动摇柄，炉火便重新呼吸。","plate",38,4],
 ["windpass_feather","风向羽","测风架上取下的整组羽片，仍随微风转动。","plate",38,2],
 ["general_scrap_plate_1","废旧炉门","一块拆下来的小炉门，铰链还连在厚铁板上。","plate",39,4],
 ["general_scrap_plate_3","铜包木盾残件","木盾已经裂开，包边的铜片仍能拆下来再用。","plate",39,98],
 # compass: 6 original Void Rift v3.0.0 icons.
 ["general_circuit_2","黄铜锁具","旧锁与钥匙绑在一起，锁舌可以正常弹出。","compass",64,101],
 ["general_pliers_1","双钩扳手","两端弯钩大小不同，金属柄中段磨出细小凹痕。","compass",66,58],
 ["thunder_city_shutter_latch","防风窗锁扣","成套的铜制窗锁扣，装上以后可以从屋里把百叶窗扣紧，免得暴风雨掀坏窗板。","compass",67,12],
 ["general_pliers_2","短柄手钻","螺旋钻头装在木柄上，末端带着便于施力的圆帽。","compass",69,68],
 ["general_circuit_3","双头量勺","长柄两端分别固定着大小不同的金属勺头。","compass",70,23],
 ["general_pliers_3","齿口夹具","两片铜夹通过螺杆调节，夹口保留着防滑细齿。","compass",72,12],
 # mandate: 10 original Void Rift v3.0.0 icons.
 ["general_battery_1","密封颜料筒","细长金属筒盛有压实的矿物颜料，盖口带着封蜡。","mandate",78,1],
 ["general_battery_2","陶制滤水芯","多孔陶芯装在铜套中，两端接口保存完好。","mandate",79,11],
 ["lantern_cell","长明蓄火筒","巡灯人长途携带的蓄火筒。","mandate",80,4],
 ["general_battery_3","卷轴收纳套","硬皮套以铜扣封口，内壁衬着防潮布。","mandate",81,101],
 ["lantern_verse","不熄灯谣卷","灯谣写在绢上，火色仍未褪去。","mandate",82,112],
 ["windpass_bridge_chart","古桥图卷","记着旧悬桥结构与修理批注的长卷。","mandate",84,104],
 ["lantern_toolcase","巡灯修缮箱","沉甸甸的巡灯工具箱，内壁刻着交班名册。","mandate",85,28],
 ["thunder_city_street_stamps","街名压印铜模","制作街牌时使用的一套铜模，里面还保留着几条旧街道的名字。木盒底部垫着防潮毡。","mandate",86,4],
 ["lantern_ore","赤髓炉矿","矿石深处，一线赤光缓缓流转。","mandate",87,4],
 ["general_rare_ore_3","嵌骨香木箱","箱盖镶嵌着细小骨片，内部留有珍贵香料的气味。","mandate",88,18],
 # silver: 7 original Void Rift v3.0.0 icons.
 ["general_hard_drive_3","折叠星象尺","两片铜尺以铰链相连，展开后可以对照天体的位置。","silver",92,92],
 ["general_sensor_1","折叠药秤","小型秤杆与成套砝码收在方盒中，内衬留有药粉。","silver",94,28],
 ["general_sensor_2","铜丝鱼篓","细铜丝编成结实篓身，侧面带着便于投饵的小门。","silver",95,1],
 ["general_signal_decoder_3","古式计步匣","匣内装着细密的齿轮，能把长途行走换算成里程。","silver",97,104],
 ["general_research_notes_3","铜版地契集","数张铜版装订在木夹中，刻有土地边界与历任所有者。","silver",99,116],
 ["general_toolbox_1","木工刨具箱","宽木箱内排列着不同尺寸的刨具，刨刃都有保护套。","silver",100,2],
 ["general_toolbox_3","精密修表盒","多层工具盒装着细镊与小型夹台，各个槽位都放有工具。","silver",102,1],
 # seal: 14 original Void Rift v3.0.0 icons.
 ["general_silver_chain_1","银丝胸花","细银丝编成花朵，背面焊着可用的别针。","seal",106,2],
 ["general_silver_chain_2","虎眼石戒面","打磨光滑的椭圆石面呈现出明亮色带。","seal",107,2],
 ["general_silver_chain_3","贝母领饰","彩色贝母嵌在黄铜框中，外侧磨出温润的光泽。","seal",108,65],
 ["general_processor_1","银蚀印模","银匠用来压制纹章的方形印模，凹槽里还嵌着细碎银屑。","seal",109,32],
 ["general_processor_2","镶玉棋子","棋子的底座刻有旧贵族的家徽，玉面被反复摩挲得温润。","seal",110,98],
 ["general_jade_pendant_1","珍珠领扣","淡金色珍珠嵌在弧形银托上，背后的锁扣仍然完好。","seal",111,68],
 ["lantern_seal","司炉刻印","司炉者验证火种的刻印。","seal",112,4],
 ["windpass_flute","银叶风笛","银叶装饰的小风笛，笛孔被细心擦净。","seal",112,26],
 ["general_jade_pendant_2","镂金耳坠","耳坠上的金丝编成了细密的花篮形状。","seal",113,1],
 ["general_processor_3","琉璃药匙","扁平的琉璃匙头带有刻度，曾用于称取昂贵的药粉。","seal",114,16],
 ["general_jade_pendant_3","海纹玛瑙章","半透明石面呈现出潮汐般的纹理，底部刻有商行印记。","seal",115,33],
 ["general_thermal_chip_1","透光雕花片","薄石片上雕着重叠的花瓣，逆光时能看见内部纹路。","seal",116,2],
 ["general_thermal_chip_2","微雕银骰","六个骰面都刻着极小的动物浮雕。","seal",117,32],
 ["general_thermal_chip_3","密封香膏盒","银盒内盛着凝固的香膏，盒盖上有完整的商号封蜡。","seal",118,16],
 # relic: 25 original Void Rift v3.0.0 icons.
 ["windpass_anemometer","测风盘","盘面的刻线记录着山口的风向。","relic",121,8],
 ["lantern_prism","回廊聚光棱","将一道火光分向数座灯塔的棱镜。","relic",122,4],
 ["general_sensor_3","彩釉储茶罐","带扣盖的茶罐表面绘着叶片，密封垫仍然完整。","relic",122,16],
 ["general_signal_decoder_1","密齿密码轮","三层铜轮可以分别转动，边缘刻着不同的文字。","relic",123,100],
 ["general_signal_decoder_2","折叠航向架","支架展开后可以对照星辰校准船只航向。","relic",123,1],
 ["general_crystal_1","珐琅妆匣","双层妆匣内保留着几块完整的矿物颜料。","relic",124,1],
 ["general_hologram_3","蓝釉茶炉","茶炉的侧面镂出通风孔，炉盖和提梁保存完整。","relic",124,4],
 ["general_crystal_2","银壳测绘仪","折叠刻尺围绕着玻璃镜片，用于绘制地下建筑。","relic",125,4],
 ["lantern_glass","凝火琉璃","炉火凝结成温润的琉璃。","relic",126,4],
 ["general_crystal_3","嵌贝乐盒","转动侧面的铜柄，盒内还能奏出断续的短曲。","relic",126,20],
 ["general_research_notes_1","手绘海潮册","厚册记录着沿岸多年的潮位，附有彩色航路图。","relic",127,1],
 ["thunder_city_flood_diary","三十年汛期簿","值守员连续三十年填写的水情记录，除了水位和降雨量，还记下了每次打开泄洪闸门的时间。","relic",127,1],
 ["general_research_notes_2","彩绘兽谱","每页都画着不同的野兽，旁边标注了栖息地和习性。","relic",128,74],
 ["windpass_star_rule","折叠星尺","桥匠丈量索距的折叠尺，带着完整的护套。","relic",129,12],
 ["general_insulin_case_3","病房熏蒸罐","带有长管的铜罐安放在收纳架上，罐盖刻着药房编号。","relic",129,32],
 ["thunder_city_badge","城防巡逻棋盘","城防值班室使用的街区棋盘，木制小旗代表不同巡逻队。棋盘边缘留着队员交接时填写的排班卡。","relic",130,36],
 ["windpass_badge","巡路徽章","旧巡路队保存下来的整套徽章，背面刻有路段。","relic",130,32],
 ["lantern_rotor","铜羽送风轮","送风轮的铜羽依旧转动轻盈。","relic",131,4],
 ["general_toolbox_2","玻璃工器具箱","长柄钳与吹管固定在加厚箱内，边角留着耐火布。","relic",132,64],
 ["general_rare_ore_1","青金釉料罐","厚陶罐中封存着烧制名贵蓝釉的矿粉。","relic",132,1],
 ["general_rare_ore_2","银线织毯","织毯的花纹里穿有银线，卷起后仍十分沉重。","relic",133,2],
 ["windpass_charm","羽纹护符","山谷守路人交班时传下的羽纹护符。","relic",133,8],
 ["thunder_city_amulet","雨祭门灯","居民会在雨祭时把这盏彩绘门灯挂在屋檐下。灯罩上的一家人围坐在饭桌旁，底部留有更换灯芯的铜门。","relic",134,16],
 ["thunder_city_opera_relief","雨夜歌剧浮雕","剧院包厢里的铜浮雕，画着演员举伞走过石桥的场面。拆卸时留下的螺孔都藏在边框背面。","relic",134,2],
 ["general_servo_arm_1","双臂天平","长杆和两只秤盘被固定在收纳架上，砝码一枚不少。","relic",135,70],
 # chalice: 5 original Void Rift v3.0.0 icons.
 ["windpass_lens","透镜匣","测风塔用来读远处灯号的透镜，包在软布中。","chalice",136,105],
 ["general_silk_scroll_1","漆木横笛","笛身的裂缝经过银箍修补，吹孔边缘磨得发亮。","chalice",140,83],
 ["thunder_city_rescue_kite","屋顶投绳风筝","救援队把细绳系在风筝尾部，借风把绳子送过断桥。折叠后的骨架可以装进这只长筒。","chalice",144,45],
 ["general_silk_scroll_2","刺绣祭带","长带上绣着整套祭礼纹样，金线没有褪色。","chalice",148,16],
 ["general_silk_scroll_3","象牙书签组","狭长的书签装在木套中，每片都刻着不同的故事。","chalice",152,106],
 # truce: 35 original Void Rift v3.0.0 icons.
 ["general_platinum_bar_1","镀金圣餐刀","宽扁的刀身没有开刃，刀柄包覆着雕花金片。","truce",248,16],
 ["general_platinum_bar_2","宝石袖扣盒","一对切面宝石袖扣装在窄长的天鹅绒盒中。","truce",249,6],
 ["thunder_city_fulgurite_slides","雷玻璃切片册","观测所把不同年份的雷击熔砂磨成薄片，分别封在玻璃夹层里。这本册子保存了完整的早期样本。","truce",250,1],
 ["general_ruby_necklace_1","镶金折扇","扇骨由薄金片制成，扇面绘着夜宴景象。","truce",250,4],
 ["general_platinum_bar_3","银嵌测量尺","尺面以银片标出刻度，外壳嵌着整齐的紫色小石。","truce",251,4],
 ["thunder_city_physician_case","首席医师针匣","首席医师使用过的银针匣，里面为每根针都做了单独的卡槽。匣盖内侧刻着诊所创办时的赠言。","truce",252,48],
 ["general_ruby_necklace_2","珍珠发冠","数排大小不同的珍珠固定在弧形金架上。","truce",253,64],
 ["general_ruby_necklace_3","琥珀腰饰","透明琥珀与雕花金扣组成一件完整的礼服腰饰。","truce",254,10],
 ["general_ivory_statue_1","珐琅长颈壶","细长壶身绘满花鸟，曲柄和壶嘴均以金边装饰。","truce",255,8],
 ["general_ivory_statue_2","金叶宴会烛台","三支烛托从叶片形底座伸出，蜡痕早已凝固。","truce",255,18],
 ["general_ivory_statue_3","彩瓷鹤瓶","瓷瓶以站立白鹤为形，长颈兼作瓶口。","truce",256,16],
 ["general_antique_camera_3","御用琉璃壶","壶身吹制出复杂的双层曲面，细长壶嘴没有缺损。","truce",257,32],
 ["general_crown_1","宝石舞会面具","面具半侧镶满切割宝石，细金链用于固定在发间。","truce",258,2],
 ["general_crown_2","王家银餐盘","宽阔的盘沿刻着历代王室成员的姓名。","truce",259,32],
 ["lantern_reliquary","千灯纪念龛","小龛里，每盏微灯都刻着一个名字。","truce",260,16],
 ["thunder_city_plans","王城分层营造册","营造册把城墙、街道和地下水道画在可翻起的独立纸层上。修缮队只需掀起上层，就能查看下方的结构。","truce",260,32],
 ["windpass_royal_chart","王庭航图","王庭旧航路的立体图匣，山口坐标仍然清晰。","truce",261,33],
 ["general_crown_3","金缕祈祷冠","纤细金丝围成轻冠，正面悬挂着一枚水滴形宝石。","truce",262,16],
 ["general_fusion_battery_1","密封魔晶炉","陶瓷炉壳内封存着成组魔晶，接口覆盖着厚实绝缘层。","truce",263,4],
 ["general_idol_1","鎏金竖琴","小型竖琴的支架覆有金箔，琴弦仍保持着张力。","truce",264,16],
 ["general_idol_2","珐琅壁钟","钟壳以彩色珐琅装饰，摆锤雕成了飞鸟的形状。","truce",264,16],
 ["general_vintage_vase_1","雕银酒桶","小型酒桶覆着雕花银片，桶箍刻有宴会纪年。","truce",265,4],
 ["windpass_amber","琥珀巢石","透明琥珀包裹着远古巢材，石座稳固完整。","truce",266,10],
 ["thunder_city_amber","雷击木年轮标本","观测所从一棵遭雷击的古树上取下了这块木样。年轮里留着分叉焦痕，外层涂有透明保护树脂。","truce",267,2],
 ["lantern_statue","借火者铜像","铜像捧着一团小火，仿佛正在递给你。","truce",268,16],
 ["general_vintage_vase_2","孔雀珐琅屏","折叠屏面以展开的孔雀尾羽组成，色釉层次清晰。","truce",269,8],
 ["thunder_city_canal_model","旧城水道沙盘","这座彩陶沙盘完整保留了旧城的排水系统。街道下方的暗渠可以打开，连检修井的位置都有标注。","truce",269,1],
 ["general_idol_3","金枝礼树","金属枝条上挂着微小铃铛，原本用于贵族的庆典。","truce",270,2],
 ["general_star_map_1","绣金疆域挂图","巨幅织物标明旧王朝的疆域，城名以金线绣成。","truce",271,32],
 ["general_vintage_vase_3","镶贝首饰柜","多层小抽屉都带有贝壳镶边，柜门铰链完整。","truce",272,16],
 ["general_star_map_2","航海总志","厚重皮册装有折叠海图与多枚铜制索引。","truce",273,1],
 ["general_star_map_3","宫廷藏书目录","彩绘木夹内收录着王室藏书的原始目录与印鉴。","truce",274,32],
 ["lantern_orrery","九曜引火仪","九道铜环，曾将城中灯火引向同一处。","truce",274,64],
 ["windpass_string_frame","银枝弦架","由银枝与铜轴组成的完整导风弦架。","truce",275,32],
 ["general_quantum_server_3","宫廷自鸣乐器","木箱内排列着金属音片，机械曲谱仍然安装在滚筒上。","truce",276,48],
 # opal: 8 original Void Rift v3.0.0 icons.
 ["general_gold_watch_1","金壳鼻烟盒","小巧金盒的盖面嵌着花形珐琅，内侧留有匠师签名。","opal",301,20],
 ["general_gold_watch_2","蓝钻领针","深蓝色钻石固定在分叉金针上，切面保存得很完整。","opal",305,4],
 ["windpass_wheel","鎏金风轮","精巧风轮的金色叶片保存着古匠的刻痕。","opal",310,88],
 ["thunder_city_gate_seal","城门总钥印","历任城门总管交接时使用的印章，能够核验整套城门钥匙的归属。印面上的城徽仍然清晰。","opal",314,32],
 ["general_gold_watch_3","古廷封蜡章","短柄印章由整块金料铸成，底面是已经废弃的王室纹章。","opal",318,98],
 ["general_diamond_ring_1","鸽血石胸扣","鲜红宝石被四只金爪托住，底座做成展开的羽翼。","opal",322,6],
 ["general_diamond_ring_2","金丝发梳","小巧的发梳以交织金丝构成，梳背镶着三颗珍珠。","opal",327,1],
 ["general_diamond_ring_3","王室纪念币","厚重金币两侧分别铸有肖像与加冕日期。","opal",331,96],
 # astrolabe: 53 original Void Rift v3.0.0 icons.
 ["general_world_seed_1","虹彩黑珍珠","近乎纯黑的珠面会映出彩色光环，尺寸远大于寻常珍珠。","astrolabe",414,64],
 ["general_world_seed_2","千年冰玫瑰","小朵花被包裹在不融的冰晶中，花瓣仍保持鲜艳。","astrolabe",415,72],
 ["general_world_seed_3","纯金蝉蜕","轻薄蝉蜕完整得没有裂缝，天然表面呈现纯金光泽。","astrolabe",416,4],
 ["general_archive_1","失传王谕卷","金属卷轴封存着未曾公开的王命，末尾保留完整玉玺印记。","astrolabe",417,96],
 ["general_archive_2","初代契约书","双折书页以稀有兽皮制成，签署者的封印仍然清晰。","astrolabe",418,64],
 ["windpass_first_instrument","初代导风仪","初代风庭留下的小型导风仪，保留着原始刻度。","astrolabe",419,64],
 ["lantern_archive","万家灯籍","记下万家灯火的薄薄名册。","astrolabe",420,20],
 ["general_archive_3","永夜抄本","深色书页上的银字不会褪色，装订线已经换过数代。","astrolabe",420,96],
 ["general_phoenix_feather_1","晶化龙须","细长龙须连同根部一起晶化，被收藏在特制长盒中。","astrolabe",421,64],
 ["general_phoenix_feather_2","极光丝轴","透明丝线缠绕在银轴上，光线穿过时会出现多层色彩。","astrolabe",422,8],
 ["windpass_heartwood","古树心晶","古树年轮深处形成的心晶，透出柔和的青光。","astrolabe",423,2],
 ["lantern_feather","归火金羽","传说归火之鸟只会留下一片金羽。","astrolabe",424,4],
 ["thunder_city_boundary","晴穹礼仪长笛","旧城在解除雷灾警戒时会吹奏这支长笛，通知躲在地下的居民返回街上。笛身的银饰记录了最早几次解除警戒的日期。","astrolabe",425,16],
 ["thunder_city_storm_standard","王立风暴标尺","观测所曾用这支标尺校准全城的风暴仪器，铂金刻度嵌在绝缘石里，至今没有出现磨损。","astrolabe",426,44],
 ["general_phoenix_feather_3","古树金叶枝","细长树枝上的每片叶子都自然呈现金属色泽。","astrolabe",427,2],
 ["general_astral_clock_1","万年历机械匣","数十枚日期轮层层套合，最长的一轮尚未走完。","astrolabe",428,68],
 ["general_astral_clock_2","潮汐演算球","球体内部有多层同心轨道，可以推演远海潮汐。","astrolabe",429,1],
 ["general_sunken_crown_1","初王礼仪面甲","金质面甲上嵌着成排黑宝石，内衬保存着柔软的丝绒。","astrolabe",430,48],
 ["general_sunken_crown_2","王后宝石妆镜","镜框以整套传世宝石镶成，背面刻有赠礼铭文。","astrolabe",431,34],
 ["general_astral_clock_3","古王庭测天盘","厚实圆盘嵌有可转动星标，刻度一直延伸到背面。","astrolabe",432,96],
 ["general_red_core_1","深海星珠匣","透明珠体悬在特制金架中央，匣壁留有长期密封的痕迹。","astrolabe",432,1],
 ["general_sunken_crown_3","古王印玺匣","沉重匣体中存放着退役玉玺与配套金链。","astrolabe",433,96],
 ["thunder_city_rescue_registry","封城救援总册","总册记录了封城期间每支救援队接回来的居民，以及他们后来被安置的住处。几百张补页都按街区装订好了。","astrolabe",434,32],
 ["general_red_core_2","黎明晶卵","乳白晶体层层包裹着明亮的内核，安置在软金底座上。","astrolabe",435,2],
 ["lantern_heart","初燃炉心","封存最初火种的炉心。","astrolabe",436,4],
 ["windpass_sky_eye","天穹风眼","古代测风装置的核心，内层晶纹像一道盘旋的云。","astrolabe",437,64],
 ["general_eternal_flame_1","地心熔晶罐","多层隔热罐内封着缓慢发光的熔晶，盖上留有冶炼师封印。","astrolabe",438,4],
 ["general_eternal_flame_2","万年霜核瓶","厚壁瓶中悬着极寒晶核，外层包覆完整的绝热金网。","astrolabe",439,72],
 ["general_red_core_3","古龙血珀","暗红琥珀中封存着完整的血滴，表面带有鉴藏家的编号。","astrolabe",440,66],
 ["general_royal_scepter_1","加冕仪仗剑","修长剑鞘镶着王朝世系宝石，剑柄保留完整金丝缠线。","astrolabe",441,16],
 ["general_genesis_disk_1","诸王盟誓册","金属书页记载着诸王结盟的原文，书脊嵌有历代补签。","astrolabe",442,48],
 ["general_royal_scepter_2","先王巡礼杖","长杖顶端嵌着历次巡礼带回的宝石，下端磨损明显。","astrolabe",443,48],
 ["general_eternal_flame_3","昼光收集匣","镜面阵列将光聚在匣中，开口以透明晶板封死。","astrolabe",444,8],
 ["general_genesis_disk_2","失落音律谱","厚册记录了一种已经失传的乐律，每页都附有金属音片。","astrolabe",444,80],
 ["general_royal_scepter_3","御前金节旗杆","细长金属杆分节雕刻着历代战役，顶端的王徽仍完整。","astrolabe",445,32],
 ["general_genesis_disk_3","古圣祭仪典","书页以彩矿描绘完整祭仪，封面保留着原始封印。","astrolabe",446,16],
 ["general_meteor_heart_1","极昼琥珀树","整株小树被透明金珀包裹，枝叶轮廓清楚可见。","astrolabe",447,10],
 ["general_meteor_heart_2","海底七彩珊瑚","完整珊瑚群生长在古石基座上，天然颜色层次分明。","astrolabe",448,1],
 ["thunder_city_canal_charter","地下水道铸铜总图","修建地下水道时铸造的总图，用不同深浅的槽线表示水道和闸室。它是少数没有在后来的改建中被涂改的原始图样。","astrolabe",449,1],
 ["general_oracle_tablet_1","远古迁徙壁画","整块壁画记录了一场漫长迁徙，人物与地标细节保存完整。","astrolabe",450,64],
 ["general_meteor_heart_3","双生月辉晶簇","两组相互缠绕的晶体共生在岩座上，内部没有可见裂痕。","astrolabe",451,16],
 ["general_oracle_tablet_2","帝国铸币母版","厚重原版上刻有全套铸币图样，附着历代检验戳记。","astrolabe",452,4],
 ["general_oracle_tablet_3","古城立约碑","碑面记载着城市建立时的条款，底部保留所有签署者的印记。","astrolabe",453,64],
 ["general_dragon_egg_1","整副幼龙骨架","小型龙骨被固定在考究的展示架上，翼骨与尾骨保存齐全。","astrolabe",454,2],
 ["thunder_city_first_bell","鸣雷城开城钟","鸣雷城首次开放城门时敲响的铜钟。钟身铸着早期街区的纹章，下沿保留着修补过的裂口。","astrolabe",455,16],
 ["general_dragon_egg_2","古海兽头骨","巨大的弯牙仍连在头骨上，骨面覆盖着矿化的光泽。","astrolabe",456,3],
 ["lantern_sun","昼夜不灭灯","不分昼夜，灯心始终亮着。","astrolabe",456,80],
 ["windpass_feather_crown","翠羽冠","翠羽与细金丝组成的冠饰，封存在宽大的匣中。","astrolabe",457,2],
 ["thunder_city_crown","护城骑士誓约浮雕","市政厅保存的誓约浮雕，记录着首批护城骑士向居民宣誓的场面。石板下方镶着他们各自捐出的旧盾饰。","astrolabe",458,48],
 ["general_void_fossil_1","远古巨蝶标本","张开的巨翼被封在透明矿层中，翅脉纹路依旧完整。","astrolabe",459,66],
 ["general_void_fossil_2","深渊螺旋化石","多层螺壳天然形成精密旋纹，断面显露出稀有矿物。","astrolabe",460,66],
 ["general_dragon_egg_3","琉璃海景箱","厚重透明箱体内重现了一座沉没城市，楼宇细节极其精密。","astrolabe",461,1],
 ["general_void_fossil_3","史前巨蚌化石","张开的双壳托着矿化珠体，体积远超现存同类。","astrolabe",462,67],
]

static func indexed(base_items:Dictionary,base_notes:Dictionary,legacy_families:Dictionary)->Dictionary:
 var entries:=base_items.duplicate(true)
 var notes:=base_notes.duplicate(true)
 var families:=legacy_families.duplicate(true)
 var regional:Dictionary={}
 for row:Array in ENTRIES:
  var id:String=row[0]
  var family:String=row[3]
  var basis:Dictionary=base_items[family]
  entries[id]={"name":row[1],"price":row[4],"size":basis.size,"rarity":basis.rarity}
  notes[id]=row[2]
  if not families.has(family):families[family]=[]
  families[family].append(id)
  if not regional.has(family):regional[family]=[[],[],[],[],[],[],[]]
  for region in 7:
   if int(row[5]) & (1<<region):regional[family][region].append(id)
 return {"items":entries,"notes":notes,"families":families,"regional":regional}

static func variant(base:String,seed_value:int,room_index:int,chest_index:int,region:int,registry:Dictionary,legacy_families:Dictionary)->String:
 var choices:Array=registry.families.get(base,[])
 if choices.is_empty():return base
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value ^ (room_index*1625898401) ^ ((chest_index+7)*330120119) ^ int(base.hash())
 # Keep the familiar item identities in rotation, then favor artifacts that
 # make sense where the chest stands. The global draw keeps every entry live.
 var legacy:Array=legacy_families.get(base,[])
 if rng.randi_range(0,4)==0:
  var old:=rng.randi_range(0,legacy.size())
  return base if old==0 else str(legacy[old-1])
 var preferred:Array=registry.regional.get(base,[[],[],[],[],[],[],[]])[clampi(region,0,6)]
 var pool:=preferred if preferred.size()>0 and rng.randi_range(0,3)<3 else choices
 return str(pool[rng.randi_range(0,pool.size()-1)])
