#!/bin/bash
# CKA-style grader engine (shared). Each mock exam's grader.sh defines EXAM_* settings and q1..qN.
# sync.py concatenates this file + the exam's grader.sh and embeds it in background.sh, which
# installs it at /opt/.exam/grade.sh.
#
#   grade.sh record <n>   step Check: grade question n silently, store the result, reveal nothing
#   grade.sh report       end of exam: re-grade every question against final cluster state
#
# Like the real exam: partial credit per requirement, results hidden until you submit, final
# state is what counts. Because this cluster is shared (the real exam gives each question its own
# cluster), if the API server is down at submit time, API-dependent questions fall back to the
# score recorded at their last Check.
export KUBECONFIG=/root/.kube/config
DIR=/opt/.exam
mkdir -p "$DIR/results"
WAIT=${WAIT:-6}          # seconds to let things settle per wait (x2)
API_UP=1

kc() { [ "$API_UP" = 1 ] || return 1; kubectl --request-timeout=8s "$@"; }
eq()  { [ "$1" = "$2" ]; }
has() { case "$1" in *"$2"*) return 0 ;; *) return 1 ;; esac; }
ge()  { [ "${1:-0}" -ge "$2" ] 2>/dev/null; }
waitfor() { local n=$1; shift; for _ in $(seq 1 "$n"); do "$@" >/dev/null 2>&1 && return 0; sleep 2; done; return 1; }
on_node01() { ssh -o StrictHostKeyChecking=no -o ConnectTimeout=8 -o BatchMode=yes node01 "$@"; }

GOT=0; MAX=0; LINES=""
check() { # check <points> "<requirement>" <command...>
  local pts=$1 label=$2; shift 2
  MAX=$((MAX + pts))
  if "$@" >/dev/null 2>&1; then
    GOT=$((GOT + pts)); LINES+=$(printf '    %-7s %s' "+$pts" "$label")$'\n'
  else
    LINES+=$(printf '    %-7s %s' "0/$pts" "$label")$'\n'
  fi
}
note() { LINES+="    note:   $*"$'\n'; }

grade_q() { # grade_q <n>  -> writes $DIR/results/q<n>.{score,max,detail}
  local n=$1
  GOT=0; MAX=0; LINES=""
  "q$n"
  echo "$GOT" > "$DIR/results/q$n.score"
  echo "$MAX" > "$DIR/results/q$n.max"
  printf '%s' "$LINES" > "$DIR/results/q$n.detail"
}

api_check() {
  kubectl --request-timeout=5s get --raw=/readyz >/dev/null 2>&1 && API_UP=1 || API_UP=0
}

case "$1" in
  record)
    command -v jq >/dev/null || { echo "jq missing: apt-get install -y jq"; exit 0; }
    api_check
    n=$2
    if [ "$API_UP" = 0 ] && [ "$n" != "$EXAM_TROUBLESHOOT_Q" ]; then
      echo "The API server is not answering, so Q$n cannot be recorded right now."
      echo "Your previously recorded answer (if any) is kept. Move on and come back."
      exit 0
    fi
    WAIT=3 grade_q "$n"
    date +%s > "$DIR/results/q$n.at"
    echo "Answer for Q$n recorded. Like the real exam, scores are revealed only when you submit."
    echo "You can change your answer and press Check again any time before submitting."
    ;;
  report)
    command -v jq >/dev/null || { echo "jq missing: apt-get install -y jq"; exit 0; }
    api_check
    TOTAL=0; MAXT=0; OUT=""
    for n in $(seq 1 "$EXAM_QUESTIONS"); do
      title_var="EXAM_Q${n}_TITLE"; pts_var="EXAM_Q${n}_POINTS"
      cp "$DIR/results/q$n.score" "$DIR/results/q$n.recorded" 2>/dev/null
      grade_q "$n"
      s=$GOT; m=$MAX; src="final cluster state"
      if [ "$API_UP" = 0 ] && [ "$n" != "$EXAM_TROUBLESHOOT_Q" ]; then
        if [ -f "$DIR/results/q$n.recorded" ]; then
          s=$(cat "$DIR/results/q$n.recorded"); src="recorded at your last Check (API server down at submit)"
        else
          src="API server down at submit and never checked"
        fi
      fi
      TOTAL=$((TOTAL + s)); MAXT=$((MAXT + m))
      OUT+=$(printf '\nQ%-3s %-40s %2s / %-2s  (%s)' "$n" "${!title_var}" "$s" "$m" "$src")$'\n'
      OUT+="$(cat "$DIR/results/q$n.detail")"$'\n'
    done
    PCT=$(( MAXT > 0 ? TOTAL * 100 / MAXT : 0 ))
    S=$(cat /opt/.exam-start 2>/dev/null || date +%s)
    USED=$(( ($(date +%s) - S) / 60 )); LIMIT=$(cat /opt/.exam-length 2>/dev/null || echo "?")
    {
      echo "================ $EXAM_NAME — score report ================"
      [ "$API_UP" = 0 ] && echo "WARNING: the API server was unreachable at submit time."
      printf '%s' "$OUT"
      echo
      echo "-------------------------------------------------------------"
      printf 'Score: %s / %s  (%s%%)   Pass mark: %s%%   Time used: %s of %s min\n' \
        "$TOTAL" "$MAXT" "$PCT" "$EXAM_PASS_PCT" "$USED" "$LIMIT"
      if [ "$PCT" -ge "$EXAM_PASS_PCT" ]; then echo "Result: PASS"; else echo "Result: FAIL"; fi
      [ "$LIMIT" != "?" ] && [ "$USED" -gt "$LIMIT" ] && \
        echo "You went over time. In the real exam, work after the deadline is not scored."
      echo "Worked solutions with explanations are on the final page."
    } | tee "$DIR/report.txt"
    ;;
  *) echo "usage: grade.sh record <n> | report"; exit 0 ;;
esac
exit 0
