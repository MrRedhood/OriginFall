"""Original small seamless PBR normal maps for strategy-scale cloth, skin and hair."""
import bpy,math
from math import sin,cos,pi,sqrt

def image_for(kind):
    name='originfall_citizen_'+kind+'_normal_128'
    im=bpy.data.images.get(name)
    if im:return im
    size=128
    im=bpy.data.images.new(name,width=size,height=size,alpha=False,float_buffer=False)
    im.colorspace_settings.name='Non-Color'
    # Seamless periodic derivatives. The normal represents micro relief, not RGB decorative noise.
    def ht(x,y):
        u=x/size;v=y/size
        if kind=='cloth':
            return .11*sin(2*pi*28*u)*cos(2*pi*25*v)+.18*cos(2*pi*12*u)*cos(2*pi*12*v)+.07*sin(2*pi*(5*u+7*v))
        if kind=='hair':
            return .12*sin(2*pi*27*u+sin(2*pi*3*v))+.07*cos(2*pi*(15*u+2*v))+.035*sin(2*pi*6*v)
        return .032*sin(2*pi*17*u+cos(2*pi*7*v))+.025*cos(2*pi*(13*u+11*v))+.018*sin(2*pi*19*v)
    px=[]
    for y in range(size):
        for x in range(size):
            dx=(ht(x+1,y)-ht(x-1,y))*.65;dy=(ht(x,y+1)-ht(x,y-1))*.65
            nx=-dx;ny=-dy;nz=1;ln=sqrt(nx*nx+ny*ny+nz*nz)
            px.extend((.5+.5*nx/ln,.5+.5*ny/ln,.5+.5*nz/ln,1.0))
    im.pixels.foreach_set(px);im.update();im.pack()
    return im

def augment_materials(mats):
    kind_strength={0:('cloth',.24),1:('skin',.13),2:('cloth',.18),3:('cloth',.22),4:('hair',.24),9:('cloth',.20),10:('hair',.22)}
    for idx,(kind,strength) in kind_strength.items():
        mat=mats[idx];nodes=mat.node_tree.nodes;links=mat.node_tree.links
        bs=nodes.get('Principled BSDF')
        tx=nodes.new('ShaderNodeTexImage');tx.image=image_for(kind);tx.interpolation='Linear';tx.extension='REPEAT'
        nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=strength
        links.new(tx.outputs['Color'],nm.inputs['Color']);links.new(nm.outputs['Normal'],bs.inputs['Normal'])

def make_uv(mesh):
    uv=mesh.uv_layers.new(name='UVMap')
    # Dominant-axis projections repeat the small original texture at approximately centimetre scale.
    for face in mesh.polygons:
        n=face.normal;axis=max(range(3),key=lambda i:abs(n[i]))
        axes=[i for i in range(3) if i!=axis]
        for li in face.loop_indices:
            p=mesh.vertices[mesh.loops[li].vertex_index].co
            uv.data[li].uv=(p[axes[0]]*10.0,p[axes[1]]*10.0)
