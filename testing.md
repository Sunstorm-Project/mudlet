# Testing

## Solaris 7 SPARC

The Mudlet 4.20.1 SVR4 package was installed in a Solaris 7 SPARC QEMU guest. Package verification and dynamic relocation checks passed. The client ran under Xsun with Qt 6.11.0-r2. Independent X11 pixel readback confirmed the visible application window rendered.

A local server sent ANSI text over plain TCP and over certificate-verified TLS. Both connections exercised the installed application's Lua trigger and bundled Lua modules. The encrypted test trusted a temporary local CA and kept certificate and hostname checks enabled. A separate native Qt probe rejected a mismatched server identity.
