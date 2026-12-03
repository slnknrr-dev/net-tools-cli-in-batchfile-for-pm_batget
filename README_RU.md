# net-tools

ifconfig для Windows: просмотр и настройка интерфейсов по именам в стиле Linux.

| field | value |
|---|---|
| kind | cli |
| version | 0.1.1 |
| category | net |
| bin | `ifconfig` |
| depends | [argp][] [ifname][] |
| license | MIT |

`ifconfig` показывает интерфейсы под именами в стиле Linux с адресами, масками, MAC и счётчиками и настраивает их: `ifconfig eth0 192.168.1.5/24`, `ifconfig eth0 netmask 255.255.255.0`, `ifconfig wlan0 down`, `ifconfig eth0 dhcp`.

Пакет [banix](https://github.com/slnknrr-dev/banix-system-in-batchfile-for-sysadmin) — Unix-подобного окружения для Windows на batch.

## Установка

```bat
batget install net-tools
```

## Состояние

Работает. Код следует второму соглашению о вызове banix; вывод и коды выхода совпадают с первой версией. Каждая команда есть и одним файлом `.bat` в релизе.

## Лицензия

MIT, см. [LICENSE.md](LICENSE.md). English: [README.md](README.md).

[argp]: https://github.com/slnknrr-dev/argp-lib-in-batchfile-for-pm_batget
[ifname]: https://github.com/slnknrr-dev/ifname-lib-in-batchfile-for-pm_batget
