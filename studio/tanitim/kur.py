import bpy,wave,numpy as np,sys,subprocess,os,re
S=sys.argv[sys.argv.index('--')+1]; OUT=sys.argv[sys.argv.index('--')+2]
TRIM={'koy':(1,3),'aksam':(3,4),'salon':(3,3),'gece':(3,3),'savas':(3,3),'son':(3,15)}
SR=48000; FPS=60; clips=[]; at=0
for c,(a,b) in TRIM.items():
    x=re.search(r'KLIP \w+ (\d+) (\d+)',open(f'{S}/k/{c}.log',encoding='utf8',errors='ignore').read())
    f0,f1=int(x[1])+a,int(x[2])-b; clips.append((c,f0,f1,at)); at+=f1-f0+1
total=at/FPS; end=clips[-1][3]/FPS+.45
print('SURE',round(total,2),[(c,round(t/60,2)) for c,_,_,t in clips])
exec(compile(open(S+'/muzik.py',encoding='utf8').read(),'muzik','exec'),{'__name__':'m'}) if False else None
subprocess.run([bpy.app.binary_path,'-b','--python-exit-code','1','--python',S+'/muzik.py','--',str(total),str(end),S+'/muzik.wav'],check=True)
def rd(p):
    w=wave.open(p); d=np.frombuffer(w.readframes(w.getnframes()),{2:'<i2',4:'<i4'}[w.getsampwidth()]).astype(float)/2**(8*w.getsampwidth()-1)
    return d.reshape(-1,w.getnchannels())[:,:2]
mix=rd(S+'/muzik.wav')*.72
for c,f0,f1,t in clips:
    x=rd(f'{S}/k/{c}/k.wav')[int(f0*SR/FPS):int((f1+1)*SR/FPS)].copy(); n=min(480,len(x)//2)
    x[:n]*=np.linspace(0,1,n)[:,None]; x[-n:]*=np.linspace(1,0,n)[:,None]
    i=int(t*SR/FPS); x=x[:len(mix)-i]; mix[i:i+len(x)]+=x*.5
pk=abs(mix).max(); mix*=min(1,.89/pk); print('SES tepe',round(pk,2),'rms',round(float(np.sqrt((mix**2).mean())),3))
w=wave.open(S+'/mix.wav','wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix*32767).astype('<i2').tobytes()); w.close()
sc=bpy.context.scene; se=sc.sequence_editor_create(); st=se.strips
for c,f0,f1,t in clips:
    p=st.new_image(c,f'{S}/k/{c}/k{f0:08d}.png',1,t+1)
    for i in range(f0+1,f1+1): p.elements.append(f'k{i:08d}.png')
    p.frame_final_duration=f1-f0+1
st.new_sound('ses',S+'/mix.wav',2,1)
r=sc.render; r.resolution_x,r.resolution_y,r.resolution_percentage=1920,1080,100; r.fps=60; r.fps_base=1
sc.frame_start,sc.frame_end=1,at; sc.view_settings.view_transform='Standard'; sc.view_settings.look='None'
sc.sequencer_colorspace_settings.name='sRGB'
if hasattr(r.image_settings,'media_type'): r.image_settings.media_type='VIDEO'
r.image_settings.file_format='FFMPEG'; g=r.ffmpeg; g.format='MPEG4'; g.codec='H264'; g.constant_rate_factor='HIGH'; g.ffmpeg_preset='GOOD'; g.gopsize=60
g.audio_codec='AAC'; g.audio_bitrate=192; g.audio_mixrate=SR; g.audio_channels='STEREO'
r.filepath=OUT; r.use_file_extension=False; bpy.ops.render.render(animation=True)
