say "Module 3 / step 3: what happens when an image fails to pull"
say "Slack is optional. owh posts to an incoming webhook; a local catcher stands in for Slack here"
run 'pkill -f webhook-catcher; nohup python3 operator-warehouse/infra/guide/webhook-catcher.py 9099 > ~/slack.log 2>/dev/null &'
run '(umask 077; echo http://127.0.0.1:9099/hook > ~/.config/owh/slack-webhook)'
run '(cd operator-warehouse && ./owh/run.sh > /dev/null 2>&1); owh-api GET /settings/integrations | jq -c "{slack, llm}"'
say "A mirror job that asks for an image that does not exist (raw ImageSetConfiguration: admin only)"
run 'cat > bad-isc.yaml <<YAML
kind: ImageSetConfiguration
apiVersion: mirror.openshift.io/v2alpha1
mirror:
  additionalImages:
  - name: registry.redhat.io/ubi9/ubi-minimal:latest
  - name: registry.redhat.io/ubi9/no-such-image:1.0
YAML'
run "JOB=\$(jq -n --rawfile isc bad-isc.yaml '{registry_url: \"\", isc: \$isc}' | owh-api POST /mirror/jobs @- | jq -r .id); echo \$JOB"
run 'until owh-api GET /mirror/jobs/$JOB | jq -e ".job.status | IN(\"pending\",\"running\") | not" >/dev/null; do sleep 5; done'
say "Each image's attempts are recorded and classified; retries only for transient errors"
run 'owh-api GET /mirror/jobs/$JOB/attempts | jq -r ".[] | [.src, .outcome, .error_class // \"-\", .http_status // \"-\"] | @tsv"'
say "The diagnosis: rule-based here (an OpenAI-compatible LLM can add tool-driven checks and retries)"
run 'owh-api GET /mirror/jobs/$JOB | jq "{status: .job.status, diagnosis: .job.diagnosis | {category, root_cause, human_action, analysed_by}}"'
say "And the message Slack would have received"
run 'tail -1 ~/slack.log | jq -r ".blocks[] | .text.text // .elements[0].text"'
