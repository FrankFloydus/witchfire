"""Bake the quiet loop under the seize and crack in the palm-up study."""
from pathlib import Path
import math
import wave
from array import array

RATE = 44100
SECONDS = 4
TAU = math.tau


def chorus(p, pan):
    # Integer cycles keep both ends phase locked. Two detuned voices tug
    # against one another as if the creature were resisting the spell.
    low = math.sin(233*p + .24*math.sin(5*p))
    high = math.sin(349*p + .51*math.sin(4*p + pan*.34))
    rasp = sum(math.sin(n*p + .58*math.sin((i+2)*p + pan*.4))
               for i, n in enumerate((697, 701, 925, 1047, 1394, 1631)))
    wavelet = .7 + .13*math.cos(3*p) + .09*math.sin(7*p + pan*.3)
    return int(15500 * wavelet * (.51*low + .26*high + .057*rasp))


if __name__ == "__main__":
    frames = RATE * SECONDS
    pcm = array("h", (chorus(TAU*i/frames, pan) for i in range(frames) for pan in (-1, 1)))
    with wave.open(str(Path(__file__).with_name("strain.wav")), "wb") as stream:
        stream.setparams((2, 2, RATE, frames, "NONE", "uncompressed"))
        stream.writeframes(pcm.tobytes())
