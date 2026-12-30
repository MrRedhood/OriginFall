import bpy,numpy as np
o=bpy.data.objects['FAU-000019_FP_WEIGHTED_DRAFT'];m=o.data;p=np.array([tuple(v.co) for v in m.vertices]);c=np.array([tuple(x.color)[:3] for x in m.color_attributes['RhinocerosCoat'].data])
x,y,z=p.T
for label,mask in [('body',(y>-.65)&(y<.5)&(z>1.25)),('horn', (y<-1.64)&(z>1.40)&(abs(x)<.19)),('ear',(y<-1.2)&(y>-1.65)&(z>1.48)&(abs(x)>.18)),('muzzle',(y<-2.)&(z<.96))]:
 if mask.any(): print(label,mask.sum(),np.percentile(c[mask],[5,50,95],axis=0),p[mask].min(0),p[mask].max(0))
