#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Genera los packs de VOZ HD para Coreano Diario.
Crea la carpeta  hd/  con:
  - hd/manifest.json         (catálogo de voces: hombre/mujer + tamaño)
  - hd/<voz>.json            (audio en base64 de esa voz)

En la app: abre 🔊 → activa "Usar Voz HD" → toca "Descargar" en una voz.
Se descarga UNA vez (con wifi), queda guardada en el teléfono y funciona
SIN internet para siempre. (Igual que tu app de inglés/español.)

여러 명의 프리미엄 신경망 음성(남/녀). 앱에서 한 번 다운로드 → 오프라인 영구 사용.

USO / 사용법
------------------------------------------------------------------
  pip install edge-tts
  python generar_audio.py

Luego sube la carpeta  hd/  AL MISMO sitio que coreano-diario.html.
------------------------------------------------------------------
Para añadir/quitar voces, cambia True/False en la lista VOCES.
"""
import asyncio, base64, json, os, re, sys

# id        etiqueta (se ve en la app)   género  voz de Microsoft                 activa
VOCES = [
    ("sunhi",   "SunHi · 여성",   "f", "ko-KR-SunHiNeural",            True),
    ("jimin",   "JiMin · 여성",   "f", "ko-KR-JiMinNeural",            True),
    ("seohyeon","SeoHyeon · 여성","f", "ko-KR-SeoHyeonNeural",         False),
    ("yujin",   "YuJin · 여성",   "f", "ko-KR-YuJinNeural",            False),
    ("injoon",  "InJoon · 남성",  "m", "ko-KR-InJoonNeural",           True),
    ("bongjin", "BongJin · 남성", "m", "ko-KR-BongJinNeural",          True),
    ("gookmin", "GookMin · 남성", "m", "ko-KR-GookMinNeural",          False),
    ("hyunsu",  "Hyunsu · 남성",  "m", "ko-KR-HyunsuMultilingualNeural", False),
]

RATE   = "-5%"
HTML   = "coreano-diario.html"
OUTDIR = "hd"

def extraer_textos(html_path):
    js = re.search(r"<script>([\s\S]*?)</script>", open(html_path, encoding="utf-8").read()).group(1)
    krs = re.findall(r'kr:"([^"]*)"', js)
    vistos, out = set(), []
    for k in krs:
        if k and k not in vistos:
            vistos.add(k); out.append(k)
    return out

def limpiar(t):
    return t.replace("___", " ").replace("/", " ").strip()

async def construir_voz(edge_tts, vid, label, gender, voz, textos):
    files, total = {}, 0
    print(f"▶ {label} ({voz}) — {len(textos)} clips ...")
    for i, kr in enumerate(textos, 1):
        habla = limpiar(kr)
        if not habla:
            continue
        tmp = os.path.join(OUTDIR, "_tmp.mp3")
        try:
            await edge_tts.Communicate(habla, voz, rate=RATE).save(tmp)
            data = open(tmp, "rb").read()
            files[kr] = base64.b64encode(data).decode("ascii")
            total += len(data)
        except Exception as e:
            print(f"   ⚠ «{kr}»: {e}")
        if i % 50 == 0:
            print(f"   {i}/{len(textos)}")
    if os.path.exists(os.path.join(OUTDIR, "_tmp.mp3")):
        os.remove(os.path.join(OUTDIR, "_tmp.mp3"))
    pack = {"v": 1, "id": vid, "label": label, "gender": gender, "files": files}
    with open(os.path.join(OUTDIR, f"{vid}.json"), "w", encoding="utf-8") as f:
        json.dump(pack, f, ensure_ascii=False)
    size_mb = round((total * 1.34) / (1024 * 1024), 1)   # base64 ≈ +34%
    return {"id": vid, "label": label, "gender": gender, "sizeMB": size_mb}

async def main():
    try:
        import edge_tts
    except ImportError:
        print("Falta edge-tts. Ejecuta:  pip install edge-tts"); sys.exit(1)
    if not os.path.exists(HTML):
        print(f"No encuentro {HTML}. Pon este script en la misma carpeta."); sys.exit(1)

    activas = [v for v in VOCES if v[4]]
    if not activas:
        print("No hay voces activas (pon True en VOCES)."); sys.exit(1)

    textos = extraer_textos(HTML)
    os.makedirs(OUTDIR, exist_ok=True)
    catalogo = []
    for vid, label, gender, voz, _ in activas:
        catalogo.append(await construir_voz(edge_tts, vid, label, gender, voz, textos))

    with open(os.path.join(OUTDIR, "manifest.json"), "w", encoding="utf-8") as f:
        json.dump({"v": 1, "voices": catalogo}, f, ensure_ascii=False)

    print("\n✅ Listo. Voces:", ", ".join(f"{c['label']} ({c['sizeMB']} MB)" for c in catalogo))
    print(f"Sube la carpeta «{OUTDIR}/» junto a coreano-diario.html.")
    print("En la app: 🔊 → Usar Voz HD → Descargar.")

if __name__ == "__main__":
    asyncio.run(main())
