"""Extract existing editable repaired HQ skin weights, no change to its source."""
import bpy,numpy as np,hashlib
from pathlib import Path
p=Path(bpy.data.filepath)
assert hashlib.sha256(p.read_bytes()).hexdigest()=="f8edac6cb3a19c7ffca313880c5c383d66dc716fdc1622970f47c378dc352f8b"
o=bpy.data.objects["FAU-000006_HQ"];o.data.calc_loop_triangles()
xyz=np.array([v.co[:] for v in o.data.vertices],np.float32)
tris=np.array([t.vertices[:] for t in o.data.loop_triangles],np.int32)
names=[g.name for g in o.vertex_groups]
w=np.zeros((len(xyz),len(names)),np.float32)
for v in o.data.vertices:
 for g in v.groups:w[v.index,g.group]=g.weight
assert len(names)>=22 and np.all(w.sum(1)>0) and np.isfinite(w).all()
np.savez_compressed(Path(__file__).resolve().parent/"repaired_skin.npz",xyz=xyz,tris=tris,names=np.array(names),weights=w)
print("REPAIRED_HQ_SKIN",len(xyz),len(tris),len(names))
