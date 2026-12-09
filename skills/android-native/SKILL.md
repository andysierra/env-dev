---
name: android-native
description: Crear, compilar e instalar apps Android nativas (Kotlin + Jetpack Compose, Gradle/AGP) en la tablet ARM64 (Termux + proot Ubuntu, sin Android Studio). Úsala cuando el usuario pida una app Android, un APK, un proyecto Gradle Android, o compilar/instalar/depurar una app en la tablet.
---

# Android nativo en la tablet (aarch64, proot, sin sudo)

## Toolchain instalado (2026-12-09)
```text
JDK        ~/.local/opt/jdk-21.0.13.1+2          (Temurin, JAVA_HOME)
Gradle     ~/.local/opt/gradle-9.9.3             (usar ./gradlew en proyectos)
SDK        ~/Android/Sdk                          (ANDROID_HOME)
  cmdline-tools/latest = v19.0  ← v22+ envuelve un binario `android` x86_64: NO actualizar
  platforms: android-36, android-37.0, android-37.2
  build-tools: 36.1.0, 37.0.0   (aapt/aapt2/aidl/zipalign/dexdump/split-select → symlinks ARM64; *.x86_64 = originales)
ARM64      ~/.local/opt/android-arm64-tools       (lzhiyong/android-sdk-tools 37.0.0, estáticos: aapt2, adb, zipalign…)
Env        ~/.android-env.sh (cargado desde ~/.bashrc antes del guard y desde ~/.profile)
Global     ~/.gradle/gradle.properties → android.aapt2FromMavenOverride=<aapt2 ARM64>, -Xmx3g, caching, config-cache
```
Si `java` no está en PATH: `source ~/.android-env.sh`.

## Apps de referencia
- `~/workspace/dev/android-todo` — to-do completo (ViewModel + StateFlow, JSON en filesDir, swipe-to-delete con
  Deshacer, filtros, diálogo de edición, dynamic color). Probado en la tablet vía adb. Buen punto de partida para apps CRUD.

## Plantilla verificada
`~/workspace/dev/android-hello` — AGP 9.5.3 + Kotlin 2.5.0 (plugin compose) + Compose BOM 2026.12.00, minSdk 26.
Copiarla para proyectos nuevos (cambiar namespace/applicationId/rootProject.name). Primer build ~1-2 min, incrementales ~20 s.

Reglas aprendidas:
- AGP 9 trae Kotlin integrado: NO aplicar `org.jetbrains.kotlin.android`; sí `org.jetbrains.kotlin.plugin.compose`.
- Compose 2026.12 exige compileSdk ≥ 37.1 → `compileSdk { version = release(37) { minorApiLevel = 2 } }`.
- Al instalar build-tools/platforms nuevos: `sdkmanager "build-tools;X"` y luego reemplazar sus binarios x86_64 por symlinks a ~/.local/opt/android-arm64-tools/build-tools/ (comprobar con `file`).
- `local.properties` con `sdk.dir=$HOME/Android/Sdk`.
- Aviso "Unable to strip libandroidx.graphics.path.so" = inofensivo (no hay NDK).

## Compilar e instalar
```bash
./gradlew assembleDebug --console=plain
cp app/build/outputs/apk/debug/app-debug.apk /sdcard/Download/<app>.apk && termux-open /sdcard/Download/<app>.apk
```
termux-open abre el instalador de Android (el humano confirma; Termux necesita permiso "instalar apps desconocidas").
Verificar: `aapt2 dump badging <apk>`, `$ANDROID_HOME/build-tools/37.0.0/apksigner verify --print-certs <apk>`.

## adb inalámbrico (Claude ve y maneja la tablet)
Emparejar (una vez): el diálogo "Pair device with pairing code" se cancela si Ajustes pierde el foco →
el humano usa **pantalla dividida** Termux | Ajustes y escribe el puerto y el código (o toma captura; se lee de
/sdcard/DCIM/Screenshots, copiándola antes al scratchpad). `adb pair 127.0.0.1:<puerto-par> <código>`.
Ya emparejada el 2026-12-09 (clave en ~/.android/adbkey). El puerto de conexión **cambia** cada vez que se
reactiva la depuración → NO guardar puertos: reconectar siempre con `eval "$(adb-tablet)"`
(~/.local/bin/adb-tablet: escanea 127.0.0.1:30000-50000, conecta y exporta ANDROID_SERIAL, ~4 s).
Si falla: pedir al humano que active Depuración inalámbrica; si se perdió el emparejamiento, re-emparejar como arriba.

```bash
adb install -r app-debug.apk && adb shell am start -W -n <pkg>/.MainActivity
adb exec-out screencap -p > $SCRATCH/s.png        # luego Read → la veo
adb shell uiautomator dump /sdcard/ui.xml && adb exec-out cat /sdcard/ui.xml   # textos + bounds (Compose incluido)
adb shell input tap X Y | input text "con%sespacios" | input keyevent 66 (Enter) / 111 (Esc, cierra teclado)
adb shell run-as <pkg> cat files/<archivo>      # datos internos (solo builds debug)
adb logcat -c ; adb logcat -d -b crash          # crashes
```
Coordenadas de `input tap` = píxeles reales (2800x1752), las mismas que los bounds de uiautomator.
Tras cerrar el teclado esperar ~1 s antes de tocar (el layout se reacomoda y el toque se pierde).

## Límites
- Sin emulador (ni KVM ni x86) → se prueba en la propia tablet.
- Sin NDK oficial (solo x86_64) → no C/C++ vía CMake/ndk-build.
- Sin Android Studio: no hay preview de @Preview; validar instalando.
- Release: crear keystore con `keytool` (JDK) y signingConfig; nunca commitear el keystore ni sus claves.
