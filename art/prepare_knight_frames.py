"""Register complete, painted sprites. Never detach or rotate limbs."""
from pathlib import Path
import json
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT/'art'/'knight_frames'
OUT=ROOT/'assets'/'knight'

def split(image,columns,rows):
    w,h=image.size
    for i in range(columns*rows):
        x,y=i%columns,i//columns
        yield image.crop((round(x*w/columns),round(y*h/rows),round((x+1)*w/columns),round((y+1)*h/rows)))

def green_to_alpha(im):
    rgb=np.asarray(im.convert('RGB')).astype(float)
    r,g,b=rgb.transpose(2,0,1)
    dominance=g-np.maximum(r,b)
    alpha=np.clip((103.0-dominance)/90.0,0,1)
    alpha[dominance<17]=1
    components,count=ndimage.label(alpha>.12)
    if count:
        sizes=np.bincount(components.ravel());sizes[0]=0
        keep=sizes>8
        removed=~keep[components]
        alpha[removed]=0
    spill=(dominance>15)&(alpha>.0)&(alpha<.965)
    rgb[:,:,1]=np.where(spill,np.minimum(g,np.maximum(r,b)+7),g)
    rgb[alpha<.01]=0
    return Image.fromarray(np.dstack((rgb,alpha*255)).astype(np.uint8))

def soft_additive(im):
    rgb=np.asarray(im.convert('RGB')).astype(float)/255
    # Convert the original black-light image into straight alpha. With the
    # shader's additive blend, this reconstructs the original painted emission.
    alpha=np.max(rgb,axis=2)
    alpha[alpha<.046]=0
    chroma=rgb/np.maximum(alpha[:,:,None],1/255)
    return Image.fromarray(np.clip(np.dstack((chroma,alpha))*255,0,255).astype(np.uint8))

def compose(image, x, floor, height, ox=0,oy=0):
    width=640; canvas_height=420; origin=(218,326)
    k=195.0/height
    s=image.resize((round(image.width*k),round(image.height*k)),Image.Resampling.LANCZOS)
    canvas=Image.new('RGBA',(width,canvas_height))
    canvas.alpha_composite(s,(round(origin[0]-x*k+ox),round(origin[1]-floor*k+oy)))
    return canvas

def pack(name,frames,metadata):
    boxes=[f.getchannel('A').point(lambda a: 255 if a>=16 else 0).getbbox() for f in frames]
    assert all(boxes), name
    box=(min(a[0] for a in boxes)-4,min(a[1] for a in boxes)-4,
         max(a[2] for a in boxes)+4,max(a[3] for a in boxes)+4)
    assert 0<=box[0]<box[2]<=640 and 0<=box[1]<box[3]<=420,(name,box)
    w,h=box[2]-box[0],box[3]-box[1]
    columns=min(6,len(frames));rows=(len(frames)+columns-1)//columns
    atlas=Image.new('RGBA',(w*columns,h*rows))
    for i,cel in enumerate(frames):
        atlas.paste(cel.crop(box),(i%columns*w,i//columns*h))
    atlas.save(OUT/f'{name}.webp',quality=89,method=4)
    metadata[name]=[box[0]-218,box[1]-326,w,h,len(frames),columns]

def separated_parts(image,columns,rows):
    rgba=green_to_alpha(image)
    rgba=np.array(rgba)
    labels,n=ndimage.label(rgba[:,:,3]>22)
    slices=ndimage.find_objects(labels)
    counts=np.bincount(labels.ravel())
    counts[0]=0
    selected=np.argsort(-counts)[:columns*rows]
    assert min(counts[selected])>5000
    def order(i):
        y,x=slices[i-1]
        return (int(((y.stop - 30)/image.height)*rows),x.start)
    for i in sorted(selected,key=order):
        y,x=slices[i-1]
        x0,y0=max(0,x.start-3),max(0,y.start-3)
        x1,y1=min(image.width,x.stop+3),min(image.height,y.stop+3)
        cel=rgba[y0:y1,x0:x1].copy()
        near=ndimage.binary_dilation(labels[y0:y1,x0:x1]==i,iterations=2)
        cel[:,:,3]=np.where(near,cel[:,:,3],0)
        yield Image.fromarray(cel),x0,y0

def main():
    specs=json.loads((SOURCE/'registration.json').read_text())
    metadata={}
    cells={}
    for sheet,config in specs['sheets'].items():
        image=Image.open(SOURCE/(sheet+'.png'))
        src=list(separated_parts(image,config['columns'],config['rows']))
        assert len(src)==len(config['origins'])
        cells[sheet]=[compose(f,v[0]-x,v[1]-y,*v[2:]) for (f,x,y),v in zip(src,config['origins'])]
    idle=cells['swing'][0]
    for clip,keys in specs['clips'].items():
        frames=[idle if key=='rest' else cells[key[0]][key[1]] for key in keys]
        pack(clip,frames,metadata)
    (ROOT/'data'/'knight_motion_bounds.json').write_text(json.dumps(metadata,separators=(',',':'))+'\n')
    icons=('launch','lift','skill','rush','eddy','chase','break','ult','attack','jump','dodge','passive')
    for key,im in zip(icons,split(Image.open(SOURCE/'icons.png'),4,3)):
        im.resize((84,84),Image.Resampling.LANCZOS).save(OUT/f'paint_icon_{key}.webp',quality=90)
    effects=('rise','sweep','drop','drive','gather_in','gather_end','break','ult_wave','ult_burst','guard','hit','falloff')
    for key,im in zip(effects,split(Image.open(SOURCE/'fx.png'),4,3)):
        effect=soft_additive(im)
        box=effect.getbbox()
        assert box, key
        effect=effect.crop(box)
        effect.thumbnail((480,480),Image.Resampling.LANCZOS)
        effect.save(OUT/f'paint_fx_{key}.webp',quality=92,method=4)

if __name__=='__main__':main()
