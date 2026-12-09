# Termux + proot-distro (Ubuntu) — Entorno de desarrollo

Adaptación de [`../linux-mint/bitacora.md`](../linux-mint/bitacora.md) a una **Samsung Galaxy Tab S12+**:
Termux → proot-distro Ubuntu 26.04 (aarch64). Solo terminal: sin escritorio, systemd ni Docker. Construido el 2026-12-05.

## Para la IA — Implementación

```text
Arquitectura   aarch64 → binarios *-aarch64 / *arm64
sudo           pide contraseña → apt lo corre el humano; el resto va a ~/.local/bin sin sudo
GitHub API     403 desde aquí → la versión se saca de la redirección de github.com/<repo>/releases/latest
Termux home    /data/data/com.termux/files/home (accesible desde proot) → ~/.termux/{font.ttf,colors.properties}
Carpetas       ~/workspace/dev (repos personales, este incluido) · ~/workspace/work   (en Mint: ~/Escritorio/DEV)
```

### Qué se aplicó → destino

```text
../linux-mint/bashrc-envdev.sh        → bloque al final de ~/.bashrc (+ $DEV/$WORK, alias dev/work)
                                         respaldo: ~/.bashrc.bak-ubuntu
yazi, ya, fzf, fd, zoxide, jq         → ~/.local/bin (binarios aarch64 de GitHub; rg ya venía)
../yazi/config/{theme,init,package}   → ~/.config/yazi/ + plugins + `ya pkg install`
termux/yazi/{yazi,keymap}.toml        → ~/.config/yazi/
../nvim/.vimrc, plugins.vim, plug.vim → ~/.vimrc, ~/.vim/
../linux-mint/nvim/init.vim           → ~/.config/nvim/init.vim
IosevkaTerm Nerd Font Mono Regular    → ~/.termux/font.ttf     (equivale a la fuente de WezTerm)
termux/colors.properties (Tokyo Night)→ ~/.termux/colors.properties, luego termux-reload-settings
../claude/CLAUDE.md                   → ~/.claude/CLAUDE.md
../skills/{paraphernalia,pdiff}       → ~/.claude/skills/
../claude/settings.json               → solo autoScrollEnabled=false (merge)
```

### Diferencias en yazi (vs linux-mint)

```text
               Mint                         Termux
.md            Rendu / Zed                  $EDITOR (vim); "android" = termux-open
T / Ctrl+T     wezterm ventana nueva        shell --block bash (exit vuelve a yazi)
F / Ctrl+O     caja --select                termux-open (app de Android)
```

### Pendiente (humano, con sudo)

```sh
sudo apt install vim neovim file ffmpeg 7zip poppler-utils xclip
vim -es -u ~/.vimrc -i NONE -c 'PlugInstall --sync' -c 'qa!'
```

### Portapapeles de Android (vim / nvim)

```text
nvim   termux/init.vim → g:clipboard = termux-clipboard-set/get  (y / p con clipboard=unnamedplus)
vim    autocmd TextYankPost en ~/.vimrc → termux-clipboard-set; <Leader>p pega de Android
       (vim de apt es -clipboard; ambos bloques se activan solo si existe termux-clipboard-set)
```

Requisitos: app **Termux:API** + `pkg install termux-api` en Termux (fuera de proot); los binarios
quedan en `/data/data/com.termux/files/usr/bin`, que ya está en el PATH de proot.

- Termux:API debe venir **del mismo origen que Termux** (firma). `com.termux_1022.apk` = F-Droid →
  `https://f-droid.org/repo/com.termux.api_<N>.apk`, no el `*+github.debug.apk`.
- **Play Protect** bloquea el APK ("App blocked to protect your device", solo botón "Got it"): apagar
  Play Store → Play Protect → ⚙️ → "Analizar apps", instalar, volver a encender.
- Almacenamiento de Android: `termux-setup-storage` en Termux y re-entrar a proot → `/sdcard`.
  El tool Read de Claude rechaza rutas de `/sdcard` (symlinks de proot): copiar antes al scratchpad.

### SSH

`~/.ssh/id_ed25519` (sin passphrase) + `github.com` en known_hosts. La clave pública va en
https://github.com/settings/ssh/new. Verificar: `ssh -T git@github.com`.

### Android nativo (2026-12-09, sin sudo)

Kotlin + Jetpack Compose compilados en la tablet. Google publica aapt2/adb/zipalign solo para x86_64:
se reemplazan por binarios estáticos aarch64 de `lzhiyong/android-sdk-tools`.

```text
JDK           Temurin 21 aarch64 (api.adoptium.net)  → ~/.local/opt/jdk-21.0.13.1+2
Gradle        9.9.3                                   → ~/.local/opt/gradle-9.9.3
SDK           cmdline-tools v19 (13114758)            → ~/Android/Sdk/cmdline-tools/latest
              platforms 36, 37.0, 37.2 · build-tools 36.1.0, 37.0.0
ARM64 tools   android-sdk-tools-static-aarch64 37.0.0 → ~/.local/opt/android-arm64-tools
build-tools/* aapt aapt2 aidl zipalign dexdump split-select → symlinks ARM64 (originales *.x86_64)
Env           ~/.android-env.sh ← ~/.bashrc (antes del guard interactivo) y ~/.profile
Gradle global ~/.gradle/gradle.properties: android.aapt2FromMavenOverride=<aapt2 ARM64>,
              android.sync.suppressAgpWarnings=UNSUPPORTED_PROJECT_OPTION_USE, -Xmx3g, caching
Plantilla     ~/workspace/dev/android-hello (AGP 9.5.3, Kotlin 2.5.0, Compose BOM 2026.12.00)
Claude        ~/.claude/skills/android-native/SKILL.md (receta + trampas)
```

Trampas:
- **cmdline-tools v22+** envuelven `bin/android` (Android CLI, ELF x86_64) → `sdkmanager` falla con
  "android: not found". Quedarse en **v19**, el último Java puro.
- Al instalar build-tools nuevos con `sdkmanager`, volver a enlazar sus binarios nativos a los ARM64.
- AGP 9 trae Kotlin integrado: no aplicar `org.jetbrains.kotlin.android`, sí `kotlin.plugin.compose`.
- Compose BOM 2026.12 exige compileSdk ≥ 37.1 → `compileSdk { version = release(37) { minorApiLevel = 2 } }`.
- "Unable to strip libandroidx.graphics.path.so" es inofensivo (no hay NDK).

Instalar: `cp app-debug.apk /sdcard/Download/ && termux-open /sdcard/Download/app-debug.apk`
(Termux necesita permiso "instalar apps desconocidas"). Con depuración inalámbrica:
`adb pair 127.0.0.1:<puerto-par> <código>` → `adb connect 127.0.0.1:<puerto>` → `adb install -r`, `adb logcat`.

Sin emulador (sin KVM/x86), sin NDK oficial (solo x86_64), sin @Preview.

adb inalámbrico: emparejar exige **pantalla dividida** Termux | Ajustes (el diálogo de vinculación se cancela
si Ajustes pierde el foco). Emparejado una vez, el puerto de conexión cambia en cada activación →
`termux/bin/adb-tablet` (→ ~/.local/bin) escanea 127.0.0.1:30000-50000 y exporta ANDROID_SERIAL:
`eval "$(adb-tablet)"`. Con eso Claude instala, abre, toca (`input`), lee la UI (`uiautomator dump`), captura
(`screencap`) y lee logs. Skill respaldado en `skills/android-native/`; instrucción global en `claude/CLAUDE.md`.

### No aplica (sin escritorio)

```text
MATE/atajos, rofi, greenclip, flameshot, WezTerm, Sublime, VS Code, Zed, Brave, FreeOffice,
applet de uso de Claude, hook show-mermaid (necesita mmdc + visor de imágenes), no-lock, screensavers
```
Con Termux:X11 + un escritorio liviano se podría recuperar parte; no se hizo.
