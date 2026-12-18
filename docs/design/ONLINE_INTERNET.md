> Update 16 December 2026: Online is enabled by default. Hosting starts a server on a private LAN IPv4 and a playable local client. Automatic address selection may pick the wrong adapter on VPN or multi-adapter systems. Internet hosting requires an explicit action. This new flow was tested on localhost only; physical-device testing remains.

# Online over the internet (experimental): no account, no server, no cost

The [LAN lobby](ONLINE_LAN.md) offers an explicit internet hosting option. It needs a compatible home router.
**A real session between two networks has not been run from the development PC.** Everything below marked "tests" ran
on one machine over loopback, with a fake router where a router is needed.

## Why this shape
Every hosted service (relay, lobby, matchmaking) needs an owner account. This mode needs none: one player hosts on
their own device, the home router forwards one UDP port to it, and the other players connect straight to that
address. The host gives them one invite code.

## How it works
- **Host on internet** (lobby button, `NetSession.host_internet`): the server listens on every interface
  (`NetConfig.INTERNET_BIND`), and on a thread `NetUpnp` asks the router by UPnP to forward the game's UDP port
  (24580 by default) and to report its external address. The mapping has a 4 hour lease (permanent only if the router
  refuses leases) and is removed when the server closes (`NetSession.close`).
- **Invite** (`NetInvite`): 18 characters shown as `XXXXXX-XXXXXX-XXXXXX`: address and port (10 characters, base 31),
  the 6-character join code, two check characters. Alphabet without 0, O, 1, I, L. Every single wrong character and
  every swap of two neighbours is refused before any connection is tried (`test_invite_catches_every_typo`).
- **Join**: paste or type the invite in the Invite field and press Join. A bad invite, a host that does not answer
  within 10 s (`NetConfig.CONNECT_TIMEOUT_S`), a wrong join code and a version mismatch each have their own TR/EN text.
- **When the router says no** the lobby says so and names the reason: no UPnP answer, port refused, no external
  address, or the router itself is behind another NAT (its "external" address is private or carrier NAT: a port
  opened there is still closed to the outside). LAN play keeps working. Manual way: forward the UDP port in the
  router, type the public IPv4 address in the Address field, press "Make invite from address".
- **Honest limits shown in the lobby**: hosting works on home Wi-Fi, mobile carriers usually block incoming
  connections, joining works from anywhere, the link is not encrypted. No fake players, no rankings.

## Remote cars on a real link
`NetRaceGlue.RemoteBuffer` (was: samples stamped with their arrival time, clamped at the newest one). Now snapshots are
placed on the sender's clock (sequence number over 20 Hz) and a stalled link is bridged by the car's last speed for
at most 0.25 s (`NetConfig.EXTRAPOLATE_MAX_S`). Measured by `tests/test_net_latency.gd`: a car at 55 m/s on an 80 m
circle, drawn at 60 fps (ideal step 0.92 m per frame), link simulated and seeded. A jump is a frame step above
1.83 m, a freeze a step below 0.09 m.

| link (simulated) | before: jumps / freezes / largest step | after |
|---|---|---|
| clean, 1 ms | 0 / 0 / 0.92 m | 0 / 0 / 0.92 m |
| 80 ms RTT, 10 ms jitter, 2 % loss | 0 / 0 / 1.13 m | 0 / 0 / 1.21 m |
| 150 ms RTT, 20 ms jitter, 2 % loss | 0 / 0 / 1.47 m | 0 / 0 / 1.32 m |
| 150 ms RTT, 40 ms jitter, 5 % loss | 29 / 6 / 3.59 m | 0 / 0 / 1.60 m |
| 150 ms RTT, two snapshots lost every 2 s | 14 / 29 / 3.68 m | 0 / 0 / 1.18 m |

The first three rows were already acceptable; the last two are what a Wi-Fi hiccup or a loaded link does. Whole races
over an impaired relay (80 to 250 ms, up to 10 % loss) were measured earlier for the server side: see ONLINE_LAN.md.
Not measured: the rendered look of a remote car on a real link; the car's heading is not extrapolated.

## Two defects the rendered check found (both fixed here, both would have hit every online race)
`py -3.10 tools/net_ingame_check.py` (one headless server, one headless racer, one rendered game client):
- The rendered client raised `start_grid_intro in base Nil` at every online start: `NetRaceGlue` started the
  countdown while the race scene was still being built, before its camera existed. The start is now deferred to the
  end of the frame (`NetRaceGlue._bind`).
- The rendered client was dropped by the server while it loaded the track (run under GPU load: 0 of its states
  accepted, "dropped in the race"). ENet drops a silent peer after 5 s at the earliest, and a loading client is
  silent. Both sides now use 15 to 30 s (`NetConfig.PEER_TIMEOUT_MIN_MS`, `_MAX_MS`). Same run after the change:
  765 states accepted from the rendered client, 4 of 4 shots, exit 0. Cost: a client that really vanished is noticed
  after 15 s instead of 5 s (its seat was already held for 20 s).

## Security, plainly
- "Host on internet" opens one UDP port of the host's device to the internet for as long as the lobby and the race
  run. Nothing else in the game does this. The plain Host button still refuses every address but loopback.
- What stands behind that port is the existing server hardening: the join code (never sent to clients or logged; the
  invite carries it, so the invite is as secret as the code), 5 hello attempts per address per 10 s, a 5 s hello
  deadline, validated car states, rate caps, a packet size limit.
- No encryption and no authentication: anyone on the path can read the traffic and the join code. An invite shared
  in public lets strangers join. The invite contains the host's public IP address (that is how peers connect).
- If the game is killed, the router mapping stays until its 4 hour lease ends (or until the game hosts again and
  closes cleanly). A router that only grants permanent mappings keeps it until it is removed in the router.

## What ran, where (dev PC, Windows 11, Godot 4.7.2; not a second device, not a second network)
- `tests/test_net_internet.gd`, 14 tests: invite round trip, bad input, every single typo and neighbour swap, public
  address ranges, the router exchange against a fake router (success, lease refused, no gateway, invalid gateway,
  mapping refused, no address, router behind another NAT), the host states (opening, open, failed, manual invite,
  close removes the mapping), LAN host unchanged, a join by invite over a real loopback socket, the unreachable
  timeout, the lobby texts.
- `tests/test_net_latency.gd`, 6 tests: the table above, late/duplicate/restarted snapshots, a sender that stops.
- `py -3.10 tools/net_smoke.py --invite`: one server and two racers as separate game processes; the racers know only
  an invite for 127.0.0.1 (encoded by the Python launcher, decoded by the game); a wrong join code is refused; both
  finish a lap on the Bosphorus track. `evidence/net_smoke/internet_invite_loopback/summary.json`: PASS.
- One real UPnP exchange from this PC (`devtools/net_upnp_probe.gd`): **failed, no gateway** (0 UPnP devices answered
  in 9 s). So on this network the automatic path does not work and the manual path is the one to use; whether the
  router has UPnP switched off or the PC is behind another network was not investigated.
- Lobby captures: `evidence/screens/ui_lobby/internet_open_*.png`, `internet_failed_*.png` (the router answer is fed
  in; 203.0.113.7 is a documentation address).

## Not verified
- A race between two different networks. UPnP against a real router that accepts it. The Windows firewall prompt when
  the game first listens on every interface (the owner must allow it, or inbound packets are dropped).
- iPhone: `UPNP` is in the engine's iOS build, but hosting from a phone on home Wi-Fi was never run; iOS asks for the
  local network permission the first time.
- The host cannot race from the same game window (LAN rule, unchanged): the host device runs the lobby, and a
  second game window on that device joins 127.0.0.1 to race. Three and more racers have the LAN mode's start-rule
  limit (the countdown starts at 2 ready).
- IPv6, NAT-PMP/PCP (some routers speak only that), hole punching through a STUN server (would need an outside
  service; not built).

## Owner check: two devices, two networks (five steps)
1. On the home PC start the game, open Online, press **Host on internet**. Allow the
   Windows firewall prompt for private and public networks if it appears.
2. Read the status line. "Open to the internet" with an invite: go on. "Not open to the internet": forward UDP port
   24580 to the PC in the router, find the public IP (the router's status page), type it in Address, press
   **Make invite from address**. If the lobby said the router is behind another network, stop: this connection
   cannot host (carrier NAT); host from another network.
3. Press Ready on the hosting device. It occupies the first grid slot.
4. On a second device on another network (a phone hotspot is enough) start the game,
   Online, paste the invite in the Invite field, Join, Ready. The race starts when two players are ready.
5. Drive a lap on both. Write down: did the join work, the lobby text if it did not, whether the other car moved
   smoothly, and the finish order on both screens. Then press Back on the host and check in the router that the
   port mapping for "Street Empire" is gone.
