# WatchProtocol

`WatchProtocol` contains the Swift implementation boundary for the recovered DiLink Watch API.

## Included

- `WatchCipher.swift`: AES-CBC and HMAC-SHA256 business layer.
- `WatchPy.swift`: JSON-like value serialization, Base64 and HEX helpers.
- `WatchTransport.swift`: HTTP request envelope and an explicit WBSK `WatchTransportCipher` adapter.
- `WatchApiClient.swift`: endpoint table, request construction and response unwrapping.
- `WatchTypes.swift`: session, endpoint, response and error types.

## Important implementation boundary

The Android app's WBSK layer is implemented by a native `CryptoTool` plus APK assets. The iOS target currently exposes that dependency through `WatchTransportCipher`; `UnconfiguredWatchTransportCipher` raises `unsupportedTransport` until a reviewed iOS WBSK implementation is linked.

The app project can compile the protocol layer without embedding runtime VINs, tokens, request serials or key material. Session values must come from the Keychain/session adapter at runtime.
