import bpy, sys
names=['tree','tree_b','tree_c','tree_d','grass','grass','grass','grass']
W=320
img=bpy.data.images.new('m',W*4,W*2,alpha=True)
buf=[0.0]*(W*4*W*2*4)
for i,n in enumerate(names):
    s=bpy.data.images.load(r'C:/Users/User/OneDrive/Desktop/hex-tavern/art/out/kk_%s.png'%n)
    px=list(s.pixels)
    cx=(i%4)*W; cy=(1-i//4)*W
    for y in range(W):
        o=((cy+y)*W*4+cx)*4
        buf[o:o+W*4]=px[y*W*4:(y+1)*W*4]
for k in range(0,len(buf),4):
    a=buf[k+3]
    for c in range(3): buf[k+c]=buf[k+c]*a+0.85*(1-a)
    buf[k+3]=1
img.pixels=buf
img.filepath_raw=r'C:/Users/User/OneDrive/Desktop/hex-tavern/onizleme/kk_sheet.png'
img.file_format='PNG'
img.save()
