"""Pack complete original painted cels, keeping registered ground and body axes."""
import json
from pathlib import Path
from PIL import Image
import prepare_knight_frames as sprites

ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'art'/'foe_frames'
OUT=ROOT/'assets'/'foes'
ORIGIN=(477,421)
CW,CH=960,595
def make_cel(f,x,floor,ref):
    ratio=195.0/ref
    im=f.resize((round(f.width*ratio),round(f.height*ratio)),Image.Resampling.LANCZOS)
    at=(round(ORIGIN[0]-x*ratio),round(ORIGIN[1]-floor*ratio))
    assert at[0]>=0 and at[1]>=0 and at[0]+im.width<=CW and at[1]+im.height<=CH,(at,im.size)
    canvas=Image.new('RGBA',(CW,CH))
    canvas.alpha_composite(im,at)
    return canvas

def save_atlas(name,cels):
    parts=[cel.getchannel('A').point(lambda a:255 if a>=24 else 0).getbbox() for cel in cels]
    x0,y0,x1,y1=(min(p[0] for p in parts)-4,min(p[1] for p in parts)-4,max(p[2] for p in parts)+4,max(p[3] for p in parts)+4)
    width,height=x1-x0,y1-y0
    cols=4
    atlas=Image.new('RGBA',(width*cols,height*((len(parts)+cols-1)//cols)))
    for i,cel in enumerate(cels):atlas.paste(cel.crop((x0,y0,x1,y1)),((i%cols)*width,(i//cols)*height))
    atlas.save(OUT/f'{name}.webp',quality=87,method=4)
    metadata[name]=[x0-ORIGIN[0],y0-ORIGIN[1],width,height,len(parts),cols]
metadata={}
for src in sorted(SRC.glob('*.png')):
    image=Image.open(src)
    frames=list(sprites.separated_parts(image,4,2))
    sections=[(src.stem,frames)] if not src.stem.isdecimal() else [(src.stem,frames[:4]),(src.stem+'_alt',frames[4:])]
    for name,cels in sections:
        # Use the same scale for the whole row. Account for very tall raised
        # weapons with the reference median, rather than resizing per frame.
        heights=sorted(f.height-6 for f,x,y in cels[:4])
        scale_ref=max(heights[1],heights[2],int(max(f.width for f,_,_ in cels)*.44))
        result=[]
        for idx,(f,x,y) in enumerate(cels):
            art=f.getbbox()
            assert art,name
            # The location of the lowest supporting pixels anchors the body.
            # Find the median of the wide sole, ignoring trailing sword tips.
            a=f.getchannel('A')
            floor=art[3]-1
            band=a.crop((0,max(0,floor-round(.12*f.height)),f.width,floor+1)).point(lambda n:255 if n>100 else 0)
            low=band.getbbox()
            mid=(low[0]+low[2])*.5 if low else (art[0]+art[2])*.5
            fit=(art[0]+art[2])*.5
            root_x=mid*.73+fit*.27
            result.append(make_cel(f,root_x,floor,scale_ref))
        save_atlas(name,result)
(ROOT/'data'/'foe_frames.json').write_text(json.dumps(metadata,separators=(',',':'))+'\n')
