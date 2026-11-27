# Summit Smackdown

A satirical low-poly 3D arcade fighter for Android, built with Godot 4.3. Every tyrant here is a buffoon.

## Install on your phone
Every push to `main` builds a signed APK. Open the latest **Release** on this repo from your phone,
download `summit-smackdown.apk`, and open it (allow "install unknown apps" for your browser when asked).

## Controls
Phone: on-screen pad (left), P = punch, K = kick, S = special, SUPER when the power bar is full. Tap the timer to pause.
Keyboard: A/D move, W jump, S crouch (hold away from the opponent to block), J punch, K kick, L special, I super.

## Code layout
- `scripts/main.gd`: game flow, fight logic, AI, stage, effects, camera
- `scripts/model.gd`: builds the low-poly caricature fighters from primitive meshes
- `scripts/hud.gd`: HUD, menus, touch controls
- `.github/workflows/android.yml`: CI build to APK

## Keeping one signing key
Without a `KEYSTORE_BASE64` repo secret, each build is signed with a new throwaway key, so you must uninstall
the old version before installing a new one. To avoid that, add a base64-encoded debug keystore
(alias `androiddebugkey`, password `android`) as the `KEYSTORE_BASE64` Actions secret.
