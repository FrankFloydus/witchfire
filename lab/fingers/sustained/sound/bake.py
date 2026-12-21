"""Build the three original flame layers. Reimport SFX_Sustained_Roar.wav with loop mode Forward."""
from pathlib import Path
import numpy as np
from scipy.io.wavfile import write
from scipy.signal import butter, sosfilt

ROOT = Path(__file__).resolve().parents[4] / "game/abilities/sustained/sound"
RATE = 32000
rng = np.random.default_rng(42)


def band(samples, lo, hi):
    signal = sosfilt(butter(3, [lo, hi], btype="bandpass", fs=RATE, output="sos"), samples)
    return signal / max(signal.std(), 1e-10)


def save(name, y):
    y = np.tanh(y) * .87
    write(ROOT / f"SFX_Sustained_{name.title()}.wav", RATE, np.round(32767 * y).astype("<i2"))


def burn(t):
    env = 1 + .16*np.sin(10.2*t) + .09*np.sin(24*t+.6) + .08*np.sin(37*t)
    rumble = band(rng.normal(size=len(t)), 49, 142)
    lick = band(rng.normal(size=len(t)), 176, 635)
    air = band(rng.normal(size=len(t)), 1000, 4900)
    # A distant pair of unsteady notes remains under the turbulent air.
    chant = np.sin(t*2*np.pi*144+np.sin(8*t)) + .5*np.sin(t*2*np.pi*216.7+np.sin(3*t))
    fire = env*(.22*rumble + .10*lick) + .043*chant + .035*air*(.7+.3*env)
    for _ in range(round(t[-1]*32)):
        i = rng.integers(len(t)-1800)
        s = t[:1800]
        fire[i:i+1800] += (.035 + rng.random()**3*.25)*air[i:i+1800]*np.exp(-s*rng.uniform(60,300))*(1-np.exp(-s*2200))
    return fire


def main():
    overlap = RATE // 4
    roar = burn(np.arange(6*RATE + overlap) / RATE)
    alpha = np.linspace(0, np.pi/2, overlap)
    roar[:overlap] = roar[-overlap:]*np.cos(alpha) + roar[:overlap]*np.sin(alpha)
    save("roar", roar[:-overlap])
    t = np.arange(int(.48*RATE)) / RATE
    burst = burn(t) + .19*np.sin(2*np.pi*(62*t+9*(1-np.exp(-17*t))))
    save("ignite", 2*burst*(1-np.exp(-300*t))*np.exp(-8*t)*(1-t/t[-1]))
    t = np.arange(int(.58*RATE)) / RATE
    wake = burn(t) + .11*band(rng.normal(size=len(t)), 740, 4100)
    save("snuff", wake*(1-np.exp(-80*t))*np.exp(-6.0*t)*(1-t/t[-1]))


if __name__ == "__main__":
    main()
