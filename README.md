# net-tools

ifconfig for Windows: show and configure interfaces by Linux-style names.

| field | value |
|---|---|
| kind | cli |
| version | 0.1.1 |
| category | net |
| bin | `ifconfig` |
| depends | [argp][] [ifname][] |
| license | MIT |

`ifconfig` shows interfaces under their Linux-style names with addresses, masks, MAC and counters, and configures them: `ifconfig eth0 192.168.1.5/24`, `ifconfig eth0 netmask 255.255.255.0`, `ifconfig wlan0 down`, `ifconfig eth0 dhcp`.

A package of [banix](https://github.com/slnknrr-dev/banix-system-in-batchfile-for-sysadmin), a Unix-like userland for Windows written in batch.

## Install

```bat
batget install net-tools
```

## Status

Works. The code follows the second banix calling convention; output and exit codes match the first version. Every command also comes as one `.bat` file in the release.

## License

MIT, see [LICENSE.md](LICENSE.md). По-русски: [README_RU.md](README_RU.md).

[argp]: https://github.com/slnknrr-dev/argp-lib-in-batchfile-for-pm_batget
[ifname]: https://github.com/slnknrr-dev/ifname-lib-in-batchfile-for-pm_batget
