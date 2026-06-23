# XTS WebSocket Flutter App

## Connection Flow (Critical!)

```
connect() 
  → onConnect fires       [socket TCP connected]
  → "joined" event fires  [server confirms auth] ← SUBSCRIBE HERE ONLY
  → emit("instruments")   [subscribe to market data]
  → "1502" / "1501" events fire with live data
```

**⚠️ Never subscribe before "joined" fires. The server ignores early subscriptions.**

---

## Setup

```bash
flutter pub get
flutter run
```

---

## Usage

1. **Connect tab** → Enter server URL, token, userID → tap Connect
2. Wait for status to show **"Joined successfully!"** (green)
3. Enter Exchange Segment + Instrument ID → tap Subscribe
4. **Logs tab** → see raw events
5. **Market Data tab** → see live prices

---

## Message Codes

| Code | Description |
|------|-------------|
| 1502 | Touchline — LTP, bid, ask, volume |
| 1501 | Market Depth — order book |
| 1507 | Open Interest |

## Known Valid NSE Instrument IDs (exchangeSegment: 1)

| Instrument | ID |
|------------|----|
| NIFTY 50   | 26000 |
| RELIANCE   | 2885 |
| TCS        | 11536 |
| INFY       | 1594 |

---

## Files

```
lib/
├── main.dart               # App entry, Provider setup
├── xts_socket_service.dart # Socket logic (connect, joined, subscribe)
└── home_page.dart          # UI (Connect / Market Data / Logs tabs)
```
