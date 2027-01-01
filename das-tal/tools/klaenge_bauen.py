# Erzeugt Regen, Donner, Hyaenen, Treffer und Wurf. Aufruf: blender -b --python tools/klaenge_bauen.py -- <Zielordner>
import sys, wave
import numpy as np
OUT = sys.argv[sys.argv.index('--') + 1]
SR = 44100
rng = np.random.default_rng(3)


def band(n, lo, hi, slope=0.0):
    f = np.fft.rfft(rng.standard_normal(n)); q = np.fft.rfftfreq(n, 1 / SR)
    m = 1 / (1 + (lo / np.maximum(q, 1)) ** 6) / (1 + (q / hi) ** 6) * np.maximum(q, 20) ** slope
    x = np.fft.irfft(f * m, n)
    return x / np.abs(x).max()


def save(name, x, peak=.8):
    x = x / np.abs(x).max() * peak
    with wave.open(f'{OUT}/{name}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())


T = lambda s: np.arange(int(SR * s)) / SR
# Regen: Rauschen und viele einzelne Tropfen, nahtlos
n = SR * 8
x = band(n, 500, 9000, -.35) * .5 + band(n, 120, 700) * .12
for i in range(2600):
    p = rng.integers(n); L = int(rng.uniform(.002, .009) * SR); f = rng.uniform(900, 5200)
    t = np.arange(L * 4) / SR
    x[(p + np.arange(L * 4)) % n] += np.sin(6.283 * f * t) * np.exp(-t * SR / L * 1.6) * rng.uniform(.03, .22)
save('regen', x, .7)
# Donner: Knall, dann langes Rollen
t = T(6); e = np.exp(-t * .75) * (.55 + .45 * np.interp(t, np.linspace(0, 6, 25), rng.random(25)))
x = band(len(t), 25, 140) * e + band(len(t), 90, 1600, -.6) * np.exp(-t * 5) * .8
save('donner', x * np.minimum(1, t * 60) * np.minimum(1, (6 - t) * 2), .9)


def voice(f, t, rough, amp):
    ph = np.cumsum(f) / SR * 6.283; o = 0
    for k in range(1, 14):
        fk = f * k; form = np.exp(-((fk - 780) / 420) ** 2) + .7 * np.exp(-((fk - 1750) / 520) ** 2) + .12
        o = o + np.sin(k * ph + .3 * k) * form / k ** .7
    o = o * (1 + rough * band(len(t), 20, 90))
    return (o + band(len(t), 700, 4000) * .16) * amp


# Ruf: tief, dann hoch gezogen. Kichern: schnelle kurze Laute
t = T(1.7); u = t / 1.7
save('hyaene0', voice(230 + 330 * np.clip((u - .35) / .45, 0, 1) ** 2 - 120 * np.clip((u - .85) / .15, 0, 1), t, .25, np.sin(np.pi * u) ** .6), .6)
t = T(1.5); x = np.zeros(len(t))
for k in range(8):
    a = int((.02 + k * .165 + rng.uniform(0, .02)) * SR); s = T(.12); v = s / .12
    x[a:a + len(s)] += voice(rng.uniform(520, 700) + 190 * np.sin(np.pi * v), s, .4, np.sin(np.pi * v) * rng.uniform(.6, 1))
save('hyaene1', x, .55)
t = T(.5); x = voice(330 + 500 * np.exp(-t * 9), t, .5, np.exp(-t * 7) * np.minimum(1, t * 90)); save('jaulen', x, .6)
# Treffer: dumpfer Schlag
t = T(.3); x = np.sin(6.283 * np.cumsum(60 + 90 * np.exp(-t * 40)) / SR) * np.exp(-t * 18) + band(len(t), 150, 1500) * np.exp(-t * 45) * .7
save('treffer', x, .85)
t = T(.35); u = t / .35; x = band(len(t), 500, 2600) * np.sin(np.pi * u) ** 2.5; save('wurf', x, .5)
t = T(.9); x = np.zeros(len(t))
for a in (0, .22, .47): # Bauen: Holz auf Holz
    s = T(.2); i = int(a * SR); x[i:i + len(s)] += (np.sin(6.283 * 210 * s) + .6 * np.sin(6.283 * 530 * s)) * np.exp(-s * 32) + band(len(s), 300, 3500) * np.exp(-s * 60) * .5
save('bauen', x, .7)
# Sehne schnellt, Holz knarrt beim Spannen, Spitze schlaegt ein
t = T(.4); x = np.sin(6.283 * np.cumsum(118 + 60 * np.exp(-t * 30)) / SR) * np.exp(-t * 14) + .5 * np.sin(6.283 * 331 * t) * np.exp(-t * 24) + band(len(t), 900, 6000) * np.exp(-t * 70) * .8
save('sehne', x, .6)
t = T(1.0); x = np.zeros(len(t))
for k in range(34):
    a = int(rng.uniform(.03, .93) * SR); s = T(.05); x[a:a + len(s)] += np.sin(6.283 * rng.uniform(260, 620) * s) * np.exp(-s * 130) * rng.uniform(.2, 1)
save('spannen', x + band(len(t), 200, 1400) * .05 * np.sin(np.pi * t), .35)
t = T(.5); x = (np.sin(6.283 * 165 * t) + .5 * np.sin(6.283 * 418 * t)) * np.exp(-t * 30) + band(len(t), 200, 3000) * np.exp(-t * 80) * .9 + .22 * np.sin(6.283 * 84 * t) * (1 + np.sin(6.283 * 33 * t)) * np.exp(-t * 9)
save('einschlag', x, .75)
print('FERTIG')
