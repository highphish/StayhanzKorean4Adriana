# Coreano Diario — Instalar en el teléfono / 핸드폰 설치

La app es **un solo archivo** y funciona **100% sin internet** una vez abierta. No descarga nada: vocabulario, frases, quiz y progreso están todos dentro del archivo, y el progreso se guarda en el teléfono.

> 앱은 **파일 하나**이고, 한 번 열면 **인터넷 없이 100% 오프라인**으로 작동해요. 단어·문장·퀴즈·진행상황이 모두 파일 안에 들어 있고, 진행상황은 폰에 저장됩니다.

---

## Opción A — Con un enlace (recomendado) / 링크로 설치 (추천)

Primero pon el archivo online gratis para tener un enlace:
**먼저 파일을 무료로 올려서 링크를 만드세요:**

1. Entra a **https://app.netlify.com/drop**
2. Arrastra el archivo `coreano-diario.html` a la página.
3. Te da un enlace (URL). Compártelo con el estudiante. / 링크가 생성되면 학생에게 공유.

### iPhone (Safari)
1. Abre el enlace en **Safari**.
2. Toca el botón **Compartir** (cuadro con flecha ↑).
3. **"Añadir a pantalla de inicio"** → **Añadir**.
4. Aparece el ícono 한 en la pantalla. Se abre en pantalla completa, como una app.

### Android (Chrome)
1. Abre el enlace en **Chrome**.
2. Toca el menú **⋮** (arriba a la derecha).
3. **"Instalar aplicación"** o **"Añadir a pantalla principal"**.
4. Aparece el ícono 한 y se abre como app.

Después de instalarla, **funciona sin internet**. / 설치 후에는 **인터넷 없이** 사용 가능.

---

## Opción B — Sin enlace (archivo local) / 링크 없이 (로컬 파일)

Envía el archivo `coreano-diario.html` al teléfono (por correo, WhatsApp, etc.).

- **Android:** ábrelo con **Chrome** → menú **⋮** → "Añadir a pantalla principal". Funciona offline.
- **iPhone:** ábrelo desde la app **Archivos**. Para tenerlo en la pantalla de inicio como app, es más fácil usar la **Opción A** (enlace).

---

## Notas / 참고
- El **contenido del día** (tarjetas, frase del día, quiz) cambia solo cada día.
- El **progreso y la racha 🔥** se guardan en ese teléfono y ese navegador. Si borras los datos del navegador, se reinicia.
- El **audio "Voz"** usa la voz coreana del teléfono. Si no se oye, instala/activa una voz coreana: Ajustes → Accesibilidad → Voz (iPhone) / Ajustes → Idiomas → Texto a voz (Android).

> 음성이 안 나오면 폰에 한국어 TTS 음성을 설치/활성화하세요 (iPhone: 설정 → 손쉬운 사용 → 음성 / Android: 설정 → 언어 → TTS 출력).

---

## "Voz" Voz humana / 사람 같은 음성

Toca el botón **"Voz"** (arriba a la derecha) para abrir **Voz**. Ahí puedes elegir la voz coreana, la velocidad y el tono. Hay dos formas de lograr que suene como una persona real:

### 1) Voz premium del teléfono (gratis, sin descargas extra, offline)
La forma más fácil. Instala la voz **neural / 고품질** del teléfono y elígela en el panel "Voz" (las premium salen con ⭐).

- **iPhone:** Ajustes → Accesibilidad → Contenido hablado → Voces → Coreano → descarga **"Yuna (Mejorada)"**. Suena muy natural. / 아이폰 Yuna(고품질) 음성은 거의 사람 수준이에요.
- **Android:** Ajustes → Texto a voz → motor de Google → instala el paquete de voz coreano (neural).

### 2) ✨ Voz HD — se descarga DENTRO de la app y funciona sin internet
Como tu app de inglés/español: el estudiante abre "Voz", activa **"Usar Voz HD"** y toca **Descargar** en una voz (mujer o hombre). Se baja **una vez con wifi**, queda guardada en el teléfono y funciona **sin internet para siempre**. Trae varias voces neuronales (mujer: SunHi, JiMin… / hombre: InJoon, BongJin…).

Para que existan esas voces, se generan **una vez** en tu computadora (con internet) y se suben junto a la app:

```
pip install edge-tts
python generar_audio.py
```

Esto crea la carpeta **`hd/`** (con `manifest.json` y un `<voz>.json` por voz, voces neuronales de Microsoft, gratis). Súbela **al mismo sitio que `coreano-diario.html`** (tu hosting de la Opción A). Listo: en la app aparecerán las voces con su tamaño y un botón **Descargar**.

Para añadir o quitar voces, abre `generar_audio.py` y pon `True`/`False` en la lista `VOCES` (4 mujeres y 4 hombres).

> Voz HD: 컴퓨터에서 `python generar_audio.py` 실행 → `hd/` 폴더 생성 → `coreano-diario.html`과 같은 위치에 업로드. 앱에서 "Voz" → **"Usar Voz HD"** 켜고 → 원하는 **남/녀 음성 다운로드**(와이파이 1회) → 이후 **인터넷 없이** 그 음성으로 영구 재생. `generar_audio.py`의 `VOCES`에서 True/False로 음성 선택(여성 4·남성 4).
