# Twilight Serpent — Nocturne

Standalone Qt 6 SDDM theme adapted from The Threshold preview.

Preview without logging out:

```bash
sddm-greeter-qt6 --test-mode --theme /home/silverest/.config/quickshell/sddm-nocturne
```

The theme uses SDDM's remembered username and session, authentication signals, and power capabilities. Failed authentication clears the password and keeps the username. Escape dismisses the failure and power dialogs. Shutdown and restart require confirmation.

The artwork uses the blended purple and gold variant. Preview-only controls are removed. The installed theme and SDDM configuration have not been changed.

Validation covered the Qt scene, model bindings, authentication dispatch and failure handling, power dispatch and cancellation with a mock backend, responsive scaling, and launching the real SDDM test greeter. Actual PAM login and system power actions have not been exercised.

Multi-monitor layout: `main.qml` selects the login display using `LoginScreen` in `theme.conf` (default `DP-2`), then a landscape display, then the first available display. Other displays load `AmbientView.qml`. `LoginView.qml` contains authentication controls.
