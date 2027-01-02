"""Offscreen GLES3 proof with actual generated Godot geometry and exact water shader expressions. Neutral test lighting; not Godot screenshots or physical-device measurements."""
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
W=640;H=340
surf=fn(egl,'eglCreatePbufferSurface',P,[P,P,C.POINTER(I)])(d,cfg,(I*5)(0x3057,W,0x3056,H,0x3038))
assert ctx and surf and fn(egl,'eglMakeCurrent',U,[P,P,P,P])(d,surf,surf,ctx)
driver=g('glGetString',C.c_char_p,U)(0x1F01).decode()
version=g('glGetString',C.c_char_p,U)(0x1F02).decode()

base=pathlib.Path(__file__).parents[1]
source=(base/'water_surface.gdshader').read_text()
vbody=source.split('void vertex() {',1)[1].split('void fragment()',1)[0].rsplit('}',1)[0]
fbody=source.split('void fragment() {',1)[1].rsplit('}',1)[0]
vs="""#version 300 es
precision highp float;
uniform mat4 MODEL_MATRIX,VIEW_MATRIX,MVP;
layout(location=0) in vec3 point;
layout(location=1) in vec3 color;
layout(location=2) in vec3 normal;
layout(location=3) in vec2 water_conditions;
out vec2 water_world_xz,UV2;
out vec3 view_point,view_normal,vertex_color;
void main(){vec3 VERTEX=point;
"""+vbody+"""
view_point=(VIEW_MATRIX*MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
view_normal=mat3(VIEW_MATRIX)*normal;vertex_color=color;UV2=water_conditions;
gl_Position=MVP*MODEL_MATRIX*vec4(VERTEX,1.0);}
"""
fs="""#version 300 es
precision highp float;
uniform mat4 VIEW_MATRIX;
uniform float TIME,simulation_seconds,origin_wave_a,origin_wave_b;
uniform int mode;
uniform float sky_reflection_strength,sun_glint_strength;
uniform vec4 sky_reflection_color,sky_reflection_horizon,sun_reflection_color;
uniform vec3 sun_reflection_direction;
in vec2 water_world_xz,UV2;
in vec3 view_point,view_normal,vertex_color;
out vec4 frag;
void main(){
vec3 VERTEX=view_point;vec3 NORMAL=normalize(view_normal);
vec4 COLOR=vec4(vertex_color,1.0);
vec3 EMISSION=vec3(0.0);vec3 ALBEDO=COLOR.rgb;float ROUGHNESS=0.24,METALLIC=0.0;
if(mode==1){
"""+fbody+"""
}
vec3 sun=normalize(mat3(VIEW_MATRIX)*vec3(0.50,0.84,0.25));
float light=0.76+0.24*max(dot(NORMAL,sun),0.0);
float gloss=(mode==2?0.0:0.1*pow(max(dot(NORMAL,sun),0.0),4.0)*(1.0-ROUGHNESS));
frag=vec4(clamp(ALBEDO*light+gloss+EMISSION,0.0,1.0),1.0);}
"""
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

g('glViewport',None,I,I,I,I)(0,0,W,H)
g('glEnable',None,U)(0x0B71)
g('glDepthFunc',None,U)(0x0203)
buf=(U*4)();g('glGenBuffers',None,I,C.POINTER(U))(4,buf)
def camera(chunks):
    coords=[]
    for c in chunks:
        a=np.asarray(c['water'],dtype=float)
        if len(a): coords.append(a[:,:3]+[c['origin'][0],0,c['origin'][1]])
    c=np.concatenate(coords);target=np.array([128.,np.median(c[:,1]),64.])
    forward=np.array([0.,.93,.367]);forward/=np.linalg.norm(forward)
    right=np.cross([0,1,0],forward);right/=np.linalg.norm(right)
    up=np.cross(forward,right);rot=np.stack([right,up,forward])
    eye=target+forward*180.
    view=np.eye(4);view[:3,:3]=rot;view[:3,3]=-rot@eye
    # Orthographic view, negative camera z in front, actual 256m pair.
    m=np.diag([1/140.,1/(140.*H/W),-1/750.,1.]);return view,m@view
def render(chunks,mode,time,view,mvp):
    matrix('VIEW_MATRIX',view);matrix('MVP',mvp);u1('TIME',time);u1('simulation_seconds',-1.0);u1('origin_wave_a',0.0);u1('origin_wave_b',0.0)
    g('glClearColor',None,F,F,F,F)(.12,.18,.24,1)
    g('glClear',None,U)(0x4100)
    for c in chunks:
        model=np.eye(4);model[:3,3]=[c['origin'][0],0,c['origin'][1]]
        matrix('MODEL_MATRIX',model)
        for feature in ('ground','water'):
            raw=np.asarray(c[feature],dtype=np.float32)
            if not len(raw):continue
            if feature=='ground':
                indices=np.asarray(c['ground_indices'],dtype=np.int32)
                raw=raw[indices]
                n=np.cross(raw[2::3,:3]-raw[0::3,:3],raw[1::3,:3]-raw[0::3,:3])
                n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-8)
                normal=np.repeat(n,3,axis=0)
                conditions=np.zeros((len(raw),2),dtype=np.float32)
                ub('mode',2)
            else:
                normal=np.asarray(c['water_normals'],dtype=np.float32)
                conditions=np.asarray(c['water_conditions'],dtype=np.float32)
                assert conditions.shape==(len(raw),2)
                ub('mode',mode)
            # ub() is for GL integer uniform; mode can be 0,1,2 (explicit).
            g('glUniform1i',None,I,I)(loc(pr,b'mode'),2 if feature=='ground' else mode)
            for i,vs in enumerate([raw[:,:3],raw[:,3:],normal,conditions]):
                a=np.ascontiguousarray(vs,dtype=np.float32)
                g('glBindBuffer',None,U,U)(0x8892,buf[i])
                g('glBufferData',None,U,C.c_ssize_t,P,U)(0x8892,a.nbytes,a.ctypes.data,0x88E4)
                g('glEnableVertexAttribArray',None,U)(i)
                g('glVertexAttribPointer',None,U,I,U,U,I,P)(i,2 if i==3 else 3,0x1406,0,0,None)
            g('glDrawArrays',None,U,I,I)(0x0004,0,len(raw))
    out=np.empty((H,W,4),dtype=np.uint8)
    g('glReadPixels',None,I,I,I,I,U,U,P)(0,0,W,H,0x1908,0x1401,out.ctypes.data)
    assert g('glGetError',U)()==0
    return np.flipud(out).copy()
meshpath=pathlib.Path(os.environ['WATER_QA_JSON'])
fixtures=json.loads(meshpath.read_text())
contact=Image.new('RGB',(W*4,(H+25)*len(fixtures)),(30,32,37));draw=ImageDraw.Draw(contact)
rows=[]
for i,f in enumerate(fixtures):
    view,mvp=camera(f['chunks'])
    static=render(f['chunks'],0,0,view,mvp)
    still=render(f['chunks'],0,3,view,mvp)
    t0=render(f['chunks'],1,0,view,mvp)
    t3=render(f['chunks'],1,3,view,mvp)
    delta=np.max(np.abs(t3.astype(np.int16)-t0.astype(np.int16)),axis=2)
    detail=np.max(np.abs(t0.astype(np.int16)-static.astype(np.int16)),axis=2)
    assert np.array_equal(static,still),f["kind"]+" low unchanged"
    far_view=view.copy();far_view[2,3]-=1000.0
    far0=render(f['chunks'],0,0,far_view,mvp)
    far3=render(f['chunks'],1,3,far_view,mvp)
    assert np.max(np.abs(far0.astype(np.int16)-far3.astype(np.int16)))<=1,f["kind"]+" far detail faded"
    if f["kind"]=="sea ice":
        assert np.array_equal(static,t0) and np.array_equal(t0,t3),f["kind"]+" fully calm"
    else:
        assert int(np.count_nonzero(delta))>1000,f["kind"]+" no meaningful visible change"
        assert int(delta.max())<48,f["kind"]+" excessive contrast"
    # Same actual water mesh/geometry/camera, now give the added sky
    # reflection nonzero daytime uniforms. Disable after each comparison.
    u1("sky_reflection_strength",.62)
    u4("sky_reflection_color",(.52,.72,.92,1))
    u4("sky_reflection_horizon",(.65,.77,.90,1))
    u3("sun_reflection_direction",(0,.75,-.66))
    u4("sun_reflection_color",(1,.93,.81,1))
    u1("sun_glint_strength",.68)
    reflected=render(f['chunks'],1,0,view,mvp)
    u1("sky_reflection_strength",0)
    u1("sun_glint_strength",0)
    reflection_delta=np.max(np.abs(reflected.astype(np.int16)-t0.astype(np.int16)),axis=2)
    if f["kind"]=="sea ice":
        assert np.array_equal(t0,reflected),"sea ice reflection disabled"
    else:
        assert int(np.count_nonzero(reflection_delta))>1000,"sky reflection visibly changes liquid"
    for j,(image,label) in enumerate([(static,'static'),(t0,'animated t=0'),(t3,'animated t=3s'),(reflected,'analytic sky + sun')]):
        top=i*(H+25)
        contact.paste(Image.fromarray(image[:,:,:3]),(j*W,top+25))
        draw.text((j*W+8,top+5),f["kind"]+" / "+label,fill=(240,240,240))
    rows.append({"kind":f["kind"],"landform":f["landform"],"actual_water_vertices":sum(len(c["water"]) for c in f["chunks"]),"animated_vs_static_changed_pixels":int(np.count_nonzero(detail)),"time_change_pixels":int(np.count_nonzero(delta)),"max_time_channel_delta":int(delta.max()),"static_time_invariant":True,"far_detail_faded":True,"analytic_sky_changed_pixels":int(np.count_nonzero(reflection_delta)),"analytic_sky_max_channel_delta":int(reflection_delta.max())})
out=pathlib.Path(os.environ['WATER_QA_DIR']);out.mkdir(parents=True,exist_ok=True)
contact.thumbnail((1800,1600));contact.save(out/'water_comparison_gles.jpg',quality=94)
report={"renderer":driver,"version":version,"actual_godot_generated_meshes":True,"exact_shader_expressions":True,"neutral_test_lighting":True,"godot_display_renderer":False,"physical_device":False,"results":rows}
(out/'water_gles_report.json').write_text(json.dumps(report,indent=2)+'\n')
print('WATER_GLES '+json.dumps(report))
