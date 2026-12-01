#!/usr/bin/env bash
#
# 66 Vizite - Docker tabanli PHP + MySQL sunucu baslatici (tek dosya)
#
# Docker'i projeye entegre etmez; hicbir Dockerfile / compose dosyasi olusturmaz.
# Her sey bu script icinde tanimlidir. Web ve MySQL ayri konteynerlerde calisir.
#
# Kullanim:
#   ./baslat.sh              Sunucuyu baslatir (zaten aciksa eskisini kapatir)
#   ./baslat.sh dur          Sunucuyu kapatir
#   ./baslat.sh durum        Sunucunun durumunu gosterir
#   ./baslat.sh log          Sunucu loglarini canli izler (Ctrl+C ile cik)
#
# Port: 8000 (degistirmek icin: PORT=9000 ./baslat.sh)

set -euo pipefail

PORT="${PORT:-8000}"
CONTAINER_PORT="8000"
NAME="66vizite-web"
DB_CONTAINER="66vizite-db"
NETWORK="66vizite-net"
IMAGE="php:8.3-cli-alpine"
DB_IMAGE="mysql:8.4"
DB_NAME_APP="vizite66"
DB_USER_APP="vizite"
DB_PASS_APP='Vizite2026!'
DB_ROOT_PASS='RootVizite2026!'
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

info() { printf '%s\n' "$*"; }
err()  { printf '%s\n' "$*" >&2; }

LOCAL_DIR="/tmp/66vizite_local"
LOCAL_MYSQL_PORT="3307"

find_local_php() {
    if command -v php >/dev/null 2>&1; then command -v php; return 0; fi
    local p
    p="$(ls -d /Applications/Local.app/Contents/Resources/extraResources/lightning-services/php-*/bin/darwin-*/bin/php 2>/dev/null | tail -n1 || true)"
    [ -n "$p" ] && { printf '%s\n' "$p"; return 0; }
    return 1
}

find_local_mysql_base() {
    local d
    d="$(ls -d /Applications/Local.app/Contents/Resources/extraResources/lightning-services/mysql-*/bin/darwin-* 2>/dev/null | tail -n1 || true)"
    [ -n "$d" ] && { printf '%s\n' "$d"; return 0; }
    return 1
}

docker_available() {
    command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1
}

stop_local() {
    local stopped=0 pid
    for pidf in "$LOCAL_DIR/php.pid" "$LOCAL_DIR/mysql.pid"; do
        if [ -f "$pidf" ]; then
            pid="$(cat "$pidf" 2>/dev/null || true)"
            if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
                kill "$pid" 2>/dev/null || true
                stopped=1
            fi
            rm -f "$pidf"
        fi
    done
    rm -f "$LOCAL_DIR/mysql.sock"
    return "$stopped"
}

start_local() {
    local php_bin mysql_base
    php_bin="$(find_local_php || true)"
    mysql_base="$(find_local_mysql_base || true)"
    if [ -z "$php_bin" ] || [ -z "$mysql_base" ]; then
        err "[HATA] Docker calismiyor ve yerel PHP/MySQL bulunamadi. Lutfen Docker Desktop'i acin."
        exit 1
    fi

    stop_local || true
    mkdir -p "$LOCAL_DIR"
    if [ ! -d "$LOCAL_DIR/data/mysql" ]; then
        info "[1/3] Yerel MySQL veri dizini hazirlaniyor..."
        rm -rf "$LOCAL_DIR/data" && mkdir -p "$LOCAL_DIR/data"
        "$mysql_base/bin/mysqld" --no-defaults --initialize-insecure --datadir="$LOCAL_DIR/data" --basedir="$mysql_base" >/dev/null 2>&1
    fi

    info "[1/3] Yerel MySQL 8 baslatiliyor (port: $LOCAL_MYSQL_PORT)..."
    "$mysql_base/bin/mysqld" --no-defaults --datadir="$LOCAL_DIR/data" --basedir="$mysql_base" \
        --port="$LOCAL_MYSQL_PORT" --bind-address=127.0.0.1 \
        --socket="$LOCAL_DIR/mysql.sock" --pid-file="$LOCAL_DIR/mysql.pid" \
        --log-error="$LOCAL_DIR/mysql.err" >/dev/null 2>&1 &

    for _ in $(seq 1 30); do
        if "$mysql_base/bin/mysqladmin" --no-defaults -h 127.0.0.1 -P "$LOCAL_MYSQL_PORT" -u root ping --silent 2>/dev/null; then
            break
        fi
        sleep 0.5
    done

    info "[2/3] Veritabani semasi, sakli yordamlar ve tetikleyiciler yukleniyor..."
    DB_HOST=127.0.0.1 DB_PORT="$LOCAL_MYSQL_PORT" "$php_bin" "$PROJECT_DIR/backend/database/kurulum.php" >/dev/null

    LAN_IP="$(ipconfig getifaddr en0 2>/dev/null || hostname -I 2>/dev/null | awk '{print $1}' || true)"
    info "[3/3] PHP sunucusu baslatiliyor (port: $PORT)..."
    (cd "$PROJECT_DIR" && LAN_IP="$LAN_IP" DB_HOST=127.0.0.1 DB_PORT="$LOCAL_MYSQL_PORT" \
        nohup "$php_bin" -S "0.0.0.0:${PORT}" -t frontend backend/router.php >"$LOCAL_DIR/web.log" 2>&1 & echo $! >"$LOCAL_DIR/php.pid")
    sleep 0.8

    echo
    echo "=================================================="
    echo "   66 Vizite sunucusu hazir! (Yerel PHP + MySQL 8)"
    echo "=================================================="
    echo "   Yerel : http://localhost:${PORT}"
    [ -n "$LAN_IP" ] && echo "   Ag    : http://${LAN_IP}:${PORT}  (telefon erisimi icin)"
    echo ""
    echo "   Durdurmak icin : ./baslat.sh dur"
    echo "   Loglar icin    : ./baslat.sh log"
    echo "=================================================="
}

container_running() {
    [ "$(docker inspect -f '{{.State.Running}}' "$NAME" 2>/dev/null || echo false)" = "true" ]
}

stop_server() {
    local found=0 cid cname

    if ! docker_available; then
        stop_local || found=1
        info "Yerel sunucu ve MySQL kapatildi."
        return 0
    fi

    for cname in "$NAME" "$DB_CONTAINER"; do
        if docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qx "$cname"; then
            info "[1/3] Konteyner kapatiliyor: $cname"
            docker rm -f "$cname" >/dev/null
            found=1
        fi
    done

    for cid in $(docker ps -q --filter "publish=$PORT" 2>/dev/null); do
        cname="$(docker inspect -f '{{.Name}}' "$cid" | sed 's#^/##')"
        info "[2/3] Portu $PORT kullanan konteyner kapatiliyor: $cname"
        docker rm -f "$cid" >/dev/null
        found=1
    done

    docker network rm "$NETWORK" >/dev/null 2>&1 || true

    if [ "$found" -eq 1 ]; then
        info "[3/3] Sunucu ve veritabani kapatildi."
    else
        info "[3/3] Kapatilacak konteyner bulunamadi."
    fi
}

wait_for_mysql() {
    local i
    for i in $(seq 1 60); do
        if docker exec "$DB_CONTAINER" mysqladmin ping -h 127.0.0.1 -uroot -p"$DB_ROOT_PASS" --silent >/dev/null 2>&1; then
            return 0
        fi
        sleep 1
    done
    err "[HATA] MySQL konteyneri hazir olmadi. Loglar:"
    docker logs "$DB_CONTAINER" 2>&1 | tail -20 || true
    return 1
}

start_server() {
    if ! docker_available; then
        start_local
        return 0
    fi
    stop_server

    info "--------------------------------------------------"
    for img in "$IMAGE" "$DB_IMAGE"; do
        if ! docker image inspect "$img" >/dev/null 2>&1; then
            info "[BILGI] Docker imaji ilk kez indiriliyor: $img"
            info "[BILGI] Bu islem bir kereye mahsus, biraz zaman alabilir."
        fi
    done

    docker network create "$NETWORK" >/dev/null 2>&1 || true

    info "[1/4] MySQL konteyneri baslatiliyor..."
    if ! docker run -d \
        --name "$DB_CONTAINER" \
        --network "$NETWORK" \
        -e MYSQL_ROOT_PASSWORD="$DB_ROOT_PASS" \
        -e MYSQL_DATABASE="$DB_NAME_APP" \
        -e MYSQL_USER="$DB_USER_APP" \
        -e MYSQL_PASSWORD="$DB_PASS_APP" \
        "$DB_IMAGE" \
        --character-set-server=utf8mb4 \
        --collation-server=utf8mb4_unicode_ci \
        >/dev/null; then
        err "[HATA] MySQL konteyneri baslatilamadi."
        exit 1
    fi

    wait_for_mysql

    info "[2/4] PHP konteyneri baslatiliyor (arka planda)..."
    LAN_IP="$(hostname -I 2>/dev/null | awk '{print $1}' || true)"
    if [ -z "$LAN_IP" ] && command -v ip >/dev/null 2>&1; then
        LAN_IP="$(ip -o -4 addr show scope global 2>/dev/null | awk '{print $4}' | head -n1 | cut -d/ -f1 || true)"
    fi

    if ! docker run -d \
        --name "$NAME" \
        --network "$NETWORK" \
        -p "${PORT}:${CONTAINER_PORT}" \
        --user "$(id -u):$(id -g)" \
        -e LAN_IP="${LAN_IP}" \
        -e DB_HOST="$DB_CONTAINER" \
        -e DB_NAME="$DB_NAME_APP" \
        -e DB_USER="$DB_USER_APP" \
        -e DB_PASS="$DB_PASS_APP" \
        -e DB_ROOT_PASS="$DB_ROOT_PASS" \
        -v "${PROJECT_DIR}:/app" \
        -w /app \
        "$IMAGE" \
        sh -c "apk add --no-cache --virtual .build-deps \$PHPIZE_DEPS >/dev/null 2>&1 || true; docker-php-ext-install pdo_mysql >/dev/null 2>&1 || { echo '[HATA] pdo_mysql kurulamadi'; exit 1; }; php backend/database/kurulum.php && exec php -S 0.0.0.0:${CONTAINER_PORT} -t frontend backend/router.php" \
        >/dev/null; then
        err ""
        err "[HATA] Web konteyneri baslatilamadi! Port $PORT baska bir yazilim tarafindan kullaniliyor olabilir."
        err "Kullanan sureci bulmak icin: ss -ltnp | grep :${PORT}"
        docker rm -f "$NAME" >/dev/null 2>&1 || true
        docker rm -f "$DB_CONTAINER" >/dev/null 2>&1 || true
        exit 1
    fi

    info "[3/4] Sunucu hazir olana kadar bekleniyor..."
    for _ in $(seq 1 40); do
        if [ "$(docker inspect -f '{{.State.Running}}' "$NAME" 2>/dev/null || echo false)" != "true" ]; then
            err ""
            err "[HATA] Sunucu konteyneri beklenmedik sekilde kapanmis. Son loglar:"
            docker logs "$NAME" 2>&1 | tail -20 || true
            docker rm -f "$NAME" >/dev/null 2>&1 || true
            docker rm -f "$DB_CONTAINER" >/dev/null 2>&1 || true
            exit 1
        fi
        if curl -s -o /dev/null --max-time 2 "http://127.0.0.1:${PORT}/"; then
            break
        fi
        sleep 0.5
    done

    info "[4/4] Tamamlandi."
    echo
    echo "=================================================="
    echo "   66 Vizite sunucusu hazir!"
    echo "=================================================="
    echo "   Yerel : http://localhost:${PORT}"
    if [ -n "$LAN_IP" ]; then
        echo "   Ag    : http://${LAN_IP}:${PORT}  (telefon erisimi icin)"
    fi
    echo ""
    echo "   Durdurmak icin : ./baslat.sh dur"
    echo "   Loglar icin    : ./baslat.sh log"
    echo "=================================================="
}

show_status() {
    if ! docker_available; then
        if [ -f "$LOCAL_DIR/php.pid" ] && kill -0 "$(cat "$LOCAL_DIR/php.pid" 2>/dev/null)" 2>/dev/null; then
            info "[DURUM] Sunucu CALISIYOR (Yerel PHP + MySQL 8, port: $PORT)"
            info "[DURUM] Adres: http://localhost:${PORT}"
        else
            info "[DURUM] Sunucu KAPALI. Baslatmak icin: ./baslat.sh"
        fi
        return 0
    fi
    if container_running; then
        info "[DURUM] Sunucu CALISIYOR (konteyner: $NAME, port: $PORT)"
        info "[DURUM] Veritabani: $DB_CONTAINER (MySQL $DB_IMAGE)"
        info "[DURUM] Adres: http://localhost:${PORT}"
    else
        info "[DURUM] Sunucu KAPALI."
        info "[DURUM] Baslatmak icin: ./baslat.sh"
    fi
}

follow_logs() {
    if ! docker_available; then
        [ -f "$LOCAL_DIR/web.log" ] && tail -f "$LOCAL_DIR/web.log" || err "[HATA] Log dosyasi yok."
        return 0
    fi
    if ! container_running; then
        err "[HATA] Sunucu calismiyor. Once: ./baslat.sh"
        exit 1
    fi
    docker logs -f "$NAME"
}

ARGS_USAGE="Kullanim: $0 [baslat | dur | durum | log]"

case "${1:-baslat}" in
    baslat|start|restart|yeniden) shift || true; start_server ;;
    dur|stop|kapat)               stop_server ;;
    durum|status)                 show_status ;;
    log|loglar)                   follow_logs ;;
    -h|--help|yardim)             info "$ARGS_USAGE" ;;
    *)                            err "[HATA] Bilinmeyen komut: $1"; err "$ARGS_USAGE"; exit 1 ;;
esac
