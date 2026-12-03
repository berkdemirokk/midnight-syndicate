"""Shared spec of the Barcelona street-name plaques: ids, texts (all invented Catalan street names, none a real
Barcelona street), the plaque size. Imported by build_plaques_tex.py (system python + PIL), build_plaques_bcn.py (Blender)
and place_plaques_bcn.py (layout placement)."""

PLAQUE_W, PLAQUE_H = 0.8, 0.4          # m, the 2:1 texture of 1024 x 512 px
SLAB_T = 0.03                          # plate thickness
FRAME_T = 0.025                        # moulding behind the plate
FRAME_PAD = 0.035                      # moulding overhang on each side
MOUNT_Z = 3.5                          # plate centre above the pavement, m

# id, line 1 (small), line 2 (large), style
PLAQUES = [
    ("mar_blava", "Carrer de la", "Mar Blava", "street"),
    ("gavines", "Passeig de les", "Gavines", "street"),
    ("sant_pere_nou", "Carrer de", "Sant Pere Nou", "street"),
    ("ancora_vella", "Carrer de", "l'Àncora Vella", "street"),
    ("canconers", "Carrer dels", "Cançoners", "street"),
    ("vila_rosa", "Carrer de la", "Vil·la Rosa", "street"),
    ("portic_vell", "Carrer del", "Pòrtic Vell", "street"),
    ("musica_vella", "Carrer de la", "Música Vella", "street"),
    ("maritim_sirena", "Passeig Marítim", "de la Sirena", "promenade"),
]


def asset_id(pid):
    return "sign_bcn_plaque_" + pid


def material_name(pid):
    return "M_BcnPlaque_" + pid
