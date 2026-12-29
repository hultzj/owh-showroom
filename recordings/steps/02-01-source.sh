export RSYNC_RSH="ssh -F $HOME/.ssh/owh-guide.conf"; ssh() { command ssh -F "$HOME/.ssh/owh-guide.conf" "$@"; }
cd ~/Projects/operator-warehouse
say "Module 2 / step 1: put the owh source on the builder"
say "From your workstation's checkout (git clone on the builder works the same if it has repo access)"
run 'git log --oneline -1'
run 'rsync -az --exclude .git --exclude node_modules --exclude target ./ builder:operator-warehouse/'
run "ssh builder 'cat /etc/redhat-release; ls operator-warehouse'"
