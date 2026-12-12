# Structure du stand du Blade Shop au kit stud de Ropilot, SANS sa toile : les pans de la toile sont des
# blocs posés par Builders/WorldBuilder/HubStands, parce que le vent les fait bouger (Config/World.Wind).
# À lancer dans le Blender de Ropilot (ropilot_blender_run_python). Façade côté -Y, 18 x 7 studs au sol.
# Le modèle fini va dans ServerStorage/Assets/Props/BladeStallFrame ; son pivot est l'origine d'ici.
m = ropilot.model("BladeStallFrame", px=8, reset=True, studs=(1.0, 1.0), symmetric=False)
m.palette(
    wood=dict(color="#B39A62", noise=0.03, shade=0.16, top=0.12),
    wood_dark=dict(color="#76461C", noise=0.03, shade=0.16, top=0.1),
    wood_light=dict(color="#CDB57E", noise=0.03, shade=0.12, top=0.1),
    orange=dict(color="#FF6A2B", noise=0.02, shade=0.12, top=0.08),
    white=dict(color="#FFF8EC", noise=0.02, shade=0.1),
    stone=dict(color="#C9CED6", noise=0.03, shade=0.14, top=0.1),
    metal=dict(color="#D8DEE9", noise=0.02, shade=0.14, studs=False),
    metal_edge=dict(color="#FFFFFF", noise=0.0, studs=False),
    dark=dict(color="#2A2D3A", noise=0.03, shade=0.1, studs=False),
    gold=dict(color="#FFD23F", noise=0.02, shade=0.12, studs=False),
    red=dict(color="#FF3B4E", noise=0.02, studs=False),
    ember=dict(color="#FF6A2B", noise=0.02, studs=False),
    blue=dict(color="#2E9BFF", noise=0.02, studs=False),
    blue_dark=dict(color="#1F6FD1", noise=0.02, studs=False),
    ink=dict(color="#0B0E1A", noise=0.0, studs=False),
    lamp=dict(color="#FFD23F", glow=True),
)
W, D = 18.0, 7.0
FLOOR = 0.5

# dalle
m.box("slab", size=(W + 0.8, D + 0.8, FLOOR), at=(0, 0, FLOOR / 2), role="stone", chamfer=0.12)
m.box("step", size=(8, 1.2, 0.3), at=(0, -D / 2 - 0.8, 0.15), role="stone", chamfer=0.08)

# comptoir
CY = -2.3
m.box("counter", size=(16.4, 1.8, 3.2), at=(0, CY, FLOOR + 1.6), role="wood")
m.box("counter_skirt", size=(16.8, 2.1, 0.6), at=(0, CY, FLOOR + 0.3), role="wood_dark", chamfer=0.1)
m.box("counter_top", size=(17.4, 2.6, 0.5), at=(0, CY, FLOOR + 3.45), role="wood_light", chamfer=0.14)
for i, x in enumerate((-6.6, -3.3, 0, 3.3, 6.6)):
    m.box("batten%d" % i, size=(0.5, 0.25, 2.7), at=(x, CY - 0.95, FLOOR + 1.9), role="wood_dark")
# écusson du comptoir : deux lames croisées sur un disque
m.prism("crest", radius=1.0, height=0.25, at=(0, CY - 1.15, FLOOR + 1.9), role="orange", sides=8, rot=(90, 0, 0))
m.beam("crest_a", (-0.6, CY - 1.32, FLOOR + 1.3), (0.6, CY - 1.32, FLOOR + 2.5), role="metal", width=0.22, depth=0.12)
m.beam("crest_b", (0.6, CY - 1.32, FLOOR + 1.3), (-0.6, CY - 1.32, FLOOR + 2.5), role="metal", width=0.22, depth=0.12)

# poteaux : avant plus courts, arrière plus hauts (la toile descend vers l'avant)
PX, PYF, PYB = W / 2 - 0.6, -D / 2 + 0.6, D / 2 - 0.6
for side, sx in (("L", -1), ("R", 1)):
    m.box("postF_" + side, size=(1.0, 1.0, 9.6), at=(sx * PX, PYF, FLOOR + 4.8), role="wood_dark", chamfer=0.14)
    m.box("postB_" + side, size=(1.0, 1.0, 11.2), at=(sx * PX, PYB, FLOOR + 5.6), role="wood_dark", chamfer=0.14)
    m.box("footF_" + side, size=(1.5, 1.5, 0.7), at=(sx * PX, PYF, FLOOR + 0.35), role="stone", chamfer=0.12)
    m.box("footB_" + side, size=(1.5, 1.5, 0.7), at=(sx * PX, PYB, FLOOR + 0.35), role="stone", chamfer=0.12)
    m.box("bandF_" + side, size=(1.2, 1.2, 0.4), at=(sx * PX, PYF, FLOOR + 7.2), role="gold")
    # flanc : traverse basse et lisse
    m.box("sideRail_" + side, size=(0.5, D - 2.2, 0.6), at=(sx * PX, 0, FLOOR + 3.3), role="wood")
    m.box("sideRail2_" + side, size=(0.5, D - 2.2, 0.6), at=(sx * PX, 0, FLOOR + 1.6), role="wood")
    m.beam("brace_" + side, (sx * (PX - 0.2), PYF, FLOOR + 8.2), (sx * (PX - 2.6), PYF, FLOOR + 9.75), role="wood_dark", width=0.5, depth=0.5)

# fond : quatre planches horizontales, tons alternés
for i in range(4):
    m.box("back%d" % i, size=(W - 1.6, 0.6, 2.55), at=(0, PYB + 0.1, FLOOR + 1.3 + i * 2.6),
          role="wood" if i % 2 == 0 else "wood_light")
m.box("backTrim", size=(W - 1.2, 0.8, 0.5), at=(0, PYB + 0.1, FLOOR + 10.6), role="wood_dark")

# étagère basse derrière le comptoir + petits objets
SY = PYB - 1.0
m.box("shelf", size=(W - 2.4, 1.5, 0.4), at=(0, SY, FLOOR + 4.3), role="wood_dark")
for i, x in enumerate((-7, 0, 7)):
    m.box("shelfLeg%d" % i, size=(0.5, 1.3, 4.1), at=(x, SY, FLOOR + 2.05), role="wood_dark")
m.box("crateA", size=(1.8, 1.2, 1.3), at=(-6.2, SY, FLOOR + 5.15), role="wood_light", chamfer=0.1)
m.box("crateA_band", size=(1.9, 1.3, 0.3), at=(-6.2, SY, FLOOR + 5.15), role="wood_dark")
m.prism("whet1", radius=0.6, height=0.5, at=(-3.6, SY, FLOOR + 4.75), role="stone", sides=8)
m.prism("whet2", radius=0.45, height=0.4, at=(-3.6, SY, FLOOR + 5.2), role="stone", sides=8)
for i in range(4):
    m.prism("coin%d" % i, radius=0.45, height=0.2, at=(5.6 + (i % 2) * 0.25, SY, FLOOR + 4.6 + i * 0.2), role="gold", sides=8)
m.box("helm", size=(1.4, 1.2, 1.1), at=(2.8, SY, FLOOR + 5.05), role="metal", taper=0.8, chamfer=0.2)
m.box("helm_slit", size=(0.9, 0.15, 0.25), at=(2.8, SY - 0.6, FLOOR + 5.05), role="ink")
m.box("helm_crest", size=(0.25, 1.3, 0.3), at=(2.8, SY, FLOOR + 5.7), role="red")

# râteliers : lames exposées à l'horizontale sur le fond
BY = PYB - 0.45
def blade(name, x0, z, length, width, blade_role, guard_role, grip_role, taper=0.3, edge="metal_edge"):
    m.box(name + "_pommel", size=(0.45, 0.45, 0.55), at=(x0, BY, z), role=guard_role)
    m.box(name + "_grip", size=(1.3, 0.34, 0.4), at=(x0 + 0.85, BY, z), role=grip_role)
    m.box(name + "_guard", size=(0.4, 0.5, max(1.2, width + 0.6)), at=(x0 + 1.7, BY, z), role=guard_role, chamfer=0.08)
    m.box(name + "_blade", size=(length, 0.22, width), at=(x0 + 1.9 + length / 2, BY, z), role=blade_role, axis="x", taper=(1, taper))
    m.box(name + "_edge", size=(length * 0.8, 0.26, 0.12), at=(x0 + 1.9 + length * 0.4, BY, z - width / 2 + 0.1), role=edge)
    for k, dx in enumerate((0.85, 1.9 + length * 0.55)):
        m.box("%s_peg%d" % (name, k), size=(0.3, 0.7, 0.3), at=(x0 + dx, BY + 0.15, z - max(width, 0.4) / 2 - 0.2), role="wood_dark")

blade("katana", -7.6, FLOOR + 8.5, 5.0, 0.5, "metal", "gold", "red", taper=0.45)
blade("cleaver", 0.6, FLOOR + 8.4, 4.2, 1.5, "dark", "metal", "wood_dark", taper=0.85, edge="metal")
blade("ember", -7.6, FLOOR + 6.5, 3.8, 0.9, "ember", "gold", "dark", taper=0.2, edge="gold")
blade("tide", -0.6, FLOOR + 6.5, 3.4, 0.8, "blue", "metal", "blue_dark", taper=0.25)
blade("machete", 4.6, FLOOR + 6.5, 2.6, 1.0, "metal", "wood_dark", "wood", taper=0.6)

# poutres qui portent la toile
m.box("beamF", size=(W + 0.6, 0.7, 0.7), at=(0, PYF, FLOOR + 9.9), role="wood_dark")
m.box("beamB", size=(W + 0.6, 0.7, 0.7), at=(0, PYB, FLOOR + 11.5), role="wood_dark")

# lanternes sous la poutre avant
for side, sx in (("L", -1), ("R", 1)):
    x = sx * 5.2
    m.box("lampRod_" + side, size=(0.15, 0.15, 0.7), at=(x, PYF - 0.1, FLOOR + 9.2), role="dark")
    m.box("lampCap_" + side, size=(0.9, 0.9, 0.25), at=(x, PYF - 0.1, FLOOR + 8.8), role="dark", taper=0.6)
    m.box("lamp_" + side, size=(0.65, 0.65, 0.8), at=(x, PYF - 0.1, FLOOR + 8.3), role="lamp")
    m.box("lampBase_" + side, size=(0.9, 0.9, 0.2), at=(x, PYF - 0.1, FLOOR + 7.85), role="dark")

# à côté du comptoir : enclume sur billot
AX, AY = W / 2 + 2.0, -1.6
m.prism("stump", radius=1.2, height=1.4, at=(AX, AY, 0.7), role="wood_dark", sides=8)
m.box("anvil_base", size=(1.5, 1.0, 0.4), at=(AX, AY, 1.6), role="dark")
m.box("anvil_neck", size=(0.9, 0.7, 0.5), at=(AX, AY, 2.05), role="dark")
m.box("anvil_top", size=(2.4, 1.1, 0.6), at=(AX + 0.1, AY, 2.6), role="dark", chamfer=0.1)
m.box("anvil_horn", size=(1.0, 0.7, 0.45), at=(AX + 1.6, AY, 2.6), role="dark", axis="x", taper=(0.3, 0.3))
m.beam("hammer_h", (AX - 0.9, AY - 0.2, 3.0), (AX + 0.5, AY + 0.2, 3.35), role="wood", width=0.22)
m.box("hammer_head", size=(0.5, 0.9, 0.5), at=(AX + 0.6, AY + 0.25, 3.4), role="metal")

info = m.build()
print(info)
print(m.check())

# joindre par matériau avant l'import (une pièce par matériau)
coll = bpy.data.collections["BladeStallFrame"]
groups = {}
for o in coll.objects:
    key = tuple(sl.material.name if sl.material else None for sl in o.material_slots)
    groups.setdefault(key, []).append(o)
for key, objs in groups.items():
    if len(objs) > 1:
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.join()
    objs[0].name = "BladeStallFrame_" + ("Glow" if "glow" in (key[0] or "") else "Body")
import mathutils
lo = [1e9] * 3; hi = [-1e9] * 3
for o in coll.objects:
    for c in o.bound_box:
        w = o.matrix_world @ mathutils.Vector(c)
        for i in range(3):
            lo[i] = min(lo[i], w[i]); hi[i] = max(hi[i], w[i])
result = {"objects": [(o.name, len(o.data.polygons)) for o in coll.objects], "lo": [round(v, 3) for v in lo], "hi": [round(v, 3) for v in hi]}
print(result)
