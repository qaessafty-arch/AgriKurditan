NULL-METHOLOGY {{VERSION}} for Windows (64-bit)
==========================================

A test build for friends. It has not been tested on a Windows PC yet.

Running it
----------
1. Unzip the whole folder anywhere (for example your Desktop).
2. Keep null-mythology.exe and null-mythology.pck together in the same
   folder: the .pck file is the game's data.
3. Double-click null-mythology.exe.

Windows may show "Windows protected your PC" (SmartScreen), because this
build is not signed with a paid certificate. If you trust where you got it,
click "More info", then "Run anyway". Check the file first against the
SHA-256 checksum on the download page if you can.

Needs: 64-bit Windows 10 or 11 and a graphics card with Vulkan support
(most cards from 2016 on). On the first start the game picks its graphics
preset from your PC; change it any time in Settings.

Playing together (co-op)
------------------------
Co-op is peer to peer: one player hosts, the others join with the host's
code. On the same Wi-Fi it works as is. Over the internet the host forwards
UDP port 24711 on their router, or everyone joins the same VPN (for example
Tailscale or ZeroTier). Windows Firewall may ask to allow the game on the
network the first time you host: allow it on private networks.

Privacy
-------
The game sends nothing to any server: no accounts, analytics or ads. In
co-op, your player name, look and IP address go to the other players in
your session only. Settings and saves stay on this PC (in
%APPDATA%\Godot\app_userdata\null-mythology\).

Credits and licences
--------------------
Made with Godot Engine (MIT licence). The engine's licence and those of
the libraries it includes are in THIRD-PARTY-NOTICES.txt.
Art credits, including the CC-BY 4.0 models that require credit, are in
CREDITS.txt and on the game's Credits screen.
