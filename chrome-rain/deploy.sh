#!/bin/sh
set -e
APP=chrome-rain
HOST=${PI_HOST:-aaaa@pi.taild4dc8e.ts.net}
CHECK="http://pi.taild4dc8e.ts.net:8340/"
cd "$(dirname "$0")"
echo "-> 전송"
ssh -o BatchMode=yes "$HOST" "mkdir -p ~/$APP/www"
COPYFILE_DISABLE=1 tar --no-xattrs -cf - index.html | ssh -o BatchMode=yes "$HOST" "cd ~/$APP/www && tar xf - 2>/dev/null"
COPYFILE_DISABLE=1 tar --no-xattrs -cf - $APP.service | ssh -o BatchMode=yes "$HOST" "cd ~/$APP && tar xf - 2>/dev/null"
echo "-> 서비스 등록/재시작"
ssh -o BatchMode=yes "$HOST" "sudo -n cp ~/$APP/$APP.service /etc/systemd/system/ && sudo -n systemctl daemon-reload && sudo -n systemctl enable $APP >/dev/null 2>&1; sudo -n systemctl restart $APP"
sleep 2
ssh -o BatchMode=yes "$HOST" "systemctl is-active --quiet $APP" && echo "-> 서비스 active"
curl -s -o /dev/null -w "접속 %{http_code}  $CHECK\n" --max-time 10 "$CHECK"
ssh -o BatchMode=yes "$HOST" "journalctl -u $APP -n 5 --no-pager --output=cat"
