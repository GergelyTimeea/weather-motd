# Weather MOTD for Dev VM

## Scop
La boot, VM-ul ia vremea pentru orașul configurat și rescrie `/etc/motd`, care se afișează la fiecare login.

## Fișiere
- `/usr/local/sbin/weather.sh` – scriptul (idempotent, sigur: `set -euo pipefail`)
- `/etc/systemd/system/weather.service` – unitatea systemd (Type=oneshot, RemainAfterExit=yes)
- `/etc/default/weather` – configurare (ex: `CITY=Timisoara`, `BONUS=1`)

## Instalare

### 1) Config oraș (și bonus)
echo "CITY=Timisoara" | sudo tee /etc/default/weather
echo "BONUS=1"        | sudo tee -a /etc/default/weather   # optional

### 2) Scriptul (dacă nu e deja acolo)
sudo cp weather.sh /usr/local/sbin/weather.sh
sudo sed -i 's/\r$//' /usr/local/sbin/weather.sh   # previne "Exec format error" (CRLF)
sudo chmod 0755 /usr/local/sbin/weather.sh

### 3) Unitatea systemd
sudo cp weather.service /etc/systemd/system/weather.service
sudo systemctl daemon-reload
sudo systemctl enable --now weather.service

## Exemplu Output MOTD
==== Welcome to your Dev VM ====
City: Timisoara
Weather today: Sunny +20°C ↙7km/h
Uptime: up 29 minutes
Disk (/): 3% used of 100G (2.2G used)
Hostname: ip-172-31-18-78.eu-north-1.compute.internal
Time: 2025-08-19 10:31:01 UTC
===============================

## Bonus Features (implementate)
- Uptime + Disk usage în MOTD (`BONUS=1`)
- Log al fetch-urilor în `/var/log/weather.log`

## Troubleshooting

### "Exec format error" la pornirea serviciului:
sudo sed -i 's/\r$//' /usr/local/sbin/weather.sh
head -n1 /usr/local/sbin/weather.sh    # trebuie să fie: #!/usr/bin/env bash
sudo chmod 0755 /usr/local/sbin/weather.sh
sudo systemctl daemon-reload && sudo systemctl restart weather.service

### MOTD nu se vede la login:
- verifică `pam_motd` în `/etc/pam.d/sshd`
- verifică `PrintMotd no` în `/etc/ssh/sshd_config`

