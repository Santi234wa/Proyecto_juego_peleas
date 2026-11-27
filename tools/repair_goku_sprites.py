from PIL import Image, ImageFilter
from pathlib import Path
from collections import deque
ROOT=Path(__file__).resolve().parents[1]
TEMP=Path('C:/Users/Santiago/AppData/Local/Temp')
JOBS=[
 ('walk','e7d87081-969c-4e2d-b284-7f859dadf348',3,58),
 ('ssj_walk','7f6025fa-303c-436f-a826-027f051fb632',0,85),
 ('idle','3db73889-b6ec-4549-a245-6b4ab9b32f2b',35,125),
 ('ssj_idle','3dd0d1ae-a5f6-4de1-9e56-7d8bf6079cfa',75,150),
 ('hurt','b7a51d94-3919-4041-a86e-cb09846924c3',6,58),
 ('ssj_hurt','92aa590f-7793-46ab-bb9c-9a7afb6b8dbe',70,155),
 ('jump','29a0908c-4f8f-4cbe-9ad4-d9a3fd77d1b0',15,78),
 ('ssj_jump','937129c8-ff10-4e22-9831-317dbafa9a02',70,150),
 ('kamehameha','774a0a58-1bf6-4b62-b617-d22dd06c1816',15,78),
 ('ssj_kamehameha','33e31d6e-912a-433c-8967-100aba3f9c5c',70,150),
]
def component(mask):
 w,h=mask.size; px=mask.load(); seen=set(); groups=[]
 for y in range(h):
  for x in range(w):
   if not px[x,y] or (x,y) in seen: continue
   q=[(x,y)]; seen.add((x,y))
   for a,b in q:
    for dx,dy in ((1,0),(-1,0),(0,1),(0,-1),(1,1),(-1,-1),(1,-1),(-1,1)):
     p=(a+dx,b+dy)
     if 0<=p[0]<w and 0<=p[1]<h and p not in seen and px[p]: seen.add(p); q.append(p)
   groups.append(q)
 out=Image.new('L',(w,h)); op=out.load()
 if groups:
  for p in max(groups,key=len): op[p]=255
 # Fill enclosed gaps without expanding the external silhouette.
 outside=set(); q=deque()
 for x in range(w): q.extend(((x,0),(x,h-1)))
 for y in range(h): q.extend(((0,y),(w-1,y)))
 while q:
  x,y=q.popleft()
  if not(0<=x<w and 0<=y<h) or (x,y) in outside or op[x,y]: continue
  outside.add((x,y)); q.extend(((x+1,y),(x-1,y),(x,y+1),(x,y-1)))
 for y in range(h):
  for x in range(w):
   if (x,y) not in outside: op[x,y]=255
 return out
previews=[]
for name,uid,low,high in JOBS:
 source=Image.open(TEMP/f'codex-clipboard-{uid}.webp').convert('RGBA')
 dest=ROOT/'assets/sprites/goku'/name; dest.mkdir(exist_ok=True)
 prefix='frame_' if name in ('idle','ssj_idle','hurt','ssj_hurt') else name+'_'
 strip=Image.new('RGBA',(68*12,68),(75,145,175,255))
 for i in range(12):
  x,y=i%4,i//4; cell=source.crop((x*256,y*255,(x+1)*256,(y+1)*255))
  mask=Image.new('L',cell.size); mp=mask.load(); cp=cell.load()
  for yy in range(255):
   for xx in range(256):
    r,g,b,a=cp[xx,yy]; v=(r+g+b)//3
    mp[xx,yy]=0 if max(r,g,b)-min(r,g,b)<18 and low<=v<=high else 255
  if name=='walk': mask=mask.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
  if name=='ssj_walk':
   # Restore the thin black outline adjacent to colored foreground only.
   mask=mask.filter(ImageFilter.MaxFilter(5))
  mask=component(mask)
  cell.putalpha(mask); cell=cell.resize((68,68),Image.Resampling.NEAREST)
  cell.putalpha(component(cell.getchannel('A')))
  cell.save(dest/f'{prefix}{i:02d}.png'); strip.alpha_composite(cell,(i*68,0))
 previews.append(strip)
out=Image.new('RGBA',(816,68*len(previews)),(75,145,175,255))
for i,p in enumerate(previews): out.alpha_composite(p,(0,i*68))
out.resize((1632,1360),Image.Resampling.NEAREST).save(ROOT/'tools/goku_review.png')
