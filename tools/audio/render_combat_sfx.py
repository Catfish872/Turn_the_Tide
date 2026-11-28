from pathlib import Path
import subprocess as sp, numpy as np, scipy.signal as sg, sys
from functools import lru_cache
out=Path(sys.argv[1]).resolve();out.mkdir(parents=True,exist_ok=True)
sr=44100
sources={
'R':('Julie Damsgaard / Spring Spring','Various Sound Effects','various-sound-effects-0',lambda n:f'src/spring/{n}.wav'),
'W':('qubodup','Swish - bamboo stick weapon swhoshes','swish-bamboo-stick-weapon-swhoshes',lambda n:f'src/swoshes/swosh-{int(n):02}.flac'),
'H':('Independent.nu (submitted by qubodup)','37 hits/punches','37-hitspunches',lambda n:f'src/independent_nu_ljudbank-hits_and_punches/hit{int(n):02}.mp3.flac'),
'S':('StarNinjas','20 Sword Sound Effects (Attacks and Clashes)','20-sword-sound-effects-attacks-and-clashes',lambda n:f'src/sword - StarNinjas/sword.{n}.ogg'),
'B':('StarNinjas','10 Impact/Shield Blocks','10-impactshield-blocks',lambda n:f'src/impact.{n}.ogg'),
'F':('Kenney','RPG Audio','50-rpg-sound-effects',lambda n:f'src/OGG/{n}.ogg'),
'M':('JaggedStone','Magic Spell SFX','magic-spell-sfx',lambda n:f'magical_{n}.ogg'),
'I':('Kenney','Interface Sounds','interface-sounds',lambda n:f'src/kenney_interfaceSounds/Audio/{n}.ogg'),
'J':('Kenney','85 Short Music Jingles','85-short-music-jingles',lambda n:f'src/jingleSounds_Kenney/OGG/jingles_{n[:-2]}/jingles_{n}.ogg'),
}
# Cue peak, then source/file : offset : layer peak weight : pitch ratio : maximum length in sec.
recipes='''
swing -10 W12:0:1:1.14:.22 S1:.034:.48:1.1:.10
swing_2 -10 W9:0:1:1.20:.22 S5:.027:.43:1.12:.12
swing_3 -9 W17:0:1:1.03:.22 S3:.038:.54:1.02:.16
hit -8 H9:0:1:1:.16 S2:.005:.51:1.14:.13
hit_2 -8 H10:0:1:1.1:.16 S4:.006:.48:1.08:.13
impact_light -10 H14:0:1:1.12:.13 S6:.003:.58:1.28:.11
impact_light_2 -10 H5:0:1:1.18:.12 S1:.005:.53:1.32:.105
impact_light_3 -10 H7:0:1:1.10:.12 S3:.004:.56:1.24:.115
impact_heavy -5 H18:0:1:.75:.26 B2:.004:.68:.88:.27 H10:.017:.52:.53:.21
impact_heavy_2 -5 H15:0:1:.79:.28 B8:.005:.73:.86:.25 H9:.016:.56:.54:.19
impact_guard -7 B5:0:1:1.1:.32 FmetalPot2:.025:.44:1.24:.20
impact_guard_2 -7 B6:0:1:1.04:.32 FmetalPot3:.027:.46:1.13:.22
player_hurt -8 H15:0:1:1.11:.17 Fcloth3:.01:.45:.83:.22 B1:.021:.26:.71:.125
pike -9 W19:0:1:1.31:.16 S6:.036:.78:1.16:.14
air -10 W25:0:1:1.08:.28 M5:.023:.37:1.24:.26
dodge -12 Fcloth2:0:.52:1.35:.18 W27:.026:1:1.25:.25 Ffootstep02:.088:.27:1.04:.12
jump -12 Ffootstep01:0:.53:1.08:.135 W4:.030:.96:1.46:.18
land -11 Ffootstep08:0:1:.78:.24 H31:.006:.35:.78:.18
windup -13 W18:0:1:.71:.33 FdrawKnife2:.046:.46:.82:.25 M3:.085:.36:.72:.30
boss_warn -8 W18:0:.61:1.12:.185 FdrawKnife3:.015:1:1.10:.145 FmetalLatch:.072:.26:1.14:.105
boss -7 M4:0:1:.65:.73 B8:.056:.42:.57:.34
boss_slam -4.5 H20:0:1:.62:.280 Rsmall_rock_impact:.008:.66:.77:.265 Rbreak_stone:.055:.28:.86:.255
boss_break -5 B9:0:1:1.17:.145 FmetalClick:.006:.50:1.24:.095 Rbreak_stone:.026:.53:1.26:.262
shield_cast -9 M6:0:1:1.12:.52 FmetalLatch:.028:.48:1.11:.14
surge -8 W20:0:1:.88:.36 M1:.043:.65:.84:.60 H9:.120:.28:.63:.16
bell -12 FmetalPot3:0:1:1.37:.28 M6:.053:.53:1.27:.57
good -12 JSTEEL10:0:1:1.05:.76
loot_blue -13 JSTEEL03:0:1:1.10:.38
loot_rare -11 JSTEEL12:0:1:1.08:.68 Iconfirmation_002:.017:.21:1.18:.12
spear_lift -9 W10:0:1:1.20:.32 M5:.060:.43:1.30:.42 S3:.079:.46:1.08:.18
pikeheavy -7 W28:0:1:.80:.44 S4:.080:.43:.76:.25 M1:.075:.55:.72:.57
pike_dive -8 W23:0:1:.81:.29 S2:.062:.65:.88:.22 Ffootstep03:.10:.33:.75:.14
tide_dash -9 W26:0:1:1.02:.26 Fcloth3:.016:.4:.95:.24 S5:.041:.43:1.12:.17
eddy_cast -9 W22:0:1:.87:.38 M1:.032:.79:1.18:.62 W17:.154:.41:.99:.30
ritual_cast -8 M4:0:1:.85:.91 M2:.097:.41:.77:.83 W16:.2:.33:.88:.38
sky_chase -9 W21:0:1:1.21:.23 W24:.102:.64:1.25:.21 M3:.075:.45:1.11:.47
tide_break -7 M7:0:1:.84:1.08 W28:.118:.68:.77:.55 B3:.244:.38:.81:.34
repeated_thrust -10 W1:0:1:1.26:.165 S5:.022:.43:1.20:.12
skill_dash -9 W29:0:1:1.06:.29 S4:.058:.44:1.18:.21
skill_eddy -9 M1:0:1:1.20:.53 W22:.020:.69:.83:.41 M6:.10:.28:.85:.38
skill_ultimate -7 M7:0:1:.77:1.38 W28:.114:.5:.68:.63 B7:.52:.39:.76:.53
extract_search -13 Itick_001:.08:.45:.92:.065 Itick_004:.34:.58:1.07:.062 Itick_001:.67:.42:1.24:.060 Itick_002:1.01:.56:1.05:.060 Itick_004:1.24:.33:1.13:.065 Itick_001:1.48:.47:.96:.066
extract_common -14 Iconfirmation_001:0:1:1.05:.19 FmetalClick:.016:.29:1.21:.10
extract_purple -11 JSTEEL05:0:1:1.13:.61 Iconfirmation_002:.035:.31:.96:.17
extract_gold -10 JSTEEL10:0:1:1.15:.81 FhandleCoins2:.079:.21:1.24:.16
extract_red -8 JSTEEL16:0:1:1.06:1.08 M6:.03:.43:1.38:.68 FmetalPot3:.024:.19:1.69:.29
'''
bands={'R':(120,9500),'W':(110,10000),'H':(65,5500),'S':(180,10500),'B':(130,9300),'F':(130,10000),'M':(150,7000),'I':(420,7200),'J':(200,9000)}
@lru_cache(maxsize=None)
def load(code,name):
 path=sources[code][3](name)
 data=sp.check_output(['ffmpeg','-v','error','-i',path,'-ar',str(sr),'-ac','1','-f','f32le','-'])
 return np.frombuffer(data,dtype='<f4').astype(np.float64)
def fade(x,n,start=False):
 if n:
  y=np.sin(np.linspace(0,np.pi/2,n))**2
  if start:x[:n]*=y
  else:x[-n:]*=y[::-1]
doc=['# 《开潮》音效素材来源','','All source recordings are CC0 1.0: https://creativecommons.org/publicdomain/zero/1.0/. No Nexon/Neople assets, game captures, or voices were included. Layer edits by the 《开潮》 project.','','## Source libraries','']
for k,(author,title,page,_) in sources.items():doc.append(f'- **{k}**: {author}, [{title}](https://opengameart.org/content/{page}), CC0 1.0.')
doc+=['','## File manifest','','Every cue was trimmed at onset and tail, faded, EQ-filtered, layered and softly limited, and encoded mono 44.1 kHz Ogg Vorbis Q4. The search sound ends in quiet for a clean loop. Recipe reads: original file @ offset in seconds, relative pre-limiter gain, pitch ratio, trim limit in seconds, and filter band Hz.','','| Cue | Peak dBFS | Duration | Source and edits |','|---|---:|---:|---|']
for line in recipes.splitlines():
 if not line:continue
 key,peak,*layers=line.split();parts=[];src=[]
 if len(sys.argv)>2 and key not in sys.argv[2:]:continue
 for layer in layers:
  fn,offset,amp,pitch,d=layer.split(':');offset,amp,pitch,d=map(float,(offset,amp,pitch,d));c,n=fn[0],fn[1:]
  x=load(c,n)
  if pitch!=1:x=np.interp(np.arange(0,len(x)-1,pitch),np.arange(len(x)),x)
  idx=np.flatnonzero(np.abs(x)>=np.max(np.abs(x))*.012)
  x=x[max(0,idx[0]-round(sr*(.018 if c in 'WMJ' else .004))):idx[-1]+round(.024*sr)][:round(d*sr)].copy()
  h,l=bands[c]
  if c=='H' and pitch<.67:h,l=42,1200
  if c=='R' and key=='boss_slam':h,l=65,4500
  if c=='R' and key=='boss_break':h,l=650,10000
  if key in ('pike','air','dodge','jump') and c=='W':h=310
  x=sg.sosfilt(sg.butter(2,[h,l],btype='bandpass',fs=sr,output='sos'),x)
  fade(x,min(len(x)//4,round(.004*sr)),True)
  fade(x,min(len(x)//3,round((.065 if c in 'JM' else .034)*sr)))
  x*=amp/np.max(np.abs(x))
  parts.append((round(sr*offset),x))
  src.append(f'{c}/{Path(sources[c][3](n)).name} @ {offset:.3f}, {amp:.2f}, {pitch:.2f}, {d:.3f}, {h}–{l}')
 dst=np.zeros(max(t+len(x) for t,x in parts)+round(sr*(.22 if key=='extract_search' else .012)))
 for t,x in parts:dst[t:t+len(x)]+=x
 dst=np.tanh(dst*.88);dst*=10**(float(peak)/20)/np.max(np.abs(dst))
 sp.run(['ffmpeg','-v','error','-y','-ar',str(sr),'-ac','1','-f','f32le','-i','-','-c:a','libvorbis','-q:a','4',str(out/(key+'.ogg'))],input=dst.astype('<f4').tobytes(),check=True)
 print(key,round(len(dst)/sr,3),flush=True)
 doc.append(f"| {key}.ogg | {peak} | {len(dst)/sr:.3f}s | {'; '.join(src)} |")
if len(sys.argv)==2:(out/'CREDITS.md').write_text('\n'.join(doc)+'\n')
