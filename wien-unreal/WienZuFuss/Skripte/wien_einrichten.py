# Wien zu Fuß – richtet die Unreal-Welt automatisch ein.
# In Unreal: Werkzeuge (Tools) > Python-Skript ausführen (Execute Python Script...) > diese Datei wählen.
# Vorher: Landschaft aus der Heightmap anlegen (siehe ANLEITUNG.md, Schritt 4).
import os
import unreal

PROJEKT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
QUELLE = os.path.join(PROJEKT, 'Rohdaten')
ZOFF = 395.0  # Unreal-Z 0 = 395 m Seehöhe

asset_tools = unreal.AssetToolsHelpers.get_asset_tools()
mel = unreal.MaterialEditingLibrary
eal = unreal.EditorAssetLibrary
actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
log = unreal.log


def textur_importieren(datei, ziel):
    t = unreal.AssetImportTask()
    t.filename = datei
    t.destination_path = ziel
    t.automated = True
    t.replace_existing = True
    t.save = True
    asset_tools.import_asset_tasks([t])
    return t.imported_object_paths[0] if t.imported_object_paths else None


def farbmaterial(name, farbe, rauheit=0.8):
    pfad = '/Game/Wien/Materialien/' + name
    if eal.does_asset_exist(pfad):
        return eal.load_asset(pfad)
    m = asset_tools.create_asset(name, '/Game/Wien/Materialien', unreal.Material, unreal.MaterialFactoryNew())
    c = mel.create_material_expression(m, unreal.MaterialExpressionConstant3Vector, -300, 0)
    c.set_editor_property('constant', unreal.LinearColor(*farbe, 1.0))
    mel.connect_material_property(c, '', unreal.MaterialProperty.MP_BASE_COLOR)
    r = mel.create_material_expression(m, unreal.MaterialExpressionConstant, -300, 200)
    r.set_editor_property('r', rauheit)
    mel.connect_material_property(r, '', unreal.MaterialProperty.MP_ROUGHNESS)
    mel.recompile_material(m)
    eal.save_asset(pfad)
    return m


# ---------- 1. Bodentextur + Landschaftsmaterial ----------
with unreal.ScopedSlowTask(5, 'Wien: Boden') as st:
    st.make_dialog(True)
    st.enter_progress_frame(1, 'Bodenkarte importieren …')
    tex_pfad = textur_importieren(os.path.join(QUELLE, 'Gelaende', 'wien_bodenkarte_8192.jpg'), '/Game/Wien/Gelaende')
    tex = eal.load_asset(tex_pfad) if tex_pfad else None
    st.enter_progress_frame(1, 'Landschaftsmaterial …')
    if tex and not eal.does_asset_exist('/Game/Wien/Materialien/M_WienBoden'):
        m = asset_tools.create_asset('M_WienBoden', '/Game/Wien/Materialien', unreal.Material, unreal.MaterialFactoryNew())
        lc = mel.create_material_expression(m, unreal.MaterialExpressionLandscapeLayerCoords, -700, 0)
        lc.set_editor_property('mapping_scale', 2016.0)  # 2016 Quads -> UV 0..1 über ganz Wien
        ts = mel.create_material_expression(m, unreal.MaterialExpressionTextureSample, -400, 0)
        ts.set_editor_property('texture', tex)
        mel.connect_material_expressions(lc, '', ts, 'UVs')
        mel.connect_material_property(ts, 'RGB', unreal.MaterialProperty.MP_BASE_COLOR)
        r = mel.create_material_expression(m, unreal.MaterialExpressionConstant, -400, 250)
        r.set_editor_property('r', 0.9)
        mel.connect_material_property(r, '', unreal.MaterialProperty.MP_ROUGHNESS)
        mel.recompile_material(m)
        eal.save_asset('/Game/Wien/Materialien/M_WienBoden')
    boden = eal.load_asset('/Game/Wien/Materialien/M_WienBoden')
    for a in actors.get_all_level_actors():
        if isinstance(a, unreal.LandscapeProxy) and boden:
            a.set_editor_property('landscape_material', boden)
            log('Wien: Landschaftsmaterial gesetzt')

# ---------- 2. Gebäude ----------
fassade = farbmaterial('M_Fassade', (0.78, 0.72, 0.6))
dach = farbmaterial('M_Dach', (0.45, 0.2, 0.13))
ordner = os.path.join(QUELLE, 'Gebaeude')
dateien = sorted(f for f in os.listdir(ordner) if f.lower().endswith('.fbx'))
schon = {a.get_actor_label() for a in actors.get_all_level_actors()}
with unreal.ScopedSlowTask(len(dateien), 'Wien: 218.000 Gebäude importieren') as st:
    st.make_dialog(True)
    for f in dateien:
        if st.should_cancel():
            break
        st.enter_progress_frame(1, f)
        name = os.path.splitext(f)[0]
        pfad = '/Game/Wien/Gebaeude/' + name
        if not eal.does_asset_exist(pfad):
            ui = unreal.FbxImportUI()
            ui.set_editor_property('import_mesh', True)
            ui.set_editor_property('import_as_skeletal', False)
            ui.set_editor_property('import_materials', False)
            ui.set_editor_property('import_textures', False)
            ui.set_editor_property('import_animations', False)
            ui.set_editor_property('mesh_type_to_import', unreal.FBXImportType.FBXIT_STATIC_MESH)
            sd = ui.static_mesh_import_data
            sd.set_editor_property('combine_meshes', True)
            sd.set_editor_property('auto_generate_collision', False)
            sd.set_editor_property('convert_scene', True)
            sd.set_editor_property('import_uniform_scale', 1.0)
            try:
                sd.set_editor_property('build_nanite', True)
            except Exception:
                pass
            t = unreal.AssetImportTask()
            t.filename = os.path.join(ordner, f)
            t.destination_path = '/Game/Wien/Gebaeude'
            t.destination_name = name
            t.automated = True
            t.replace_existing = True
            t.save = False
            t.options = ui
            asset_tools.import_asset_tasks([t])
        sm = eal.load_asset(pfad)
        if not sm:
            unreal.log_warning('Wien: konnte %s nicht importieren' % f)
            continue
        sm.set_material(0, fassade)
        if len(sm.static_materials) > 1:
            sm.set_material(1, dach)
        bs = sm.get_editor_property('body_setup')
        if bs:
            bs.set_editor_property('collision_trace_flag', unreal.CollisionTraceFlag.CTF_USE_COMPLEX_AS_SIMPLE)
        eal.save_asset(pfad)
        if name not in schon:
            a = actors.spawn_actor_from_object(sm, unreal.Vector(0, 0, 0))
            a.set_actor_label(name)
            a.set_folder_path('Wien/Gebaeude')

# ---------- 3. Licht, Himmel, Nebel ----------
def einmal(klasse, ort=unreal.Vector(0, 0, 0)):
    for a in actors.get_all_level_actors():
        if isinstance(a, klasse):
            return a
    return actors.spawn_actor_from_class(klasse, ort)

sonne = einmal(unreal.DirectionalLight, unreal.Vector(0, 0, 5000))
sonne.root_component.set_editor_property('mobility', unreal.ComponentMobility.MOVABLE)
sonne.light_component.set_editor_property('atmosphere_sun_light', True)
einmal(unreal.SkyAtmosphere)
himmel = einmal(unreal.SkyLight)
himmel.root_component.set_editor_property('mobility', unreal.ComponentMobility.MOVABLE)
himmel.light_component.set_editor_property('real_time_capture', True)
einmal(unreal.ExponentialHeightFog)
try:
    einmal(unreal.VolumetricCloud)
except Exception:
    pass

# ---------- 4. Startpunkt (Stephansplatz) und die KI (TU Wien) ----------
start = einmal(unreal.PlayerStart)
start.set_actor_location(unreal.Vector(-6200, 600, (172 - ZOFF) * 100 + 250), False, False)

ki_klasse = unreal.load_class(None, '/Script/WienZuFuss.WienKIRoboter')
if ki_klasse:
    gibt_es = [a for a in actors.get_all_level_actors() if a.get_class() == ki_klasse]
    if not gibt_es:
        ki = actors.spawn_actor_from_class(ki_klasse, unreal.Vector(-25000, 110000, (176 - ZOFF) * 100 + 300))
        ki.set_actor_label('Die KI')
else:
    unreal.log_warning('Wien: C++-Klasse WienKIRoboter fehlt – wurde das Projekt kompiliert?')

# ---------- 5. Kontrolle: liegt die Landschaft richtig? ----------
welt = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
for name, x, y, soll in [('Stephansplatz', -6200, 600, 172), ('Kahlenberg', -297400, -754400, 479), ('Donauinsel', 283500, -230700, 160)]:
    hit = unreal.SystemLibrary.line_trace_single(welt, unreal.Vector(x, y, 200000), unreal.Vector(x, y, -200000),
                                                 unreal.TraceTypeQuery.TRACE_TYPE_QUERY1, False, [], unreal.DrawDebugTrace.NONE, True)
    if hit:
        z = hit.to_tuple()[4].z
        log('Wien-Kontrolle %s: %.0f m Seehöhe (erwartet etwa %d m)' % (name, z / 100 + ZOFF, soll))

unreal.get_editor_subsystem(unreal.LevelEditorSubsystem).save_current_level()
log('Wien zu Fuß: fertig eingerichtet! Drück Play (Alt+P).')
