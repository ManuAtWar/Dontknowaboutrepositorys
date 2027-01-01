# Erste Bauern: Hund, Schaf, Wildschwein, Sichel und Mahlstein als Klang. Aufruf: python tools/bauern_bauen.py <assets>   (braucht numpy)
import numpy as np, sys, wave
from numpy.fft import rfft, irfft, rfftfreq
A = sys.argv[1]; r = np.random.default_rng(8); SR = 44100
t = lambda s: np.arange(int(s * SR)) / SR
def band(n, a, b):
    f = rfftfreq(n, 1 / SR); y = irfft(rfft(r.standard_normal(n)) * np.exp(-((np.log(np.maximum(f, 1)) - np.log((a * b) ** .5)) / (np.log(b / a) / 2)) ** 2), n); return y / np.abs(y).max()
def form(x, peaks): # Maul als Filter: einige Resonanzen
    f = rfftfreq(len(x), 1 / SR); g = sum(a * np.exp(-((f - m) / w) ** 2) for m, w, a in peaks) + .04; return irfft(rfft(x) * g, len(x))
def ton(f, n, steil): ph = 2 * np.pi * np.cumsum(f) / SR; return sum(np.sin(k * ph + k * .6) / k ** steil for k in range(1, n))
def hall(x, s, k):
    n = int(s * SR); h = np.convolve(r.standard_normal(n) * np.exp(-np.arange(n) / SR * 6.9 / s), np.ones(10) / 10, 'same'); h /= np.sqrt((h ** 2).sum()); m = len(x) + n; z = np.zeros(m); z[:len(x)] = x; return z + k * irfft(rfft(x, m) * rfft(h, m), m)
def ab(n, x, g):
    x = x / np.abs(x).max() * g; x[-200:] *= np.linspace(1, 0, 200); w = wave.open(f'{A}/audio/{n}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close(); print(n, round(len(x) / SR, 2), 's')
def wuff(s, f0):
    u = t(s); f = f0 * np.interp(u / s, [0, .18, .5, 1], [.75, 1.25, 1, .6]); y = ton(f, 26, .55) * (1 + .5 * np.sin(2 * np.pi * 68 * u)); y = form(y, [(620, 260, 1), (1250, 380, .7), (2500, 700, .25)]); y /= np.abs(y).max(); return np.tanh((y + band(len(u), 500, 3200) * .30) * 2) * np.interp(u / s, [0, .05, .4, 1], [0, 1, .7, 0])
x = np.zeros(int(.95 * SR))
for o, s, f in ((.0, .17, 250), (.34, .19, 232), (.62, .16, 262)):
    y = wuff(s, f); i = int(o * SR); x[i:i + len(y)] += y
ab('bellen', hall(x, .7, .16), .75)
for i, (s, f) in enumerate(((.95, 300), (.75, 355))): # Bloeken: Ton mit schnellem Meckern
    u = t(s); m = np.sin(2 * np.pi * 9.5 * u); y = form(ton(f * np.interp(u / s, [0, .2, .8, 1], [.9, 1.06, 1, .84]) * (1 + .035 * m), 22, .5), [(760, 240, 1), (1500, 350, .8), (2900, 600, .3)]); y /= np.abs(y).max()
    ab(f'schaf{i}', hall((y * (.68 + .32 * m) + band(len(u), 700, 3000) * .06) * np.interp(u / s, [0, .08, .75, 1], [0, 1, .8, 0]), .5, .12), .55)
x = np.zeros(int(1.5 * SR)) # Grunzen
for o, s, f in ((.0, .22, 92), (.30, .17, 105), (.56, .30, 84), (1.0, .2, 98)):
    u = t(s); y = form(ton(f * np.interp(u / s, [0, .4, 1], [1.2, 1, .8]), 40, .35) * (.5 + .5 * np.sin(2 * np.pi * 31 * u) ** 2), [(330, 170, 1), (800, 260, .6), (1700, 500, .2)]); y = (y / np.abs(y).max() + band(len(u), 250, 1600) * .35) * np.sin(np.pi * u / s) ** .6; i = int(o * SR); x[i:i + len(y)] += y
ab('schwein', hall(x, .4, .12), .7)
x = np.zeros(int(.9 * SR)) # Sichel durch Halme
for o in (.0, .3, .58):
    u = t(.26); y = band(len(u), 1800, 9000) * np.sin(np.pi * np.minimum(u / .20, 1)) ** 2; k = r.integers(0, len(u) - 60, 26); y[k] += r.standard_normal(26) * .8; i = int(o * SR); x[i:i + len(y)] += y
ab('sichel', x, .4)
u = t(1.6); y = band(len(u), 260, 2400) * (.35 + .65 * np.abs(np.sin(2 * np.pi * .95 * u)) ** 1.4) # Stein reibt auf Stein
y += .5 * band(len(u), 90, 300) * np.abs(np.sin(2 * np.pi * .95 * u)); ab('mahlen', y * np.interp(u, [0, .1, 1.45, 1.6], [0, 1, 1, 0]), .5)
