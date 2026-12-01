#!/bin/bash
# alerta_queda.sh — envia o alerta de queda (foto + legenda) pelo Telegram.
# Projeto Alerta de Queda (SOE).
#
# Uso:
#   bash alerta_queda.sh                    -> mensagem de TESTE (sem foto)
#   bash alerta_queda.sh foto.jpg           -> foto com legenda padrão
#   bash alerta_queda.sh foto.jpg "texto"   -> foto com a legenda informada
#
# O token e o chat ficam FORA do repositório, em ~/telegram.conf
# (modelo: telegram.conf.exemplo). Outro caminho: ALERTA_CONF=/caminho/arquivo
#
# Falha de rede: até 4 tentativas, esperando 5, 10 e 20 s entre elas
# (tempo limite de 20 s por tentativa).

CONF=${ALERTA_CONF:-$HOME/telegram.conf}
if [ ! -f "$CONF" ]; then
  echo "ERRO: $CONF não encontrado (copie telegram.conf.exemplo para lá)."
  exit 2
fi
source "$CONF"
if [ -z "$TELEGRAM_BOT_TOKEN" ] || [ -z "$CHAT_ID" ]; then
  echo "ERRO: TELEGRAM_BOT_TOKEN ou CHAT_ID vazio em $CONF."
  exit 2
fi

FOTO=$1
LEGENDA=${2:-"⚠️ Possível QUEDA detectada em $(date '+%d/%m/%Y às %H:%M:%S')"}
API="https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}"

envia() {
  if [ -z "$FOTO" ]; then
    curl -s --max-time 20 -X POST "$API/sendMessage" \
      --form-string chat_id="$CHAT_ID" \
      --form-string text="✅ Teste do Alerta de Queda: o bot está funcionando ($(date '+%d/%m/%Y %H:%M:%S'))."
  elif [ -f "$FOTO" ]; then
    curl -s --max-time 20 -X POST "$API/sendPhoto" \
      --form-string chat_id="$CHAT_ID" -F photo=@"$FOTO" \
      --form-string caption="$LEGENDA"
  else
    curl -s --max-time 20 -X POST "$API/sendMessage" \
      --form-string chat_id="$CHAT_ID" \
      --form-string text="$LEGENDA (foto indisponível)"
  fi
}

for ESPERA in 5 10 20 0; do
  RESPOSTA=$(envia)
  if echo "$RESPOSTA" | grep -q '"ok":true'; then
    echo "Alerta enviado."
    exit 0
  fi
  [ "$ESPERA" -gt 0 ] && sleep "$ESPERA"
done
echo "Falha ao enviar: ${RESPOSTA:-sem resposta (rede?)}"
exit 1
