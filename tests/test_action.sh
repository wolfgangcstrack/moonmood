#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/moon-action.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
cd "$root"
unset MOON_TOKEN

# Extract the actual composite step and check the caller's credential boundaries.
ruby -rpsych - "$tmp" <<'RUBY'
def load_yaml(path)
  Psych.safe_load(File.read(path))
end
dir = ARGV.fetch(0)
action = load_yaml("action.yml")
raise unless action.dig("runs", "using") == "composite"
steps = action.fetch("runs").fetch("steps")
step = steps.first
raise unless steps.size == 1 && step.fetch("shell") == "bash"
raise unless step.fetch("env") == {
  "ACTION_DIR" => '${{ github.action_path }}',
  "PLATFORM" => '${{ inputs.platform }}', "APPLY" => '${{ inputs.apply }}'
}
raise if step.fetch("run").include?('${{')
File.write("#{dir}/step", step.fetch("run"))
File.write("#{dir}/default", action.fetch("inputs").fetch("apply").fetch("default"))

ci = File.read(".github/workflows/ci.yml")
raise if ci.match?(/pull_request_target|secrets\.|MOON_TOKEN/)
load_yaml(".github/workflows/ci.yml").fetch("jobs").fetch("test").fetch("steps").each do |s|
  raise if s["uses"] && !s["uses"].match?(/@[a-f0-9]{40}\z/)
end
caller = load_yaml("examples/private-workflow.yml")
raise unless caller.fetch("on").keys == ["workflow_dispatch"] && caller.fetch("permissions") == {}
raise if caller.key?("env")
secrets = {"github" => "MOON_GITHUB_TOKEN", "slack" => "SLACK_USER_TOKEN"}
raise unless caller.fetch("jobs").keys.sort == secrets.keys
secrets.each do |platform, secret|
  job = caller.fetch("jobs").fetch(platform)
  raise if job.key?("needs") || job.key?("env")
  raise unless job["runs-on"] == "ubuntu-24.04" && job["timeout-minutes"] == 5
  raise unless job["concurrency"] == {"group"=>"moon-status-#{platform}", "cancel-in-progress"=>false}
  setup, sync = job.fetch("steps")
  raise unless job["steps"].size == 2 && !setup.key?("env") && !setup.key?("uses")
  raise if setup.fetch("run").include?("secrets")
  raise unless setup["run"].include?("lua5.4") && setup["run"].include?("ge 8.3.0")
  raise unless sync.fetch("uses").end_with?("/moon-phase-status@REPLACE_WITH_REVIEWED_40_CHARACTER_COMMIT_SHA")
  raise unless sync["with"] == {"platform"=>platform, "apply"=>"false"}
  raise unless sync["env"] == {"MOON_TOKEN"=>'${{ secrets.' + secret + ' }}'}
end
RUBY

export ACTION_DIR="$tmp/action with spaces"
mkdir "$ACTION_DIR" "$tmp/unrelated"
cat > "$ACTION_DIR/moon.lua" <<'LUA'
assert(arg[-1] == "-E" and arg[0] == "moon.lua")
assert(os.getenv("MOON_TOKEN") == "synthetic-only")
print(table.concat(arg, " "))
os.exit(tonumber(os.getenv("FAKE_EXIT")))
LUA
cd "$tmp/unrelated"
export LUA_INIT='error("missing -E")' MOON_TOKEN=synthetic-only
check() {
  local status=0
  PLATFORM="$1" APPLY="$2" FAKE_EXIT="${5:-0}" \
    bash -eo pipefail "$tmp/step" > "$tmp/log" 2>&1 || status=$?
  if [[ $status != "$3" || $(cat "$tmp/log") != "$4" ]]; then
    echo "Action test failed: expected exit $3 and $4, got exit $status" >&2
    exit 1
  fi
}
for platform in github slack; do
  check "$platform" "$(cat "$tmp/default")" 0 "sync $platform"
  check "$platform" true 0 "sync $platform --apply"
done
check github false 1 'sync github' 1
check '' true 2 'Invalid platform'
check 'github --apply' false 2 'Invalid platform'
check "\$(touch injected)" false 2 'Invalid platform'
check slack '' 2 'Invalid apply'
check slack TRUE 2 'Invalid apply'
check slack $'true\ntouch injected' 2 'Invalid apply'
[[ ! -e injected && ! -e "$ACTION_DIR/injected" ]]
echo 'ok action and workflow contracts'
