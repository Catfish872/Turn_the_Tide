extends RefCounted
## Optional jobs acknowledge work already done. Never require a second clear.
const RECORDS:=[
 {"id":"port_lights","region":0,"route":"watergate","name":"让港口重新亮灯","brief":"药船就在外面。船家问我，今晚真的能靠岸吗？我说有人肯去开那道闸。说完以后，我才敢让人把岸灯点上。","after":"第一箱药已经抬上来了。刚才船家隔着水问我，该谢谁。我说，等那位冒险者回来，我领你亲自去谢。","task":"通关铜冠水闸","gold":64,"iron":1,"speaker":"巴伦"},
 {"id":"forest_track","region":1,"route":"wolf_den","name":"替猎人找回来路","brief":"我给猎人们留着晚饭。结果昨天回来的人只带了一只空铃匣，谁都不肯提猎王。我怕再摆一双筷子，他们就真不敢回来了。","after":"他们先把铃拴回了老树，进门才想起来饿。你回来得正好，我给你也留了一碗。","task":"通关猎王洞","gold":105,"iron":2,"speaker":"薇岚"},
 {"id":"iron_shift","region":2,"route":"furnace","name":"让夜班矿工回家","brief":"夜班的人都说还能再撑一刻。我以前也这么说过，那回有人替我留下了。听着炉壳响，我不能再让他们等下去了。","after":"有人出来才发觉还戴着手套，解了半天都解不开。我帮他取下来的时候，他问明天是不是还得下井。我说，不用。","task":"通关封炉","gold":120,"iron":3,"speaker":"哈罗克"},
 {"id":"cliff_track","region":3,"route":"avalanche","name":"重走旧道","brief":"雪封了旧道。哨兵说看不见北坡的脚印，可昨晚有人从那儿举过一次灯。我信他看见了。","after":"你回来的时候，下面那盏灯也跟着亮了。我们的人已经上山了，带着毯子，还有没凉透的汤。","task":"通关雪崩旧道","gold":132,"iron":3,"speaker":"伊索尔"},
 {"id":"abbey_letters","region":4,"route":"cathedral","name":"把钟楼里的信带回来","brief":"信是我托人藏在钟楼的。那天我怕亲手交出去，以后就见不到写信的人了。等了这么久，我反倒怕它还没被人拆开。","after":"封蜡是好的。你能在这儿再坐一会儿吗？我刚读到他说明年会回来，还没敢往下看。","task":"通关无钟大教堂","gold":142,"iron":3,"speaker":"赛琳"},
 {"id":"front_wagons","region":5,"route":"supply","name":"别让车队过去","brief":"那几辆车还没进城，城头就有人在等着升旗了。我知道几袋粮救不了整座城。但今晚少一场攻城，就少几个回不了家的人。","after":"旗没升起来。对面有个哨兵把头盔摘了，坐在城垛下面啃干饼。我愿意让他把这顿饭吃完。","task":"通关辎重路","gold":152,"iron":4,"speaker":"塞芙伦"},
 {"id":"rift_gate","region":6,"route":"ordeal","name":"封住最后一道裂口","brief":"守门人昨夜回来了。他一直问，门那边喊的是他妹妹吗？我不敢告诉他，他妹妹就在营地，从来没进去过。","after":"门那头终于不再叫他的名字了。他妹妹给他带了汤，怕他听不见，就把碗往他手里塞了塞。","task":"通关破界试炼","gold":210,"iron":5,"speaker":"诺雅"}
]

## Each town offers the original route job, a recovery job and a difficulty job.
const EXTRA:=[
 {"region":0,"id":"dock_manifest","route":"warehouse","kind":"fragment","name":"煤灰下的名字","brief":"我亲手扎的三箱药，货单上却只有两箱。少掉的那箱是一个闸工领的。他儿子在柜台这儿等了一下午，问我父亲怎么还没回来。","after":"原来他把药送去了水闸。我们往那边找，我去告诉他家里一声。如果我没能说稳，你就在门外等我一下。","gold":54,"iron":1,"speaker":"米拉"},
 {"region":0,"id":"dock_patrol","route":"warehouse","kind":"rank","name":"码头的夜班","brief":"有个孩子认出了被扣下的船桨。船是他父亲留下的，桨上那道缺口，是他七岁时拿石头砸的。可夜里谁也过不了货栈。","after":"桨送到了。他没问我们是怎么拿回来的，只问明早的潮水几点到。我想，他是打算重新下水了。","gold":95,"iron":2,"speaker":"巴伦"},
 {"region":1,"id":"forest_marks","route":"hunt","kind":"fragment","name":"树根上的路标","brief":"爷爷从小只教我往树根刻横纹，绝不能刻在人的眼睛那么高。昨晚有人说看见过一道新的。我想知道，会不会是有人跟着学了。","after":"我绕到拓片另一边才认出来。是我教过的那个孩子。他刻得歪，方向倒是一点没错。","gold":88,"iron":2,"speaker":"薇岚"},
 {"region":1,"id":"marsh_herbs","route":"marsh","kind":"rank","name":"药篮还在沼地里","brief":"他们说药篮还在沼地里，要回去替我捡。我说我那只篮子不值两个钱，可没人肯信。英雄，你能替我劝住他们吗？","after":"我把旧篮柄剪掉了。你别笑我，我只是不想再让那几个傻小子为了我舍不得扔的东西跳进泥里。","gold":165,"iron":3,"speaker":"奥伦"},
 {"region":2,"id":"rail_payroll","route":"rail","kind":"fragment","name":"还没领走的工钱","brief":"领工钱的人在窗外等了我三天。账簿不在手里，我连给他们念一声名字都做不到。最早来的那个，是替他弟弟来的。","after":"他守到最后一个才上前。我把那一行指给他看，他说弟弟写自己的名字时，最后一笔就是这样往上挑。","gold":125,"iron":3,"speaker":"哈罗克"},
 {"region":2,"id":"forge_hold","route":"forge","kind":"rank","name":"等到炉火落下去","brief":"徒弟们认得熔炉的三声回响，可最近多了一声。第四声一过，放铆钉的匣子就蹦下桌。我说没事，手却没敢离开门闩。","after":"匣子搁回桌边了。徒弟问我，今天能不能站在门里听。我往里挪了一步，给他让了个位置。","gold":226,"iron":4,"speaker":"蕾雅"},
 {"region":3,"id":"bridge_letter","route":"bridge","kind":"fragment","name":"不该冻在桥上的信","brief":"最后一个见到我儿子的人说，他在冻桥上换过班。每回问到信的事，那人就去拨火。我现在只想听一句实话。","after":"这是他的字。墨点渗在纸背上，他写得急的时候就会这样。你别忙着收灯，让我再看一会儿。","gold":158,"iron":4,"speaker":"布洛克"},
 {"region":3,"id":"aerie_watch","route":"aerie","kind":"rank","name":"守烽营的最后一班","brief":"霜牙擦过烽塔的瓦片，下面的人听得一清二楚。今晚又轮到那个刚入伍的孩子值守，我不想让他学会假装不怕。","after":"你看，火盆搬到塔沿上了。他现在敢在风里抬头看一眼。明天要是还轮到他，我去跟他换班。","gold":264,"iron":5,"speaker":"伊索尔"},
 {"region":4,"id":"priory_ledger","route":"priory","kind":"fragment","name":"十七盏没点起来的灯","brief":"修院来借油时签的条子，我一张也没扔。山下有十七盏灯熄了，库房若真有油，我想知道是谁没敢把门打开。","after":"账上写着油都发下去了，签字的是我师父。他一辈子没撒过这种谎。那晚在山下等灯的人里，有他的女儿。","gold":201,"iron":5,"speaker":"赫妲"},
 {"region":4,"id":"bell_watch","route":"cathedral","kind":"rank","name":"午夜以后守住钟楼","brief":"钟拆了，半夜的楼梯却还在颤。我很想上去听一听，又怕扶着墙走，走到最后一级还是得掉头回来。","after":"明天我还想上去。白天先去，等我把每一级台阶的位置都记住了，再试试天黑以后。","gold":310,"iron":6,"speaker":"赛琳"},
 {"region":5,"id":"wagon_manifest","route":"supply","kind":"fragment","name":"两张运单","brief":"这张军粮单下面还有一张。你摸这排钉子，短的才是新钉进去的。我在祭坛上修过同样的钉子，本以为只有守路人用它。","after":"果然是我打的封钉。我上周还在埋怨守路人，说他们丢了整整一车铁。原来这车根本没到过祭坛。","gold":255,"iron":6,"speaker":"托兰"},
 {"region":5,"id":"tomb_watch","route":"tomb","kind":"rank","name":"人走以后再关门","brief":"我数着火把下去的，也得数着他们回来。今天只少了一支，下面的人却说，拿那支火把的是他哥哥。","after":"齐了。我把名单折起来的时候，他们还在笑那个人的火把先灭了。让我再听一会儿吧，他们笑得真像还在家里。","gold":370,"iron":7,"speaker":"塞芙伦"},
 {"region":6,"id":"rift_page","route":"rift","kind":"fragment","name":"倒影里的姓名","brief":"点名的时候，我已经念到了倒影里那个人。我本来想划掉他的名字，可昨晚从对面回来的人说，那人亲手替他点过一回灯。","after":"名字还留着。我在边上抄了他点灯的位置。再有人从门那边回来，就知道该从哪一盏找起。","gold":325,"iron":7,"speaker":"诺雅"},
 {"region":6,"id":"rift_vanguard","route":"rift","kind":"rank","name":"把退路留给下一队","brief":"上一队带回了两盏灯，出去的时候明明是三盏。营里有新人问我，是不是还有一盏在等他们。我希望我能回答他。","after":"你把灯挂到门边时，有人伸手接了一下。他刚才说自己不怕进去。现在他问我，能不能先学学怎么带人出来。","gold":480,"iron":9,"speaker":"诺雅"}
]

const CHAINS:=[
 {"id":"sluice_escort","region":0,"kind":"kills","enemy":"raider","enemy_label":"窃潮者","count":6,"requires":"dock_manifest","chain":"闸下失踪案","step":"1 / 3","name":"第三箱药","brief":"闸工的孩子说，父亲接过药就往下游去了。巴伦愿意沿河找，可那些人还守在岸上。你在，他才敢让巡队离开码头。","after":"巡队在岸边找到了闸工的外套。孩子认出了胸口那块补丁。闸下还有人敲门，我听得见。水再涨，声音就要断了。","gold":140,"iron":2,"speaker":"米拉"},
 {"id":"sluice_repair","region":0,"kind":"materials","materials":{"iron":8,"fittings":4},"requires":"sluice_escort","chain":"闸下失踪案","step":"2 / 3","unlock_route":"sluice_channel","name":"修好闸下的绞盘","brief":"里头又敲了三下。我这辈子修坏过不少东西，从没有哪只绞盘像现在这么安静。精铁和配件凑齐，我就能让它再转一次。","after":"转了。巴伦贴着门缝喊，里头的人回敲了一声。总算能让他听见，不只他一个人醒着。","gold":230,"iron":0,"speaker":"杜林"},
 {"id":"sluice_rescue","region":0,"kind":"clear","route":"sluice_channel","requires":"sluice_repair","chain":"闸下失踪案","step":"3 / 3","name":"在涨潮之前","brief":"孩子把灯塞到我手里，急得提了两回灯柄。他说父亲认得这盏灯，看见了就知道是家里的人来接他。","after":"担架过桥时，孩子还攥着灯。他父亲抬不起胳膊，只能用指尖碰了碰他的手。后来是孩子替他跟你说的谢谢。","gold":620,"iron":8,"reward_choices":["armory_5_3_belt_light_0","armory_5_3_boots_light_0","armory_5_3_ring_accessory_1"],"speaker":"米拉"},
 {"id":"forest_hounds","region":1,"kind":"kills","route":"hunt","enemy":"forest_hound","enemy_label":"棘牙猎犬","count":6,"requires":"forest_marks","chain":"夜里的归路","step":"1 / 2","name":"树上的三个孩子","brief":"三个孩子顺着横纹跑上了树。猎犬就在下面睡，醒来还会往树上叫。我带了绳子，只要能靠近，你就能听见我叫他们。","after":"三个都下来了。最小的还是不愿走，说要等姐姐。我把披风给他，让他知道在树下等也有大人作伴。","gold":200,"iron":3,"speaker":"薇岚"},
 {"id":"forest_lanterns","region":1,"kind":"materials","materials":{"iron":10,"fittings":6},"requires":"forest_hounds","chain":"夜里的归路","step":"2 / 2","name":"把灯挂到看得见的地方","brief":"老路标在雨里看不清，孩子得摸着树皮才找得到。我想把灯挂到他们抬头就能看见的高度，灯座要经得住一冬的风。","after":"第一盏灯一亮，林里就有人喊那个孩子的小名。薇岚弯下腰问他，认不认得那个声音。孩子还没回答，就先跑了出去。","gold":580,"iron":4,"reward_gear":"armory_5_2_necklace_accessory_1","speaker":"芙蕾"},
 {"id":"forge_pressure","region":2,"route":"forge","kind":"feat","requires":"rail_payroll","chain":"落在炉灰里的名字","step":"1 / 2","name":"给工头再留一声铃","speaker":"蕾雅","brief":"账上划掉的是工头自己的名字。那天是他留在炉前敲铃，才让学徒听见该撤了。阀门要还转得动，炉里就能有人应一声。","after":"气从阀里泄出去的时候，有人也敲了三下，是老工头教的节拍。矿工都听懂了，没一个抢着往门里走。","gold":260,"iron":4,"metric":"forge_vent","count":1,"task":"在熔炉堡打开冷却阀，再完成副本"},
 {"id":"forge_rollcall","region":2,"route":"furnace","kind":"rank","requires":"forge_pressure","chain":"落在炉灰里的名字","step":"2 / 2","name":"把划掉的名字念出来","speaker":"哈罗克","brief":"他们想把他的名字重新写回账簿。我说晚一点，等封炉里最后一个人出来再念。他当夜就是这么跟我说的。","after":"账簿前围了一圈人。我念到他的名字，最年轻的矿工答了一声到。谁也没提醒他，那不是他的名字。","gold":780,"iron":8,"reward_choices":["armory_15_3_shoulder_light_0","armory_15_3_belt_light_0","armory_15_3_bracelet_accessory_0"]},
 {"id":"snow_watchfires","region":3,"route":"beacon","kind":"feat","requires":"bridge_letter","chain":"给北坡留一盏灯","step":"1 / 2","name":"给还醒着的人添把火","speaker":"布洛克","brief":"这信上没说他去了哪，只叫我给岗哨留炭。过去我总嫌他不往家里写句好话。今晚我倒想看看，他惦记的是哪两盏火。","after":"有人从塔里下来，把你的名字记在送炭的人后头。北坡夜里没人看得见纸，却能看见刚点亮的火。","gold":380,"iron":6,"metric":"beacon_relight","count":2,"task":"在守烽营复燃 2 处火盆并通关，可累计"},
 {"id":"snow_return_map","region":3,"route":"avalanche","kind":"fragment","requires":"snow_watchfires","chain":"给北坡留一盏灯","step":"2 / 2","name":"风背面的路","speaker":"伊索尔","brief":"北坡有人在雪地上画了四块石头。我认识三块。第四块背后要真有路，咱们就能给过不了冻桥的人留一条活路。","after":"布洛克认得地图边上的字。他说他儿子小时候也把石头画成这样。我们沿着那条线去找，天一亮就出发。","gold":960,"iron":10,"reward_choices":["armory_25_3_boots_light_0","armory_25_3_trousers_light_0","armory_25_3_necklace_accessory_0"]},
 {"id":"abbey_twolights","region":4,"route":"priory","kind":"feat","requires":"priory_ledger","chain":"灯油去了哪里","step":"1 / 2","name":"把两盏灯都留到天亮","speaker":"赫妲","brief":"那批油没有丢。山下的人曾把灯搬到路口，后来祭司的人拿那两处灯台守门。你若能守住它们，我想亲自去看看路。","after":"守在台阶上的人从你那儿看见了灯。有人以为修院忽然想起了他们，我告诉他们，这回是有人冒险才把灯留住的。","gold":470,"iron":7,"metric":"abbey_snuff","count":2,"task":"在百灯修院夺下 2 座灯台并通关，可累计"},
 {"id":"abbey_bell_interval","region":4,"route":"cathedral","kind":"fragment","requires":"abbey_twolights","chain":"灯油去了哪里","step":"2 / 2","name":"没有敲响的那一声","speaker":"赛琳","brief":"那晚的人听见钟响，以为天亮前还有人来接。可塔上根本没有钟。我想知道，他们最后听见的，到底是谁的脚步。","after":"石刻记的是军鼓的间隔。我抄了一份留在灯下。下回有人听见它，不必再坐在路边等一整夜。","gold":1100,"iron":12,"reward_choices":["armory_35_3_shoulder_light_0","armory_35_3_bracelet_accessory_0","armory_35_3_ring_accessory_0"]},
 {"id":"front_hold_wagons","region":5,"route":"supply","kind":"feat","requires":"wagon_manifest","chain":"旗底下的旧账","step":"1 / 2","name":"城门前还有两辆车","speaker":"托兰","brief":"运粮的车都盖了布，我只认得有两辆换过轴，专走重货。真把祭坛的铁运进了城，那些守路的人可就找不回来了。","after":"两辆都扣住了。我掀开布，车底全是从祭坛上拔下来的铁。他们大概没想过，有人会认得自己打过的每一颗钉。","gold":550,"iron":8,"metric":"captured_runner","count":2,"task":"在辎重路截下 2 批军资并通关，可累计"},
 {"id":"front_tomb_name","region":5,"route":"tomb","kind":"fragment","requires":"front_hold_wagons","chain":"旗底下的旧账","step":"2 / 2","name":"旗手不肯剪断的线","speaker":"塞芙伦","brief":"旧徽章是旗手缝在里面的。我问他为什么，他说怕最后谁也认不出这面旗原来守的是哪一道门。我也想知道。","after":"副碑上写的就是那道门。旗手坐下来拆了整晚的线，没把旧徽章扔掉；它往后不用再藏在下面了。","gold":1430,"iron":13,"reward_choices":["armory_45_3_belt_light_0","armory_45_3_necklace_accessory_0","armory_45_3_ring_accessory_0"]},
 {"id":"rift_letters","region":6,"route":"abyss","kind":"lore","requires":"rift_page","chain":"给活着的人留个名字","step":"1 / 2","name":"回信不是写给门的","speaker":"诺雅","brief":"同一封信有两个人说见过。一个在深渊门边，一个进了试炼尽头。若两人都好好地留过字，我就能知道出去的路没被谁凭空画出来。","after":"两份都在。先写的那个人把字留在门边，后到的顺着他的脚印写完了回信。中间隔了多久，谁都没记。","gold":760,"iron":10,"lore":["abyss","ordeal"]},
 {"id":"rift_final_guard","region":6,"route":"ordeal","kind":"rank","requires":"rift_letters","chain":"给活着的人留个名字","step":"2 / 2","name":"留到归队的人都到齐","speaker":"诺雅","brief":"回信上留了两个空位。写信的人说，要等最后一队回来才好填。若这次真有人守得住裂口，我们就能在营地里把名单补完。","after":"有人报错了自己的名字，才发现喊的是没回来的人。我们没让他改口，另外留了一行给他。到你时，我想请你自己签。","gold":1950,"iron":18,"reward_choices":["armory_50_4_shoulder_light_0","armory_50_4_boots_light_0","armory_50_4_ring_accessory_0"]},
 {"id":"altar_sidepath","region":1,"route":"altar","kind":"feat","requires":"forest_marks","name":"给白鹿留一条窄路","speaker":"薇岚","brief":"我小时候走过祭坛边的小路，能绕过正门，下到种树的地方。如今连猎人都忘了。若那条路还在，林子里的人就不用挤过同一扇门。","after":"你回来以后，我把新路标刻低了一点。以前是我站得太高，总以为所有人都看得见。","gold":240,"iron":4,"metric":"detour","count":1,"task":"在白鹿遗坛走一次绕行路线并完成副本"},
 {"id":"citadel_break","region":5,"route":"citadel","kind":"feat","requires":"wagon_manifest","name":"盾牌后头的人","speaker":"塞芙伦","brief":"守将把盾压在门槛上，连自己的人也出不来。我听见里头还有人在敲门。你能让那面盾挪一挪，我们就有机会把他们拉出来。","after":"有个从门里出来的人还穿着那身军服。我没让他脱，只问他坐得稳不稳。他说他好多天没敢坐下了。","gold":620,"iron":8,"metric":"boss_break","count":1,"task":"击破王旗城塞守将的韧性条，并完成副本"}
]

static func for_region(region:int)->Dictionary:
 return RECORDS[region] if region>=0 and region<RECORDS.size() else {}

static func list_for(region:int)->Array[Dictionary]:
 var jobs:Array[Dictionary]=[]
 var lead:=for_region(region)
 if lead.is_empty():return jobs
 jobs.append(lead)
 for book in [EXTRA,CHAINS]:
  for row in book:
   if row.region==region:jobs.append(row)
 return jobs

static func by_id(key:String)->Dictionary:
 for book in [RECORDS,EXTRA,CHAINS]:
  for row in book:
   if row.id==key:return row
 return {}
