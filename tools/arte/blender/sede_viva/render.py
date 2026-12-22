"""Renderização em grupos de luz, com limpeza de ruído por grupo. Grava EXR lineares."""
import bpy, os, glob
import numpy as np
os.environ["OPENCV_IO_ENABLE_OPENEXR"] = "1"
import cv2, OpenEXR
GRUPOS = ["dia", "lamp", "led", "tela"]

def preparar(cena, larg, alt, amostras, saida):
    r = cena.render; r.engine = "CYCLES"; r.resolution_x, r.resolution_y = larg, alt; r.film_transparent = True; r.use_persistent_data = True
    c = cena.cycles; c.device = "CPU"; c.samples = amostras; c.use_denoising = False; c.use_adaptive_sampling = True; c.adaptive_threshold = float(os.environ.get("LIMIAR", ".035")); c.adaptive_min_samples = 12
    c.max_bounces = 5; c.diffuse_bounces = 2; c.glossy_bounces = 2; c.transmission_bounces = 4; c.caustics_reflective = c.caustics_refractive = False
    c.sample_clamp_indirect = 4; c.sample_clamp_direct = 0; c.seed = 3; r.use_motion_blur = False
    vl = cena.view_layers[0]
    vl.cycles.denoising_store_passes = True
    for g in GRUPOS:
        if g not in [x.name for x in vl.lightgroups]: vl.lightgroups.add(name=g)
    ng = bpy.data.node_groups.new("comp", "CompositorNodeTree"); cena.compositing_node_group = ng
    ng.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    rl = ng.nodes.new("CompositorNodeRLayers"); rl.scene = cena
    go = ng.nodes.new("NodeGroupOutput"); ng.links.new(rl.outputs["Image"], go.inputs[0])
    nomes = [o.name for o in rl.outputs if o.enabled]
    outs = {}
    for g in GRUPOS + ["alfa"]:
        fo = ng.nodes.new("CompositorNodeOutputFile"); fo.directory = saida; fo.file_name = g + "_"
        fo.format.media_type = "IMAGE"; fo.format.file_format = "OPEN_EXR"; fo.format.color_mode = "RGB"; fo.format.color_depth = "16"
        fo.file_output_items.new("RGBA", "a"); 
        if g == "alfa": ng.links.new(rl.outputs["Alpha"], fo.inputs[0]); continue
        d = ng.nodes.new("CompositorNodeDenoise")
        ng.links.new(rl.outputs["Combined_" + g], d.inputs["Image"]); ng.links.new(rl.outputs["Denoising Albedo"], d.inputs["Albedo"]); ng.links.new(rl.outputs["Denoising Normal"], d.inputs["Normal"])
        for n, v in (("Prefilter", os.environ.get("PREF", "Fast")), ("Quality", os.environ.get("QUAL", "High"))):
            d.inputs[n].default_value = v
        ng.links.new(d.outputs[0], fo.inputs[0])
    return nomes

def ler(saida):
    return {g: OpenEXR.File(f"{saida}/{g}_a.exr").channels()["RGB"].pixels.astype(np.float32) for g in GRUPOS + ["alfa"]}

def tom(x, exp=1.0):
    """Curva filmica (ajuste ACES) seguida de sRGB: a mesma conta do sombreador do jogo."""
    x = np.maximum(x * exp, 0)
    y = np.clip((x * (2.51 * x + .03)) / (x * (2.43 * x + .59) + .14), 0, 1)
    return np.where(y <= .0031308, y * 12.92, 1.055 * np.power(np.maximum(y, 1e-8), 1 / 2.4) - .055)

CLIMA = {"manha": (1.0, .55, .7, .5), "tarde": (.55, .95, 1.0, .8), "noite": (.012, 1.25, 1.5, 1.3)}
def compor(r, w, exp=1.0, clube=(.07, .95, .42)):
    x = r["dia"] * w[0] + r["lamp"] * w[1] + r["led"] * np.array(clube) * w[2] + r["tela"] * w[3]
    a = np.clip(r["alfa"][..., :1], 0, 1); y = tom(x, exp)
    return y + (1 - a) * np.array([.02, .05, .045])
def salvar(y, f): cv2.imwrite(f, (np.clip(y, 0, 1)[..., ::-1] * 255).astype("uint8"))
