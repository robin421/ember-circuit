"""Bake original weapon cues with only the Python standard library."""
from pathlib import Path
from random import Random
import math
import struct
import wave

OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
RATE = 22050
WEAPONS = {"cinder": (210, 710), "vale": (510, 1850), "atlas": (66, 280), "nox": (335, 1220)}


def save_cue(name, base, metal, duration, weight):
    random = Random(name)
    samples = bytearray()
    for index in range(round(duration * RATE)):
        t = index / RATE
        sweep = math.sin(math.tau * (base*t - base*0.29*t*t/duration))
        ring = math.sin(math.tau * metal*t) + 0.25*math.sin(math.tau * metal*1.41*t)
        envelope = min(1.0, t*190.0) * math.exp(-5.0*t/duration)
        value = envelope * (weight*sweep + 0.23*ring + 0.2*random.uniform(-1.0, 1.0))
        samples.extend(struct.pack("<h", round(25000*max(-1.0, min(1.0, value)))))
    with wave.open(str(OUTPUT / (name + ".wav")), "wb") as audio:
        audio.setparams((1,2,RATE,0,"NONE","not compressed"))
        audio.writeframes(samples)


if __name__ == "__main__":
    OUTPUT.mkdir(exist_ok=True)
    for id, (base, metal) in WEAPONS.items():
        for move, pitch, length in [("special",1.0,0.21),("special_alt",0.81,0.27),("super",0.63,0.43)]:
            save_cue(id+"-"+move,base*pitch,metal*pitch,length,0.5)
    save_cue("shield",155,1730,0.26,0.32)
    save_cue("roll",125,360,0.20,0.22)
    save_cue("heavy-hit",88,1020,0.25,0.70)
