<!-- markdownlint-disable MD013 -->

# Mainnet Upgrade Guide (ELEMONT)

{% hint style="danger" %}
**This upgrade window has closed.** ELEMONT activated across five epoch seals
between 29 and 30 August 2026; the current mainnet release is
`v2.0.51-elemont`. It has the same consensus rules as `v2.0.49-elemont`, and it contains
a security fix, so every node should update. If others can reach `trace` on your HTTP or
WebSocket server, update that node first. The
[release notes](https://github.com/VinuChain/VinuChain/releases/tag/v2.0.51-elemont) say what
to do until then. That also needs a restart. For a validator, ask us first.

This page is for a node **already running an ELEMONT binary**: a healthy node that
you update from `v2.0.50-elemont` or `v2.0.49-elemont`, or one that is behind the tip.
Swap the binary in place and let it sync forward. You only need these steps:

1. [Record the current launch and health state](#id-1.-record-the-current-launch-and-health-state)
2. [Download and verify the published binary](#id-3.-download-and-verify-the-published-binary)
3. [Stop the existing node cleanly](#id-1.-stop-the-existing-node-cleanly)
4. [Install the verified binary atomically](#id-2.-install-the-verified-binary-atomically)
5. [Start with the unchanged launch method](#id-3.-start-with-the-unchanged-launch-method)
6. [Verify the immediate restart checkpoint](#id-4.-verify-the-immediate-restart-checkpoint)
7. [Final verification](#final-verification)

**Before step 3, check two things for `v2.0.51-elemont`:**

- Run `eth_config` on your node as the release notes show. The answer must contain
  `"activationBlock":14707397` and `"forkId":"0xa8d29e24"`. If not, do not update, and
  leave the node as it is. Send the answer and the output of `opera version`, but no keys
  and no passwords: open an [issue](https://github.com/VinuChain/VinuChain/issues) or write
  to [hello@vinuchain.org](mailto:hello@vinuchain.org).
- `--tracenode=false` now turns tracing off. It used to turn it on. If your command has it
  and the node should keep recording traces, change it to `--tracenode`.

**Validators: restart one at a time, and ask us before every stop:**
[hello@vinuchain.org](mailto:hello@vinuchain.org). Don't stop yours until we have answered
and agreed a time with you.
[Multi-opera safety](../nodes-and-validators/troubleshooting.md#id-3.0-multi-opera-safety)
explains why, and lists what to check just before each stop (step 3) and after each start
(step 6). Use the commands on this page to stop and start the node. If you think
that your node has left the network's chain, don't stop it at once: see
[How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node).
After the start, the log shows
`Emitting is paused` for about 5 minutes. Do not restart the node in this time. Then
check for new `New event emitted` lines with your validator ID.

The other steps are a record of the 2026-08-29 move from `v2.0.0-rc.1`. Skip any
check that expects `v2.0.0-rc.1`, which will fail on your node. The **GO** message
and the waits between seals no longer apply.

This page will **not** repair a node whose datadir predates the seals — whether it ran
`v2.0.0-rc.1` through the activation window or was cleanly stopped before it.
The network has already sealed the ELEMONT flags at fixed blocks. An older ELEMONT binary
activates them at the node's own next epoch seal instead, so the node diverges.
`v2.0.51-elemont` checks this at startup and refuses such a datadir. Don't start an older
ELEMONT binary on it instead. If you are still on `v2.0.0-rc.1`, or your node has left the network's chain (for a validator, [ask us first](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node)), or
`eth_currentEpoch` is behind the public RPC and not catching up, follow
[Recovering a Node That Missed the ELEMONT Upgrade](snapshot-recovery.md)
instead.
{% endhint %}

## Outcome

Use this runbook for an **existing, synced native linux/amd64 mainnet node**
managed by systemd or an existing script. You are finished when:

- the local client reports `v2.0.51-elemont`;
- the node is advancing with its normal peer count;
- all five activation seals have completed, ending with `VinuLatestEVM`;
- the local block `hash` and `stateRoot` match the public mainnet RPC at the same height.

This is one in-place binary upgrade. Do not create a new datadir, replay the
original genesis under `v2.0.51-elemont`, or change working network flags during
the cutover. For the
feature and user-impact summary, see [ELEMONT Upgrade](elemont-upgrade.md).

| Item | Required value |
| --- | --- |
| Network | VinuChain Mainnet |
| Chain ID | `207` (`0xcf`) |
| Target release | [`v2.0.51-elemont`](https://github.com/VinuChain/VinuChain/releases/tag/v2.0.51-elemont) |
| Release commit | `3c2a530057298a43b17d473fe438b138ee52e50d` |
| Published linux/amd64 SHA256 | `dcd43cf58a7aad875d1b58e1f2682c0ae7c205aaf412892cd4dc66db53eb0cf2` |
| Public comparison RPC | `https://rpc.vinuchain.org` |

## Before you start

You need shell access as the node operator, permission through `sudo` or root to
stop the service and replace its executable, Bash, `curl`, Python 3, `awk`,
`sed`, GNU `sha256sum` and `timeout`, the existing stop/start method, and the
exact current datadir.
The published binary requires x86-64 Linux with glibc `2.34` or newer; Ubuntu
22.04 and later satisfy this requirement. Validators also need to be present in
the upgrade coordination channel. If you do not have that channel, contact the
VinuChain team through the [official Discord](https://discord.gg/vinu) before
you start.

Run every command block on this page in Bash. Your login shell may remain
`sh`; start a temporary Bash session before the first command and return to
`sh` afterwards:

```bash
bash
test -n "$BASH_VERSION"
```

Blocks in parentheses run in a subshell, so a failed check stops that block without
closing your session. Go on only when the block ends with `BLOCK PASSED`. Do not run these blocks directly under `sh`; they use Bash features such as
`pipefail`, here-strings, and brace expansion. After completing the guide, type
`exit` once to return to the original `sh` session.

This is not a container deployment procedure. If the binary lives inside a
container, do not improvise from the native commands: require a
deployment-specific runbook with the exact image digest, stop/start commands,
and health checks. The configuration, seal, and canonical
chain checkpoints on this page still apply.

In the commands below, replace:

- `<OPERA>` with the absolute path of the binary the current process uses;
- `<STAGED>` with the absolute path of the downloaded new binary;
- `<UPGRADE_DIR>` with an absolute working directory such as
  `/home/node/vinuchain-upgrade-20260829`;
- `<DATADIR>` with the exact current datadir;
- `<LOCAL_RPC>` with the node's existing local RPC endpoint. Prefer its actual
  IPC path; the default is `<DATADIR>/opera.ipc`;
- `<NODE_USER>` with the OS account that runs the node;
- `<NODE_HOME>` with the running process's `HOME` value, or that account's home
  directory when `HOME` is absent;
- `<SERVICE>` with the current systemd unit, if applicable;
- `<EXISTING_CONFIG_STORAGE_RPC_FLAGS>` with the recorded `--config`,
  `--datadir`, IPC, HTTP, WebSocket, and legacy RPC flags from the current
  process, or nothing when none are present;
- `<EXACT_EXISTING_START_COMMAND_OR_SCRIPT>` with the recorded command or
  script, unchanged;
- `<EXPECTED_SHA256>` with the published checksum above, or the checksum of a
  source-built binary;
- `<HEIGHT>` with a decimal block height a few blocks behind the local tip;
  choose a fresh value for each canonical-chain check.

Run attach commands as the same OS user that runs the node. Do not enable or
expose HTTP/WS solely for this guide.

### 1. Record the current launch and health state

Record the process, executable, working directory, full arguments, datadir,
peer count, and P2P ports before stopping anything.

For a process managed by an existing script, list exact-name matches and select
only the PID whose executable, arguments, and datadir match this node:

```bash
pgrep -a -x opera
OPERA_PID=<PID_FOR_THIS_NODE>
```

For systemd, take the PID from the unit:

```bash
systemctl show <SERVICE> -p FragmentPath -p User -p WorkingDirectory \
  -p ExecStart -p MainPID -p KillSignal -p TimeoutStopUSec -p Restart
systemctl cat <SERVICE>
OPERA_PID=$(systemctl show <SERVICE> --property MainPID --value)
```

Then record the selected process:

```bash
ps -o user= -p "$OPERA_PID"
sudo readlink -f "/proc/$OPERA_PID/exe"
sudo readlink -f "/proc/$OPERA_PID/cwd"
tr '\0' ' ' < "/proc/$OPERA_PID/cmdline"; printf '\n'
sudo cat "/proc/$OPERA_PID/environ" | tr '\0' '\n' | sed -n 's/^HOME=/HOME=/p'
```

Record the old binary's effective storage and RPC configuration with the same
OS user, `HOME`, `--config`, and `--datadir` flags as the running process:

```bash
(
set -euo pipefail
sudo -u <NODE_USER> -- env HOME="<NODE_HOME>" \
  <OPERA> <EXISTING_CONFIG_STORAGE_RPC_FLAGS> dumpconfig \
  | grep -E '^(DataDir|IPCPath|HTTPHost|HTTPPort|WSHost|WSPort|TxIndex) ='
)
[ $? -eq 0 ] && echo 'BLOCK PASSED' || echo 'STOPPED: a check failed, do not continue'
```

Omit `sudo -u <NODE_USER> -- env HOME="<NODE_HOME>"` if this shell already runs
as the node user with the same `HOME`. Set `<DATADIR>` to the reported
`DataDir`. When `IPCPath` is `"opera.ipc"`, set `<LOCAL_RPC>` to
`<DATADIR>/opera.ipc`. If IPC is disabled, use an already configured loopback
RPC endpoint; if none exists, leave the node running and ask the upgrade coordinator
for a local verification route before you go on. Since `v2.0.50-elemont`, `admin` calls such as
`admin.nodeInfo.ports` only work over IPC. Without IPC, skip them and check that
other nodes can reach the P2P port.

Then record the local baseline:

```bash
<OPERA> attach --exec 'web3.version.node' <LOCAL_RPC>
<OPERA> attach --exec 'net.version' <LOCAL_RPC>
<OPERA> attach --exec 'vc.blockNumber' <LOCAL_RPC>
<OPERA> attach --exec 'net.peerCount' <LOCAL_RPC>
<OPERA> attach --exec 'admin.nodeInfo.ports' <LOCAL_RPC>
```

Expected before the upgrade: the client contains `v2.0.0-rc.1`, network is
`207`, height is above `14551915` and advancing, and peer count is at its
normal level.

Check that the existing node is on the canonical chain before changing it. Choose a height a
few blocks behind the local tip:

```bash
<OPERA> attach --exec 'var b = vc.getBlock(<HEIGHT>); b.hash + " " + b.stateRoot' <LOCAL_RPC>
<OPERA> attach --exec 'var b = vc.getBlock(<HEIGHT>); b.hash + " " + b.stateRoot' https://rpc.vinuchain.org
```

Expected: both commands print the same `hash` and the same `stateRoot`. Both have to match:
the `hash` is the ID of the event that decided the block, so it can match even when your
node's state is wrong. An error such as `Cannot read property 'hash' of undefined` means
that the node doesn't have that block. Then choose a lower height, and check that the local
height is still advancing. A node that has stopped still matches on its older blocks.

If a value differs or the height stands still, do not go on with the upgrade. Leave a
validator running and ask us, as
[How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node) says.

{% hint style="info" %}
`18545` and `18546` are optional HTTP and WebSocket RPC ports. HTTP is enabled
with `--http` or the legacy `--rpc` alias. A validator-only node normally has
nothing listening on either RPC port. Local IPC is the recommended verification
route. The P2P listener is `5050` by default, or the effective configured value,
and uses TCP and UDP.
{% endhint %}

### 2. Confirm historical transaction indexing

The new binary rebuilds its Payback cache from stored receipts at startup and
fails closed if historical transaction data is missing. `TxIndex` is enabled
by default; VinuChain has no `--txindex` or `--txlookuplimit` flag to add.

First ask the existing node for a known indexed transaction:

```bash
<OPERA> attach --exec \
  'vc.getTransaction("0xfa3cbe1ec4220bee33a30d7f922ff4274489503f6c48729abce40e71589988f0")' \
  <LOCAL_RPC>
```

Expected: a transaction object with `blockNumber: 14551915`. An explicit
transaction-index-disabled error proves indexing is off. `null` is not proof by
itself: check that this is the recorded datadir, the node is above block
`14551915`, and its history has not been pruned. If the object still does not
appear, the node is not ready. Enabling indexing now does not recreate old
receipts; leave the node running, don't go on, and ask the VinuChain upgrade coordinator for a verified
indexed snapshot and recovery plan.

### 3. Download and verify the published binary

The published linux/amd64 binary is the recommended path. It does not require a
Go installation.

```bash
(
set -euo pipefail
test "$(uname -m)" = x86_64
ELEMONT_GLIBC_VERSION=$(getconf GNU_LIBC_VERSION | awk '{print $2}')
printf 'glibc %s\n' "$ELEMONT_GLIBC_VERSION"
python3 -c 'import sys; sys.exit(tuple(map(int,sys.argv[1].split("."))) < (2,34))' \
  "$ELEMONT_GLIBC_VERSION"

mkdir -p "<UPGRADE_DIR>"
cd "<UPGRADE_DIR>"

curl --fail --location --remote-name --retry 3 \
  https://github.com/VinuChain/VinuChain/releases/download/v2.0.51-elemont/opera-v2.0.51-elemont-linux-amd64
printf '%s  %s\n' \
  'dcd43cf58a7aad875d1b58e1f2682c0ae7c205aaf412892cd4dc66db53eb0cf2' \
  'opera-v2.0.51-elemont-linux-amd64' \
  | sha256sum -c -
chmod 0755 opera-v2.0.51-elemont-linux-amd64
ELEMONT_STAGED_VERSION=$(./opera-v2.0.51-elemont-linux-amd64 version)
printf '%s\n' "$ELEMONT_STAGED_VERSION"
grep -Fq 'Version: 2.0.51-elemont' <<<"$ELEMONT_STAGED_VERSION"
grep -Fq 'Git Commit: 3c2a530057298a43b17d473fe438b138ee52e50d' \
  <<<"$ELEMONT_STAGED_VERSION"
)
[ $? -eq 0 ] && echo 'BLOCK PASSED' || echo 'STOPPED: a check failed, do not continue'
```

Expected: `x86_64`, glibc `2.34` or newer, checksum `OK`, and
`Version: 2.0.51-elemont`. Run these commands on the target host so an
incompatible system is found before downtime. Set `<STAGED>` to this file's
absolute path.

Now inspect the **effective new-binary configuration** without starting the
node:

```bash
(
set -euo pipefail
sudo -u <NODE_USER> -- env HOME="<NODE_HOME>" \
  <STAGED> <EXISTING_CONFIG_STORAGE_RPC_FLAGS> dumpconfig \
  | grep -E '^(DataDir|IPCPath|HTTPHost|HTTPPort|WSHost|WSPort|TxIndex) ='
)
[ $? -eq 0 ] && echo 'BLOCK PASSED' || echo 'STOPPED: a check failed, do not continue'
```

Use no flags in `<EXISTING_CONFIG_STORAGE_RPC_FLAGS>` if the current command
uses none. Do not copy validator credentials or unrelated flags into this
placeholder. Omit the `sudo ... env` prefix if this shell already runs as the
node user with the same `HOME`. Ensure that user can execute `<STAGED>`. The
exact home directory matters because it determines a default datadir. Expected:

- `TxIndex = true`;
- `DataDir` and `IPCPath` match the old effective configuration;
- HTTP/WS enablement is unchanged.

On Linux, an old flagless node normally uses `~/.opera`. `v2.0.51-elemont`
continues using a populated `~/.opera` when `~/.vinuchain` is absent or only an
unused shell. If both directories contain chain state, `dumpconfig` reports
`~/.vinuchain`. If that differs from the old effective `DataDir`, add
`--datadir "<DATADIR>"` to both the staged check and the recorded launch method,
then rerun `dumpconfig`. Apart from this pin, `--bootnodes` and the
`--tracenode=false` correction at the top of this page, do not change the launch command.
Abort if the old and staged effective values still differ.

Only if the node still runs `v2.0.0-rc.1`, keep a verified copy of that binary. Skip
this block if it already runs an ELEMONT binary. The install step keeps a copy of that one:

```bash
(
set -euo pipefail
if ! sudo test -e "<OPERA>.v2.0.0-rc.1.bak"; then
  sudo cp -a "<OPERA>" "<OPERA>.v2.0.0-rc.1.bak"
fi
ELEMONT_OLD_VERSION=$(sudo "<OPERA>.v2.0.0-rc.1.bak" version)
printf '%s\n' "$ELEMONT_OLD_VERSION"
grep -Fq 'Version: 2.0.0-rc.1' <<<"$ELEMONT_OLD_VERSION"
sudo sha256sum "<OPERA>.v2.0.0-rc.1.bak" \
  | tee "<UPGRADE_DIR>/opera-v2.0.0-rc.1.bak.sha256"
sudo sha256sum -c "<UPGRADE_DIR>/opera-v2.0.0-rc.1.bak.sha256"
)
[ $? -eq 0 ] && echo 'BLOCK PASSED' || echo 'STOPPED: a check failed, do not continue'
```

Expected: the backup reports `v2.0.0-rc.1` and its recorded checksum verifies.

#### Alternative: build from source

Use this only when the published linux/amd64 binary cannot run on the target.
It requires Git, a C compiler, Go `1.26.12` or newer, and several gigabytes of
free build space.

If you run this block again after a failed check, delete `<UPGRADE_DIR>/vinuchain-v2.0.51` first, or the clone stops because the directory already exists.

```bash
(
set -euo pipefail
mkdir -p "<UPGRADE_DIR>"
cd "<UPGRADE_DIR>"
git clone --branch v2.0.51-elemont --depth 1 \
  https://github.com/VinuChain/VinuChain.git vinuchain-v2.0.51
cd vinuchain-v2.0.51
test "$(git rev-parse HEAD)" = 3c2a530057298a43b17d473fe438b138ee52e50d
test -z "$(git status --porcelain)"
go version
ELEMONT_GO_VERSION=$(go env GOVERSION | sed 's/^go//')
python3 -c 'import sys; sys.exit(tuple(map(int,sys.argv[1].split("."))) < (1,26,12))' \
  "$ELEMONT_GO_VERSION"
make opera
ELEMONT_BUILD_VERSION=$(./build/opera version)
printf '%s\n' "$ELEMONT_BUILD_VERSION"
grep -Fq 'Version: 2.0.51-elemont' <<<"$ELEMONT_BUILD_VERSION"
grep -Fq 'Git Commit: 3c2a530057298a43b17d473fe438b138ee52e50d' \
  <<<"$ELEMONT_BUILD_VERSION"
sha256sum ./build/opera
readlink -f ./build/opera
)
[ $? -eq 0 ] && echo 'BLOCK PASSED' || echo 'STOPPED: a check failed, do not continue'
```

Expected: Go is at least `1.26.12` and the binary reports
`Version: 2.0.51-elemont`. Build on a system compatible with the target host;
`CGO_ENABLED=0` is not supported by this source tree. Record the checksum from
this build, set `<STAGED>` to the path printed just before `BLOCK PASSED`, and use
the recorded checksum instead of the published checksum in the install step.

### 4. Confirm identity backups and the safety window

Confirm that the validator keystore and P2P `nodekey` already have a protected,
offline backup. Never put either secret in the public upgrade directory,
snapshot, logs, or support messages. The official post-activation snapshot
deliberately excludes identity files.

- Before the first validator stop, a named coordinator must post a timestamped
  **GO** in the designated validator channel. The message must confirm that the
  ready/online validator IDs represent more than two-thirds of active stake (the limit used
  on 29 August 2026, today it is at least 75%),
  name the recovery owner, and identify where stage-matched snapshot manifests,
  checksums, and restore instructions will be posted. Save the message link and
  do not proceed without it.
- Restart one validator at a time. Ask us before every stop, and don't stop the next one
  until the last one has passed every check in step 6 of
  [Multi-opera safety](../nodes-and-validators/troubleshooting.md#id-3.0-multi-opera-safety).
- A live filesystem copy is not a valid LevelDB backup. A non-validator RPC
  node may use a storage-level snapshot taken while fully stopped. A validator
  must never restore a pre-swap datadir after it has emitted again; preserve its
  identity backup and old binary instead.
- Fresh mainnet node starts are open again. ELEMONT sealed on 2026-08-30 and
  both supported bootstraps are published: the post-seal-5 chaindata snapshot
  and the regenerated post-ELEMONT genesis — see
  [Bootstrap the Chain Data](../nodes-and-validators/read-only-node.md#bootstrap-the-chain-data). Replaying the
  **original** 2024 mainnet genesis remains prohibited: it seals the ELEMONT flags at
  different blocks and diverges. `v2.0.51-elemont` refuses it for a fresh install.
- Leave the new process running between seals. In particular, **do not restart
  a validator from seal 1 until seal 3 is observed**. Seal 1 changes the
  Payback contract address, and the two-epoch cache replay window makes a
  validator restart in that interval unsafe.

## Upgrade day

### 1. Stop the existing node cleanly

Before you stop the node, look for files in its datadir that you did not create:

```bash
sudo find -H "<DATADIR>" -maxdepth 2 \
  \( -name errlock -o -name static-nodes.json -o -name trusted-nodes.json \) -ls
```

A node with an `errlock` file does not start. Do not delete the file, and do not stop
the node, before you know why it is there. The other two files list peers. Check that
you know every entry.

Use the node's existing supervisor. Systemd force-kills the node when
`TimeoutStopSec` runs out (90 seconds by default), so check what the unit allows
before you stop it:

```bash
systemctl show <SERVICE> -p TimeoutStopUSec
```

If it shows less than `15min`, run `sudo systemctl edit <SERVICE>`, add these
lines, save, and check again. The running node is not restarted.

```ini
[Service]
TimeoutStopSec=900
```

For a validator, follow the rules at the top of this page before you stop it. Then stop the
node:

```bash
(
set -euo pipefail
sudo timeout 16m systemctl stop <SERVICE>
if systemctl is-active --quiet <SERVICE>; then
  echo 'ABORT: service is still active' >&2
  exit 1
fi
test "$(systemctl show <SERVICE> --property MainPID --value)" = 0
if [ "$(systemctl show <SERVICE> --property Result --value)" = timeout ]; then
  echo 'ABORT: systemd had to kill the node, check its logs' >&2
  exit 1
fi
)
[ $? -eq 0 ] && echo 'BLOCK PASSED' || echo 'STOPPED: a check failed, do not continue'
```

For an existing script/manual process, revalidate the current PID against the
executable, arguments, and datadir recorded in pre-flight. Do not blindly reuse
an old PID:

```bash
(
set -euo pipefail
pgrep -a -x opera
OPERA_PID=<CURRENT_PID_FOR_THIS_NODE>
kill -TERM "$OPERA_PID"
for ELEMONT_WAIT_SECOND in {1..900}; do
  if ! kill -0 "$OPERA_PID" 2>/dev/null; then
    break
  fi
  sleep 1
done
if kill -0 "$OPERA_PID" 2>/dev/null; then
  echo 'ABORT: node did not stop within 15 minutes' >&2
  exit 1
fi
)
[ $? -eq 0 ] && echo 'BLOCK PASSED' || echo 'STOPPED: a check failed, do not continue'
```

Finally, list the processes that still run the binary:

```bash
(
set -euo pipefail
# Root is needed: other users' /proc/<pid>/exe links cannot be read without it.
sudo bash -c '
for ELEMONT_PROC in /proc/[0-9]*; do
  if [ "$(readlink -f "$ELEMONT_PROC/exe" 2>/dev/null || true)" = "$1" ]; then
    echo "PID ${ELEMONT_PROC#/proc/}: $(tr "\0" " " < "$ELEMONT_PROC/cmdline")"
  fi
done
' _ "<OPERA>"
)
[ $? -eq 0 ] && echo 'BLOCK PASSED' || echo 'STOPPED: a check failed, do not continue'
```

Expected: no `PID` line for the node that you stopped. If it is still there, do not
continue. Lines of other nodes on this host are fine: the install step replaces the file
in one move, and they keep running the old version until you restart them. Restart them
later, one at a time, and skip the install step, because the file is already new. For
validators, the rules at the top of this page apply to each one.

`SIGINT` and `SIGTERM` allow LevelDB to close cleanly. Do not use `SIGKILL`; if
shutdown does not complete, stop the procedure and ask the upgrade coordinator.

### 2. Install the verified binary atomically

```bash
(
set -euo pipefail
sudo cp "<STAGED>" "<OPERA>.new"
sudo chown --reference="<OPERA>" "<OPERA>.new"
sudo chmod --reference="<OPERA>" "<OPERA>.new"
printf '%s  %s\n' \
  '<EXPECTED_SHA256>' \
  '<OPERA>.new' \
  | sudo sha256sum -c -
ELEMONT_NEW_VERSION=$(sudo "<OPERA>.new" version)
printf '%s\n' "$ELEMONT_NEW_VERSION"
grep -Fq 'Version: 2.0.51-elemont' <<<"$ELEMONT_NEW_VERSION"
grep -Fq 'Git Commit: 3c2a530057298a43b17d473fe438b138ee52e50d' \
  <<<"$ELEMONT_NEW_VERSION"
ELEMONT_OLD_VERSION=$(sudo "<OPERA>" version | sed -n 's/^Version: //p')
test -n "$ELEMONT_OLD_VERSION"
sudo test -e "<OPERA>.v$ELEMONT_OLD_VERSION.bak" \
  || sudo cp -a "<OPERA>" "<OPERA>.v$ELEMONT_OLD_VERSION.bak"
sudo mv -f "<OPERA>.new" "<OPERA>"
stat -c '%U:%G %a %n' "<OPERA>"
"<OPERA>" version
)
[ $? -eq 0 ] && echo 'BLOCK PASSED' || echo 'STOPPED: a check failed, do not continue'
```

Expected: checksum `OK` and `Version: 2.0.51-elemont`. The block keeps the previous
binary next to the new one, for example as `<OPERA>.v2.0.49-elemont.bak`.

For the published binary, replace `<EXPECTED_SHA256>` with
`dcd43cf58a7aad875d1b58e1f2682c0ae7c205aaf412892cd4dc66db53eb0cf2`.
For a source build, use the checksum recorded immediately after the build.

### 3. Start with the unchanged launch method

Use the same service or script recorded in pre-flight:

```bash
# systemd
sudo systemctl start <SERVICE>
systemctl is-active <SERVICE>
sudo journalctl -u <SERVICE> -n 100 --no-pager

# script/nohup
<EXACT_EXISTING_START_COMMAND_OR_SCRIPT>
```

Set `--bootnodes` to the canonical mainnet list below. Older launch commands
may carry a bootnode hostname that no longer resolves, and opera refuses to
start on an unresolvable bootnode:

```text
CRIT Bootstrap URL invalid ... err="lookup <host>: no such host"
```

```bash
--bootnodes "enode://678f242c2d60ed433c23bba0f9ea00982ea9bc5eb1d7f91337c23ccec5f41c9634705fa79994ba8f62ee893574451631a10f694cfa684f75524de79a7e50f890@54.244.138.80:3000,enode://e0d777bf4ef6318a748ffbd2c58d3b664f5132a02d711567a6df378504c49edbc3145b8f0105ea100988bd1bb57ac574a783d255b2b57abd65a5f0ae13954e77@35.161.54.139:3000,enode://0281626c7d7fc8696300688cbb19f3781aabd981d74cd16f3f5cd7885a32da4d1d9d64afbb2416b93654935a3088afbe1a4a05d823ff2146e5d1d0c2cbdeca46@188.165.195.122:3000"
```

| Bootnode | Address |
|---|---|
| Mainnet validator | `54.244.138.80:3000` |
| Mainnet RPC (`rpc.vinuchain.org`) | `35.161.54.139:3000` |
| Mainnet bootnode | `188.165.195.122:3000` |

Apart from `--bootnodes` and the `--tracenode=false` correction at the top of this page, do
not change the command: do not add `--port`, `--http`, `--ws`, or `--nat`
during the cutover. Do not change `--datadir` or the working directory. If the
old command omitted `--datadir` and both effective configurations matched, keep
it omitted. If pre-flight required the explicit datadir pin, use that one
recorded change.

A healthy node logs no `Staged ... upgrade` lines, because every mainnet upgrade
has sealed. `v2.0.51-elemont` refuses a datadir that predates the seals. It can only still
log `Staged VinuLatestEVM`, for a datadir that stopped just before the last seal, and that
is correct. Older ELEMONT binaries start anyway and log lines like these:

```text
Staged SfcV2 upgrade from binary rules; will activate at next epoch seal
Staged Shanghai upgrade from binary rules; will activate at next epoch seal
Deferring Cancun upgrade from binary rules until Shanghai is active
```

If you see these, stop the node before its next epoch seal. A validator that hasn't
emitted since the restart can stop without a new check:
[How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node)
shows how to tell. If it has emitted, ask us at once. Its datadir predates the
seals and will diverge. Follow
[Recovering a Node That Missed the ELEMONT Upgrade](snapshot-recovery.md).

### 4. Verify the immediate restart checkpoint

```bash
<OPERA> attach --exec 'web3.version.node' <LOCAL_RPC>
<OPERA> attach --exec 'net.version' <LOCAL_RPC>
<OPERA> attach --exec 'vc.blockNumber' <LOCAL_RPC>
<OPERA> attach --exec 'net.peerCount' <LOCAL_RPC>
<OPERA> attach --exec 'admin.nodeInfo.ports' <LOCAL_RPC>
```

Expected: the client contains `v2.0.51-elemont`, network is `207`, height
advances from the pre-flight baseline, peer count returns toward its normal
value, and the P2P port is unchanged.

Repeat the canonical-chain check with a fresh height a few blocks behind the
local tip:

```bash
<OPERA> attach --exec 'var b = vc.getBlock(<HEIGHT>); b.hash + " " + b.stateRoot' <LOCAL_RPC>
<OPERA> attach --exec 'var b = vc.getBlock(<HEIGHT>); b.hash + " " + b.stateRoot' https://rpc.vinuchain.org
```

Expected: the same `hash` and the same `stateRoot`, and a local height that keeps advancing.
If a value differs or the height stands still, ask us at once.
[How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node)
says when you can stop a validator. Do not move to the next validator, or start a stopped one
again, until the coordinator approves recovery.

{% hint style="danger" %}
If the node starts near genesis or far below the recorded height, it opened the wrong
datadir. Stop it. A validator that hasn't emitted since this start can stop without a new
check: [How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node)
shows how to tell. If it has emitted, ask us first. Do not delete either `.opera` or
`.vinuchain`; restore the recorded launch configuration and point it at the
known current datadir.
{% endhint %}

## Final verification

Ask your node which rules are active:

```bash
<OPERA> attach --exec \
  'var r=web3.currentProvider.send({jsonrpc:"2.0",method:"vc_getRules",params:["latest"],id:1}).result; console.log(JSON.stringify(r,null,2))' \
  <LOCAL_RPC>
```

Confirm all of these are `true`. The date and epoch of each seal are in the
[activation sequence](elemont-upgrade.md#activation-sequence).

```text
Berlin London Shanghai Cancun Prague VinuBLS12381 VinuLatestEVM
Llr Podgorica SfcV2 Elemont ElemontPubkeyValidation PaybackV2
```

All `SfcV2Patch*` flags and `PaybackV2Patch` must remain absent or `false`;
they are testnet repair flags, not missing mainnet features.

The rules must also show:

```text
Economy.QuotaCacheAddress = 0x5D989A2d65d049e2198D91d8ddc31C918f2544AB
```

Confirm the staking contract:

```bash
# "305" encoded as bytes32
<OPERA> attach --exec \
  'vc.call({to:"0xFC00FACE00000000000000000000000000000000",data:"0x54fd4d50"},"latest")' \
  <LOCAL_RPC>

# Exact Cycle-165 SFC runtime keccak
<OPERA> attach --exec \
  'web3.sha3(vc.getCode("0xFC00FACE00000000000000000000000000000000","latest"))' \
  <LOCAL_RPC>
```

Expected:

```text
0x3330350000000000000000000000000000000000000000000000000000000000
0x29b88152209fe22bef409376aa7f137d0e0f571f46afa1385f32320765e49e50
```

Then compare the same block height locally and publicly. Choose a height a few
blocks behind the local tip and replace `<HEIGHT>` in both commands:

```bash
<OPERA> attach --exec 'vc.blockNumber' <LOCAL_RPC>

<OPERA> attach --exec 'var b = vc.getBlock(<HEIGHT>); b.hash + " " + b.stateRoot' <LOCAL_RPC>
<OPERA> attach --exec 'var b = vc.getBlock(<HEIGHT>); b.hash + " " + b.stateRoot' https://rpc.vinuchain.org
```

Expected: the same `hash` and the same `stateRoot`. Also confirm that the local height
continues to advance and that the peer count is at its normal level. This is the observable
completion state.

If a value differs or the height stands still, don't stop a validator because of that alone:
[How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node) says what
to do first.

## Rollback and recovery

**From `v2.0.51-elemont` to `v2.0.50-elemont` or `v2.0.49-elemont`:** these releases have
the same rules and database. If v2.0.51 fails on your node, stop it cleanly, put the copy of
your previous binary back, and start it on the **current** datadir. Both older versions lack
the security fix of v2.0.51, and v2.0.49 also lacks the RPC and transaction pool limits of
v2.0.50. So use them only for a short time, and turn `--http` and `--ws` off. For a
validator, the restart rules at the top of this page apply again.

**Never go below `v2.0.49-elemont`, and never restore an older datadir.** The ELEMONT
rules are persisted, so `v2.0.0-rc.1` diverges, and a validator restored to old state
can double-sign. The rest of this section is for a node that diverged or has a
damaged datadir.

For a validator, ask us first, as
[How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node)
says, and stop it at the time we agree. If the affected node isn't a validator, stop it,
and then contact the VinuChain upgrade coordinator. Recovery
must use `v2.0.51-elemont` plus a verified snapshot from a healthy upgraded
peer at the correct activation stage. Neither `v2.0.0-rc.1` nor a pre-seal
datadir backup is reusable. Unless the coordinator supplies a stage-matched
recovery artifact, use the published post-seal-5 snapshot and its SHA256 — see
[Recovering a Node That Missed the ELEMONT Upgrade](snapshot-recovery.md); there
is no safe improvised post-seal rollback.

Do not use a snapshot unless its coordinator-published manifest names the exact
activation stage, download location, SHA256, datadir root layout, ownership,
and restore commands. Keep the old datadir quarantined rather than deleting it.
For a validator, restore its own backed-up keystore and `nodekey` only to the
recorded paths and permissions; never copy identity files from a snapshot.
Also copy `go-opera/emitter/` from the quarantined datadir. It keeps the validator
from signing over its earlier events. Even with these files, keep validation disabled
until the network is in a later epoch than the last event that the validator signed
([how to find it](../nodes-and-validators/troubleshooting.md#migration-to-a-new-server), step 3).
Also keep it disabled until version `v2.0.51-elemont`, chain ID `207`,
advancing height, and the public `hash` and `stateRoot` at the same height all verify and the
coordinator authorizes emission.

## Troubleshooting

### Startup refuses the datadir

**Symptom:** after the update to `v2.0.51-elemont`, the node stops at startup with
`this datadir belongs to the ... network but ...`.

**Cause:** the datadir stopped before the ELEMONT seals, or the upgrades recorded in it
differ from the history of mainnet. The check runs before the node joins the network, so a
validator has not emitted anything.

**Correction:** do not delete or change the datadir, and do not remove the validator's own
files in it.

*If the node followed mainnet until this update,* start the old binary again with the same
datadir and validator flags. Older versions lack the security fix, so use them only for a
short time, and first turn `--http` and `--ws` off, as in
[Rollback and recovery](#rollback-and-recovery). Then send the full message, `opera version`
and the output of `eth_config` (through `opera attach`), but no keys and no passwords: open
an [issue](https://github.com/VinuChain/VinuChain/issues) or write to [hello@vinuchain.org](mailto:hello@vinuchain.org). Wait for an answer before you restore a snapshot.

*If the node missed the ELEMONT seals,* or the old version also stops or no longer follows
the network, do not keep running an older binary on this datadir. Follow
[Recovering a Node That Missed the ELEMONT Upgrade](snapshot-recovery.md) from the start,
including its steps that protect a validator from signing twice.

**Never start a second node with the same validator key,** not even for a test: your
validator can be slashed.

**Verify:** the node starts, its height advances, and its block `hash` and `stateRoot` match
the public RPC at the same height.

### Startup reports missing transaction data or Payback cache warm-up failure

**Symptom:** startup stops with a transaction-index or Payback-cache critical
error.

**Cause:** historical receipts needed by the warm-up are absent.

**Correction:** do not repeatedly restart or only flip `TxIndex`. With the
upgrade coordinator, restore a stage-matched indexed snapshot whose manifest
meets the recovery requirements above, using `v2.0.51-elemont`.

**Verify:** the known transaction returns block `14551915`, warm-up completes,
the height keeps advancing, and the node matches the public block `hash` and `stateRoot` at the
same height.

### `wrong event epoch hash`

**Symptom:** `WARN Incoming event rejected ... err="wrong event epoch hash"`.

**Cause:** either another node sent yours an event from a wrong chain, which a healthy node
logs too, or your node is on a wrong chain itself. That happens when it sealed or replayed
an upgrade at a different epoch from mainnet, commonly because it missed the activation or
replayed the original genesis under the new binary.

**Correction:** leave a validator running and ask us, as
[How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node)
says. The `creator` in the log line is the validator that made the event. If we confirm
that your node has left the chain, agree the stop with us. Do not resync from the original genesis and do
not downgrade. Restore a coordinator-approved, stage-matched snapshot on
`v2.0.51-elemont` using its verified manifest. For a validator, follow every step of the
[recovery guide](snapshot-recovery.md): they protect it from signing twice.

**Verify:** the local height advances, the block `hash` and `stateRoot` match the public RPC
at the same height, and the network is in a later epoch than the last event that the
validator signed, before the validator is allowed to emit again.

### The version is new but the height does not advance

**Symptom:** `web3.version.node` is correct, but height or peers stay below the
recorded baseline.

**Cause:** the wrong datadir was opened, the existing P2P configuration was not
preserved, or the node cannot reach peers.

**Correction:** compare the current process arguments, working directory,
datadir, P2P port, and firewall with the pre-flight record. Restore the exact
existing values; do not enable HTTP/WS RPC or add unrelated network flags. This needs a
restart. For a validator, ask us first: see
[How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node). If it
still emits, a low peer count alone is no reason to stop it.

**Verify:** the local height advances and `net.peerCount` returns toward its
pre-upgrade level.

### Rules still show the old flags

**Symptom:** a node on `v2.0.50-elemont` or older runs, but `vc_getRules` still
shows the pre-upgrade rule set. `v2.0.51-elemont` stops at startup instead: see
[Startup refuses the datadir](#startup-refuses-the-datadir).

**Cause:** the datadir stopped before the ELEMONT seals, or diverged from mainnet.
All five seals finished by 30 August 2026.

**Correction:** for a validator, read
[How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node) first.
Then stop the node and follow
[Recovering a Node That Missed the ELEMONT Upgrade](snapshot-recovery.md). Do not
restart it or downgrade.

**Verify:** `vc_getRules` shows every flag listed in
[Final verification](#final-verification).

### Startup reports backtrace or smartcard messages

**Symptom:** startup logs show `backtrace parse failed` and
`Smartcard socket not found, disabling`.

**Cause:** `v2.0.51-elemont` tries to parse the empty optional backtrace setting,
and disables optional smartcard-wallet support when the `pcscd` socket is not
installed. Neither message affects a validator that uses its normal keystore
and did not configure `--log.backtrace` or `--backtrace`.

**Correction:** do nothing. Do not add logging flags, install `pcscd`, or change
the launch command during the cutover. If the recorded command explicitly uses
a backtrace flag or the validator intentionally signs through a smartcard,
leave the node as it is and ask the coordinator before you go on.

**Verify:** the immediate restart checkpoint passes: the process stays active,
height advances, peers return toward their baseline, and the block `hash` and
`stateRoot` at a fixed height match the public RPC.

## See also

- [ELEMONT Upgrade](elemont-upgrade.md) — features, user actions, and breaking changes
- [Connect to Mainnet](connect-to-mainnet.md) — wallet configuration
- [Network Details](../network-details.md) — chain IDs, endpoints, and contracts
- [Become a Validator](../nodes-and-validators/become-a-validator.md) — new validator setup outside the upgrade window
- [Troubleshooting](../nodes-and-validators/troubleshooting.md) — general node recovery
