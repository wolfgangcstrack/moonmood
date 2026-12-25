`dkjson.lua` is David Heiko Kolf's unmodified [dkjson 2.11](https://dkolf.de/dkjson-lua/dkjson-2.11.lua).
The MIT license and copyright are in the source header. Keep them with all copies.

SHA-256 verified against the [publisher's download list](https://dkolf.de/downloads):
`197cb50834c642f84b4cf99fe724932c50e6d9c92faec7ad89aa25e91df4d481`.

Use the pure Lua implementation. LPeg and global module registration are
disabled by default. The transport checks JSON syntax because the default
decoder accepts extensions such as comments and trailing commas.
