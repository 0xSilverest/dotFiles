# Twilight Serpent · Nocturne

Nocturne is the everyday bar, loaded by ~/.config/quickshell/shell.qml through NocturneShell.qml. Existing Hyprland autostart and restart shortcuts continue to use that path.

The desktop rail reserves 50 logical pixels at the top of DP-2, falling back to eDP-1 or the first available output. Its surface is transparent and passes desktop clicks through below the rail when panels are closed. Opening a panel enables outside-click dismissal and keyboard focus; closing it releases both. The rail uses 86% of the showcase size, while panels keep their normal size.

The correspondence panel keeps the last eighty letters and clears them on request; quiet hours leave only urgent ones. Letters arrive as 300px slips that borrow the wrong-password seal: a background fading out at both edges, a gold hairline above and below — rose when urgent — a flicker on arrival, and the sender's name decrypting out of noise. Each slip leads with a 34px disc: the notification's image when it carries one, sender initials for chat apps, cover art from the matching MPRIS player for music, the app icon otherwise, and the serpent as the last resort.

Every menu scrolls from the keyboard: Up and Down or J and K move a line, PageUp and PageDown move a page, and Home and End jump to the ends. The correspondence list, sound and network device lists, tray menu and player picker share the same keys. The application and window launcher keeps plain letters for search, so it moves with Up and Down or Ctrl+J and Ctrl+K instead.

The left crest carries the Makcasa “TWILIGHT SERPENT” wordmark from the SDDM theme and opens the launcher. Other controls open vitals, sound output, microphone input, media players, network connections and system tray. One panel is open at a time. Click the trigger again, click outside or press Escape to dismiss it. Super+F/E/X opens applications, windows and session controls through the matching standalone launcher, closing any bar panel first.

Volume, mute and device controls affect the real session. Network status follows Ethernet, Wi-Fi or disconnected state, using default-route priority. NetworkManager handles Wi-Fi scanning, saved connections and passwords. Tray icons support activation, context menus, secondary activation and scrolling. The player picker follows an automatically selected playing app or a specific MPRIS player.

Laptops gain a battery reading between the tray and the clock. It appears only when UPower reports a system battery, so desktops and wireless mice never show one. It turns gold on mains power, amber at 20% and red at 10%; hovering gives the time remaining. Clicking it opens power draw, battery health and the saver, balanced and performance modes; Left/Right or H and L switch mode. Modes go through the power profiles interface, provided by tlp-pd on laptops, and performance is hidden where the hardware lacks it. An urgent letter arrives once per discharge at 20%, even during quiet hours.

The separate windowed showcase remains available with `quickshell --no-duplicate --path ~/.config/quickshell/nocturne/shell.qml`. Its workspace buttons simulate selection; everyday bar workspaces use real Hyprland dispatches.

Meta+Shift+Space toggles the player panel. Space plays or pauses, Left/Right changes track, Up/Down cycles player selection, and Escape closes it. The hardware media keys use Nocturne directly. They immediately control the selected player; Auto follows a playing player. Player selection is explicit through Meta+Shift+Space or the bar’s media button. The former Rofi smart-playerctl script is no longer used by those bindings.
