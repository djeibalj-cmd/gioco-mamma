# Monta i trailer con ffmpeg: 11 mini trailer (uno per livello) + trailer principale.
import os, re, subprocess, sys
T = os.path.dirname(os.path.abspath(__file__))
G = os.environ.get("GIOCO", os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")))
RAW, CARDS, SEG, OUT = T + "/raw", T + "/cards", T + "/seg", T + "/video"
os.makedirs(SEG, exist_ok=True); os.makedirs(OUT, exist_ok=True)
A = G + "/assets/audio/"
FPS = 30
ENC = ["-c:v", "libx264", "-preset", "medium", "-crf", "17", "-pix_fmt", "yuv420p", "-r", "30",
       "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2"]
NOMI = ["IL CAMERIERE", "L'APPUNTAMENTO", "LA FUGA", "IL COLLOQUIO", "LA MAMMA IN PERSONA", "IL FUNAMBOLO",
        "IL FUNERALE", "LA CALL DI LAVORO", "L'ESAME DI GUIDA", "L'EREDITÀ", "L'ALDILÀ"]
FILE = ["cameriere", "appuntamento", "fuga", "colloquio", "mamma", "funambolo", "funerale", "call", "patente", "eredita", "aldila"]

def run(cmd):
    r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error"] + cmd)
    if r.returncode != 0:
        sys.exit("ffmpeg fallito: " + " ".join(cmd))

def tempi(n):
    log = open(RAW + "/lv%02d.log" % n).read()
    a = re.search(r"REGIA_INIZIO (\d+)", log); b = re.search(r"REGIA_FINE (\d+)", log)
    t0 = int(a.group(1)) / FPS
    t1 = int(b.group(1)) / FPS if b else None
    taglio = b is not None and "taglio" in log[b.start():b.start() + 40]
    return t0, t1, taglio

def durata(f):
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", f], capture_output=True, text=True).stdout
    return float(out.strip())

def card(png, d, out, sfx=None, sfx_db=-6, zoom=0.00045, fade_in=True, fade_out=True):
    vf = "zoompan=z='1+%f*on':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=1:s=1920x1080:fps=30" % zoom
    if fade_in: vf += ",fade=in:0:5"
    if fade_out: vf += ",fade=out:st=%f:d=0.2" % (d - 0.2)
    ins = ["-loop", "1", "-framerate", "30", "-t", str(d), "-i", png]
    if sfx:
        ins += ["-i", sfx]
        af = "[1:a]volume=%fdB,apad,atrim=0:%f,aformat=sample_rates=48000:channel_layouts=stereo[a]" % (sfx_db, d)
    else:
        ins += ["-f", "lavfi", "-t", str(d), "-i", "anullsrc=r=48000:cl=stereo"]
        af = "[1:a]atrim=0:%f[a]" % d
    run(ins + ["-filter_complex", "[0:v]" + vf + "[v];" + af, "-map", "[v]", "-map", "[a]", "-t", str(d)] + ENC + [out])

def clip(src, ss, d, out, meme=None, meme_d=None, vol=1.0, fade_in=0.0, fade_out=0.0):
    ins = ["-ss", "%.3f" % ss, "-t", "%.3f" % d, "-i", src]
    fc = "[0:v]scale=1920:1080:flags=lanczos,setsar=1,fps=30"
    if fade_in: fc += ",fade=in:st=0:d=%f" % fade_in
    if fade_out: fc += ",fade=out:st=%f:d=%f" % (d - fade_out, fade_out)
    fc += "[b]"
    if meme:
        md = meme_d if meme_d else d
        ins += ["-loop", "1", "-framerate", "30", "-t", "%.3f" % d, "-i", meme]
        fc += ";[1:v]format=rgba,fade=in:st=0.15:d=0.25:alpha=1,fade=out:st=%f:d=0.3:alpha=1[m];[b][m]overlay=0:0:shortest=1[v]" % (md - 0.3)
    else:
        fc += ";[b]null[v]"
    fc += ";[0:a]volume=%f,aformat=sample_rates=48000:channel_layouts=stereo,apad,atrim=0:%f[a]" % (vol, d)
    run(ins + ["-filter_complex", fc, "-map", "[v]", "-map", "[a]", "-t", "%.3f" % d] + ENC + [out])

def concat(parts, out):
    lst = SEG + "/lista.txt"
    open(lst, "w").write("".join("file '%s'\n" % p for p in parts))
    run(["-f", "concat", "-safe", "0", "-i", lst, "-c", "copy", out])

def mini(n):
    src = RAW + "/lv%02d.mp4" % n
    t0, t1, taglio = tempi(n)
    D = durata(src)
    p = []
    s = SEG + "/m%02d_" % n
    card(CARDS + "/livello_%02d.png" % n, 2.4, s + "a.mp4", A + "suoneria.wav", -10)
    clip(src, max(0.0, t0 - 1.3), 1.3, s + "b.mp4", vol=0.9)                    # schermata d'inizio del livello
    end_play = (t1 if t1 else D - 1.0)
    play_d = min(13.0, end_play - t0 - 0.2)
    clip(src, end_play - play_d, play_d, s + "c.mp4", CARDS + "/meme_%02d.png" % n, 4.6)
    p = [s + "a.mp4", s + "b.mp4", s + "c.mp4"]
    if t1 and not taglio:
        clip(src, t1 + 0.1, min(3.4, D - t1 - 0.2), s + "d.mp4")               # vittoria / game over
        p.append(s + "d.mp4")
    card(CARDS + "/fine_%02d.png" % n, 3.0, s + "e.mp4", A + "vittoria.wav", -8)
    p.append(s + "e.mp4")
    out = OUT + "/trailer_livello_%02d_%s.mp4" % (n, FILE[n - 1])
    concat(p, out)
    print("ok", out, "%.1fs" % durata(out))

# finestre di gioco per il trailer principale (secondi dopo l'inizio della partita)
PRINCIPALE = {1: 4.0, 2: 6.0, 3: 3.0, 4: 5.0, 5: 4.0, 6: 4.0, 7: 5.0, 8: 4.0, 9: 3.0, 10: 6.0, 11: 4.0}

def principale():
    p = []
    s = SEG + "/p_"
    card(CARDS + "/chiamata.png", 3.6, s + "00.mp4", A + "suoneria.wav", -4, zoom=0.0009)
    card(CARDS + "/frase_1.png", 1.8, s + "01.mp4", zoom=0.0006)
    card(CARDS + "/frase_2.png", 2.4, s + "02.mp4", zoom=0.0006)
    card(CARDS + "/logo.png", 1.6, s + "03.mp4", zoom=0.0015)
    p += [s + "00.mp4", s + "01.mp4", s + "02.mp4", s + "03.mp4"]
    for n in range(1, 12):
        src = RAW + "/lv%02d.mp4" % n
        t0, t1, taglio = tempi(n)
        st = t0 + PRINCIPALE[n]
        if t1:
            st = min(st, t1 - 4.2)
        clip(src, st, 4.0, s + "c%02d.mp4" % n, CARDS + "/meme_%02d.png" % n, 4.0, vol=0.6)
        p.append(s + "c%02d.mp4" % n)
    # raffica di vittorie e game over
    k = 0
    for n in [2, 3, 6, 8, 9, 1, 11]:
        t0, t1, taglio = tempi(n)
        if not t1 or taglio:
            continue
        clip(RAW + "/lv%02d.mp4" % n, t1 + 0.7, 0.55, s + "r%02d.mp4" % n, vol=0.6)
        p.append(s + "r%02d.mp4" % n)
        k += 1
    card(CARDS + "/frase_4.png", 2.2, s + "04.mp4", zoom=0.0006)
    card(CARDS + "/frase_3.png", 3.0, s + "05.mp4", zoom=0.0006)
    card(CARDS + "/logo_fine.png", 4.5, s + "06.mp4", zoom=0.0004)
    p += [s + "04.mp4", s + "05.mp4", s + "06.mp4"]
    tmp = SEG + "/principale_senza_musica.mp4"
    concat(p, tmp)
    D = durata(tmp)
    out = OUT + "/trailer_rispondi_alla_mamma.mp4"
    # tarantella sopra a tutto (parte dopo la chiamata), gioco piu' basso
    run(["-i", tmp, "-stream_loop", "-1", "-i", A + "musica_home.ogg", "-filter_complex",
         "[1:a]atrim=0:%f,asetpts=PTS-STARTPTS,volume=0.85,adelay=3500|3500,afade=in:st=3.5:d=0.6,afade=out:st=%f:d=2.0,aformat=sample_rates=48000:channel_layouts=stereo[m];"
         "[0:a]volume=1.0[g];[g][m]amix=inputs=2:normalize=0:duration=first,alimiter=limit=0.95[a]" % (D, D - 2.0),
         "-map", "0:v", "-map", "[a]", "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", out])
    print("ok", out, "%.1fs" % durata(out))

if __name__ == "__main__":
    which = sys.argv[1:] or ["tutti"]
    for w in which:
        if w == "principale":
            principale()
        elif w == "tutti":
            for n in range(1, 12):
                if os.path.exists(RAW + "/lv%02d.mp4" % n):
                    mini(n)
            principale()
        else:
            mini(int(w))
