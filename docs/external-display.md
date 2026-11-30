# External display terminal

Termux can cast the current terminal session to a presentation-capable Android display, including a
USB-C/HDMI monitor or an Android simulated secondary display. Start or stop it with **Cast to display**
in the drawer or the terminal context menu. While casting, the phone remains the input device and its
top status bar provides text-size and stop controls.

## Owner and follower views

Both screens render the same `TerminalSession`, but only one `TerminalView` may determine the
session's columns and rows. The `TerminalView` hosted by `android.app.Presentation` is the size owner,
so the shell uses the external display's available native-resolution grid. The phone view becomes a
follower: it never resizes the session and instead auto-fits the owner's complete grid. When casting
stops, the phone restores its previous text size and takes ownership of the grid again.

Screen updates are delivered to the phone follower first and the presentation owner second. This lets
the follower consume terminal scroll information before the owner clears the shared scroll counter.

## Testing with a simulated display

1. Enable Android Developer options.
2. Open **Developer options > Simulate secondary displays**.
3. Select a simulated resolution.
4. Open Termux and choose **Cast to display**.
5. Verify that the simulated display determines the shell rows and columns, the full grid remains
   visible on the phone, session switching updates both screens, and A-/A+ changes external text size.
6. Disable the simulated display and verify that casting stops and the phone takes size ownership.

## Known limitations

- Wired video requires the device to support USB-C DisplayPort Alt Mode (or another Android-supported
  presentation output). USB DisplayLink adapters are not supported by `Presentation` and will not work.
- The presentation is tied to `TermuxActivity`. It is dismissed when the activity is destroyed.
- For this MVP, the presentation may remain visible while the activity is stopped, but background
  refresh and input are not supported.
- The external terminal is intentionally non-focusable and does not accept direct keyboard or touch
  input.
