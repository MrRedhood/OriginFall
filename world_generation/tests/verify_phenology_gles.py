"""Actual GLES3 raster QA of exact seasonal fragment and wind vertex expressions
on authored original GLB vertices, UVs, indices and embedded textures.
Uses a small offscreen orthographic camera and simple neutral test lighting;
not Godot renderer screenshots and not a physical Android FPS benchmark.
"""
import ctypes as C
import io,json,math,os,pathlib,struct
import numpy as np
from PIL import Image,ImageDraw
os.environ['EGL_PLATFORM']='surfaceless'
egl=C.CDLL('libEGL.so.1');gl=C.CDLL('libGLESv2.so.2')
I=C.c_int;U=C.c_uint;P=C.c_void_p;F=C.c_float
def fn(lib,name,ret,args):
    f=getattr(lib,name);f.restype=ret;f.argtypes=args;return f
def g(name,ret,*args):return fn(gl,name,ret,list(args))
d=fn(egl,'eglGetDisplay',P,[P])(None);assert d
assert fn(egl,'eglInitialize',U,[P,C.POINTER(I),C.POINTER(I)])(d,None,None)
assert fn(egl,'eglBindAPI',U,[U])(0x30A0)
attrs=(I*13)(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3025,24,0x3038)
cfg=P();n=I()
assert fn(egl,'eglChooseConfig',U,[P,C.POINTER(I),C.POINTER(P),I,C.POINTER(I)])(d,attrs,C.byref(cfg),1,C.byref(n)) and n.value
ctx=fn(egl,'eglCreateContext',P,[P,P,P,C.POINTER(I)])(d,cfg,None,(I*3)(0x3098,3,0x3038))
W=336;H=336
surf=fn(egl,'eglCreatePbufferSurface',P,[P,P,C.POINTER(I)])(d,cfg,(I*5)(0x3057,W,0x3056,H,0x3038))
assert ctx and surf and fn(egl,'eglMakeCurrent',U,[P,P,P,P])(d,surf,surf,ctx)
driver=g('glGetString',C.c_char_p,U)(0x1F01).decode()
version=g('glGetString',C.c_char_p,U)(0x1F02).decode()
base=pathlib.Path(__file__).parents[1]
source=(base/'vegetation_wind.gdshader').read_text()
vbody=source.split('void vertex() {',1)[1].split('void fragment()',1)[0].rsplit('}',1)[0]
fbody=source.split('void fragment() {',1)[1].rsplit('}',1)[0]
vs='''#version 300 es
precision highp float;
uniform float plant_bottom,plant_height,flex,response_exponent,flutter,wind_m_s,visual_seconds;
uniform vec2 wind_direction;
uniform bool moving;
uniform mat4 MODEL_MATRIX,MVP;
uniform vec4 INSTANCE_CUSTOM;
layout(location=0) in vec3 point;
layout(location=1) in vec2 texcoord;
layout(location=2) in vec3 normal;
out float instance_leaf_phase;
out vec2 UV;
out vec3 normal_world;
void main(){vec3 VERTEX=point;
'''+vbody+'''
UV=texcoord;normal_world=normal;gl_Position=MVP*vec4(VERTEX,1.0);}
'''
fs='''#version 300 es
precision highp float;
uniform sampler2D base_texture;
uniform vec4 base_color;
uniform float cutoff,roughness_value,metallic_value,canopy_fraction,autumn_amount;
uniform bool cutout,vertex_color,seasonal_canopy,solid_canopy,has_base_texture;
uniform vec3 autumn_pigment;
in float instance_leaf_phase;
in vec2 UV;
in vec3 normal_world;
out vec4 frag;
void main(){vec4 COLOR=vec4(1.0);vec3 ALBEDO;float ROUGHNESS,METALLIC;
'''+fbody+'''
float light=0.68+0.32*abs(dot(normalize(normal_world),normalize(vec3(0.6,0.9,0.4))));
frag=vec4(pow(clamp(ALBEDO*light,0.0,1.0),vec3(1.0/2.2)),1.0);}
'''
def shader(kind,src):
    sh=g('glCreateShader',U,U)(kind);a=C.c_char_p(src.encode())
    g('glShaderSource',None,U,I,C.POINTER(C.c_char_p),P)(sh,1,C.byref(a),None)
    g('glCompileShader',None,U)(sh);ok=I();g('glGetShaderiv',None,U,U,C.POINTER(I))(sh,0x8B81,C.byref(ok))
    if not ok.value:
        b=C.create_string_buffer(8192);g('glGetShaderInfoLog',None,U,I,P,P)(sh,len(b),None,b);raise RuntimeError(b.value.decode())
    return sh
pr=g('glCreateProgram',U)()
for kind,src in [(0x8B31,vs),(0x8B30,fs)]:g('glAttachShader',None,U,U)(pr,shader(kind,src))
g('glLinkProgram',None,U)(pr);ok=I();g('glGetProgramiv',None,U,U,C.POINTER(I))(pr,0x8B82,C.byref(ok));assert ok.value
g('glUseProgram',None,U)(pr)
loc=g('glGetUniformLocation',I,U,C.c_char_p)
def u1(name,val):g('glUniform1f',None,I,F)(loc(pr,name.encode()),val)
def ub(name,val):g('glUniform1i',None,I,I)(loc(pr,name.encode()),int(val))
def u2(name,v):g('glUniform2f',None,I,F,F)(loc(pr,name.encode()),*v)
def u3(name,v):g('glUniform3f',None,I,F,F,F)(loc(pr,name.encode()),*v)
def u4(name,v):g('glUniform4f',None,I,F,F,F,F)(loc(pr,name.encode()),*v)
def matrix(name,m):
    a=np.ascontiguousarray(np.asarray(m,dtype=np.float32).T)
    g('glUniformMatrix4fv',None,I,I,U,P)(loc(pr,name.encode()),1,0,a.ctypes.data)
matrix('MODEL_MATRIX',np.eye(4));ub('moving',False);u1('wind_m_s',0);u1('visual_seconds',0)
u1('flex',.065);u1('response_exponent',2.8);u1('flutter',.014);u2('wind_direction',(1,0))
u4('base_color',(1,1,1,1));ub('vertex_color',False);ub('base_texture',0);ub('has_base_texture',True);ub('solid_canopy',False)
g('glViewport',None,I,I,I,I)(0,0,W,H);g('glEnable',None,U)(0x0B71)
buf=(U*4)();g('glGenBuffers',None,I,C.POINTER(U))(4,buf)
tex=U();g('glGenTextures',None,I,C.POINTER(U))(1,C.byref(tex))
g('glBindTexture',None,U,U)(0x0DE1,tex.value)
for k,v in [(0x2801,0x2601),(0x2800,0x2601),(0x2802,0x812F),(0x2803,0x812F)]:
    g('glTexParameteri',None,U,U,I)(0x0DE1,k,v)
def load_glb(path):
    with open(path,'rb') as f:
        f.read(12);l,t=struct.unpack('<II',f.read(8));data=json.loads(f.read(l));l,t=struct.unpack('<II',f.read(8));binary=f.read(l)
    return data,binary
def accessor(j,b,index):
    a=j['accessors'][index];v=j['bufferViews'][a['bufferView']]
    typ={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]
    n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
    offset=v.get('byteOffset',0)+a.get('byteOffset',0)
    stride=v.get('byteStride',n*np.dtype(typ).itemsize)
    return np.ascontiguousarray(np.ndarray((a['count'],n),dtype=typ,buffer=b,offset=offset,strides=(stride,np.dtype(typ).itemsize)))
def texture_pixels(j,b,material):
    tid=material['pbrMetallicRoughness']['baseColorTexture']['index']
    img=j['images'][j['textures'][tid]['source']]
    v=j['bufferViews'][img['bufferView']];off=v.get('byteOffset',0)
    return np.ascontiguousarray(np.array(Image.open(io.BytesIO(b[off:off+v['byteLength']])).convert('RGBA')))
bindings=json.loads((base/'data/vegetation_motion_bindings.json').read_text())
def geometry(id,stage):
    binding=bindings[id];j,b=load_glb(base/'natural_assets'/binding['pack'])
    n=next(n for n in j['nodes'] if n.get('name')==id+stage)
    parts=[]
    for p in j['meshes'][n['mesh']]['primitives']:
        mat=j['materials'][p['material']]
        parts.append((accessor(j,b,p['attributes']['POSITION']),accessor(j,b,p['attributes']['TEXCOORD_0']),accessor(j,b,p['attributes']['NORMAL']),accessor(j,b,p['indices']).astype(np.uint32),mat,texture_pixels(j,b,mat)))
    return parts
def projection(parts):
    a=np.concatenate([p[0] for p in parts])
    # Model-view with y as up. Keep framing identical for all seasons.
    forward=np.array([.66,.25,.71]);forward/=np.linalg.norm(forward)
    right=np.cross([0,1,0],forward);right/=np.linalg.norm(right)
    up=np.cross(forward,right)
    rot=np.stack([right,up,forward])
    points=a@rot.T
    lo=points.min(0);hi=points.max(0);center=(lo+hi)/2
    span=max(hi[0]-lo[0],hi[1]-lo[1])*.60
    m=np.eye(4);m[:3,:3]=rot
    m[:3,3]=-center
    scale=np.diag([1/span,1/span,1/max(1.,hi[2]-lo[2]),1])
    return scale@m
def render(id,parts,cover,pigment,phase,only_bark=False,forced=False):
    seasonal=bindings[id].get('phenology')=='temperate_deciduous' or forced
    palette={'gold':(1.42,.82,.24),'copper':(1.38,.53,.2),'red':(1.62,.39,.22)}[bindings[id].get('autumn_palette','gold')]
    g('glClearColor',None,F,F,F,F)(.10,.12,.16,1)
    g('glClear',None,U)(0x4100)
    matrix('MVP',projection(parts))
    u1('canopy_fraction',cover);u1('autumn_amount',pigment);u3('autumn_pigment',palette)
    u4('INSTANCE_CUSTOM',(phase,0,0,0))
    for pos,uv,normal,indices,mat,pixels in parts:
        cutout=mat.get('alphaMode')=='MASK'
        if only_bark and cutout:continue
        ub('cutout',cutout);ub('seasonal_canopy',cutout and seasonal)
        u1('cutoff',mat.get('alphaCutoff',.42));u1('roughness_value',.86);u1('metallic_value',0)
        u1('plant_bottom',float(pos[:,1].min()));u1('plant_height',float(np.ptp(pos[:,1])))
        for i,a in enumerate([pos,uv,normal]):
            g('glBindBuffer',None,U,U)(0x8892,buf[i])
            g('glBufferData',None,U,C.c_ssize_t,P,U)(0x8892,a.nbytes,a.ctypes.data,0x88E4)
            g('glEnableVertexAttribArray',None,U)(i)
            g('glVertexAttribPointer',None,U,I,U,U,I,P)(i,a.shape[1],0x1406,0,0,None)
        g('glTexImage2D',None,U,I,I,I,I,I,U,U,P)(0x0DE1,0,0x8C43,pixels.shape[1],pixels.shape[0],0,0x1908,0x1401,pixels.ctypes.data)
        g('glBindBuffer',None,U,U)(0x8893,buf[3])
        g('glBufferData',None,U,C.c_ssize_t,P,U)(0x8893,indices.nbytes,indices.ctypes.data,0x88E4)
        g('glDrawElements',None,U,I,U,P)(0x0004,indices.size,0x1405,None)
    out=np.empty((H,W,4),dtype=np.uint8)
    g('glReadPixels',None,I,I,I,I,U,U,P)(0,0,W,H,0x1908,0x1401,out.ctypes.data)
    err=g('glGetError',U)();assert err==0,hex(err)
    return np.flipud(out).copy()
rows=[]
for id in ['PLT-000001','PLT-000149','PLT-000159','PLT-000155','PLT-000016']:
    p=geometry(id,'_R1')
    summer=render(id,p,1,0,.25)
    autumn=render(id,p,1,1,.25)
    winter=render(id,p,0,1,.25)
    spring_early=render(id,p,.45,0,.25)
    spring_late=render(id,p,.45,0,.75)
    bark=render(id,p,1,0,.25,only_bark=True)
    deciduous=bindings[id].get('phenology')=='temperate_deciduous'
    if deciduous:
        assert np.array_equal(winter,bark),id+' opaque wood exact'
        assert not np.array_equal(summer,winter) and not np.array_equal(summer,autumn),id+' actual visible change'
        assert np.array_equal(spring_early,summer) and np.array_equal(spring_late,winter),id+' stable phase stagger'
    else:
        assert np.array_equal(summer,winter) and np.array_equal(summer,autumn),id+' control unchanged'
    # Performance mode's early vertex branch must ignore both clock and
    # wind deformation while keeping exact seasonal leaf phase. Animated
    # Balanced/Detail still visibly bends the original geometry.
    ub('moving',False);u1('wind_m_s',21);u1('visual_seconds',3.125)
    static_storm=render(id,p,1,0,.25)
    assert np.array_equal(summer,static_storm),id+' static branch independent of wind/time'
    ub('moving',True);u1('wind_m_s',0);u1('visual_seconds',3.125)
    still_animated=render(id,p,1,0,.25)
    assert np.array_equal(summer,still_animated),id+' zero-wind animated branch exact'
    u1('wind_m_s',21);u1('visual_seconds',.75)
    moving_a=render(id,p,1,0,.25)
    u1('visual_seconds',2.1)
    moving_b=render(id,p,1,0,.25)
    assert not np.array_equal(summer,moving_a) and not np.array_equal(moving_a,moving_b),id+' actual wind deformation and clock retained'
    ub('moving',False);u1('wind_m_s',0);u1('visual_seconds',0)
    bg=np.array([26,31,41],dtype=np.uint8)
    # Count changed pixels, directly observed versus reference.
    rows.append({'id':id,'deciduous':deciduous,'summer_winter_changed_pixels':int(np.any(summer!=winter,axis=2).sum()),'summer_autumn_changed_pixels':int(np.any(summer!=autumn,axis=2).sum()),'winter_matches_wood_only':bool(np.array_equal(winter,bark)),'performance_static_matches_summer':bool(np.array_equal(summer,static_storm)),'animated_wind_changed_pixels':int(np.any(moving_a!=moving_b,axis=2).sum())})
    # Each row retains literally the same projection, normals and textures.
    ims=[Image.fromarray(a[:,:,:3]) for a in [summer,autumn,winter]]
    if id=='PLT-000001':
        contact=Image.new('RGB',(W*3,(H+23)*5),(30,32,37));draw=ImageDraw.Draw(contact)
    y=(len(rows)-1)*(H+23)
    for i,img in enumerate(ims):
        contact.paste(img,(i*W,y+23))
        draw.text((i*W+8,y+5),f'{bindings[id]["name"]} · {["summer","autumn","winter"][i]}',fill=(242,242,235))
outpath=pathlib.Path(os.environ.get('PHENOLOGY_QA_DIR',str(base.parent)))
outpath.mkdir(parents=True,exist_ok=True)
contact.thumbnail((1008,1600))
contact.save(outpath/'seasonal_appearance_gles.jpg',quality=90)
report={'renderer':driver,'version':version,'actual_original_glb_geometry_and_textures':True,'actual_shader_expressions':True,'godot_display_renderer':False,'physical_device':False,'results':rows}
(outpath/'phenology-gles.json').write_text(json.dumps(report,indent=2)+'\n')
print('PHENOLOGY_GLES '+json.dumps(report))
