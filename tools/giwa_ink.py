"""Blender 4.5 add-on. Export selected ink meshes in rest pose, including facial deltas."""
bl_info={'name':'Giwa Ink • Toon rig exporter','author':'GiwaBoard','version':(1,1,0),'blender':(4,5,0),'category':'Import-Export'}
import bpy,struct,json,zlib
from pathlib import Path
from bpy_extras.io_utils import ExportHelper
def export(objects,path):
    raw=bytearray()
    table={}
    for ob in sorted(objects,key=lambda x:x.name):
        if 'giwa' not in ob: continue
        me=ob.data
        me.calc_loop_triangles()
        keys=me.shape_keys.key_blocks if me.shape_keys else []
        table[ob['giwa']]=[len(raw),len(me.vertices),len(me.loop_triangles)*3,len(keys)-1 if keys else 0]
        def write(fmt,*data): raw.extend(struct.pack('<'+fmt,*data))
        def xyz(p):return p.x,p.z,-p.y
        for v in me.vertices:write('3f',*xyz(v.co))
        for v in me.vertices:write('3f',*xyz(v.normal))
        for v in me.vertices:
            b=max(v.groups,key=lambda g:g.weight).group
            write('4i',int(ob.vertex_groups[b].name[1:]),0,0,0)
        for v in me.vertices:write('4f',1,0,0,0)
        for face in me.loop_triangles:write('3i',*reversed(face.vertices))
        for name in ('paint','outline'):
            for a in me.attributes[name].data:write('4f',*a.color)
        if keys:
            for key in list(keys)[1:]:
                for i,v in enumerate(me.vertices):write('3f',*xyz(key.data[i].co-v.co))
    if not table: raise ValueError("Select Giwa meshes")
    h=json.dumps([len(raw),table]).encode()
    Path(path).write_bytes(struct.pack('<I',len(h))+h+zlib.compress(raw,9))
class GIWA_OT_export(bpy.types.Operator,ExportHelper):
    bl_idname='export_scene.giwa_ink'
    bl_label='Export Giwa Ink'
    filename_ext='.bin'
    def execute(self,context):
        export(context.selected_objects,self.filepath)
        return {'FINISHED'}
def menu(self,context):self.layout.operator(GIWA_OT_export.bl_idname,text='Giwa Ink (.bin)')
def register():
    bpy.utils.register_class(GIWA_OT_export)
    bpy.types.TOPBAR_MT_file_export.append(menu)
def unregister():
    bpy.types.TOPBAR_MT_file_export.remove(menu)
    bpy.utils.unregister_class(GIWA_OT_export)