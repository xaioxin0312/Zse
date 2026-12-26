from mitmproxy import http
import json
from pathlib import Path

OUT = Path(r"D:\RJ\AIII\破甲\MergedGarage\Docs\android-runtime-metadata.jsonl")
HOST = "dilinksuperappserver-cn.byd.auto"

class MetadataOnly:
    def _write(self, record: dict) -> None:
        OUT.parent.mkdir(parents=True, exist_ok=True)
        with OUT.open("a", encoding="utf-8") as f:
            f.write(json.dumps(record, ensure_ascii=False) + "\n")
        print("BYD_FLOW", json.dumps(record, ensure_ascii=False))

    def http_connect(self, flow: http.HTTPFlow) -> None:
        host = flow.request.pretty_host.lower()
        if host != HOST:
            return
        self._write({
            "event": "http_connect",
            "method": "CONNECT",
            "host": host,
            "port": flow.request.port,
            "note": "CONNECT metadata only; TLS payload and headers are not stored."
        })

    def response(self, flow: http.HTTPFlow) -> None:
        if flow.request.pretty_host.lower() != HOST:
            return
        record = {
            "event": "response",
            "method": flow.request.method,
            "host": flow.request.pretty_host.lower(),
            "path": flow.request.path.split("?", 1)[0],
            "requestHeaderNames": sorted(k.lower() for k in flow.request.headers.keys()),
            "requestBodyBytes": len(flow.request.raw_content or b""),
            "responseStatus": flow.response.status_code if flow.response else None,
            "responseHeaderNames": sorted(k.lower() for k in flow.response.headers.keys()) if flow.response else [],
            "responseBodyBytes": len(flow.response.raw_content or b"") if flow.response else 0,
            "elapsedSeconds": round(flow.response.timestamp_end - flow.request.timestamp_start, 3) if flow.response and flow.response.timestamp_end else None,
            "note": "Metadata only; no header values, query values or body contents stored."
        }
        self._write(record)

addons = [MetadataOnly()]
