"""Offline one-shots for the two markers in the Grasp wrist clip."""
from pathlib import Path
import numpy as np
from scipy.io.wavfile import write
from scipy.signal import butter, sosfilt, chirp

BASE = Path(__file__).resolve().parents[4] / "game/abilities/grasp/sound"
RATE = 44100
rng = np.random.default_rng(8731)


def noise(t, low, high):
    a = sosfilt(butter(3, (low, high), btype="bandpass", fs=RATE, output="sos"), rng.normal(size=t.size))
    return a / max(1e-6, np.std(a))


def export(name, x):
    # Short stone reflections, quieter on the opposite side.
    stereo = np.stack((.83*x, x), axis=1)
    for lag, gain in [(23,.19), (37,.16), (79,.112), (91,.075), (126,.066)]:
        n = lag*RATE//1000
        stereo[n:, lag%3%2] += x[:-n] * gain
    stereo[-2600:] *= np.linspace(1.,0.,2600)[:,None]
    write(BASE / f"SFX_Grasp_{name.title()}.wav", RATE, np.round(27500*np.tanh(stereo)).astype("<i2"))


def draw():
    # An inhalation and the creak of cords pulled tight. Low fifths below.
    t = np.arange(int(.86*RATE))/RATE
    air = .075*noise(t,240,850) + .022*noise(t,1100,4500)
    bass = np.sin(2*np.pi*(59*t + 14*t*t)) + .44*np.sin(2*np.pi*(88.4*t + 21*t*t))
    glass = sum(chirp(t,215*k,.71,313*k,method="quadratic")*np.exp(-.4*k) for k in (1,2,3,5))
    grab = .075*noise(t,600,2300)*np.exp(-26*t) + .42*chirp(t,195,.105,42)*np.exp(-24*t)
    howl = (air + .21*bass + .053*glass)*(.35+1.6*t*t)*(1-np.exp(-14*t))*np.clip((.7-t)*16,0,1)
    for at in (.09,.16,.29,.45,.51):
        d = np.maximum(0,t-at)
        howl += .098*noise(t,330,1700)*np.exp(-35*d)*(1-np.exp(-520*d))
    export("seize", (grab+howl)*(1-np.exp(-850*t)))


def close():
    t = np.arange(int(.83*RATE))/RATE
    punch = .84*np.sin(2*np.pi*(44*t+4.4*(1-np.exp(-29*t))))*np.exp(-10*t)
    crack = .26*noise(t,530,3600)*np.exp(-35*t) + .12*noise(t,2200,8000)*np.exp(-83*t)
    for at in (.009,.033,.052,.075):
        d = np.maximum(0,t-at)
        crack += .22*noise(t,140,1300)*np.exp(-60*d)*(1-np.exp(-2200*d))
    echo = (.23*noise(t,50,175)+.083*chirp(t,510,.28,220,method="logarithmic"))*np.exp(-6.5*t)
    export("crack", (punch+crack+echo)*(1-np.exp(-3200*t)))


if __name__ == "__main__":
    draw()
    close()
