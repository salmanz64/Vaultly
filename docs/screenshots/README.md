# Screenshots

These screenshots are shown in the root `README.md`.

## Files

| Filename | Screen |
| --- | --- |
| `home.jpeg` | Home dashboard (balance card, quick stats) |
| `transactions.jpeg` | Transactions list with search/filters |
| `budgets.jpeg` | Budgets screen |
| `analytics.jpeg` | Analytics charts |
| `settings.jpeg` | Settings screen (shows "Made by Salman") |

## Capturing from an emulator/device

With the app open on the screen you want to capture:

```powershell
adb shell screencap -p /sdcard/vaultly-home.png
adb pull /sdcard/vaultly-home.png docs/screenshots/home.jpeg
adb shell rm /sdcard/vaultly-home.png
```

Repeat for each screen, replacing `home` with the filename above.

Tips:
- Use a clean, readable state (e.g. a few sample transactions, not empty screens).
- Portrait screenshots around 720x1600 work well for the README gallery.
- Keep filenames exactly as listed so the README links don't break.
