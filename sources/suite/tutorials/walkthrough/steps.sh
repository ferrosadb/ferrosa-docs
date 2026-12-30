#!/usr/bin/env bash
# Every command shown in walkthrough.adoc, in page order.
# scripts/docs/README.md describes the format.

# tag::database[]
curl -fsSL https://www.ferrosa.ai/install.sh | bash -s -- --service --no-password
export PATH="$HOME/.ferrosa/bin:$PATH"
# end::database[]

# tag::database-ready[]
curl -fs --retry 60 --retry-delay 1 --retry-connrefused -w '\n' http://127.0.0.1:9090/readyz
# end::database-ready[]

# tag::database-status[]
printf 'ferrosa_admin\n' | ferrosa-ctl --username ferrosa_admin --password-stdin status
# end::database-status[]

# tag::memory[]
curl -fsSL https://raw.githubusercontent.com/ferrosadb/ferrosa-memory/main/scripts/install.sh | bash
export PATH="$HOME/.ferrosa-memory/bin:$PATH"
# end::memory[]

# tag::memory-agent[]
fmem harness setup --harness claude-code --yes
# end::memory-agent[]

# tag::memory-doctor[]
fmem doctor --harness claude-code
# end::memory-doctor[]

# tag::server-login[]
cd ~/.ferrosa-memory/config
umask 077
openssl rand -hex 16 > my-password
cat > http-auth.toml <<EOF
[[principal]]
username = "me"
password_sha256 = "$(tr -d '\n' < my-password | openssl dgst -sha256 -r | cut -d ' ' -f 1)"
tenant_id = "$(tr -d '\n' < ferrosa-memory.tenant-id)"
EOF
# end::server-login[]

# tag::server-config[]
cat > http.toml <<EOF
[server]
transport = "http"
bind_addr = "127.0.0.1"
http_port = 8765
auth_file = "$HOME/.ferrosa-memory/config/http-auth.toml"

[ferrosa]
contact_points = ["localhost:9042"]
keyspace = "agent_memory"
username = "ferrosa_admin"
password = "ferrosa_admin"
admin_username = "ferrosa_admin"
admin_password = "ferrosa_admin"

[graph]
http_url = "http://localhost:7474"
bolt_uri = "bolt://localhost:7687"
username = "ferrosa_admin"
password = "ferrosa_admin"

[judge]
enabled = false

[viz]
enabled = false
EOF
# end::server-config[]

# tag::server-start[]
~/.ferrosa-memory/bin/ferrosa-memory-mcp --config ~/.ferrosa-memory/config/http.toml
# end::server-start[]

# tag::server-ready[]
curl -fs --retry 60 --retry-delay 1 --retry-connrefused -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8765/healthz/ready
# end::server-ready[]

# tag::server-add[]
fmem remote add http://127.0.0.1:8765/mcp --name local
printf 'me\n%s\n' "$(cat my-password)" | fmem remote credential local
fmem set default local
# end::server-add[]

# tag::forge-choose[]
mkdir -p ~/forge-download ~/.local/bin
cd ~/forge-download
case "$(uname -s) $(uname -m)" in
  "Darwin arm64")  archive=frg-macos-aarch64.tar.gz ;;
  "Linux x86_64")  archive=frg-linux-x86_64.tar.gz ;;
  "Linux aarch64") archive=frg-linux-aarch64.tar.gz ;;
  *) echo "There is no Forge archive for $(uname -s) $(uname -m)" >&2; false ;;
esac
# end::forge-choose[]

# tag::forge-download[]
curl -fsSLO "https://github.com/ferrosadb/forge/releases/latest/download/$archive"
curl -fsSLO https://github.com/ferrosadb/forge/releases/latest/download/SHA256SUMS
if command -v sha256sum > /dev/null; then
  grep "$archive" SHA256SUMS | sha256sum -c -
else
  grep "$archive" SHA256SUMS | shasum -a 256 -c -
fi
# end::forge-download[]

# tag::forge-install[]
tar -xzf "$archive" -C ~/.local/bin ./frg
export PATH="$HOME/.local/bin:$PATH"
frg --version
# end::forge-install[]

# tag::forge-agent[]
cd ~
claude mcp add forge -s user -- "$HOME/.local/bin/frg" --mcp
claude mcp get forge
# end::forge-agent[]

# tag::store[]
fmem call ingest \
  --arg entity_type=decision \
  --arg entity_name="discount limit" \
  --arg content="A discount is never higher than 50 percent. The finance team decided this."
# end::store[]

# tag::task[]
frg --pretty task create --title "Refuse a discount above 50 percent" --body "apply_discount accepts any number" | tee ~/new-task.json
# end::task[]

# tag::find[]
fmem search "discount percent"
# end::find[]

# tag::finish[]
task=$(python3 -c 'import json, sys; print(json.load(sys.stdin)["task_id"])' < ~/new-task.json)
frg --pretty task update "$task" --status complete --result "apply_discount now refuses more than 50 percent"
# end::finish[]

# tag::password-user[]
ferrosa-ctl auth set-password --force --user ferrosa_user
# end::password-user[]

# tag::password-graph[]
ferrosa-ctl auth set-password --force --user graph_engine
# end::password-graph[]

# tag::password-admin[]
ferrosa-ctl auth set-password --force --user ferrosa_admin
# end::password-admin[]

# tag::password-settings[]
python3 - <<'EOF'
import getpass, glob, os, re

os.umask(0o077)
home = os.path.expanduser("~")
word = getpass.getpass("New password of ferrosa_admin: ")

# Ferrosa Memory
value = '"' + word.replace("\\", "\\\\").replace('"', '\\"') + '"'
for path in glob.glob(home + "/.ferrosa-memory/config/*.toml"):
    with open(path) as file:
        text = file.read()
    if "[ferrosa]" in text:
        text = re.sub(r"(?m)^(password|admin_password) = .*", lambda line: f"{line[1]} = {value}", text)
        os.chmod(path, 0o600)
        with open(path, "w") as file:
            file.write(text)

# Forge
os.makedirs(home + "/.config", exist_ok=True)
with open(home + "/.config/ferrosa-admin-password", "w") as file:
    file.write(word + "\n")
settings = ('cql_host = "127.0.0.1:9042"\ncql_username = "ferrosa_admin"\n'
            f'cql_password_file = "{home}/.config/ferrosa-admin-password"\n')
try:
    with open(home + "/.config/forge.toml", "x") as file:
        file.write(settings)
except FileExistsError:
    with open(home + "/.config/forge.toml") as file:
        if settings not in file.read():
            raise SystemExit(f"You already have a ~/.config/forge.toml. Put this into it:\n{settings}")

print("Ferrosa Memory and Forge have the new password.")
EOF
# end::password-settings[]

# tag::password-check[]
fmem doctor --harness claude-code
frg task list > /dev/null && echo "The task board answers."
# end::password-check[]

# tag::stop-linux[]
systemctl --user stop ferrosa.service
# end::stop-linux[]

# tag::stop-macos[]
database=$(launchctl print "gui/$(id -u)/com.ferrosadb.ferrosa" | awk '$1 == "pid" {print $3}')
launchctl bootout "gui/$(id -u)/com.ferrosadb.ferrosa"
caffeinate -w "${database:?the database was not running}"
# end::stop-macos[]

# tag::backup[]
(umask 077 && tar -C "$HOME" -czf ~/ferrosa-all-backup.tar.gz .ferrosa/data .ferrosa/config .ferrosa-memory/config)
tar -tzf ~/ferrosa-all-backup.tar.gz > /dev/null && echo "the backup is complete"
# end::backup[]

# tag::start-linux[]
systemctl --user start ferrosa.service
# end::start-linux[]

# tag::start-macos[]
launchctl bootstrap "gui/$(id -u)" ~/Library/LaunchAgents/com.ferrosadb.ferrosa.plist
# end::start-macos[]

# tag::started[]
curl -fs --retry 60 --retry-delay 1 --retry-connrefused -w '\n' http://127.0.0.1:9090/readyz
# end::started[]

# tag::server-again[]
~/.ferrosa-memory/bin/ferrosa-memory-mcp --config ~/.ferrosa-memory/config/http.toml
# end::server-again[]

# tag::check-memory[]
curl -fs --retry 60 --retry-delay 1 --retry-connrefused -o /dev/null http://127.0.0.1:8765/healthz/ready
fmem search "discount percent"
# end::check-memory[]

# tag::check-task[]
frg task board | python3 -c '
import json, sys
for status, tasks in json.load(sys.stdin)["columns"].items():
    print(status, [task["title"] for task in tasks])'
# end::check-task[]

# tag::remove-agent[]
claude mcp remove ferrosa-memory -s user
claude mcp remove forge -s user
# end::remove-agent[]

# tag::remove-service-linux[]
systemctl --user disable --now ferrosa.service
rm ~/.config/systemd/user/ferrosa.service
systemctl --user daemon-reload
# end::remove-service-linux[]

# tag::remove-service-macos[]
database=$(launchctl print "gui/$(id -u)/com.ferrosadb.ferrosa" | awk '$1 == "pid" {print $3}')
launchctl bootout "gui/$(id -u)/com.ferrosadb.ferrosa"
caffeinate -w "${database:?the database was not running}"
rm ~/Library/LaunchAgents/com.ferrosadb.ferrosa.plist
# end::remove-service-macos[]

# tag::remove-programs[]
rm ~/.ferrosa/bin/ferrosa ~/.ferrosa/bin/ferrosa-ctl
rm -r ~/.ferrosa-memory/bin ~/.ferrosa-memory/share
rm ~/.local/bin/frg
rm -r ~/forge-download ~/new-task.json
# end::remove-programs[]

# tag::remove-data[]
rm -r ~/.ferrosa ~/.ferrosa-memory
rm -f ~/.config/forge.toml ~/.config/ferrosa-admin-password
# end::remove-data[]
