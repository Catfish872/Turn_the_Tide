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
air -10 W25:0:1:1.08:.28 Fcloth3:.018:.38:1.05:.20 S1:.082:.23:1.16:.12
dodge -12 Fcloth2:0:.52:1.35:.18 W27:.026:1:1.25:.25 Ffootstep02:.088:.27:1.04:.12
jump -12 Ffootstep01:0:.53:1.08:.135 W4:.030:.96:1.46:.18
land -11 Ffootstep08:0:1:.78:.24 H31:.006:.35:.78:.18
windup -13 W18:0:1:.80:.29 FdrawKnife2:.044:.45:.93:.19 FclothBelt:.083:.28:.97:.17
boss_warn -8 W18:0:.61:1.12:.185 FdrawKnife3:.015:1:1.10:.145 FmetalLatch:.072:.26:1.14:.105
boss -7 Fcreak2:0:.62:.74:.32 W28:.074:.72:.78:.4 B8:.233:1:.69:.31 Rsmall_rock_impact:.262:.34:.93:.22
boss_slam -4.5 H20:0:1:.62:.280 Rsmall_rock_impact:.008:.66:.77:.265 Rbreak_stone:.055:.28:.86:.255
boss_break -5 B9:0:1:1.17:.145 FmetalClick:.006:.50:1.24:.095 Rbreak_stone:.026:.53:1.26:.262
shield_cast -9 FmetalLatch:0:.59:.88:.18 B5:.035:1:.81:.24 FclothBelt2:.112:.29:.89:.18
surge -8 W20:0:1:.91:.34 W16:.089:.48:.85:.31 H9:.12:.62:.61:.18
bell -12 FmetalPot3:0:.69:1.18:.22 B6:.012:.62:1.1:.16 FmetalLatch:.13:.18:.96:.1
good -10 FdoorClose_2:0:.58:.96:.23 FmetalLatch:.112:1:.93:.21 FclothBelt:.18:.33:.95:.20
loot_blue -13 FmetalClick:0:.46:1.05:.095 FhandleSmallLeather:.013:.73:1.02:.20
loot_rare -11 FmetalLatch:0:.78:1.02:.19 FhandleCoins:.076:.65:1:.23 S6:.091:.34:1.03:.17
spear_lift -9 W10:0:1:1.19:.32 FdrawKnife1:.040:.44:1.07:.15 S3:.079:.53:1.08:.18
pikeheavy -7 W28:0:1:.81:.44 S4:.067:.62:.84:.25 H18:.141:.56:.63:.23
pike_dive -8 W23:0:1:.81:.29 S2:.062:.65:.88:.22 Ffootstep03:.10:.33:.75:.14
tide_dash -9 W26:0:1:1.02:.26 Fcloth3:.016:.4:.95:.24 S5:.041:.43:1.12:.17
eddy_cast -9 W22:0:.76:.88:.35 W17:.107:.53:.94:.28 W25:.238:.65:.84:.33 FclothBelt2:.260:.18:.83:.24
ritual_cast -8 W16:0:.55:.86:.42 FmetalLatch:.089:.32:.78:.19 W20:.148:.56:.72:.47 B3:.324:1:.69:.28 Rsmall_rock_impact:.360:.38:.74:.27
sky_chase -9 W21:0:1:1.21:.23 W24:.10:.64:1.25:.21 S3:.087:.36:1.19:.15 Fcloth1:.12:.30:1.05:.20
tide_break -7 W28:0:.76:.79:.45 H20:.148:1:.60:.28 B3:.157:.57:.85:.34 Rbreak_stone:.187:.31:.94:.31
repeated_thrust -10 W1:0:1:1.26:.165 S5:.022:.43:1.20:.12
skill_dash -9 W29:0:1:1.06:.29 S4:.058:.44:1.18:.21
skill_eddy -9 W22:0:.69:.86:.38 W14:.09:.50:.84:.36 B5:.190:.57:.89:.23 FclothBelt:.24:.22:.89:.2
skill_ultimate -7 W28:0:.64:.69:.55 W20:.113:.57:.77:.45 B7:.325:1:.75:.30 H20:.338:.63:.58:.26 Rbreak_stone:.387:.41:.88:.32
coin_receive -10 FhandleCoins2:0:1:1.03:.30 FhandleCoins:.033:.38:.93:.24 FdropLeather:.117:.20:1.00:.14
ui_click -14 FmetalClick:0:.61:1:.064 FbookPlace2:.009:.43:1.17:.083
ui_confirm -13 FmetalLatch:0:.66:1.02:.13 FbookClose:.022:.37:1.06:.132
ui_cancel -14 FbookFlip3:0:1:1.06:.135 Fcloth2:.015:.42:1.02:.112
'''
bands={'R':(120,9500),'W':(110,10000),'H':(65,5500),'S':(180,10500),'B':(130,9300),'F':(130,10000),}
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
doc+=['','## File manifest','','Every cue was trimmed at onset and tail, faded, EQ-filtered, layered and softly limited, and encoded mono 44.1 kHz Ogg Vorbis Q4. Search itself is silent. Recipe reads: original file @ offset in seconds, relative pre-limiter gain, pitch ratio, trim limit in seconds, and filter band Hz.','','| Cue | Peak dBFS | Duration | Source and edits |','|---|---:|---:|---|']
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
 dst=np.zeros(max(t+len(x) for t,x in parts)+round(sr*.012))
 for t,x in parts:dst[t:t+len(x)]+=x
 dst=np.tanh(dst*.88);dst*=10**(float(peak)/20)/np.max(np.abs(dst))
 sp.run(['ffmpeg','-v','error','-y','-ar',str(sr),'-ac','1','-f','f32le','-i','-','-c:a','libvorbis','-q:a','4',str(out/(key+'.ogg'))],input=dst.astype('<f4').tobytes(),check=True)
 print(key,round(len(dst)/sr,3),flush=True)
 doc.append(f"| {key}.ogg | {peak} | {len(dst)/sr:.3f}s | {'; '.join(src)} |")
if len(sys.argv)==2:(out/'CREDITS.md').write_text('\n'.join(doc)+'\n')
