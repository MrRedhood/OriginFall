import bpy,itertools
a=[o for o in bpy.data.objects if o.name.endswith('_MASTER')]
assert len(a)==10 and len([o for o in bpy.data.objects if o.type=='MESH'])==70
assert all(i.packed_file for i in bpy.data.images if i.type=='IMAGE' and i.source=='FILE')
for o,p in itertools.combinations(a,2):
 assert any(abs(o.location[i]-p.location[i])>max(o.dimensions[i],p.dimensions[i]) for i in range(2))
print('GALLERY_NON_OVERLAP',len(a), '70 meshes reopened with packed atlas')
