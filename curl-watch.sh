#!/usr/bin/env bash
set -euo pipefail

SERVICE="${1:-vpa-demo-svc}"
LOCAL_PORT="${2:-8080}"
URL="http://127.0.0.1:${LOCAL_PORT}/"

PF_PID=""

start_pf() {
  # si había uno, mátalo
  if [[ -n "${PF_PID}" ]] && kill -0 "${PF_PID}" >/dev/null 2>&1; then
    kill "${PF_PID}" >/dev/null 2>&1 || true
    wait "${PF_PID}" >/dev/null 2>&1 || true
  fi

  # arranca nuevo
  kubectl port-forward "svc/${SERVICE}" "${LOCAL_PORT}:80" >/tmp/port-forward.log 2>&1 &
  PF_PID=$!

  # espera a que responda (o que muera)
  for _ in $(seq 1 40); do
    if ! kill -0 "${PF_PID}" >/dev/null 2>&1; then
      echo "port-forward murió al iniciar. Log:"
      tail -n 30 /tmp/port-forward.log || true
      return 1
    fi

    if curl -fsS -m 1 -o /dev/null "${URL}" >/dev/null 2>&1; then
      return 0
    fi
    sleep 0.25
  done

  echo "port-forward no quedó listo. Log:"
  tail -n 30 /tmp/port-forward.log || true
  return 1
}

cleanup() {
  if [[ -n "${PF_PID}" ]] && kill -0 "${PF_PID}" >/dev/null 2>&1; then
    kill "${PF_PID}" >/dev/null 2>&1 || true
    wait "${PF_PID}" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

echo "Iniciando port-forward a svc/${SERVICE} en ${URL}"
start_pf

echo "Port-forward listo. Ctrl+C para detener."

while true; do
  ts="$(date '+%H:%M:%S')"

  # timeout corto para que no se quede pegado cuando el pod muere
  code="$(curl -s -m 1 -o /dev/null -w "%{http_code}" "${URL}" || echo "000")"

  if [[ "${code}" == "200" ]]; then
    echo "${ts} OK ${code}"
  else
    echo "${ts} ERROR ${code} (revisando port-forward...)"

    # Si el port-forward murió, reinícialo.
    if [[ -z "${PF_PID}" ]] || ! kill -0 "${PF_PID}" >/dev/null 2>&1; then
      echo "${ts} port-forward está muerto, reiniciando..."
      start_pf || true
    else
      # A veces no muere pero queda dañado → reinicio forzado si llevas errores seguidos
      echo "${ts} port-forward sigue vivo pero el backend no responde; reiniciando para reenganchar endpoints..."
      start_pf || true
    fi
  fi

  sleep 1
done
