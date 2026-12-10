# Nocturne launcher

Super+F opens applications, Super+E switches windows, and Super+X opens session controls. The TWILIGHT badge opens the same launcher inside the Nocturne preview. The showcase now displays the launcher in its first card.

Type to search, use Up and Down to select, PageUp and PageDown to move a page, or Ctrl+J and Ctrl+K to move a row, then Enter to launch. Stars pin applications above frequently used applications when the search is empty. Usage history carries over from the previous launcher. Pins and history are shared between the keyboard launcher and preview through the Nocturne state file.

Lock acts immediately. Logout, restart and shutdown require confirmation. Confirmations focus Cancel; Tab switches between Cancel and the action, Enter activates the focused choice, and Escape cancels. Escape or an outside click closes the launcher.

LauncherModel.qml and LauncherPanel.qml are shared with the preview through local symbolic links. Small visual controls are linked in the other direction, keeping each Quickshell configuration's imports inside its own directory.

Meta+R opens the command runner, Meta+B opens URLs and web search, and Meta+P chooses a chrono-overlay routine. The runner offers executable completion and recent command history. Tab completes the selected command; Ctrl+Enter runs it in Kitty, or use the Terminal toggle. Normal Enter runs without a terminal. Shell arguments and pipelines are supported through Bash.

Web entries open through the configured default browser. Search text is URL encoded and recent URLs are saved. Existing URL history is imported from the former rofi-firefox history file. Routine selection discovers names through chrono-overlay --list and passes the chosen name as a single argument.

The command runner shows faint inline completions from the existing executable list and command history. Right Arrow accepts a suggestion at the end of the text. Suggestions hide when moving the cursor or selecting text. No background service or model is needed.

Keyboard application, window, command, web and routine menus omit session controls. The Twilight Serpent crest and showcase launcher retain the hanging session buttons. Meta+X remains the dedicated session menu. Popup height follows the visible content so the final result row and buttons are not clipped.
