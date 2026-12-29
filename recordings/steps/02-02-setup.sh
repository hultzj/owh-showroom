say "Module 2 / step 2: prepare the builder"
say "Your Red Hat pull secret lives in ~/.config/owh (mode 0600). Only its registry names are shown"
run 'stat -c "%a %n" ~/.config/owh/pull-secret.json'
run "jq -r '.auths | keys[]' ~/.config/owh/pull-secret.json"
say "setup.sh: TLS registry on :5000, PostgreSQL on 127.0.0.1, oc-mirror wrapper, then a self-check"
run 'bash operator-warehouse/infra/builder/setup.sh 2>&1 | grep -vE "^(Copying|Writing|Storing|Getting)"'
run 'systemctl --user --no-pager list-units "owh-*" --plain --no-legend'
