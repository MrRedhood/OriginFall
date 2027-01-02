"""Surfaceless GLES3 pbuffer. Real draw/finish timing with synthetic LOD meshes."""
import ctypes as C
import math
import os
import time
import tracemalloc

os.environ.setdefault('EGL_PLATFORM','surfaceless')
egl = C.CDLL('libEGL.so.1')
gl = C.CDLL('libGLESv2.so.2')
P, I, U, S = C.c_void_p, C.c_int, C.c_uint, C.c_char_p


def function(lib, name, result, *args):
    fn = getattr(lib, name)
    fn.argtypes, fn.restype = args, result
    return fn


def attrs(*values):
    return (I*(len(values)+1))(*values,0x3038)


d = function(egl,'eglGetDisplay',P,P)(None)
assert d and function(egl,'eglInitialize',U,P,P,P)(d,None,None)
cfg, n = P(), I()
params = attrs(0x3033,1,0x3040,64,0x3024,8,0x3023,8,0x3022,8)
assert function(egl,'eglChooseConfig',U,P,P,P,I,P)(d,params,C.byref(cfg),1,C.byref(n)) and n.value
surface = function(egl,'eglCreatePbufferSurface',P,P,P,P)(d,cfg,attrs(0x3057,320,0x3056,180))
ctx = function(egl,'eglCreateContext',P,P,P,P,P)(d,cfg,None,attrs(0x3098,3))
assert surface and ctx and function(egl,'eglMakeCurrent',U,P,P,P,P)(d,surface,surface,ctx)
renderer = function(gl,'glGetString',S,U)(0x1F01).decode()
prog = gl.glCreateProgram()
for kind, source in [(0x8B31, b'''#version 300 es
uniform vec2 origin;
uniform int facets;
void main(){
    int k=gl_VertexID/3;
    int corner=gl_VertexID%3;
    float a=6.2831853*float(k+corner-1)/float(facets);
    vec2 p=origin+vec2(gl_InstanceID%4,gl_InstanceID/4)*0.022;
    vec2 v=corner==0 ? vec2(0.) : vec2(cos(a)*0.008,sin(a)*0.016);
    gl_Position=vec4(p+v,0.,1.);
}'''),(0x8B30,b'''#version 300 es
precision mediump float;
out vec4 color;
void main(){color=vec4(.8,.65,.5,1.);}''')]:
    shader = gl.glCreateShader(kind)
    gl.glShaderSource(shader,1,C.byref(S(source)),None)
    gl.glCompileShader(shader)
    ok = I()
    gl.glGetShaderiv(shader,0x8B81,C.byref(ok))
    assert ok.value
    gl.glAttachShader(prog,shader)
gl.glLinkProgram(prog)
gl.glGetProgramiv(prog,0x8B82,C.byref(ok))
assert ok.value
gl.glUseProgram(prog)
origin = gl.glGetUniformLocation(prog,b'origin')
facets = gl.glGetUniformLocation(prog,b'facets')
gl.glViewport(0,0,320,180)
frames = []
staged = evicted = peak = calls = tris = 0
resident = {}
lod_counts = [0,0,0]
offsets = sorted(((i,j) for i in range(-5,6) for j in range(-5,5)), key=lambda t:t[0]**2+(t[1]+.5)**2)
tracemalloc.start()
for frame in range(132):
    start = time.perf_counter_ns()
    x = frame*32
    # Half-open 12,000 m window. Only add/remove boundary columns.
    left, right = (x-6000)//128, (x+5999)//128
    for col in tuple(resident):
        if col < left or col > right:
            evicted += len(resident.pop(col))
    for col in range(left,right+1):
        if col not in resident:
            resident[col] = {z:(col*37+z*19)%16+1 for z in range(-47,47)}
            staged += 94
    peak = max(peak,len(resident)*94)
    gl.glClear(0x4000)
    draws = triangles = visible = 0
    # Restrict visible radius to 640 m and at most 640 instances.
    for dx,dz in offsets:
        col = x//128 + dx
        distance = math.hypot(col*128+64-x, dz*128+64)
        if distance > 640 or visible>=640:
            continue
        level = 0 if distance<128 else 1 if distance<320 else 2
        count = min(resident[col][dz],640-visible)
        faces = (1600,480,160)[level]
        gl.glUniform2f(origin,C.c_float((col*128+20-x)/680),C.c_float((dz*128+20)/680))
        gl.glUniform1i(facets,faces)
        gl.glDrawArraysInstanced(4,0,faces*3,count)
        visible += count
        draws += 1
        triangles += count*faces
        lod_counts[level] += count
    gl.glFinish()
    assert gl.glGetError()==0 and draws<=100 and 0<visible<=640
    if frame>=12:
        frames.append((time.perf_counter_ns()-start)/1e6)
        calls += draws
        tris += triangles
allocation = tracemalloc.get_traced_memory()[1]
tracemalloc.stop()
assert peak<=95*94 and staged-evicted==len(resident)*94 and evicted and all(lod_counts)
pixels = (C.c_ubyte*(320*180*4))()
gl.glReadPixels(0,0,320,180,0x1908,0x1401,pixels)
assert max(pixels[::4])>100 and gl.glGetError()==0
frames.sort()
print('renderer='+renderer)
print(f'PASS frames={len(frames)} p95_ms={frames[113]:.3f} p99_ms={frames[118]:.3f} draws_avg={calls/120:.1f} triangles_avg={tris/120:.1f} python_peak_bytes={allocation} staged={staged} evicted={evicted} peak_batches={peak} failures=0')
function(egl,'eglMakeCurrent',U,P,P,P,P)(d,None,None,None)
function(egl,'eglDestroyContext',U,P,P)(d,ctx)
function(egl,'eglDestroySurface',U,P,P)(d,surface)
function(egl,'eglTerminate',U,P)(d)
