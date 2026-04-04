LOGFILE=$1

mapfile -t tests < <( cat $LOGFILE | awk '
  {
    run=""; delay=""; type=""; start=""; end="";

    if (match($0, /RUN:[[:space:]]*([^[:space:]]+)/, a)) run=a[1]
    if (match($0, /DELAY:[[:space:]]*([^[:space:]]+)/, a)) delay=a[1]
    if (match($0, /TYPE:[[:space:]]*([^[:space:]]+)/, b))  type=b[1]

    if (match($0, /Start:[[:space:]]*([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2})/, s)) start=s[1]
    if (match($0, /End:[[:space:]]*([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2})/, e)) end=e[1]

    if (run   != "") R=run
    if (delay != "") D=delay
    if (type  != "") T=type
    if (start != "") S=start
    if (end   != "") E=end

    # Emit when complete
    if (R != "" && D != "" && T != "" && S != "" && E != "") {
      print R "\t" D "\t" T "\t" S "\t" E
      R=""; D=""; T=""; S=""; E=""
    }
  }'
)

for TEST in "${tests[@]}"; do
  IFS=$'\t' read -r RUN DELAY TYPE START END <<< "$TEST"
  STARTU=$(date -ud "$START" +%s)
  echo $RUN
done
