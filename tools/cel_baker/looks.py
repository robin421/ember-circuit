"""Original costume sheet for every fighter, written from tools/roster_lore.py.

Each entry names generic parts that tools/cel_baker/draw.py knows how to
draw.  Keep designs grounded in the fighter's own story and never model one
on an existing game character.
"""

LOOKS = {
    # Oakland dock boxer who drives a forklift: hi-vis bib overalls.
    "cinder": dict(
        skin="c8875a", hair="2a2026", hair_style="crop", eyes="3f6fb8", brows="thick",
        face=dict(jaw="square", beard="stubble", mouth="smirk"),
        top="tank", top_col="3a3d46", outer="overalls", outer_col="e2702c",
        bottom="pants", bottom_col="e2702c", feet="work_boot", feet_col="7a5232",
        hands="tape", hand_col="efe8da", trim="d9e1e6",
        extras=["hivis", "wristband"],
    ),
    # Arctic drill instructor: compression suit, knee pads, stopwatch.
    "vale": dict(
        skin="e8c0a6", hair="ece4cf", hair_style="bob_undercut", eyes="4cb8cc", brows="thin",
        face=dict(jaw="pointed", mouth="lips", lips="b85a64"),
        top="longsleeve", top_col="35475c", panel_col="bfe2ee",
        bottom="pants", bottom_col="27313e", feet="boot", feet_col="1d232b",
        hands="fingerless", hand_col="1f2630", trim="bfe2ee",
        extras=["kneepads", "stopwatch", "side_panels"],
    ),
    # Mountain jujutsu master: keikogi, wide hakama, rope belt, grey beard.
    "atlas": dict(
        skin="d39b70", hair="cfccc4", hair_style="topknot", eyes="4a4650", brows="heavy",
        face=dict(jaw="heavy", beard="full", mouth="flat"),
        top="gi", top_col="ebe2cf", lapel_col="2f3b5e",
        bottom="hakama", bottom_col="2f3b5e", feet="wrap", feet_col="d8ccb0",
        hands="bare", trim="c8a96a",
        extras=["rope_belt"],
    ),
    # Sleepless Carpathian noble: waistcoat, cravat, low ribboned tail.
    "nox": dict(
        skin="eadad4", hair="1b1722", hair_style="low_tail", eyes="9a66e0", brows="thin",
        face=dict(jaw="pointed", mouth="smirk", dark_circles=True),
        top="waistcoat", top_col="f1eeea", vest_col="4c2453",
        bottom="pants", bottom_col="1f1b26", feet="dress", feet_col="141018",
        hands="bare", trim="c9a3e6",
        extras=["cravat", "ribbon"],
    ),
    # Accra coast boxer: kente-band trunks, gloves, high boxing boots.
    "kofi": dict(
        skin="6e4230", hair="17151c", hair_style="fade", eyes="3c2a20", brows="thick",
        face=dict(jaw="square", beard="goatee_short", mouth="grin"),
        top="bare", bottom="trunks", bottom_col="1f6b48",
        feet="boxing_boot", feet_col="f0ece2", hands="boxing", hand_col="e8b034",
        trim="f2c14e", extras=["kente", "mouthguard_none"],
    ),
    # Bangkok night-market champion: Thai-style shorts, armbands, wraps.
    "suri": dict(
        skin="b5784f", hair="28222d", hair_style="high_bun", eyes="5a3a22", brows="arched",
        face=dict(jaw="round", mouth="grin"),
        top="crop", top_col="c8352d", bottom="muay", bottom_col="d33a30",
        feet="wrap", feet_col="ece4d4", hands="tape", hand_col="efe8da",
        trim="f2c04e", extras=["armbands"],
    ),
    # Rooftop dojang coach: white uniform with dark V collar, whistle.
    "jin": dict(
        skin="d8a27c", hair="232838", hair_style="side_part", hair_tip="3b78e0", eyes="2c2c40", brows="thick",
        face=dict(jaw="square", mouth="flat"),
        top="dobok", top_col="f3f4f7", lapel_col="1b1e26",
        bottom="wide", bottom_col="f3f4f7", feet="bare", hands="bare", trim="1b1e26",
        extras=["whistle", "obi_black"],
    ),
    # Sanda champion and square-dance leader: perm, vest, tied jacket, ribbon.
    "mei": dict(
        skin="d8a27e", hair="2e2a30", hair_style="perm", eyes="6a3a26", brows="arched",
        face=dict(jaw="round", mouth="lips", lips="c0404c"),
        top="tank", top_col="d9443e", bottom="track", bottom_col="23242c",
        feet="sneaker", feet_col="f2f2f2", hands="fingerless", hand_col="d9443e",
        trim="f2c94c", extras=["tied_jacket", "silk_ribbon"],
    ),
    # Okinawa shore karateka: sleeveless faded gi, rolled pants, shell cord.
    "akira": dict(
        skin="c98d62", hair="8a6844", hair_style="tousled", eyes="3a2a22", brows="angry",
        face=dict(jaw="square", mouth="smirk"),
        top="gi_sleeveless", top_col="2c3e66", lapel_col="22304f",
        bottom="rolled", bottom_col="ecebe4", feet="bare", hands="tape", hand_col="e8e2d2",
        trim="6b4a2e", extras=["obi_brown", "shells"],
    ),
    # Tokyo office worker: shirt, loosened tie, glasses, judo belt over slacks.
    "ren": dict(
        skin="e0b08e", hair="1c1c22", hair_style="neat", eyes="2a2a30", brows="thick",
        face=dict(jaw="heavy", mouth="flat", glasses="rect"),
        top="shirt", top_col="f4f4f6", tie_col="2c3f8c",
        bottom="pants", bottom_col="3a3e48", feet="dress", feet_col="18181c",
        hands="bare", trim="1a1a1e", extras=["tie", "obi_black"],
    ),
    # Night-market satay cook, silat stylist: batik hip wrap, long braid.
    "ayu": dict(
        skin="b07a58", hair="2a2633", hair_style="braid", eyes="d89a2c", brows="thin",
        face=dict(jaw="pointed", mouth="lips", lips="8a3a50"),
        top="longsleeve", top_col="25222d", bottom="wide", bottom_col="25222d",
        feet="bare", hands="bare", trim="9a5ad8", extras=["batik_wrap", "cat_clips"],
    ),
    # Neon jeepney driver: loud open shirt, rolled jeans, high-tops.
    "rafa": dict(
        skin="a8744f", hair="2e2432", hair_style="undercut", hair_tip="4aa8ff", eyes="3a5aa0", brows="thin",
        face=dict(jaw="pointed", mouth="grin"),
        top="open_shirt", top_col="f1b532", under_col="f4f4f4",
        bottom="rolled", bottom_col="3b5a8c", feet="hightop", feet_col="d8403a",
        hands="fingerless", hand_col="3a2a22", trim="d8403a", extras=["jeepney_stripes"],
    ),
    # Busan ice hauler, ssireum wrestler: tank, satba belt, rubber boots.
    "dae": dict(
        skin="cb996c", hair="24282e", hair_style="buzz", eyes="40342a", brows="thick",
        face=dict(jaw="heavy", beard="mustache", mouth="grin"),
        top="tank", top_col="ecebe6", bottom="shorts", bottom_col="2a3550",
        feet="rubber", feet_col="f0c232", hands="bare", trim="c8342e", extras=["satba"],
    ),
    # Parisian savate stylist: striped top, beret, scarf, savate shoes.
    "celine": dict(
        skin="eabb9e", hair="8c3a2c", hair_style="bob", eyes="3a8a5a", brows="arched",
        face=dict(jaw="pointed", mouth="lips", lips="c03a4a"),
        top="longsleeve", top_col="f3f3f5", stripe_col="24315c",
        bottom="pants", bottom_col="1d1e26", feet="savate", feet_col="16161c",
        hands="bare", trim="c8323c", extras=["breton", "beret", "neck_scarf"],
    ),
    # Murano glass artisan: blouse, leather half apron, goggles, one long glove.
    "bianca": dict(
        skin="e8b496", hair="6a3a24", hair_style="low_bun", eyes="5a7aa0", brows="thin",
        face=dict(jaw="pointed", mouth="lips", lips="b8606c"),
        top="shirt", top_col="f1e7d6", bottom="pants", bottom_col="3a3a46",
        feet="boot", feet_col="4a3428", hands="bare", hand_col="c49a64",
        trim="2f6f74", extras=["apron", "goggles", "work_glove"],
    ),
    # Rio beach capoeirista: crop top, white abada pants, cord belt, headwrap.
    "luana": dict(
        skin="8b5436", hair="241612", hair_style="curls", eyes="4a2a18", brows="arched",
        face=dict(jaw="round", mouth="grin"),
        top="crop", top_col="2a9a58", bottom="abada", bottom_col="f2efe8",
        feet="bare", hands="bare", trim="f2c94c", extras=["cord_belt", "headwrap"],
    ),
    # Dakar laamb champion: wrapped cloth, leather amulets, cowrie necklace.
    "amadou": dict(
        skin="5a3424", hair="18151a", hair_style="buzz", eyes="2a1e18", brows="angry",
        face=dict(jaw="square", mouth="flat"),
        top="bare", bottom="loin_wrap", bottom_col="34468a", pattern_col="efe7da",
        feet="bare", hands="bare", trim="6b4a2e", extras=["amulets", "cowries"],
    ),
    # Cairo history buff: linen overshirt, sash, desert boots, trimmed beard.
    "tariq": dict(
        skin="ad744e", hair="221c26", hair_style="wave", eyes="5a3a1e", brows="thick",
        face=dict(jaw="square", beard="trim", mouth="smirk"),
        top="open_shirt", top_col="dcc79c", under_col="1e1c22",
        bottom="wide", bottom_col="2d3e66", feet="boot", feet_col="a8804c",
        hands="tape", hand_col="e8e0cc", trim="c8342e", extras=["waist_sash"],
    ),
    # Wheat-field sambo fighter: jacket with embroidered trim, braid crown.
    "olga": dict(
        skin="e3b696", hair="e2b84c", hair_style="braid_crown", eyes="3a6ab8", brows="arched",
        face=dict(jaw="round", mouth="lips", lips="c04a4e"),
        top="kurtka", top_col="2d5fb0", lapel_col="d23a3a",
        bottom="shorts", bottom_col="2d5fb0", feet="wrestling", feet_col="c8342e",
        hands="bare", trim="f2f2f2", extras=["embroidery", "obi_blue"],
    ),
    # Masked luchador with a chili-flame mask and tights.
    "mateo": dict(
        skin="c48562", hair="2a9d78", hair_style="mask", eyes="f2cc40", brows="thick",
        face=dict(jaw="square", mouth="grin", mask="2a9d78", mask_trim="d94848"),
        top="bare", bottom="tights", bottom_col="2a9d78",
        feet="wrestling", feet_col="d94848", hands="tape", hand_col="f2f2f2",
        trim="f2cc40", extras=["chili_flames"],
    ),
    # Final boss: long ember-seamed coat, gauntlets, swept burning hair.
    "ember": dict(
        skin="c48c6c", hair="fca82c", hair_style="swept", hair_tip="ff5a26", eyes="ffd24a", brows="angry",
        face=dict(jaw="pointed", mouth="smirk", glow_eyes=True),
        top="coat", top_col="3a0f16", under_col="1e1418",
        bottom="pants", bottom_col="1a1216", feet="boot", feet_col="22181c",
        hands="gauntlet", hand_col="2a2228", trim="ff7a2a", extras=["ember_seams"],
    ),
}

# Runtime accent colour used for UI and effects (mirrors ui/fighter_art.gd).
ACCENTS = {
    "cinder": "ffc06a", "vale": "70efe8", "atlas": "eaa467", "nox": "e38afa", "kofi": "6ce09a",
    "suri": "f5aa5c", "jin": "7cc8ff", "mei": "ff8078", "akira": "c792f5", "ren": "7ea8ff",
    "ayu": "6de8be", "rafa": "7cb6ff", "dae": "ebca6e", "celine": "f786b6", "bianca": "a6d8ff",
    "luana": "ffd25c", "amadou": "f59668", "tariq": "f2be66", "olga": "f77c88", "mateo": "5eeeb8",
    "ember": "ff5c38",
}
