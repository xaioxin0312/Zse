# App A Android runtime capture report

- Capture time: 2026-12-22 18:12 (Asia/Shanghai)
- Package: `com.byd.autosignin`
- Version: `2.3.0`
- Device: LDPlayer `emulator-5554`
- Proxy: emulator global HTTP proxy `127.0.0.1:8080`; ADB reverse `tcp:8080 -> tcp:8080`
- Proxy process: `mitmdump.exe` with `mitm_metadata_only.py`

## Actions performed

1. Launched `com.byd.autosignin/.MainActivity`.
2. Confirmed the main screen was visible and showed the seeded vehicle state (`892 km`, battery `88%`, fuel `46%`, updated text `刚刚更新`).
3. Tapped the top refresh control at its accessibility bounds `[657,75][783,219]`.
4. Force-stopped and relaunched the app, then repeated the capture window.
5. Extended the addon to record `CONNECT` host metadata for `dilinksuperappserver-cn.byd.auto`, while retaining metadata-only behavior (no header values, query values, or body contents).

## Result

No `CONNECT` or HTTP response for `dilinksuperappserver-cn.byd.auto` was observed. `android-runtime-metadata.jsonl` was not created. The app remained on the same screen and no BYD request metadata was available to add to the route candidates.

The emulator log contained generic TLS handshake warnings during the run, but no BYD hostname was associated with those warnings. A non-root `tcpdump` attempt was also rejected by the emulator (`Operation not permitted`), so there is no pcap artifact.

## Interpretation

This run does not establish a runtime API route. The current evidence remains static APK evidence plus the seeded UI state. Possible causes include the screen being backed by local/demo data, the app using a networking stack that ignores the Android global proxy, or a TLS trust/pinning failure before mitmproxy can expose a host. No certificate-pinning bypass was performed.

The metadata-only addon is left updated for a future run. A capture that yields a request requires a user action that is known to force a cloud operation (for example, an authenticated sign-in or an explicit vehicle-status refresh that is not satisfied from cache).
