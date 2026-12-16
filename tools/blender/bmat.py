"""Gemeinsame Bausteine für prozedurale Blender-Materialien (Node-Bäume)."""
import bpy

class NT:
    def __init__(self, mat):
        self.t = mat.node_tree; self.n = self.t.nodes; self.l = self.t.links
        for x in list(self.n): self.n.remove(x)
        self.out = self.n.new('ShaderNodeOutputMaterial'); self.bsdf = self.n.new('ShaderNodeBsdfPrincipled')
        self.l.new(self.bsdf.outputs[0], self.out.inputs[0])
        tc = self.n.new('ShaderNodeTexCoord'); self.co = tc.outputs['Object']

    def node(self, typ, **kw):
        nd = self.n.new(typ)
        for k, v in kw.items(): setattr(nd, k, v)
        return nd

    def inp(self, nd, key, val):
        s = nd.inputs[key]
        if isinstance(val, bpy.types.NodeSocket): self.l.new(val, s)
        elif isinstance(val, tuple) and len(val) == 3 and s.type == 'RGBA': s.default_value = (*val, 1)
        else: s.default_value = val

    def noise(self, scale, detail=4, rough=.55, vec=None, dist=0.0, w=None):
        nd = self.node('ShaderNodeTexNoise'); self.inp(nd, 'Vector', vec or self.co); nd.inputs['Scale'].default_value = scale
        nd.inputs['Detail'].default_value = detail; nd.inputs['Roughness'].default_value = rough; nd.inputs['Distortion'].default_value = dist
        return nd.outputs['Fac']

    def voronoi(self, scale, feature='DISTANCE_TO_EDGE', vec=None):
        nd = self.node('ShaderNodeTexVoronoi'); nd.feature = feature; self.inp(nd, 'Vector', vec or self.co); nd.inputs['Scale'].default_value = scale
        return nd.outputs['Distance']

    def ramp(self, fac, stops):
        nd = self.node('ShaderNodeValToRGB'); self.inp(nd, 'Fac', fac); el = nd.color_ramp.elements
        while len(el) > len(stops): el.remove(el[-1])
        while len(el) < len(stops): el.new(0)
        for e, (p, c) in zip(el, stops):
            e.position = p; e.color = (*c, 1) if len(c) == 3 else (c, c, c, 1) if not isinstance(c, tuple) else c
        return nd.outputs['Color']

    def mix(self, fac, a, b, blend='MIX'):
        nd = self.node('ShaderNodeMix'); nd.data_type = 'RGBA'; nd.blend_type = blend
        socks = [s for s in nd.inputs if s.type == 'RGBA']
        self.inp(nd, 'Factor', fac)
        for s, v in zip(socks, (a, b)):
            if isinstance(v, bpy.types.NodeSocket): self.l.new(v, s)
            else: s.default_value = (*v, 1)
        return [o for o in nd.outputs if o.type == 'RGBA'][0]

    def math(self, op, a, b=None, clamp=False):
        nd = self.node('ShaderNodeMath'); nd.operation = op; nd.use_clamp = clamp
        for i, v in enumerate((a, b)):
            if v is None: continue
            if isinstance(v, bpy.types.NodeSocket): self.l.new(v, nd.inputs[i])
            else: nd.inputs[i].default_value = v
        return nd.outputs[0]

    def maprange(self, v, a, b, c=0., d=1.):
        nd = self.node('ShaderNodeMapRange'); self.inp(nd, 'Value', v)
        for k, x in zip(('From Min', 'From Max', 'To Min', 'To Max'), (a, b, c, d)): nd.inputs[k].default_value = x
        return nd.outputs['Result']

    def dist(self, p):
        nd = self.node('ShaderNodeVectorMath'); nd.operation = 'DISTANCE'; self.l.new(self.co, nd.inputs[0]); nd.inputs[1].default_value = p
        return nd.outputs['Value']

    def sepz(self, axis='Z', vec=None):
        nd = self.node('ShaderNodeSeparateXYZ'); self.l.new(vec or self.co, nd.inputs[0]); return nd.outputs[axis]

    def mapping(self, scale):
        nd = self.node('ShaderNodeMapping'); self.l.new(self.co, nd.inputs['Vector']); nd.inputs['Scale'].default_value = scale; return nd.outputs[0]

    def bump(self, height, strength, dist=.002, normal=None):
        nd = self.node('ShaderNodeBump'); self.inp(nd, 'Height', height); nd.inputs['Strength'].default_value = strength; nd.inputs['Distance'].default_value = dist
        if normal is not None: self.l.new(normal, nd.inputs['Normal'])
        return nd.outputs['Normal']

    def finish(self, color, rough, normal=None, metal=0.0):
        self.inp(self.bsdf, 'Base Color', color); self.inp(self.bsdf, 'Roughness', rough); self.bsdf.inputs['Metallic'].default_value = metal
        if normal is not None: self.l.new(normal, self.bsdf.inputs['Normal'])


