# Sourced by each step script. say = on-screen caption; run = type the command, then run it.
C='\033[1;33m'; P='\033[1;32m'; N='\033[0m'
say() { printf "\n${C}# %s${N}\n" "$*"; sleep 1.2; }
type_out() { local s=$1 i; for ((i = 0; i < ${#s}; i++)); do printf '%s' "${s:i:1}"; sleep 0.012; done; }
run() { printf "${P}\$ ${N}"; type_out "$*"; printf '\n'; sleep 0.3; eval "$*"; local rc=$?; sleep 0.8; return $rc; }
