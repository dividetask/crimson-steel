# Troubleshooting Issues

Betatest notes, recorded as the author reports them. No diagnosis or fixes here.

Device logs: [device_logs.md](device_logs.md).

## Entry format

```
### N — Short title
- **Reported:** date
- **Device / version:** device and app version
- **What happened:** what the author saw, in their words.
- **Logs:** links to files in `device-logs/`.
```

## Issues

### 1 — Connection error messages pop up on the tablet
- **Reported:** 2026-12-10
- **Device / version:** Stumpy's tablet (Lenovo TB-8505FS, Android 10), app v0.171 b (3013), server f177023
- **What happened:** "I am having connection error messages popping up in the tablet."
  - Screenshot, 12:01: a dialog over the Initiative tab reads "No devices found. Make sure devices are turned on and available to connect." with CANCEL / TRY AGAIN. The status bar shows the Wi-Fi icon with an x.
  - Log, 12:00:54–12:01:40: the app connected to http://10.42.0.1:4567, asked Android to join the hotspot "Crimson Steel" (12:00:55), and logged "Android did not join "Crimson Steel"" at 12:01:40.
  - Log, 11:19–11:27: "live updates dropped (ConnectException: Failed to connect to /10.42.0.1:4567)" every 15 s, "No reply to the discovery broadcast" at 11:20:15. Connected again at 11:32:22.
- **Logs:**
  - [20261210-120220-stumpy.log](../../device-logs/20261210-120220-stumpy.log)
  - [20261210-120225-stumpy-ab4b26aa-lenovo-tb-8505fs-1.jpg](../../device-logs/20261210-120225-stumpy-ab4b26aa-lenovo-tb-8505fs-1.jpg)
  - [20261210-120225-stumpy-ab4b26aa-lenovo-tb-8505fs.log](../../device-logs/20261210-120225-stumpy-ab4b26aa-lenovo-tb-8505fs.log)
  - Other devices at the same time: [20261210-120157-olga.log](../../device-logs/20261210-120157-olga.log), [20261210-120157-olga.png](../../device-logs/20261210-120157-olga.png), [20261210-120237-device-d1a39f7d.log](../../device-logs/20261210-120237-device-d1a39f7d.log)
