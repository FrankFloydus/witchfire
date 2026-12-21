"""Rebuild the Rimebind and shared Frozen cues with NumPy and SciPy."""
from pathlib import Path

import numpy as np
from scipy.io.wavfile import write
from scipy.signal import butter, sosfilt

RATE = 24000
ROOT = Path(__file__).resolve().parents[1]
RIMEBIND = ROOT / "game/abilities/rimebind/audio"
FROZEN = ROOT / "game/abilities/shared/frozen/audio"


class Cue:
    def __init__(self, length, seed):
        self.t = np.arange(round(length * RATE)) / RATE
        self.mix = np.zeros_like(self.t)
        self.rng = np.random.default_rng(seed)

    def layer(self, at, source, gain, decay, attack=.001, sweep=0):
        # A band of air, or a struck mode with an initial pitch excursion.
        t = np.maximum(0, self.t - at)
        if isinstance(source, tuple):
            filt = butter(2, source, btype="bandpass", fs=RATE, output="sos")
            sound = sosfilt(filt, self.rng.normal(size=len(t)))
            sound /= np.std(sound)
        else:
            phase = source * t + sweep * decay * (1 - np.exp(-t / decay))
            sound = np.sin(2 * np.pi * phase)
        self.mix += gain * sound * (1 - np.exp(-t / attack)) * np.exp(-t / decay)

    def ice(self, at, tone, gain, decay):
        for ratio, amp in [(1, 1), (1.017, .35), (2.73, .37), (4.11, .13)]:
            self.layer(at, tone * ratio, gain * amp, decay / ratio, sweep=-.012 * tone)

    def fracture(self, at, gain):
        for i in range(24):
            t = at + (i / 24) ** 1.65 * .56
            scale = gain * self.rng.uniform(.23, 1) * (1 - i / 32)
            self.layer(t, (1320, 8200), scale, .004, .0001)
            self.ice(t, self.rng.uniform(1170, 2410), scale * .68, self.rng.uniform(.017, .092))
            self.layer(t, self.rng.uniform(3010, 4880), scale * .32, .043, sweep=280)

    def save(self, path, peak):
        for delay, gain in [(.041, .17), (.073, .12), (.127, -.08)]:
            n = round(delay * RATE)
            self.mix[n:] += self.mix[:-n] * gain
        self.mix *= np.clip((self.t[-1] - self.t) / .04, 0, 1)
        level = np.tanh(self.mix / np.max(abs(self.mix)) * 1.68)
        level *= peak / np.max(abs(level))
        path.parent.mkdir(parents=True, exist_ok=True)
        write(path, RATE, np.round(level * 32767).astype("<i2"))


def build():
    draw = Cue(.115, 21)
    draw.layer(0, (850, 4200), .28, .09)
    draw.ice(.014, 1397, .17, .14)
    draw.ice(.042, 932, .23, .08)
    draw.mix = draw.mix[::-1]
    draw.save(RIMEBIND / "SFX_Rimebind_Draw.wav", .27)

    cast = Cue(.67, 22)
    cast.layer(0, (1200, 6300), .72, .014, .0003)
    cast.layer(.005, 97, .58, .046, sweep=182)
    cast.layer(.011, (470, 2400), .36, .082, .013)
    cast.layer(.017, (1800, 5800), .42, .09, .033)
    cast.ice(.004, 1397, .34, .112)
    cast.ice(.015, 2093, .25, .102)
    cast.save(RIMEBIND / "SFX_Rimebind_Cast.wav", .6)

    hit = Cue(1.05, 23)
    hit.fracture(0, .87)
    hit.layer(0, 58, 1.05, .079, sweep=95)
    hit.layer(.004, (120, 960), .65, .05)
    hit.layer(.027, (2100, 7100), .47, .161, .022)
    hit.ice(.018, 932, .19, .18)
    hit.ice(.14, 1397, .16, .21)
    hit.ice(.23, 2093, .089, .23)
    hit.save(RIMEBIND / "SFX_Rimebind_Impact.wav", .74)

    thaw = Cue(.94, 24)
    thaw.layer(0, 83, .55, .075, sweep=54)
    thaw.layer(.008, (215, 1710), .42, .089)
    thaw.fracture(.014, .68)
    for i in range(8):
        thaw.ice(.10 + .055 * i, thaw.rng.uniform(810, 2160), .13 - .01 * i, .078)
    thaw.layer(.04, (2650, 5800), .25, .204, .06)
    thaw.save(FROZEN / "SFX_Frozen_Thaw.wav", .55)

    burst = Cue(1.86, 25)
    burst.layer(0, (95, 1550), .86, .085)
    burst.layer(.028, 38, 1.52, .16, sweep=96)
    burst.layer(.03, (1350, 6700), .55, .28, .018)
    burst.fracture(.016, .96)
    burst.fracture(.132, .69)
    burst.ice(.061, 698, .28, .42)
    burst.ice(.109, 1047, .24, .38)
    for i in range(34):
        t = .39 + burst.rng.random() ** 2 * .88
        burst.ice(t, burst.rng.uniform(1190, 2370), .23 * (1.42 - t), .112)
        burst.layer(t, (1700, 6600), .32 * (1.42 - t), .011)
    burst.save(FROZEN / "SFX_Frozen_Death.wav", .86)


if __name__ == "__main__":
    build()
