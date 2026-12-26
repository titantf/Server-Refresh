#!/bin/bash
# Runs the plugin on a real, empty TF2 server and sees whether the weekly restart comes at its minute.
# .github/workflows/live-test.yml runs it as root on a throwaway GitHub-hosted runner.
#
#   live-test.sh <out dir>
#
# It passes when the weekly restart is off by default, a new weekly day leaves the daily time alone, the weekly
# restart changes the map once and then restarts the server, and SourceMod logged no error.
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && $(id -u) == 0 && ! -e /srv/tf2 ]] || { echo "only as root on a fresh GitHub-hosted runner"; exit 2; }
OUT=$1
ROOT=$(cd "$(dirname "$0")/.." && pwd)
T=/srv/tf2 SRV=/srv/tf2/server TF=/srv/tf2/server/tf
SM=$TF/addons/sourcemod
FIFO=/run/console LOG=/var/log/srcds.log
say() { echo; echo "=== $*"; }
note() { echo "$(date -u +%H:%M:%S) $*" | tee -a /tmp/summary; }
smlog() { cat $SM/logs/L*.log 2>/dev/null | tr -d '\r' || true; }
errors() { cat $SM/logs/errors_*.log 2>/dev/null | tr -d '\r' || true; }
keep() {
	mkdir -p "$OUT"; cp $LOG "$OUT/console.log" 2>/dev/null || true; smlog >"$OUT/sourcemod.log"; errors >"$OUT/errors.log"; chmod -R a+rX "$OUT"
	{ echo '```'; cat /tmp/summary; echo '```'; } >>"$GITHUB_STEP_SUMMARY"
}
die() { note "FAILED: $*"; smlog | tail -n 40; errors | tail -n 20; tail -n 40 $LOG 2>/dev/null || true; keep; exit 1; }
as_tf2() { runuser -u tf2 -- env HOME=$T "$@"; }
get() { # url, sha256, file
	curl -fsSL --retry 3 -o "$3" "$1"
	echo "$2  $3" | sha256sum -c --quiet || { echo "$1 is not the pinned file"; exit 1; }
}
: >/tmp/summary

say "packages and TF2 (app 232250)"
export DEBIAN_FRONTEND=noninteractive
rm -rf /usr/share/dotnet /usr/local/lib/android /opt/ghc /opt/hostedtoolcache/CodeQL	# room for the game
dpkg --add-architecture i386
apt-get -o DPkg::Lock::Timeout=300 -o Acquire::Retries=3 update -qq
apt-get -o DPkg::Lock::Timeout=300 -o Acquire::Retries=3 install -y -qq lib32gcc-s1 lib32stdc++6 libcurl4-gnutls-dev:i386 libtinfo5:i386 libncurses5:i386 libsdl2-2.0-0:i386 >/dev/null
useradd -m -d $T -s /bin/bash tf2
as_tf2 mkdir -p $T/steamcmd $T/.steam/sdk32
curl -fsSL --retry 3 https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz | as_tf2 tar -xz -C $T/steamcmd
for _ in 1 2 3; do
	as_tf2 $T/steamcmd/steamcmd.sh +force_install_dir $SRV +login anonymous +app_update 232250 +quit >/tmp/steamcmd.log 2>&1 && [[ -f $TF/steam.inf ]] && break
	sleep 15
done
[[ -f $TF/steam.inf ]] || { tail -n 30 /tmp/steamcmd.log; die "no TF2"; }
as_tf2 ln -sf $T/steamcmd/linux32/steamclient.so $T/.steam/sdk32/steamclient.so
grep PatchVersion $TF/steam.inf

say "SourceMod and this plugin"
get https://mms.alliedmods.net/mmsdrop/2.0/mmsource-2.0.0-git1286-linux.tar.gz 3813528baf8de57a9ff9417785c788c54ba0d56e10d2a9712a447bee2b53a05a /tmp/mm.tar.gz
get https://sm.alliedmods.net/smdrop/1.12/sourcemod-1.12.0-git7265-linux.tar.gz 10e91e2baf0417eb8ee1d2a378f2fc7e4375741fb823773f89f80ce85b277e49 /tmp/sm.tar.gz
tar -xzf /tmp/mm.tar.gz -C $TF
tar -xzf /tmp/sm.tar.gz -C $TF
chmod +x $SM/scripting/spcomp64
$SM/scripting/spcomp64 "$ROOT/scripting/server-refresh.sp" -i"$SM/scripting/include" -o$SM/plugins/server-refresh.smx -E || die "the plugin does not compile"
mkdir -p $SM/logs $TF/cfg/sourcemod
chown -R tf2:tf2 $TF/addons $TF/cfg
printf '%s\n' 'hostname "server refresh test"' 'sv_lan 1' 'mp_timelimit 0' 'log on' 'sv_logecho 1' 'sv_logfile 0' >$TF/cfg/server.cfg

mkfifo $FIFO; : >$LOG
exec 9<>$FIFO
send() { echo "$1" >&9; }
alive() { pgrep -x srcds_linux >/dev/null; }
maps() { smlog | grep -c -- '-------- Mapchange to' || true; }
schedule() { # prints the plugin's own list
	local from; from=$(wc -l <$LOG)
	send sm_restart_schedule; sleep 3
	tail -n +"$((from + 1))" $LOG | tr -d '\r' | grep -E '^(Empty|Hourly|Daily|Weekly): ' || true
}
plan() { # weekly restart of this type, two minutes from now
	local at=$(($(date +%s) + 120))
	DUE=$((at - at % 60))
	send "sm_restart_weekly_day $(LC_ALL=C date -d "@$at" +%a | tr '[:upper:]' '[:lower:]')"
	send "sm_restart_weekly_time $(date -d "@$at" +%H%M)"
	send "sm_restart_weekly_type $1"
	send 'sm_restart_weekly_wait 5'
	send 'sm_restart_weekly 1'
	sleep 1
	note "set: $(schedule | grep ^Weekly)"
}
changed() { # waits for the map change that is due, says no after the minute is over
	local before=$1
	while (($(date +%s) < DUE + 75)); do
		alive || die "the server stopped before its map change"
		(($(maps) > before)) && return 0
		sleep 2
	done
	return 1
}

say "the server"
cd $SRV
# script gives the server a terminal, so its output reaches the log at once
setsid script -qfc "setpriv --reuid=tf2 --regid=tf2 --init-groups env HOME=$T LD_LIBRARY_PATH=.:bin ./srcds_linux -game tf -console -norestart -insecure -nohltv -port 27015 +ip 0.0.0.0 +sv_lan 1 +maxplayers 24 +map cp_badlands" /dev/null <$FIFO >>$LOG 2>&1 &
end=$((SECONDS + 240))
until [[ -n $(schedule) ]]; do ((SECONDS < end)) || { send "sm plugins list"; sleep 3; die "the plugin did not start"; }; done
note "a new install:"; schedule | tee -a /tmp/summary
schedule | grep -qx 'Weekly: off' || die "the weekly restart is on by default"

say "a new weekly day leaves the daily time alone"
send 'sm_restart_hourly 0'; send 'sm_restart_daily_time 0313'; sleep 1; send 'sm_restart_weekly_day wed'; sleep 1
note "after sm_restart_weekly_day wed: $(schedule | grep ^Daily)"
schedule | grep -q '^Daily: every day at 0313,' || die "the daily time moved"
send 'sm_restart_daily 0'

say "weekly, map change"
sleep 90 # the plugin leaves a server alone that has just started
before=$(maps)
plan 0
if changed "$before"; then
	note "with the game's hibernation left as it is: the map changed"
else
	note "with the game's hibernation left as it is: no map change, an empty server sleeps"
	send 'tf_allow_server_hibernation 0'; sleep 2
	plan 0
	changed "$before" || die "the weekly map change did not come"
	note "with tf_allow_server_hibernation 0: the map changed"
fi
(($(date +%s) >= DUE)) || die "the map changed before its minute"
sleep 75
(($(maps) == before + 1)) || die "$(($(maps) - before)) map changes in one minute"
note "one map change, not more, in the minute"
smlog | grep -- '-------- Mapchange to' | tail -n 1 | tee -a /tmp/summary

say "weekly, server restart"
send 'tf_allow_server_hibernation 0'
plan 1
while alive; do (($(date +%s) < DUE + 75)) || die "the weekly server restart did not come"; sleep 1; done
(($(date +%s) >= DUE)) || die "the server stopped before its minute"
note "the server ended itself for the restart"
ERRORS=$(errors | grep -c . || true)
[[ $ERRORS == 0 ]] || die "$ERRORS lines in SourceMod's error log"
note "no errors in SourceMod's log"
keep
say "PASSED"
