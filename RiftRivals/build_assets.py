from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
import wave
root=Path(__file__).parent/"Assets";rng=np.random.default_rng(42026);N=1536
Y,X=np.mgrid[:N,:N].astype(np.float32)
def noise(n):return np.asarray(Image.fromarray(np.uint8(rng.uniform(0,255,(n,n)))).resize((N,N),Image.Resampling.BICUBIC),dtype=np.float32)/255-.5
pal={'foundry':[(71,81,99),(61,71,91),(54,105,92)],'oasis':[(179,145,91),(144,114,76),(48,112,82)],'frost':[(113,151,177),(79,120,151),(103,174,198)],'reactor':[(102,73,88),(91,57,67),(142,75,64)],'ruins':[(101,129,93),(105,113,86),(61,112,67)]}
for name,colors in pal.items():
 for kind,base in zip(('floor','wall','foliage'),colors):
  a=noise(12)*30+noise(56)*19+noise(256)*12+rng.normal(0,3.4,(N,N));cell=N//4
  if kind!='foliage':
   u=(X+((Y//cell)%2)*cell/2*(kind=='wall'))%cell;v=Y%cell;edge=np.minimum(np.minimum(u,cell-u),np.minimum(v,cell-v));a-=30*(edge<6)+13*(edge<12);a+=13*((edge>=6)&(edge<9))
  else:a+=np.sin(X*.065+noise(32)*4)*7+np.sin(Y*.043+noise(22)*5)*6
  out=np.clip(np.array(base)[None,None,:]+a[:,:,None]*np.array([.94,1,1.06])[None,None,:],0,255).astype(np.uint8);im=Image.fromarray(out);d=ImageDraw.Draw(im)
  if kind=='floor' and name in ('foundry','frost','reactor'):
   for y in range(0,N,cell):
    for x in range(0,N,cell):
     for dx,dy in [(20,20),(cell-20,20),(20,cell-20),(cell-20,cell-20)]:d.ellipse((x+dx-5,y+dy-5,x+dx+5,y+dy+5),fill=tuple(max(0,c-27) for c in base))
  im.save(root/'Textures'/f'{name}_{kind}.png',compress_level=4)
w,h=1920,1080;yy,xx=np.mgrid[:h,:w];r=np.hypot(xx-w*.30,yy-h*.55);a=np.clip(1-r/1200,0,1);st=((xx+yy*1.5)%220<3)*.17;bg=np.stack([14+a*35+st*45,24+a*76+st*70,43+a*96+st*95],axis=2).astype(np.uint8);im=Image.fromarray(bg);d=ImageDraw.Draw(im)
for rad in (220,270,330,440,560):d.ellipse((580-rad,570-rad,580+rad,570+rad),outline=(53,100,127),width=2)
im.save(root/'Textures'/'lobby.png')
colors=[0x4ce3ff,0x93dc5b,0xbb88ff,0xffbf55,0xff7859,0x62f7c0,0xffe080,0xf27eea,0x83adff,0xff9c72]
for i,c in enumerate(colors):
 col=((c>>16)&255,(c>>8)&255,c&255);im=Image.new('RGB',(512,512),(22,32,50));d=ImageDraw.Draw(im);d.ellipse((34,34,478,478),outline=col,width=7);d.polygon([(100,390),(150,270),(362,270),(412,390)],fill=col);d.rounded_rectangle((130,96,382,294),radius=64,fill=col);d.rounded_rectangle((151,150,361,229),radius=26,fill=(18,28,46));d.rounded_rectangle((188,179,324,199),radius=9,fill=(226,250,255));d.rounded_rectangle((196,315,316,362),radius=12,fill=(28,43,63));d.rectangle((231,330,281,345),fill=col)
 if i in (2,8):d.line((170,109,140,39),fill=col,width=15);d.ellipse((126,25,154,53),fill=(235,250,255))
 if i in (1,6):d.rounded_rectangle((65,269,164,353),radius=20,fill=(95,110,130));d.rounded_rectangle((348,269,447,353),radius=20,fill=(95,110,130))
 if i in (5,7):d.ellipse((91,195,145,249),fill=(240,255,255));d.ellipse((367,195,421,249),fill=(240,255,255))
 im.save(root/'Icons'/f'hero{i}.png')
SR=44100
def write(name,a):
 a=(np.clip(a,-1,1)*32767).astype('<i2')
 with wave.open(str(root/'Audio'/f'{name}.wav'),'wb') as f:f.setnchannels(1 if a.ndim==1 else a.shape[1]);f.setsampwidth(2);f.setframerate(SR);f.writeframes(a.tobytes())
def note(n):return 440*2**((n-69)/12)
def synth(t,hz,k):
 p=2*np.pi*hz*t
 return np.sin(p)+.25*np.sin(2*p)+.12*np.sin(3*p) if k==0 else np.sin(p+.55*np.sin(2*p))+.15*np.sin(3*p) if k==1 else np.sin(p)+.27*np.sin(p*1.005)+.22*np.sin(2*p)
def track(name,idx):
 bpm=[112,132,104,118,142,110][idx];beat=60/bpm;dur=beat*96;out=np.zeros((int(dur*SR),2),np.float32);rootnote=[45,40,43,47,42,48][idx];prog=[0,5,3,7,0,8,5,7];scale=[0,3,5,7,10,12,15,17]
 def add(at,data,pan=0.):
  st=int(at*SR);n=min(len(data),len(out)-st)
  if n>0:out[st:st+n,0]+=data[:n]*(1-pan*.45);out[st:st+n,1]+=data[:n]*(1+pan*.45)
 for b in range(96):
  pos=b*beat;base=rootnote+prog[(b//4)%8];t=np.arange(int(.30*SR))/SR;kick=np.sin(2*np.pi*(47*t+40*(1-np.exp(-t*32))/32))*np.exp(-t*19);add(pos,kick*.23)
  if b%4 in (1,3):
   t=np.arange(int(.19*SR))/SR;add(pos,(rng.normal(0,.28,len(t))+np.sin(2*np.pi*175*t)*.30)*np.exp(-t*22)*.19,-.1)
  for s in (0,.5):
   t=np.arange(int(.095*SR))/SR;n=rng.normal(0,1,len(t));n=np.r_[0,np.diff(n)];add(pos+s*beat,n*np.exp(-t*64)*.022,(-1 if s else 1)*.5)
  t=np.arange(int(beat*.92*SR))/SR;env=np.minimum(1,t*35)*np.exp(-t*3);add(pos,synth(t,note(base+(12 if b%8==7 else 0)),0)*env*.13)
  for step in range(2):
   t=np.arange(int(beat*.70*SR))/SR;pitch=base+24+scale[(b*3+step*2+idx)%8];env=np.minimum(1,t*50)*np.exp(-t*8);add(pos+step*.5*beat,synth(t,note(pitch),1)*env*.046,(-1 if step else 1)*.6)
  if b%4==0:
   t=np.arange(int(beat*3.85*SR))/SR;env=np.minimum(1,t*2)*np.minimum(1,(t[-1]-t)*3);add(pos,sum(synth(t,note(base+12+n),2) for n in (0,3,7,12))*env*.019,-.3)
  if b%16>=8:
   t=np.arange(int(beat*.8*SR))/SR;add(pos,synth(t,note(rootnote+36+scale[(b+idx)%8]),1)*np.minimum(1,t*25)*np.exp(-t*5)*.055,.3)
 d=int(.17*SR);out[d:,0]+=out[:-d,1]*.09;out[d:,1]+=out[:-d,0]*.09;f=int(.035*SR);out[:f]*=np.linspace(0,1,f)[:,None];out[-f:]*=np.linspace(1,0,f)[:,None];write(name,np.tanh(out*1.35))
for i,n in enumerate(('lobby','foundry','oasis','frost','reactor','ruins')):track(n,i)
for i in range(10):
 t=np.arange(int((.18+i*.019)*SR))/SR;f=150+i*47;sig=(np.sin(2*np.pi*(f*t+500*(1-np.exp(-t*19))/19))*.7+rng.normal(0,.28,len(t)))*np.exp(-t*(14+i*.7));write(f'gun{i}',sig*.65)
for i,n in enumerate(('click','hit','elim','collect','super','start','win','lose')):
 dur=[.12,.19,.49,.42,.75,.85,1.8,1.3][i];t=np.arange(int(dur*SR))/SR;env=np.minimum(1,t*90)*np.exp(-t/(dur*.34));f=[800,110,75,590,220,330,523,247][i];p=2*np.pi*(f*t+(i-2)*30*t*t);s=(np.sin(p)+.35*np.sin(1.5*p)+.2*np.sin(2*p))*env*.39
 if n in ('hit','elim','super'):s+=rng.normal(0,.22,len(t))*env
 if n in ('win','lose','start','collect'):
  for j,k in enumerate([0,4,7,12] if n!='lose' else [0,-3,-7,-12]):
   st=int(j*dur/5*SR);tt=t[:len(t)-st];s[st:]+=np.sin(2*np.pi*f*2**(k/12)*tt)*np.minimum(1,tt*90)*np.exp(-tt*8)*.18
 write(n,s)
