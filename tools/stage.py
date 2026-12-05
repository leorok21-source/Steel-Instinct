import sys, cv2, numpy as np
src=cv2.imread(sys.argv[1],cv2.IMREAD_UNCHANGED)
assert src is not None
h,w=src.shape[:2]
W,H=1600,900
xx,yy=np.meshgrid(np.linspace(-1,1,W),np.linspace(1,-1,H))
f=np.tan(np.deg2rad(53))
x=xx*f
y=yy*f*H/W
z=np.ones_like(x)
yaw=np.deg2rad(105)
lon=np.arctan2(x*np.cos(yaw)+z*np.sin(yaw),z*np.cos(yaw)-x*np.sin(yaw))
lat=np.arctan2(y,np.sqrt(x*x+z*z))
u=((lon/(2*np.pi)+0.5)*w).astype(np.float32)
v=((0.5-lat/np.pi)*h).astype(np.float32)
img=cv2.remap(src,u,v,cv2.INTER_LINEAR,borderMode=cv2.BORDER_WRAP)
exposure=1.0/max(0.001,float(np.percentile(img,85)))
img=np.maximum(img*exposure,0)
img=np.power(img/(1+img),1/2.2)
vignette=1-0.23*np.minimum(xx*xx+yy*yy,1)
img=np.clip(img*vignette[:,:,None]*255,0,255).astype(np.uint8)
assert cv2.imwrite(sys.argv[2],img,[cv2.IMWRITE_JPEG_QUALITY,91])
