# cfg generator helpers: emit lines to stdout; finish with `emit <name>` which splits into chained cfg files
HDR() { :; }
W() { local n=$1; for ((i=0;i<n;i++)); do echo wait; done; }
tap() { echo "+$1"; W 1; echo "-$1"; W ${2:-100}; }
hold() { echo "+$1"; W $2; echo "-$1"; }
emit() { # $1 = name; reads stdin, writes dist cfgs name.cfg, name_1.cfg ...
  local d=${EMIT_DIR:-/d/big-projects/hl/dist/x64/tactical-force}
  rm -f $d/$1_*.cfg
  split -l 2000 -d -a 2 - /tmp/p10a_split_$1_
  local files=(/tmp/p10a_split_$1_*) i=0
  for f in "${files[@]}"; do
    local out=$d/$1.cfg; [ $i -gt 0 ] && out=$d/$1_$i.cfg
    cp $f $out
    if [ $((i+1)) -lt ${#files[@]} ]; then echo "exec $1_$((i+1)).cfg" >> $out; fi
    i=$((i+1))
  done
  rm -f /tmp/p10a_split_$1_*
}
