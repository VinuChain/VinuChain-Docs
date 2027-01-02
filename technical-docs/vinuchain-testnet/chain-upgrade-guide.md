<!-- markdownlint-disable MD013 -->

# Chain Upgrade Guide (v2-elemont)

## Latest release

`v2.0.51-elemont` is the current release for every testnet node. It contains a security fix, so update every node. Update nodes that expose `trace` over HTTP or WebSocket first. If you can't update such a node yet, remove `trace` from `--http.api` and `--ws.api` and restart it. For a validator, read [How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node) first. It has no consensus, rules or state change over v2.0.47, which activated `SfcV2Patch10` on 2026-08-20.

| Item | Value |
| --- | --- |
| Release commit | `3c2a530057298a43b17d473fe438b138ee52e50d` |
| linux/amd64 binary sha256 | `dcd43cf58a7aad875d1b58e1f2682c0ae7c205aaf412892cd4dc66db53eb0cf2` |
| Fresh install or recovery | The post-Patch10 snapshot below. No published genesis works. |

Earlier versions are in the [release overview](#release-overview). For mainnet, use the [Mainnet Upgrade Guide (ELEMONT)](../vinuchain-mainnet/chain-upgrade-guide.md).

## Recovery snapshot

The current public snapshot is the `v2.0.47-elemont` object, taken on 2026-08-20 at block 1,585,766 / epoch 6,375. Use it for a fresh install or recovery on v2.0.47 or newer. For recovery, follow [every step of the procedure](#warn-incoming-event-rejected-err-wrong-event-epoch-hash): they protect a validator from signing twice. A healthy node does not need it. A snapshot or genesis from before the `SfcV2Patch10` seal replays that upgrade at the wrong seal and diverges with `wrong event epoch hash`.

```text
https://vinu-blockchain-genesis.s3.amazonaws.com/chaindata-snapshots/testnet-chaindata-v2.0.47-elemont-20260820T113052Z-clean.tar.gz
```

Snapshot SHA256:

```text
56fb6ed4ca88f4fe202444180036b1a5920560d1879110716d6ae74befa2409d
```

The archive is 1.39 GiB. Its `SNAPSHOT_INFO.txt` lists all 24 sealed upgrade flags and the SFC bytecode (Cycle-165, 48,757 bytes, sha256 `134a508b13d46647052b64f8d6691f0b939d2afaa0fa400882c6653a40a77887`). It holds no identity files (`nodekey`, `keystore/`, `opera.ipc`, static and trusted nodes).

---

## Network Details

| Network | Chain ID   | RPC                              | Status          |
| ------- | ---------- | -------------------------------- | --------------- |
| Mainnet | 207 (0xcf) | `https://rpc.vinuchain.org`      | See [ELEMONT Upgrade](../vinuchain-mainnet/elemont-upgrade.md) |
| Testnet | 206 (0xce) | `https://testnet-rpc.vinuchain.org` | `v2.0.51-elemont`, with every flag through `SfcV2Patch10` and `PaybackV2Patch` active. Quota contract (not a proxy): `0x89D1cBD9DEAaB4dFf6f800a336FBDd9A5c6829e4` |

---

## Prerequisites

### Build requirements

- **Go 1.26.12+** (check with `go version`)
- **gcc (or clang)** and standard C library headers — required for building go-vinu's crypto and LevelDB C bindings.
- **git**
- At least **50 GB** free disk space

### Required Ports

Ensure these remain open in your firewall:

| Port  | Protocol | Purpose                             |
| ----- | -------- | ----------------------------------- |
| 5050  | TCP/UDP  | P2P networking                      |
| 18545 | TCP      | HTTP JSON-RPC (if exposing RPC)     |
| 18546 | TCP      | WebSocket JSON-RPC (if exposing WS) |

---

## Upgrade Steps

{% hint style="info" %}
**Fresh install?** Do not replay any published testnet genesis. Every one predates the sealed `SfcV2Patch10` activation, and the binary refuses it to prevent a wrong-seal divergence. Restore the verified **v2.0.47 post-Patch10 chaindata snapshot** in [Wrong event epoch hash / snapshot recovery](#warn-incoming-event-rejected-err-wrong-event-epoch-hash), then start v2.0.51 with an explicit `--datadir`. On a new machine, create an empty datadir, and follow only step 4 there with its full path.
{% endhint %}

{% stepper %}
{% step %}

### Download and build the new binary

Pick a persistent path with at least \~2GB free for the source tree, the Go module cache, and the resulting `~38MB` binary. Either `$HOME` or a system path like `/opt` works — choose whichever lives on a partition with headroom (mainnet operators with large chaindata may prefer `/opt` or another volume so the build doesn't compete with `$HOME` for space). Avoid `/tmp`: some Linux distributions clear it on reboot, which would wipe a pre-staged build.

The build directory is independent of your node's `--datadir`. The build process never reads or writes chain data, so a build that runs out of space fails cleanly without affecting the running node.

{% code title="Build the release tag" overflow="wrap" %}

```bash
# If $HOME/vinuchain-upgrade already exists from an earlier upgrade, skip this
# clone and run `cd $HOME/vinuchain-upgrade && git fetch --tags` instead. If that
# directory has no .git (it came from the binary download), build from the
# download option below or clone into a fresh path.
git clone https://github.com/VinuChain/VinuChain.git $HOME/vinuchain-upgrade
cd $HOME/vinuchain-upgrade
git fetch --tags
git checkout v2.0.51-elemont
git rev-parse HEAD
# Expected: 3c2a530057298a43b17d473fe438b138ee52e50d
# Keep the previous binary for a rollback.
{ [ ! -e build/opera ] || cp -a build/opera "build/opera.old.$(date -u +%Y%m%dT%H%M%SZ)"; } \
  && make opera
# Binary is at $HOME/vinuchain-upgrade/build/opera
```

{% endcode %}

**Or download the published binary instead of building.** Attached to the
[v2.0.51-elemont release](https://github.com/VinuChain/VinuChain/releases/tag/v2.0.51-elemont):

{% code title="Download and verify the release binary" overflow="wrap" %}

```bash
(
set -e
mkdir -p $HOME/vinuchain-upgrade/build
cd $HOME/vinuchain-upgrade/build
curl -fLO https://github.com/VinuChain/VinuChain/releases/download/v2.0.51-elemont/opera-v2.0.51-elemont-linux-amd64
echo "dcd43cf58a7aad875d1b58e1f2682c0ae7c205aaf412892cd4dc66db53eb0cf2  opera-v2.0.51-elemont-linux-amd64" | sha256sum -c -
chmod +x opera-v2.0.51-elemont-linux-amd64
# Prove it runs on THIS host before you stop the node. The official binary
# requires GLIBC_2.34 and runs on Ubuntu 22.04 (glibc 2.35).
./opera-v2.0.51-elemont-linux-amd64 version   # must print 2.0.51-elemont
# Keep the previous binary for a rollback.
if [ -e opera ]; then cp -a opera "opera.old.$(date -u +%Y%m%dT%H%M%SZ)"; fi
mv -f opera-v2.0.51-elemont-linux-amd64 opera
)
[ $? -eq 0 ] && echo 'BLOCK PASSED' || echo 'STOPPED: a check failed, do not continue'
```

{% endcode %}

Substitute `/opt/vinuchain-upgrade` (or any other path) if `$HOME` is not the right partition for your setup — every later command in this guide that references `$HOME/vinuchain-upgrade` should be adjusted to match.

{% hint style="info" %}
**Dependency pins.** `v2.0.51-elemont` builds with Go `1.26.12`+. It uses go-vinu `v1.20.26-quota` and lachesis-base `v0.1.6-elemont`; the EVM, consensus rules, state, and activation behavior are unchanged from v2.0.48. `make opera` fetches dependencies on first build.
{% endhint %}
{% endstep %}

{% step %}

### Verify the new binary

The newly-built binary is at `vinuchain-upgrade/build/opera`. Move into that directory so the rest of the steps can use a relative `./opera` path:

```bash
cd $HOME/vinuchain-upgrade/build
./opera version
# Expected: Version: 2.0.51-elemont
```

**Docker:** build or pull an image that contains the new binary now, while the old container still runs. Check it before you stop the node. Use the full path of the binary if it is not on the image's `PATH`:

```bash
docker run --rm --entrypoint opera <NEW_IMAGE> version
# Expected: Version: 2.0.51-elemont
```

{% endstep %}

{% step %}

### Stop your node

**Validators: restart one at a time. Before every stop, agree with the other operators and do the check in [Multi-opera safety](../nodes-and-validators/troubleshooting.md#id-3.0-multi-opera-safety).** First finish everything on this page that comes before the stop, because the check is only good for 90 seconds. Just before the stop, do the checks in step 3 there. After the start, tell the others only when yours has passed every check in step 6.

**Check your launch command for `--tracenode=false`.** From v2.0.51 it turns tracing off. It used to turn it on. If the node should keep recording traces, change it to `--tracenode` before you start the new binary.

Look for files in the datadir that you did not create:

```bash
find -H <datadir> -maxdepth 2 \( -name errlock -o -name static-nodes.json -o -name trusted-nodes.json \) -ls
```

A node with an `errlock` file does not start. Do not delete the file, and do not stop the node, before you know why it is there. The other two files list peers. Check that you know every entry.

{% hint style="warning" %}
**Clean shutdown required.** Do **not** force-kill the process. A hard kill during block processing can corrupt the LevelDB chaindata and force a full resync.
{% endhint %}

{% tabs %}
{% tab title="nohup (standard)" %}

```bash
pgrep -af opera        # find the line of this node, the first number is its PID
kill -TERM <PID>
```

Do not use `pkill` or `killall`: they stop every opera process on the host. Wait up to 15 minutes for the process to exit. If it is still running after that, check the logs to find out why. Never send `SIGKILL` to opera.
{% endtab %}

{% tab title="Systemd" %}

Systemd force-kills the node when `TimeoutStopSec` runs out (90 seconds by default). Check what the unit allows before you stop it:

```bash
systemctl show opera -p TimeoutStopUSec
```

If it shows less than `15min`, run `sudo systemctl edit opera`, add these lines, save, and check again. The running node is not restarted.

```ini
[Service]
TimeoutStopSec=900
```

Then stop the node:

```bash
sudo systemctl stop opera
systemctl show opera -p Result
# Result=timeout means systemd had to kill the node: check the logs before you go on
```

{% endtab %}

{% tab title="Docker" %}

Docker force-kills the node after 10 seconds unless you allow more time:

```bash
docker stop -t 900 opera
docker inspect -f '{{.State.ExitCode}}' opera
# 137 means Docker had to kill the node: check the logs before you go on
```

With Compose, run `docker compose stop -t 900 <service>` instead of `docker stop`. Also set `stop_grace_period: 15m` on the service. It takes effect the next time the container is created, not for the one running now.

{% endtab %}

{% tab title="Manual (foreground)" %}
Send `Ctrl+C` (SIGINT) to the foreground process and wait for it to exit cleanly. In tmux/screen, attach first, then send the interrupt.
{% endtab %}
{% endtabs %}

Verify that the process has exited. If the host runs other nodes, only their lines may remain:

```bash
pgrep -af opera || echo "Stopped"
```

{% endstep %}

{% step %}

### Start your node

{% tabs %}
{% tab title="nohup (standard)" %}
Start the node from the build directory:

```bash
cd $HOME/vinuchain-upgrade/build

nohup ./opera \
  --bootnodes "enode://e2a95c1b8d85b018b8e88133bec342801b42e19b59a52e030462d04a5549f02fc57215b4ca97771ec6b3a0d30a78603fdccd2b5091c44f6ac439d6c8be8bc539@44.239.129.39:3000,enode://7a45d086b9c82bd3677a76d36e003b9490066d56b612f33d05cb4d242212acd4e5cab4abbcb15a0df9aa499e41b4b4e868d82ba1c509c1990c9217dfe4607775@44.239.129.39:3001,enode://d8e37eeba79b2c52dcba6e396ff907f27a6a8f7db34528cb8636bc3271291657a01c5649bff53429cea8a23b03fac13a178813c34c6d17d14f7b810a988393b5@44.239.129.39:3002,enode://3f15b5ac22dea3e37a90cd9378cf0cd4ed9ea122851846c8108fcc7d2c7e709ea4a089cf3da93c0d3d3053250417cf0ea9ad9eff0aa77ff07d76b6cf267a2937@44.239.129.39:3003" \
  --nat extip:YOUR_PUBLIC_IPV4 \
  --validator.id YOUR_VALIDATOR_ID \
  --validator.pubkey 0xYOUR_PUBKEY \
  --validator.password /absolute/path/to/password.txt \
  > validator.log 2>&1 &
```

The `--bootnodes` value above lists all four live testnet validators at `44.239.129.39` (ports 3000–3003). Use them as-is — they are the same enodes hardcoded into the binary's testnet defaults and will give a new or restarted node a working entrypoint into the peer mesh.

{% hint style="warning" %}
**Always use full absolute paths for `--validator.password` (and any other file flags).** Because we `cd`'d into `vinuchain-upgrade/build` before running `./opera`, opera's working directory is now `build/`. Any relative path you pass — `pw.txt`, `./pw.txt`, `secrets/pw.txt` — is resolved against `build/`, **not** against your home directory or wherever your real password file lives.

Examples:

- Password file in your home secrets directory: `--validator.password /home/ubuntu/secrets/pw.txt`
- **Even if the password file is inside the build folder**, write the full absolute path: `--validator.password $HOME/vinuchain-upgrade/build/pw.txt`

Never rely on `./pw.txt` or a bare `pw.txt` — it's the easiest way to end up with `Failed to unlock validator key: open pw.txt: no such file or directory` and waste an upgrade window debugging path resolution.

The same rule applies to `--datadir`, `--genesis`, and any other flag that takes a path.
{% endhint %}

Monitor the logs:

```bash
tail -f validator.log
```

**Optional flags** (add only if you were using them before):

- `--datadir /custom/path` — if chain data is not in the default location (`~/.vinuchain` on Linux; a populated legacy `~/.opera` is used only while `~/.vinuchain` is absent or holds no chain state, and `~/.vinuchain` wins if both hold chain state)

{% hint style="danger" %}
**`--nat extip:YOUR_PUBLIC_IPV4` is effectively required, not optional.**

Without `--nat`, opera advertises its enode at `ip=127.0.0.1` in the peer discovery table. The symptom is almost indistinguishable from a successful start:

- Process runs fine, logs scroll normally
- `New local node record` line shows `ip=127.0.0.1 udp=… tcp=…`
- `admin.peers` returns one or zero entries
- `net.peerCount == 1`, and that peer is usually an unrelated node stuck on an old epoch
- `New DAG summary` reports `age=15h…` or older — your node has caught up to the single stale peer and halted, because no other peer can dial you back

The fix is to pass `--nat extip:<your_public_ipv4>` on every launch. For a running validator, read [How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node) first. After restart, verify the startup log shows your real public IP:

```text
INFO New local node record  seq=… id=… ip=<YOUR_PUBLIC_IP> udp=3000 tcp=3000
```

If you do not know your public IPv4, `curl -s ifconfig.me` from the node host is the simplest check. Hosting providers like Hetzner, OVH, and AWS all give each instance a routable IPv4 you can copy verbatim into `--nat extip:`.
{% endhint %}

{% hint style="info" %}
**Slow peer discovery on small networks?** On a small or freshly restarted testnet, discv5 discovery via `--bootnodes` can take several minutes to populate the peer table — and may fail entirely if the bootnode itself is restarting at the same time. The most reliable fix is to drop a `static-nodes.json` file inside `<datadir>/go-opera/` that lists every peer enode you want a persistent connection to. Opera reads it on every startup and dials those peers immediately, bypassing discovery. For a running validator, read [How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node) before you restart it.

```bash
mkdir -p $HOME/.vinuchain/go-opera
cat > $HOME/.vinuchain/go-opera/static-nodes.json <<'EOF'
[
  "enode://e2a95c1b8d85b018b8e88133bec342801b42e19b59a52e030462d04a5549f02fc57215b4ca97771ec6b3a0d30a78603fdccd2b5091c44f6ac439d6c8be8bc539@44.239.129.39:3000",
  "enode://7a45d086b9c82bd3677a76d36e003b9490066d56b612f33d05cb4d242212acd4e5cab4abbcb15a0df9aa499e41b4b4e868d82ba1c509c1990c9217dfe4607775@44.239.129.39:3001",
  "enode://d8e37eeba79b2c52dcba6e396ff907f27a6a8f7db34528cb8636bc3271291657a01c5649bff53429cea8a23b03fac13a178813c34c6d17d14f7b810a988393b5@44.239.129.39:3002",
  "enode://3f15b5ac22dea3e37a90cd9378cf0cd4ed9ea122851846c8108fcc7d2c7e709ea4a089cf3da93c0d3d3053250417cf0ea9ad9eff0aa77ff07d76b6cf267a2937@44.239.129.39:3003"
]
EOF
```

Adjust the path if you use a non-default `--datadir`.
{% endhint %}
{% endtab %}

{% tab title="Systemd" %}
Find the binary that the service runs, then install the new one at that path:

```bash
systemctl show opera -p ExecStart
# Keep the previous binary for a rollback. If the service runs the file in
# vinuchain-upgrade/build, skip the next command: the new one is already there.
sudo cp -a <EXECSTART_PATH> "<EXECSTART_PATH>.old.$(date -u +%Y%m%dT%H%M%SZ)" \
  && sudo install -m 0755 $HOME/vinuchain-upgrade/build/opera <EXECSTART_PATH>
<EXECSTART_PATH> version
# Expected: Version: 2.0.51-elemont
```

Then start the service:

```bash
sudo systemctl start opera
sudo journalctl -u opera -f
```

{% endtab %}

{% tab title="Docker" %}
A stopped container keeps its old image, so `docker start` would run the old binary. Recreate the container from the image you checked before the stop.

First check that the datadir, `keystore/` and password file are mounted from the host or a volume. Anything stored only inside the old container does not move to the new one:

```bash
docker inspect opera | grep -A 20 '"Mounts"'
```

**With Compose:** set the service's image to `<NEW_IMAGE>` and run `docker compose up -d <service>`. Compose replaces the old container, so keep the old image in case you need to go back.

**With `docker run`:** keep the old container under another name, and stop it from restarting by itself:

```bash
docker update --restart=no opera
docker rename opera opera-old
```

Then run your original `docker run` command with `<NEW_IMAGE>` and the same mounts, ports and flags. Never start both containers. Remove `opera-old` once the new one is healthy.

Either way, check the version and the logs. Use the full path of the binary if it is not on the image's `PATH`:

```bash
docker exec opera opera version
docker logs -f opera
```
{% endtab %}

{% tab title="Manual (foreground)" %}
For testing or development, you can run in the foreground:

```bash
./opera \
  --nat extip:YOUR_PUBLIC_IPV4 \
  --validator.id YOUR_VALIDATOR_ID \
  --validator.pubkey 0xYOUR_PUBKEY \
  --validator.password /path/to/password.txt
```

**Optional flags:**

- `--datadir /path/to/chaindata` — if chain data is in a custom location. On Linux the default is `~/.vinuchain`; a populated legacy `~/.opera` keeps priority while `~/.vinuchain` is absent or only an unused shell, and if both hold chain state `~/.vinuchain` wins. Pass `--datadir` explicitly to remove the ambiguity.

{% endtab %}
{% endtabs %}
{% endstep %}

{% step %}

### Verify the upgrade

What to expect:

**Startup banner.** Every v2.x build prints a VinuChain banner. It ends with the release name and version:

```text
v2.0  -  ELEMONT
Version: 2.0.51-elemont
```

**No staging lines.** On current chain data every upgrade is already sealed, so the log shows no `Staged ... upgrade from binary rules` line. If one appears, stop the node before its next epoch seal. A validator that hasn't emitted since the restart can stop without a new check, and any other validator needs the full check first: see [How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node). The reason: the datadir stopped before a live seal and would diverge. Replace it with the [current snapshot](#warn-incoming-event-rejected-err-wrong-event-epoch-hash).

#### Verification checklist

| Check                                                     | Expected                                                                                                                                              |
| --------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| Startup banner                                            | `VINUCHAIN v2.0 - ELEMONT` ASCII art printed to stderr                                                                                                |
| `opera version`                                           | `Version: 2.0.51-elemont`                                                                                                                             |
| Block production                                          | Resumes within seconds of startup; block numbers advance                                                                                              |
| Validator only: events                                    | `Emitting is paused` for about 5 minutes, then new `New event emitted` lines with your ID. Do not restart the node during the pause                    |
| Peer count                                                | Returns to prior steady-state within minutes                                                                                                          |
| `vc_getRules` flags                                       | `Shanghai`, `Cancun`, `Prague`, `VinuBLS12381`, `VinuLatestEVM`, and `SfcV2Patch6` through `SfcV2Patch10` are all `true`                              |
| `eth_config` precompiles                                  | `BLS12_G1ADD` through `BLS12_MAP_FP2_TO_G2`, and `P256VERIFY` at `0x0000000000000000000000000000000000000100`                                         |
| EIP-7702 transactions                                     | Set-code transactions (`type: 0x04`) accepted; blob transactions (`type: 0x03`) rejected                                                              |
| VinuLatestEVM transaction gas cap                         | Over-cap transactions are rejected by txpool/state transition; `eth_estimateGas` caps at the fork limit                                               |
| SFC version                                               | `version()` returns `0x333035` (`"305"`)                                                                                                              |
| `Economy.QuotaCacheAddress`                               | `0x89D1cBD9DEAaB4dFf6f800a336FBDd9A5c6829e4`                                                                                                          |
| Block `hash` and `stateRoot` vs public RPC                | Identical at the same height                                                                                                                          |
| `rpc_modules` returns                                     | Includes `"vc":"1.0"` (`vc_getPaybackBalance`)                                                                                                        |
| `vc_getPaybackBalance` call                               | Returns hex-encoded wei (or `0x0` for ineligible addresses / Podgorica inactive)                                                                      |

{% endstep %}

{% step %}

### Verify you're on the correct chain

Confirm your node is on the same chain as the network. Run these commands in `$HOME/vinuchain-upgrade/build`, as the user that runs the node. Otherwise `opera.ipc` can refuse the connection. If a service runs the node as another user, write `sudo -u <user> <EXECSTART_PATH> attach --datadir <datadir>` in place of `./opera attach`. `<EXECSTART_PATH>` is the binary that the service starts:

```bash
./opera attach --exec 'vc.blockNumber' <datadir>/opera.ipc   # the local height

# <HEIGHT>: a few blocks below the local height, the same in both commands
./opera attach --exec 'var b = vc.getBlock(<HEIGHT>); b.hash + " " + b.stateRoot' <datadir>/opera.ipc
./opera attach --exec 'var b = vc.getBlock(<HEIGHT>); b.hash + " " + b.stateRoot' https://testnet-rpc.vinuchain.org
```

Both the `hash` and the `stateRoot` have to match. The `hash` is the ID of the event that decided the block, so it can match even when your node's state is wrong. An error such as `Cannot read property 'hash' of undefined` means that the node doesn't have that block yet. Choose a lower height then, or wait.

In Docker, run `opera` inside the container. In an image built from our Dockerfile, this is the default path of `opera.ipc`. If you use `--datadir`, it is in that folder instead:

```bash
docker exec opera opera attach --exec 'vc.blockNumber' /home/opera/.vinuchain/opera.ipc
```

Then read the local height again after five minutes. It must be higher: a node that has stopped still matches on its older blocks. A healthy testnet can go almost three minutes without a new block.

If a value differs or the height stands still, don't stop a validator because of that alone: [How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node) says what to do first.
{% endstep %}

{% step %}

### Clean up rollback artifacts

If you kept a copy of your previous `opera` binary (or any other upgrade-related files) outside the scope of this guide, you can delete them once your validator has been running cleanly on the new binary for at least one full epoch and both values matched in the previous step.

```bash
# Example — adapt to wherever you stashed the old binary
rm -f /path/to/opera.v2.0.10-elemont
```

You can also remove the build directory under `$HOME/vinuchain-upgrade`, but only if the node runs from another path (a systemd unit or a Docker image) and the directory holds nothing you still need, such as the validator password file. If you started the node with `nohup` or in the foreground from that directory, keep it: the node needs that binary to restart.
{% endstep %}
{% endstepper %}

---

## Setting Up a New Validator

{% hint style="info" %}
New validator setup is **not** covered on this page. If you are installing a fresh validator for the first time rather than upgrading an existing one, follow the dedicated guide: [Become a Validator](../nodes-and-validators/become-a-validator.md).

That guide uses the correct `opera validator new` command for generating a validator key. A plain `opera account new` creates a regular externally-owned account, not a validator key.
{% endhint %}

---

## Rollback

Before a new upgrade seals, rollback is a coordinated swap back to the previous binary. After it seals, its bytecode and rules stay in chain state, and an older binary that does not know them diverges.

The testnet has sealed everything through `SfcV2Patch10`, so do not go below v2.0.47. v2.0.47 to v2.0.51 share the same rules and state, so you can swap between them. Versions before v2.0.51 lack its security fix, so use them only for a short time, and turn `--http` and `--ws` off. Pass `--datadir` explicitly when you go back to v2.0.47: that release opens any existing `~/.vinuchain`, even an empty one, before a populated `~/.opera`.

**After the `SfcV2Patch10` seal, no published genesis is a valid fresh-install bootstrap.** Every testnet genesis preset — including the 2026-07-11 one — pre-dates the Patch10 activation, so replaying it under `v2.0.47-elemont` or newer stages Patch10 at a local seal the live chain never performed and diverges with `wrong event epoch hash`. The binary refuses those presets for fresh installs and points at the current snapshot instead. Until a post-Patch10 genesis is regenerated, **fresh installs restore from the snapshot**.

1. Stop the node (clean shutdown). For a validator, read [How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node) first.
2. On testnet, replace `opera` with `v2.0.50-elemont`, `v2.0.49-elemont`, `v2.0.48-elemont` or `v2.0.47-elemont`, never anything older. On mainnet, do not go below `v2.0.49-elemont`. All of them lack the security fix of v2.0.51, and those before v2.0.50 also lack its RPC and transaction pool limits, so go back only for a short time, and turn `--http` and `--ws` off.
3. Start the node.

No datadir changes are needed for a pre-seal rollback. A post-seal rollback must be treated as a coordinated incident response, not a routine downgrade.

{% hint style="info" %}
**Per-version rollback deltas.** Going below v2.0.47 needs operator coordination, because each of these upgrades has sealed:

- **v2.0.47 → v2.0.46 rollback:** `SfcV2Patch10` has reflashed Cycle-165 SFC bytecode with the lockup-preservation fix. That bytecode persists in chain state, and v2.0.46 lacks the Patch10 rule bit, startup guard, and staging logic; downgrade only as coordinated incident response.
- **v2.0.44 → v2.0.43 rollback:** `SfcV2Patch9` has reflashed Cycle-164 SFC bytecode with the reward-cursor and repeated-reactivation fixes. After the Patch9 seal, that bytecode persists in chain state and v2.0.43 lacks the Patch9 rule bit, startup guard, and staging logic; downgrade only as coordinated incident response.
- **v2.0.43 → v2.0.41 rollback:** `SfcV2Patch8` has reflashed Cycle-163 SFC bytecode with self-service reactivation and offline-gap reward mappings. After the Patch8 seal, that bytecode persists in chain state and v2.0.41 lacks the Patch8 rule bit, startup guard, and staging logic; downgrade only as coordinated incident response.
- **v2.0.41 → earlier rollback:** `SfcV2Patch7` has reflashed Cycle-162 SFC bytecode and ran the testnet migration for stuck delegator reward cursors. After the Patch7 seal, that bytecode and migrated state persist; older binaries lack the Patch7 rule bit and staging logic, so downgrade only as coordinated incident response.

{% endhint %}

{% hint style="warning" %}
**Testnet note — sealed bytecode persists across rollbacks.** Once an `SfcV2Patch*` upgrade flag has sealed on testnet, the bytecode it flashed at `0xFC00FACE00000000000000000000000000000000` is permanent in chain state. Rolling back the binary does **not** revert the installed bytecode:

| Sealed patch  | Introduced in | Testnet seal                 | Installed bytecode                               |
| ------------- | ------------- | ---------------------------- | ------------------------------------------------ |
| `SfcV2Patch2` | v2.0.5        | Mid-v2.0.5 boot              | Cycle-158 SFC (45,240 bytes)                     |
| `SfcV2Patch3` | v2.0.10       | 2026-04-19 · block 1,424,440 | Cycle-159 SFC — inline reentrancy guard fix      |
| `SfcV2Patch4` | v2.0.11       | 2026-04-23 · block 1,430,436 | Cycle-160 SFC — `_lockStake` / `relockStake` fix |
| `SfcV2Patch5` | v2.0.14       | Active by 2026-05-17         | Cycle-161 SFC — canonical-pubkey validation      |
| `SfcV2Patch6` | v2.0.20       | 2026-05-16 · block 1,460,329 | Cycle-162 SFC — orphan-delegation auto-backfill  |
| `SfcV2Patch7` | v2.0.41       | 2026-06-21 · block 1,508,211 | Cycle-162 SFC — reward-cursor initialization and stuck-cursor migration |
| `SfcV2Patch8` | v2.0.43       | 2026-07-08 · block 1,529,200 | Cycle-163 SFC — self-service reactivation and offline-gap reward mappings |
| `SfcV2Patch9` | v2.0.44       | 2026-07-08 · block 1,529,442 | Cycle-164 SFC — reward-cursor and repeated-reactivation fixes |
| `SfcV2Patch10` | v2.0.47      | 2026-08-20 · block 1,585,699 | Cycle-165 SFC — lockup preservation under chunked settlement |

This is expected behavior — the bytecode update is the intended outcome of each upgrade and cannot be undone by swapping binaries. Reverting installed bytecode would require shipping another epoch-sealed upgrade flag, which is a forward-moving change rather than a rollback.
{% endhint %}

---

## Troubleshooting

### Node won't start after upgrade

1. Check logs: `journalctl -u opera -f` (systemd) or your terminal / Docker output.
2. Verify the binary: `opera version` must print `2.0.51-elemont`.
3. If the datadir contains an `errlock` file, the node refuses to start. The file holds the reason. Find and fix the cause before you delete it.
4. If the database is reported as corrupted, restore from the chaindata snapshot below.
5. If startup ends with `Fatal: this datadir belongs to the VinuChain Testnet network but ...`, see the next section — the datadir is stale or divergent and must be replaced, not restarted.

### `Fatal: this datadir belongs to the VinuChain Testnet network`

`v2.0.45-elemont` and later refuse to start a testnet datadir that has not genuinely crossed the live chain's upgrade activation seals. The refusal is deliberate and there is no override flag: starting such a datadir would activate `SfcV2Patch7/8/9` at a local epoch seal the live chain never performed, and the node would fork and reject every peer event with `wrong event epoch hash`. Earlier binaries started anyway and only failed later, after the damage was sealed into chaindata.

You will see one of these, depending on how the datadir went stale:

```
Fatal: this datadir belongs to the VinuChain Testnet network but stopped syncing at
epoch 5700, before its upgrade activation seals (this binary may only resume a datadir
at epoch 6119 or later): resuming it would activate several upgrades at once at its next
local epoch seal — a seal the live chain never performed — and diverge with "wrong event
epoch hash"; bootstrap a fresh datadir from the current post-SfcV2Patch10 chaindata
snapshot at https://vinu-blockchain-genesis.s3.amazonaws.com/chaindata-snapshots/,
or restore a current chaindata snapshot
```

```
Fatal: this datadir belongs to the VinuChain Testnet network but activated SfcV2Patch7 at
block 1423702, while the live chain activated it at block 1508212: the datadir sealed the
upgrade at a local block the live chain never performed and has diverged with "wrong event
epoch hash"; ...
```

```
Fatal: this datadir belongs to the VinuChain Testnet network but disagrees with its upgrade
activation history: at epoch 6118 the live chain has SfcV2Patch9 inactive, while this datadir
has it active (SfcV2Patch9 activated at epoch 6119); ...
```

**What to do:** replace the chaindata with the current post-Patch10 snapshot per [Troubleshooting → Wrong event epoch hash](#warn-incoming-event-rejected-err-wrong-event-epoch-hash). No published genesis is a safe fresh bootstrap under v2.0.47 or newer. Your `nodekey` and `keystore/` are preserved by the snapshot procedure, so the node keeps its identity.

**Do not** try to work around it by downgrading to `v2.0.44-elemont` and starting the same datadir: the older binary has no such check, so it will start, fork at its next epoch seal, and leave you with a divergent database to replace anyway.

For reference, the live testnet activated `SfcV2Patch7` at epoch 6017 (block 1,508,212 — the first block under the new rules; the seal itself is block 1,508,211), `SfcV2Patch8` at epoch 6118 (block 1,529,201), and `SfcV2Patch9` at epoch 6119 (block 1,529,443). A node stopped *inside* epoch 6118 was resumable under v2.0.44–46, when only `SfcV2Patch9` remained; v2.0.47 and newer also stage Patch10, so they refuse that boundary rather than co-stage both patches at one local seal. Generated private networks (`opera network new`) and fakenets are never affected — the check matches on the published testnet genesis ID, which they do not share.

**The check does not cover `SfcV2Patch10`.** A datadir that stopped after epoch 6119 but before the Patch10 seal on 2026-08-20 (block 1,585,699) still starts, logs `Staged SfcV2Patch10 upgrade from binary rules`, and diverges at its next epoch seal. Replace it with the current snapshot too.

### Node starts but doesn't produce events

1. Confirm `--validator.password` points to a readable file via absolute path.
2. Confirm `--validator.id` and `--validator.pubkey` match your on-chain registration.
3. Confirm peers are connecting — an isolated node cannot produce events.

### `WARN Incoming event rejected ... err="wrong event epoch hash"` <a href="#warn-incoming-event-rejected-err-wrong-event-epoch-hash" id="warn-incoming-event-rejected-err-wrong-event-epoch-hash"></a>

Your node rejected an event because its `PrevEpochHash` differs from your node's own epoch state hash. Either the sender of that event is on a wrong chain, or your node is. A healthy node logs this line too.

**Don't stop a validator or replace its data because of this line alone.** [How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node) says what to do first. The `creator` in the line is the validator that made the event. If your node has left the chain, its chain data must be replaced, because the protocol can't repair it. Restore the current post-Patch10 snapshot below.

{% hint style="danger" %}
**Do not resync from a published genesis on testnet.** The 2024-06-21 and 2026-04-19 files pre-date multiple live activations; the regenerated 2026-07-11 genesis includes history through Patch9 but still pre-dates Patch10. Replaying any of them under v2.0.47 or newer can stage upgrades at a different seal from the live chain and diverge immediately. Fresh and recovering nodes must use the latest published post-Patch10 snapshot below.
{% endhint %}

**Recovery procedure (testnet) — chaindata snapshot:**

1. For a validator, read [How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node) first. Find the PID of this node with `pgrep -af opera` and write it down. If a script or a supervisor starts opera again on its own, also after a reboot, turn that off, and keep it off until you turn validation on again. Then stop this node cleanly: if a service runs it, with `systemctl stop opera`, otherwise with `kill -TERM <PID>`. Do not use `pkill`: it stops every opera process on the host. Then wait until the process has ended, which can take up to 15 minutes. Don't copy or move anything before this prints `stopped`:

   ```bash
   ps -p <PID> -o pid=,args= || echo "stopped"
   ```

   Then check with `pgrep -af opera` that no process uses this datadir.

2. **Back up your validator identity.** Copy `<datadir>/keystore/` and `<datadir>/go-opera/nodekey` somewhere safe before you change anything. These are your validator key material — losing them means losing validator identity on-chain. On a validator, also copy `<datadir>/go-opera/emitter/`, after opera has stopped. It records the last event that your validator signed. Without it, a restored validator can sign a second event with the same sequence number in the same epoch. That is a doublesign, and it permanently deactivates the validator. Even with these files, don't start in validator mode until the network is in a later epoch than the last event that your validator signed ([how to find it](../nodes-and-validators/troubleshooting.md#migration-to-a-new-server), step 3).
3. Move the old datadir aside and create a new, empty one. Use the full path of the datadir. If the datadir is itself a mounted disk or volume, it can't be renamed: [ask us first](mailto:hello@vinuchain.org). Keep the old folder until the node is in sync. Until then the disk needs about 4 GB free for the new folder and the download, on top of the free space that the node needs to run. If that doesn't fit, ask us first: [hello@vinuchain.org](mailto:hello@vinuchain.org). Never delete the emitter or key files to make room. If you already put chain data into an existing folder, first check it for [`chaindata/unfinished`](../nodes-and-validators/read-only-node.md#check-for-an-existing-datadir).

   ```bash
   DD="<datadir>"
   DD="${DD%/}"
   OLD="$DD.old.$(date -u +%Y%m%dT%H%M%SZ)"
   case "$DD" in /*) true;; *) false;; esac \
     && [ ! -e "$OLD" ] \
     && mv "$DD" "$OLD" \
     && mkdir "$DD" \
     && echo "old datadir: $OLD" \
     || echo 'STOPPED: a check failed, do not continue'
   ```

4. Download the latest post-seal testnet snapshot and extract it into the new datadir (the tar is written with relative paths, so extract at the datadir root; published tarballs leave out `nodekey`, `keystore/`, `opera.ipc`, `static-nodes.json` and `trusted-nodes.json`; `--exclude` leaves out any emitter file, so that only yours is used). Always use the latest snapshot — older objects may be removed and must not be reused after a newer fork seal.

   ```bash
   DD="<datadir>"
   DD="${DD%/}"
   SNAPSHOT_URL="https://vinu-blockchain-genesis.s3.amazonaws.com/chaindata-snapshots/testnet-chaindata-v2.0.47-elemont-20260820T113052Z-clean.tar.gz"
   # the checksum line must print: OK
   cd "$DD" \
     && FILES=$(ls -A) \
     && [ -z "$FILES" ] \
     && curl -fLO "$SNAPSHOT_URL" \
     && echo "56fb6ed4ca88f4fe202444180036b1a5920560d1879110716d6ae74befa2409d  ${SNAPSHOT_URL##*/}" | sha256sum -c - \
     && tar -xzf "${SNAPSHOT_URL##*/}" --exclude='go-opera/emitter' \
     && rm "${SNAPSHOT_URL##*/}" \
     && echo 'BLOCK PASSED' || echo 'STOPPED: a check failed, do not continue'
   ```

   It stops if the folder isn't empty. Don't start the node unless it prints `BLOCK PASSED`. If you need step 3 and it didn't print `old datadir:`, go back to it first. To try again after a failed download or extraction, run this, and then the block above again. Go on only if it prints `READY`:

   ```bash
   DD="<datadir>"
   DD="${DD%/}"
   mv "$DD" "$DD.failed.$(date -u +%Y%m%dT%H%M%SZ)" && mkdir "$DD" && echo 'READY'
   ```

   Before you run step 4 again, check the free space with `df -h`: it needs about 4 GB each time. To make room, you can delete a `.failed` folder, but only on a new machine, or if step 3 printed `old datadir:` and that `.old` folder still exists. Otherwise the `.failed` folder can be your original datadir. Never delete the `.old` folder from step 3 or your backup from step 2.

   Keep the path of the old datadir from step 3: step 5 needs that one.

   **Sanity-check the extraction before restarting opera.** Every snapshot published from 2026-04-24 onwards (including this one) includes a `SNAPSHOT_INFO.txt` at the tarball root, so it lands in your datadir automatically on extraction. Read it before starting opera:

   ```bash
   cat "$DD/SNAPSHOT_INFO.txt"
   ```

   The file lists the network, snapshot timestamp, binary version, tip block, tip epoch, and the full set of sealed upgrade flags. The tip block listed there is the minimum block number your first `New block` log line should show after restart. If `cat` returns nothing, the tarball did not extract correctly — do not start opera. Try step 4 again with a new empty folder, as described above.

   The current object name is published in this guide (above) and in the
   GitHub release notes for the matching tag — those are the source of truth.
   Bucket listing is **not** public (`?list-type=2` returns `AccessDenied`), so
   there is no URL that enumerates snapshots without AWS credentials; with
   credentials, use `aws s3 ls s3://vinu-blockchain-genesis/chaindata-snapshots/`.
   Superseded objects are removed, so an old URL will 403 rather than serve
   stale chaindata.

   The tarball is flat (top-level is `chaindata/`, `go-opera/`, and `SNAPSHOT_INFO.txt` — no `datadir/` prefix to nest). It also leaves out archived `chaindata.bak.*/` and shell `history` files.

5. Put your own files back from the old datadir. Use the path that step 3 printed:

   ```bash
   (
   VALIDATOR=yes   # "no" only for a node that never validated
   DD="<datadir>"
   OLD="<old datadir>"
   if [ ! -d "$DD/chaindata" ]; then echo "STOPPED: no chaindata in $DD"; exit 1; fi
   if [ ! -d "$OLD" ]; then echo "STOPPED: $OLD not found"; exit 1; fi
   if [ "$VALIDATOR" != no ]; then
     for f in keystore go-opera/nodekey go-opera/emitter; do
       if [ ! -e "$OLD/$f" ]; then echo "STOPPED: a validator needs $OLD/$f"; exit 1; fi
     done
   fi
   mkdir -p "$DD/go-opera" || exit 1
   for f in keystore go-opera/nodekey go-opera/emitter go-opera/static-nodes.json go-opera/trusted-nodes.json; do
     if [ ! -e "$OLD/$f" ]; then echo "not found: $f"; continue; fi
     if [ -e "$DD/$f" ]; then echo "STOPPED: $DD/$f already exists"; exit 1; fi
     cp -a "$OLD/$f" "$DD/$f" || { echo "FAILED: $f"; exit 1; }
   done
   echo 'COPY FINISHED'
   )
   ```

   Don't start the node unless this prints `COPY FINISHED`. If it prints `STOPPED` or `FAILED`, nothing in the old folder has changed. If a validator's file is missing, look for it in your backup from step 2, copy it to the same place in the old datadir, and run the block again. If it stops because a file already exists, an earlier run copied some or all of the files. If you saw that run print `COPY FINISHED`, the copy is complete: go on with the owner and permissions below, and then step 6. Otherwise make a new empty folder as described in step 4, and run steps 4 and 5 again. If you aren't sure, ask us before you go on. Without the emitter files, a validator can doublesign.

   If a service runs opera as another user, give the new datadir the same owner and permissions as the old one:

   ```bash
   sudo chown -R --reference="<old datadir>" "<datadir>"
   sudo chmod --reference="<old datadir>" "<datadir>"
   ```

6. Ensure `--nat extip:<your_public_ip>` is set and `<datadir>/go-opera/static-nodes.json` contains the canonical bootnode list from the [Start your node](#start-your-node) section.
7. First [check for `chaindata/unfinished`](../nodes-and-validators/read-only-node.md#check-for-an-existing-datadir) in the new datadir. **Validators: remove the `--validator.*` options.** If you start opera with `--config`, that file can also turn validation on: use a copy without the sections `[Emitter.Validator]` and `[Emitter.Validator.PubKey]`, and [check the result before the start](../vinuchain-mainnet/snapshot-recovery.md#step-7-start-without-validator-flags). Then start opera. The node resumes from the snapshot's tip and syncs forward. Expect `New DAG summary age=<few seconds>` within 1-2 minutes of restart. Turn validation on again only when the node is in sync and the network is in a later epoch than the last event that your validator signed ([how to find it](../nodes-and-validators/troubleshooting.md#migration-to-a-new-server), step 3).

**Restoring your own RPC node from your own validator.** If no fresh public snapshot exists after a new seal, copy the chain data of a validator you run instead of replaying an old tarball. Before you stop it, agree with the other operators and do the check in [Multi-opera safety](../nodes-and-validators/troubleshooting.md#id-3.0-multi-opera-safety). Just before the stop, do the checks in step 3 there. After the start, tell the others only when yours has passed every check in step 6. Stop the validator cleanly, archive only its active `<validator-datadir>/chaindata` directory, restart it, verify the archive checksum on the RPC node, then stop the RPC node and move its datadir aside as in step 3. Extract the archive into the new datadir, and copy the RPC node's own `go-opera/nodekey`, static and trusted nodes, and its `keystore/` if it has one, back from its old datadir. Never copy a validator key or `go-opera/emitter/` from the validator.

### Stuck at `net.peerCount == 1` with one stale peer

Symptom: `admin.peers` shows exactly one peer on a prior opera version, frozen at an old epoch. Your node catches up to that single peer's last block and then stops advancing.

This almost always means your enode record is advertising `127.0.0.1` (no peers outside that one random discovery hit can dial you back). Fix:

1. Confirm the startup log line `New local node record  ... ip=…` — if `ip=127.0.0.1`, `--nat extip` is missing.
2. Stop opera (for a validator, read [How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node) first), add `--nat extip:<your_public_ipv4>` to the launch command, ensure `static-nodes.json` lists the canonical testnet bootnodes (see the [Start your node](#start-your-node) section), and restart.
3. Within a few minutes `net.peerCount` should be 4+ and `age` on `New DAG summary` lines should drop into the second / millisecond range.

If the peer count stays stuck at 1 after fixing `--nat`, check your host firewall / cloud security group: TCP and UDP on your `--port` (default 5050) must be open to `0.0.0.0/0`.

### Receipt `feeRefund` field is `0x0` after PaybackV2Patch

After the PaybackV2Patch seal, all `feeRefund` calculations resolve against corrected `QuotaContractV2` at `0x89D1cBD9DEAaB4dFf6f800a336FBDd9A5c6829e4`. Existing depositors on the old V1 proxy at `0x824B93dE7221cf8a35FBd29d5202f6eFa3A29C5D` keep their stake balance there but no longer earn fee refunds, because the node stops consulting that contract once `Economy.QuotaCacheAddress` is swapped. To resume earning refunds, withdraw from V1 (`unstake()` then wait `holdTime` then `withdrawStake(wrID)`) and `stake()` on the corrected V2 with the same wallet.

If the transaction is already using corrected V2 and `feeRefund` is still `0x0`, check the sender's V2 Quota stake against `minStake()`. The sender must meet the contract minimum before any refund is available. On the corrected testnet deployment, the initial `minStake()` value is `1000 VC`, but the Quota owner can update it with `setMinStake(uint256)`; for `stakeFor(receiver)`, the receiver must meet the current minimum because the receiver is the refunding sender.

Verify activation:

```bash
curl -s -X POST https://testnet-rpc.vinuchain.org \
  -H 'content-type: application/json' \
  -d '{"jsonrpc":"2.0","method":"vc_getRules","params":["latest"],"id":1}' | jq '{quotaCache: .result.Economy.QuotaCacheAddress, paybackV2: .result.Upgrades.PaybackV2, paybackV2Patch: .result.Upgrades.PaybackV2Patch, sfcV2Patch6: .result.Upgrades.SfcV2Patch6}'
# Expect: {"quotaCache":"0x89d1cbd9deaab4dff6f800a336fbdd9a5c6829e4","paybackV2":true,"paybackV2Patch":true,"sfcV2Patch6":true}
```

### `vc_getPaybackBalance` returns `-32005`

The RPC-safe payback accessor is gated by a process-wide semaphore (8 in-flight, 2 s acquire timeout). Error code `-32005` is the rate-limit rejection. Clients should retry with exponential backoff; operators running high-volume scanners should either spread load across multiple RPC endpoints or reduce concurrent caller count. See [Changelog → Payback Fee Refunds](#payback-fee-refunds).

---

## After the upgrade

**Routine binary swaps.** When a new release is published, download and verify it on every validator first. Then restart the validators **one at a time**, and follow [Multi-opera safety](../nodes-and-validators/troubleshooting.md#id-3.0-multi-opera-safety) before every stop. After each one, check that it passes step 6 there and that `opera version` reports the expected tag.

**Missed an activation window?** If you boot the new binary after an upgrade has sealed, your node stages the missed upgrade and activates it at the wrong local seal, so it diverges or refuses to start, instead of replaying the edge at the right block. For a validator, read [How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node) first. Stop the node, preserve `keystore/`, `go-opera/nodekey` and, on a validator, `go-opera/emitter/`, and restore the newest post-seal snapshot from [Troubleshooting](#warn-incoming-event-rejected-err-wrong-event-epoch-hash) before rejoining. Follow every step there: they protect a validator from signing twice.

---

## Contact

If you encounter issues during the upgrade, reach the VinuChain team on the [official Discord](https://discord.gg/vinu).

---

## Changelog

### Network upgrades and testnet seal points

Every flag below is active on testnet, as is the `ElemontPubkeyValidation` guard. Mainnet has the same set except the `SfcV2Patch*` and `PaybackV2Patch` repair flags, which it never needs. Its status and seal times are on the [ELEMONT Upgrade](../vinuchain-mainnet/elemont-upgrade.md) page.

| Name | Introduced / testnet seal | What it covers |
| --- | --- | --- |
| **SfcV2** | Active | Replaces the on-chain SFC contract bytecode at `0xFC00FACE...` and turns on the 30% base fee burn. |
| **Podgorica** | Active | Payback fee refund mechanism. Source of the optional `feeRefund` field on receipts and transactions. |
| **Elemont** | Active | Cheater fee zeroing at `SealEpoch` plus the broader v2.0+ release-series naming used in version strings. |
| **Shanghai** | Introduced in v2.0.22; sealed 2026-05-17 at block `1,461,622` | EVM execution compatibility with Ethereum Shanghai changes that apply to VinuChain: EIP-3651 warm coinbase, EIP-3855 `PUSH0`, and EIP-3860 initcode metering plus the 49,152-byte initcode limit. |
| **Cancun** | Introduced in v2.0.23, `SELFDESTRUCT` change added in v2.0.24; sealed 2026-05-18 at block `1,461,786` | Selected Cancun/Dencun EVM compatibility that applies without blob transactions: EIP-1153 transient storage (`TLOAD` / `TSTORE`), EIP-5656 `MCOPY`, and EIP-6780 `SELFDESTRUCT` behavior. |
| **Prague** | Introduced in v2.0.28; sealed 2026-05-18 at block `1,462,637` | Scoped Prague/EIP-7702 compatibility for abstract-account delegation: set-code transaction type `0x04`, authorization lists, `0xef0100 \|\| address` delegation designators, delegated EOA execution, and Prague-specific sender/txpool/event admission rules. Blob transaction type `0x03` remains unsupported. |
| **VinuBLS12381** | Introduced in v2.0.33; sealed 2026-06-03 at block `1,482,823` | VinuChain-specific EIP-2537/BLS12-381 precompile fork. Adds `BLS12_G1ADD`, `BLS12_G1MSM`, `BLS12_G2ADD`, `BLS12_G2MSM`, `BLS12_PAIRING_CHECK`, `BLS12_MAP_FP_TO_G1`, and `BLS12_MAP_FP2_TO_G2` at `0x0b`-`0x11` without coupling the rollout to upstream Prague/KZG behavior. |
| **VinuLatestEVM** | Introduced in v2.0.34; sealed 2026-06-03 at block `1,482,978` | VinuChain-specific latest-EVM compatibility fork. Adds P256VERIFY at `0x0100`, CLZ, MODEXP bounds/repricing, and EIP-7825 per-transaction gas-cap enforcement. This flag is intentionally separate from `VinuBLS12381` so BLS can bake first. Activation time was 2026-06-03 09:47:52 UTC. |
| **PaybackV2** | Introduced in v2.0.18; active | Binary-level swap of `Economy.QuotaCacheAddress` from the original `TransparentUpgradeableProxy`-based Quota proxy to a freshly-deployed non-proxy `QuotaContractV2` whose owner is a recoverable EOA. Activates at the first epoch seal after the v2.0.18+ binary boots. Replaces the original proxy's upgrade path without losing access to existing depositor stake (V1 `unstake`/`withdrawStake` remain permissionless after activation). |
| **PaybackV2Patch** | Introduced in v2.0.19; active | One-shot testnet repair edge that rebinds an already-active PaybackV2 chain from the superseded V2 address to corrected `QuotaContractV2` `0x89D1cBD9DEAaB4dFf6f800a336FBDd9A5c6829e4`. |
| **SfcV2Patch** to **SfcV2Patch5** | Introduced from v2.0.2 to v2.0.14; active | The first testnet SFC bytecode re-flashes. The table under [Rollback](#rollback) lists the release, seal and bytecode of Patch2 to Patch5. |
| **SfcV2Patch6** | Introduced in v2.0.20; sealed with v2.0.21 on 2026-05-16 at block `1,460,329` | One-shot testnet SFC bytecode re-flash to Cycle-162, adding orphan-delegation registration/backfill and an undelegate-to-zero fix for legacy orphaned stake pairs. v2.0.21 also performs the known live testnet delegation backfill in node state at the seal. |
| **SfcV2Patch7** | Introduced in v2.0.41; sealed 2026-06-21 at block `1,508,211` | Cycle-162 re-flash that sets the reward cursor on a first delegation, so `claimRewards` and `restakeRewards` no longer revert with "zero rewards" while `pendingRewards` shows a balance. A one-time testnet migration raised 12 stuck delegator cursors to their join epochs. |
| **SfcV2Patch8** | Introduced in v2.0.43; sealed 2026-07-08 at block `1,529,200` | Cycle-163 re-flash that lets a validator's own `auth` key call `reactivateValidator` from a pure offline status after a cooldown. Validators slashed for doublesigning can never be reactivated. Two new storage mappings carry the pre-gap reward rate forward, so delegators are not frozen across the offline gap. |
| **SfcV2Patch9** | Introduced in v2.0.44; sealed 2026-07-08 at block `1,529,442` | Cycle-164 re-flash with two reward fixes: a zero-stake delegation starts its reward cursor at `currentSealedEpoch+1`, which closes a one-epoch over-mint, and a repeated `reactivateValidator` backfills the earlier offline gap. |
| **SfcV2Patch10** | Introduced in v2.0.47; sealed 2026-08-20 at block `1,585,699` | One-shot SFC bytecode re-flash to **Cycle-165**. Fixes lockup-reward destruction under chunked settlement: the lockup record is now deleted only once the reward cursor has fully settled, `lockStake`/`relockStake`/`restakeRewards` require full settlement before mutating an existing lockup record, and `stashRewards` advances through zero-reward windows instead of reverting. `undelegate` is never gated. No storage-layout or ABI change. |
| **Mainnet SfcV2 backfill** | Mainnet only; ran once when `SfcV2` sealed there on 2026-08-29 | At its first `SfcV2` activation, mainnet installed the Cycle-165 bytecode directly and added delegations with non-zero `getStake` that were missing from the SFC `stakes[]` list. Only the list was wrong, not any balance: `getStake` stays authoritative for balances and withdrawals. |

### Release overview

| Version | Type | What changed |
| --- | --- | --- |
| **v2.0.51-elemont** | **Security fix, `trace` and startup checks (non-consensus)** | A security fix in the handling of `trace` queries. Replayed traces are checked against the block, and a result that does not match returns an error. On mainnet, the node refuses a datadir whose upgrade history differs from the live chain, and the 2024 genesis files for fresh installs. It trusts the regenerated 2026-08-30 mainnet genesis. `--tracenode=false` now turns tracing off. Builds with Go `1.26.12`. Released 2027-01-02; binary sha256 `dcd43cf58a7aad875d1b58e1f2682c0ae7c205aaf412892cd4dc66db53eb0cf2`. |
| **v2.0.50-elemont** | **RPC and transaction pool limits (non-consensus)** | The `admin` module is only available over IPC. A node with an HTTP or WebSocket server refuses `personal` calls that manage accounts, and, if such a server offers `debug`, the `debug` calls that manage the process or the database. The pool limits the work for set-code transactions. Released 2026-12-31; binary sha256 `1d28891c27183a9d76abca0322c833a468299c3b05f98c13177f25d5c572e2da`. |
| **v2.0.49-elemont** | **security baseline (non-consensus)** | Raises the audited go-ethereum advisory floor and uses go-vinu `v1.20.26-quota` with the applicable p2p/crypto hardening. Released 2026-08-24; binary sha256 `678040e9f88a98331a8cc32b7bf5b9e0ae4acdf84919390465eeee584b7f56c1`. |
| **v2.0.48-elemont** | **Default datadir fix (non-consensus)** | On Linux, an empty `~/.vinuchain`, an interrupted genesis or an empty database folder no longer hides chain data in a legacy `~/.opera`, and inspection errors stop the node. An explicit `--datadir` behaves as before. Released 2026-08-24; binary sha256 `b3415753e27f3a1586150330c69940d676edb6d0369a6100d6d15bea14f221eb`. |
| **v2.0.47-elemont** | **`SfcV2Patch10` (consensus)** | Cycle-165 SFC bytecode. Cycle-164 deleted a lockup record at the first partial claim after the lockup expired, so later 100-epoch chunks were paid at the unlocked rate. Cycle-165 keeps the record until rewards are fully settled. The binary refuses every published testnet genesis for fresh installs, so use the post-Patch10 snapshot. Also carried the mainnet ELEMONT rule set. Deployed 2026-08-20. |
| **v2.0.46-elemont** | **Go security update (non-consensus)** | Pins Go `1.25.12` for [GO-2026-5856](https://pkg.go.dev/vuln/GO-2026-5856), a privacy leak in `crypto/tls`. Deployed 2026-07-17; binary sha256 `9420e0c1e09439b1fe5b09e7bcf6f99271d9caa302d33cf5bc7c0d49dbb72df6`. |
| **v2.0.45-elemont** | **Datadir checks (non-consensus)** | Trusts the regenerated 2026-07-11 genesis, refuses the 2024-06-21 and 2026-04-19 genesis files for fresh installs, and refuses to start a datadir whose `SfcV2Patch7`, `8` or `9` activation differs from the live chain. Published 2026-07-17. |
| **v2.0.44-elemont** | **`SfcV2Patch9` (consensus)** | Cycle-164 SFC bytecode with two reward-accounting fixes. Deployed 2026-07-08; binary sha256 `d060210f793d7d38019d41a3bfb6cc48a52a5878d544d0b6bf6bd094c7d04a72`. |
| **v2.0.43-elemont** | **`SfcV2Patch8` (consensus)** | Cycle-163 SFC bytecode with self-service `reactivateValidator`. Deployed 2026-07-08. |
| **v2.0.42-elemont** | **First `SfcV2Patch8` build** | Never deployed. v2.0.43 replaced it the same day with corrected Cycle-163 bytecode. Don't run v2.0.42. |
| **v2.0.41-elemont** | **`SfcV2Patch7` (consensus)** | Cycle-162 SFC bytecode with the reward-cursor fix, plus the stuck-cursor migration. Deployed 2026-06-21. |
| **v2.0.40-elemont** | **go-vinu bump — p2p CVE hardening (non-consensus)** | Bumps go-vinu to `v1.20.25-quota`, picking up the cherry-picked CVE-2023-40591 fix that bounds the devp2p ping-handler goroutine spawn (ping-flood DoS hardening on the networking layer) plus a consensus-behavior-preserving FeeRefund nil-vs-zero decode normalization. No fork flag, contract address, receipt format, SFC, snapshot, or consensus-state change — `vc_getRules` is identical before and after. Deployed 2026-06-19. |
| **v2.0.39-elemont** | **PaybackCache restart warm-up (consensus A1 fix)** | Rebuilds the volatile PaybackCache at startup by replaying epochs E−1 and E from raw stored receipts, so a mid-epoch restart seals the same FeeRefund/`block.Root` as never-restarted peers. Fail-closed on unreadable tx-bearing blocks in the replay window (TxIndex required); leading-gap tolerant on pruned/genesis-imported datadirs. Do not restart a validator within two epochs after an upgrade that changes `QuotaCacheAddress` (see `docs/payback-cache-restart-determinism.md` in the VinuChain repo). No consensus-rule, fork-flag, snapshot, SFC, or dependency change — the fix changes startup behavior only. |
| **v2.0.38-elemont** | **EvmWriter SFC warning hygiene** | Raises the non-system `setBalance` large-balance warning threshold to `10,000,000 VC` and exempts the SFC contract, preventing valid restake calls from logging scary false positives. Log-only release; no consensus, SFC bytecode, snapshot, fork flag, or dependency change. |
| **v2.0.37-elemont** | **Release hygiene + precompile vectors** | Bumps the release to `2.0.37-elemont` and consumes go-vinu `v1.20.24-quota`, carrying the broader precompile and MODEXP vector-test coverage used to validate the BLS12-381 / P256 / CLZ / MODEXP / gas-cap hard-fork surface. Deployed 2026-06-03. |
| **v2.0.36-elemont** | **VinuLatestEVM gas-cap enforcement** | Enforces the VinuLatestEVM per-transaction gas cap in txpool, state transition, block execution, and `eth_estimateGas`, with focused tests for each path. This is the consensus-critical release for the latest-EVM gas-cap behavior. |
| **v2.0.35-elemont** | **Release bump** | Release hygiene bump after the latest-EVM implementation landed. Functional behavior is the v2.0.34 latest-EVM surface plus dependency/version updates. |
| **v2.0.34-elemont** | **Vinu latest-EVM fork + `eth_config`** | Adds the `VinuLatestEVM` rule bit, RLP serialization, staged activation after `VinuBLS12381`, P256VERIFY / CLZ / MODEXP latest-EVM behavior via go-vinu, and the public `eth_config` RPC that reports sealed execution configuration and active precompiles. |
| **v2.0.33-elemont** | **Vinu BLS12-381 fork** | Adds the `VinuBLS12381` rule bit, RLP serialization, staged activation after Prague, and BLS12-381 precompile activation at `0x0b`-`0x11`. Mainnet stayed false for this flag until a separate activation release. |
| **v2.0.32-elemont** | **Mainnet hard-fork staging defaults** | Set the mainnet/staging SfcV2, Podgorica, ElemontPubkeyValidation, Shanghai, Cancun, and Prague defaults that the ELEMONT mainnet upgrade activated, and fixed the hardcoded mainnet Quota proxy pointer (`0x1c4269fbbd4a8254f69383eef6af720bcd0acda6`) for fresh mainnet rule construction. Testnet consensus behavior is governed by its already-sealed flags plus later BLS/latest-EVM releases. |
| **v2.0.31-elemont** | **Unprotected-tx guard hardening (non-consensus)** | Extracts the mainnet `AllowUnprotectedTxs` refusal from `NewService` into a tested `checkUnprotectedTxsPolicy` helper with all-network regression coverage so the guard cannot be silently dropped or separated from the flag, adds an `ethapi` call-site test proving the Arachnid carve-out is admitted only on mainnet (NetworkID 207) and refused elsewhere, and corrects the `--rpc.allow-unprotected-txs` usage string. No consensus or persisted-state change; activates no flag. Deployed 2026-05-28. |
| **v2.0.30-elemont** | **Mainnet Arachnid deployer allowlist (ERC-4337 enablement)** | Adds `opera/unprotected_allowlist.go`, allowlisting exactly one pre-EIP-155 transaction on mainnet — the canonical Arachnid deterministic-deployment-proxy tx, pinned by exact hash `0xeddf9e61…033d26` — so the deterministic deployer (`0x4e59b448…4956C`) and, via CREATE2, the canonical ERC-4337 EntryPoint v0.7 (`0x0000000071727De…f37da032`) can land on mainnet. The allowlist is part of the ELEMONT release that activated on mainnet on 2026-08-29; the EntryPoint singleton itself is a separate CREATE2 deployment step. Replay-benign (deploys a stateless, fund-less factory) and independent of `AllowUnprotectedTxs`, which stays refused on mainnet. |
| **v2.0.29-elemont** | **`--rpc.allow-unprotected-txs` flag (testnet AA enabler)** | Exposes a `--rpc.allow-unprotected-txs` CLI flag wiring `gossip.Config.AllowUnprotectedTxs`, letting non-mainnet operators admit pre-EIP-155 (chain-id-less) transactions over RPC — the testnet enabler for the Arachnid deployer and the canonical EntryPoint. The existing `gossip/service.go` guard refuses the flag on mainnet (NetworkID 207). This release is what unlocked ERC-4337 account abstraction on testnet; keeps go-vinu at `v1.20.19-quota`. |
| **v2.0.28-elemont** | **Prague / EIP-7702 abstract-account release** | Adds the Prague upgrade flag on testnet and updates go-vinu to `v1.20.19-quota`. Enables EIP-7702 set-code transaction type `0x04`, authorization lists, delegated EOA execution via `0xef0100 \|\| address`, JSON-RPC and signer round trips, CSER/event admission support, and txpool/light-txpool gates including delegated-sender and authority-reservation safeguards. Explicitly keeps blob transaction type `0x03` unsupported, leaves mainnet Prague disabled, and adds skipped-binary sequencing so Prague stages only after Cancun is active. |
| **v2.0.27-elemont** | **EIP activation hardening** | Released 2026-05-18. Keeps the automatic Cancun staging after Shanghai when a sealing block that carries transactions is processed asynchronously, and stops event gas accounting from overflowing. Use it instead of v2.0.26. |
| **v2.0.26-elemont** | **EIP audit hardening** | Extends fork-aware Shanghai transaction validation into event admission, drops pre-Shanghai pending/queued contract creations that become invalid when Shanghai activates, keeps skipped intrinsic/initcode failures from mutating sender balance or block gas, and stages Cancun automatically after Shanghai seals on continuous nodes. Keeps go-vinu at `v1.20.17-quota`. |
| **v2.0.25-elemont** | **Shanghai/Cancun local execution fix** | Wires Shanghai transaction-level gas checks into VinuChain's local `evmcore` execution and txpool paths, adds regression coverage for local `evmcore`, sequences skipped-binary activation so Cancun cannot seal at the same height as Shanghai, and keeps go-vinu at `v1.20.17-quota`. Superseded by v2.0.26 for event-admission, txpool reset, skipped-transaction accounting, and no-restart Cancun staging hardening. |
| **v2.0.24-elemont** | **Cancun `SELFDESTRUCT` behavior** | Updates go-vinu to `v1.20.17-quota` for EIP-6780-style `SELFDESTRUCT` behavior. Superseded by v2.0.25 because v2.0.24 did not yet wire the Shanghai transaction-level gas rules into VinuChain's local `evmcore` path. |
| **v2.0.23-elemont** | **Cancun opcode support** | Updates go-vinu to `v1.20.16-quota` and adds the `Cancun` upgrade flag for selected non-blob Cancun behavior: EIP-1153 transient storage and EIP-5656 `MCOPY`. Superseded by v2.0.25 for the local `evmcore` Shanghai gas fix and activation sequencing guard. |
| **v2.0.22-elemont** | **Shanghai execution compatibility** | Adds the `Shanghai` upgrade flag on testnet and updates go-vinu to `v1.20.15-quota`. Enables EIP-3651 warm coinbase access, EIP-3855 `PUSH0`, and EIP-3860 initcode metering plus the 49,152-byte initcode limit. Superseded by v2.0.25 because VinuChain's local `evmcore` transaction path also needed the Shanghai transaction-level gas checks. Shanghai activated on mainnet on 2026-08-29 with the ELEMONT upgrade. |
| **v2.0.21-elemont** | **SfcV2 automatic delegation backfill** | Keeps the Cycle-162 SFC bytecode and adds activation-time node storage repair for the three known testnet delegation rows missing from `stakes[]`. Also pre-wires mainnet `SfcV2` activation to backfill the 82 live mainnet rows audited on 2026-05-17. The repair runs only if each pair still has non-zero `getStake`, validates whether the row is already present, and handles stale `stakePosition` values that point at a different stake. |
| **v2.0.20-elemont** | **Testnet SfcV2Patch6 bytecode release** | Adds the `SfcV2Patch6` testnet epoch edge and Cycle-162 SFC bytecode. New SFC version `3.0.5` adds `registerStake(uint256)` for delegator self-registration, owner-only `backfillStakes(address[],uint256[])` for bounded batch remediation, and an orphan-tolerant full undelegate-to-zero path for legacy pairs where `getStake > 0` but `stakePosition == 0`. Superseded by v2.0.21 before testnet Patch6 sealed so the known live missing rows are backfilled automatically. |
| **v2.0.19-elemont** | **Testnet PaybackV2Patch corrected contract rebind** | Deployed corrected `QuotaContractV2` `0x89D1cBD9DEAaB4dFf6f800a336FBDd9A5c6829e4` on 2026-05-16 (tx `0xd99e4111a87dee6b9a16802f9696f5e6663d953ff7de54e43572ab75f8241ce4`, owner = recoverable EOA `0xf9c82B1117e8BeA97843042521B8FBC93044f347`). Adds `Upgrades.PaybackV2Patch = true` on testnet so the next epoch seal rebinds `Economy.QuotaCacheAddress` from the superseded V2 address to the corrected staker-owned withdrawal contract. |
| **v2.0.18-elemont** | **Testnet PaybackV2 activation (binary-level Quota proxy replacement)** | Deployed 2026-05-14. Flips `Upgrades.PaybackV2 = true` on `VinuChainTestNetRules`. At the first epoch seal after binary boot, the seal-time activation branch in `gossip/block_processor.go::sealEpochIfNeeded` swaps `Economy.QuotaCacheAddress` from the V1 proxy `0x824B93dE7221cf8a35FBd29d5202f6eFa3A29C5D` to `QuotaContractV2` at `0xdEA4687FDBA2528d1b30222e199c90b63AF8c850` (deploy tx `0x3ed6fc5e1f0b6c14aaf74f9cfbc611ee5eae7973f4aa10f608d4605020bb505a`, owner = recoverable EOA `0xf9c82B1117e8BeA97843042521B8FBC93044f347`). Post-release testing on 2026-05-16 found that this deployed V2 address assigns third-party `stakeFor(receiver)` withdrawal ownership to the receiver; v2.0.19 supersedes it. |
| v2.0.17-elemont | Payback/Quota receiver staking | Deployed 2026-05-09. The node PaybackCache recognizes `stakeFor(address)` as Payback quota credit for the receiver, preserving same-epoch duration accounting for the refunding address. The V1 receiver-implementation rollout was **superseded** by v2.0.18-elemont's PaybackV2 binary-level Quota proxy replacement and v2.0.19-elemont's corrected V2 rebind. |
| v2.0.16-elemont | Payback receiver-funded stakes | Released 2026-05-09. Adds the `stakeFor` support described in the v2.0.17 row, which superseded it later the same day. |
| v2.0.15-elemont | Hotfix | Released 2026-05-06. Default bootnodes load again for nodes on the named VinuChain networks, a fee refund is refused when its quota use can't be recorded, and a network's first `SfcV2` activation installs the latest SFC bytecode. |
| **v2.0.14-elemont** | Testnet consensus flags (Patch5 + ElemontPubkeyValidation) | Cycle-161 SFC bytecode. Adds canonical-pubkey validation (`length == 66 && pubkey[0] == 0xc0`) at `createValidator`, `_rawCreateValidator`, and `NodeDriverAuth.updateValidatorPubkey`. Off-chain sealer guard ejects validators with malformed stored pubkeys at the next epoch seal. Also: real `gasUsedRatio` in `eth_feeHistory`. |
| v2.0.13-elemont | Same-day scaffolding (no live activation) | Defines flags + ships the deadbeef-placeholder Cycle-161 bytecode; flipped to v2.0.14 same day with the real bytecode and activation. Don't deploy v2.0.13 standalone. |
| v2.0.12-elemont | Diagnostic + tooling | Multi-`SfcV2Patch*` divergence warn at single seal; chaindata snapshot producer (`scripts/create-chaindata-snapshot.sh` with `SNAPSHOT_INFO.txt`). Non-consensus. |
| v2.0.11-elemont | Testnet consensus flag (Patch4) | Cycle-160 SFC bytecode. Fixes `_lockStake` / `relockStake`: invariant becomes `endTime >= ld.endTime`. |
| v2.0.10-elemont | Testnet consensus flag (Patch3) | Cycle-159 SFC bytecode. Fixes inline reentrancy guard (`_reentrancyGuardCounter < 2`); unblocks `delegate`, `undelegate`, `withdraw`, `claimRewards`, `restakeRewards`, `stashRewards`, `createValidator`. |
| v2.0.9-elemont | Trusted-preset entry | Recognizes `vitainu-genesis-testnet-20260419.g` — fresh installs no longer need `--genesis.allowExperimental`. |
| v2.0.8-elemont | Hotfix | Removes `validatePeerProgress` drift caps so long-offline validators can rejoin. |
| v2.0.7-elemont | Hotfix | Raises per-peer event-processing quota to 3,250 (matches `EventsBufferLimit.Num`); kills the warning storm during sync. |
| v2.0.6-elemont | RPC addition | New `vc_getPaybackBalance` JSON-RPC method (rate-limited). |
| v2.0.5-elemont | Testnet consensus flag (Patch2) | Cycle-158 SFC bytecode re-flash at `0xFC00FACE...`. |
| v2.0.4-elemont | Internal | lachesis-base bumped to `v0.1.6-elemont`: vecengine cap, dagprocessor drain, kvdb flushable race fix, gossip deadlock fix. |
| v2.0.3-elemont | RPC defensive caps | go-vinu fork `v1.20.14-quota`: batch-size cap (100), in-flight HTTP cap (off by default), state-override caps. |
| v2.0.2-elemont | Consensus rules | `feeRefund` receipt field, 30% base fee burn, cheater fee zeroing, payback fee refunds. |

{% hint style="info" %}
**Activation timing.** Consensus flags and seal-bound rebinding (`SfcV2`, `Podgorica`, `Elemont`, `Shanghai`, `Cancun`, `Prague`, `VinuBLS12381`, `VinuLatestEVM`, `SfcV2Patch`, `SfcV2Patch2` through `SfcV2Patch10`, `ElemontPubkeyValidation`, `PaybackV2`, `PaybackV2Patch`, and v2.0.2 rules) activate at the **next epoch seal** after the binary is first installed or the pending `DirtyRules` edge is staged (up to `MaxEpochDuration = 4h`). On skipped-binary boots, v2.x deliberately stages Shanghai before Cancun, Cancun before Prague, Prague before VinuBLS12381, and VinuBLS12381 before VinuLatestEVM; each follow-up flag is staged by the same continuous node after its predecessor seals, without a restart. RPC caps, RPC additions, peer-quota resize, drift-cap removal, `eth_feeHistory.gasUsedRatio` fix, lachesis-base internals, and non-consensus release hygiene are **immediate on restart**, no epoch-seal wait.
{% endhint %}

### `feeRefund` receipt field

Transaction receipts include an optional `feeRefund` field (hex-encoded wei) for transactions where the sender received a gas refund. The field is **omitted** when there is no refund — receipts for ineligible senders look identical to pre-upgrade receipts.

```json
{
  "transactionHash": "0x...",
  "gasUsed": "0x5208",
  "feeRefund": "0x2386f26fc10000"
}
```

The same field also appears on the transaction object returned by `eth_getTransactionByHash`, `eth_getTransactionByBlockHashAndIndex`, and `eth_getTransactionByBlockNumberAndIndex`.

**Consumer impact.** Most JSON parsers ignore unknown fields → non-breaking. Strict-schema validators must allow optional `feeRefund` (hex string). Off-chain receipt-hash computers must include it when present.

### SFC V2 contract upgrade

When `SfcV2` activates, the on-chain SFC contract at `0xfc00face00000000000000000000000000000000` is rewritten with the network's current V2 bytecode. Existing function selectors remain stable — dApps and on-chain contracts calling pre-existing SFC methods continue to work without modification. Cycle-162 added the orphan-delegation recovery helpers; current Cycle-165 retains them. All existing delegations, stakes, and validator registrations remain valid.

Later testnet patches re-flash the same address with newer bytecode. Their versions, seal blocks and bytecode are in the sealed patch table under [Rollback](#rollback).

Cycle-162 extends the ABI with `RegisteredStake`, `registerStake(uint256)`, and `backfillStakes(address[],uint256[])`; earlier Cycle-158/159/160/161 selectors remain stable. Binary startup guards (`sfc.EnforcePatch4StartupCheck` through `sfc.EnforcePatch10StartupCheck`) refuse to start a build with invalid embedded SFC patch bytecode.

**Verifying the source.** Solc settings: `0.5.17+commit.d19bba13`, `--optimize --optimize-runs=10000 --evm-version=istanbul`. Source: [`vinuchain-lists/contracts/vinuchain/SFC.sol`](https://github.com/VinuChain/vinuchain-lists/blob/main/contracts/vinuchain/SFC.sol).

### EIP-7702 set-code transactions

When `Prague` is active, VinuChain accepts EIP-7702 set-code transactions (`type: 0x04`). These transactions carry an `authorizationList`; each authorization can install or clear a delegation designator on an EOA. The installed code shape is `0xef0100` followed by the 20-byte target address. Contract calls to the delegated EOA execute one level of target code while preserving the delegated EOA as the account being called.

Important boundaries:

- Blob transactions (`type: 0x03`) remain unsupported and are rejected.
- Set-code transactions must have a non-empty `authorizationList` and a concrete `to` address; they cannot be contract creations.
- Authorization `chainId`, `r`, and `s` fields must fit uint256 bounds. Invalid authorization signatures are skipped according to EIP-7702, but malformed over-width tuple values are rejected before execution.
- EIP-3607 sender validation is relaxed only after Prague and only for accounts whose code is a valid EIP-7702 delegation designator.
- JSON-RPC transaction objects include `authorizationList` for set-code transactions. Existing non-set-code transaction responses are unchanged.
- No contracts, ABIs, token lists, SFC bytecode, or deployed-address registries change for this upgrade.

### BLS12-381 and latest-EVM surfaces

`VinuBLS12381` and `VinuLatestEVM` are intentionally separate VinuChain fork flags. BLS activates first; latest-EVM activates only after BLS is already sealed. This avoids bundling every new precompile, opcode, and gas-rule change into one epoch seal.

After `VinuBLS12381` is active:

- `eth_config.current.precompiles` includes `BLS12_G1ADD`, `BLS12_G1MSM`, `BLS12_G2ADD`, `BLS12_G2MSM`, `BLS12_PAIRING_CHECK`, `BLS12_MAP_FP_TO_G1`, and `BLS12_MAP_FP2_TO_G2`.
- The active precompile addresses are `0x0b` through `0x11`.

After `VinuLatestEVM` is active:

- `eth_config.current.precompiles` includes `P256VERIFY` at `0x0000000000000000000000000000000000000100`.
- CLZ and MODEXP bounds/repricing are active through the go-vinu EVM.
- Transactions above the per-transaction gas cap are rejected consistently in txpool, state transition, and block execution; `eth_estimateGas` caps estimates at the same limit.

Before either flag seals, `eth_config` continues to show the last sealed configuration. Use `vc_getRules("latest")` after each epoch seal to verify the rule bit, then re-run precompile/opcode smoke checks.

### 30% base fee burn

When `SfcV2` is active, 30% of each transaction's **base fee** is burned. The remaining 70% of the base fee plus **all priority tips** continue to flow to the validator. The SFC then pays out 70% of those earnings as rewards (`contractCommission()` is 30%).

```text
baseFeeUsed = baseFee × gasUsed
burnAmount = baseFeeUsed × 30%   (capped at the validator's fee share)
validatorEarnings = transactionFee - feeRefund - burnAmount
```

- Priority tips are never burned.
- Refunds are calculated first, then the burn is applied to what remains.
- Burned funds accumulate at the zero address `0x0000…0000`. There is no separate burn counter — indexers tracking circulating supply should subtract the zero-address balance.

### Cheater fee zeroing

When Elemont is active, validators flagged as cheaters in an epoch lose **all** their accumulated transaction fees for that epoch at `SealEpoch` time — including fees from blocks they produced before being flagged.

### Payback fee refunds

Stakers meeting the minimum V2 Quota stake threshold automatically receive gas refunds. **No new VC is created** — refunds redistribute fees from validator earnings to eligible stakers. On the corrected 2026-05-16 testnet deployment, the initial `QuotaContractV2.minStake()` value is `1000 VC`; the Quota owner can update this parameter later if protocol economics change.

1. User submits a transaction; full `gasUsed × gasPrice` is debited as before.
2. In the same transaction, the node checks the sender's available Payback quota and credits `min(fee, quota)` back to the sender as `feeRefund`.
3. Validator earnings decrease by the refund.

With PaybackV2, a funding wallet may call `QuotaContractV2.stakeFor(receiver)` instead of `stake()`. The receiver receives Payback quota credit, so refunds still follow the transaction sender: the receiver gets refunds for transactions the receiver signs, while the funding wallet does not gain refund eligibility from that delegated stake. The funding wallet keeps ownership of the VC it funded and must use `unstakeFor(receiver, amount)` to begin withdrawing that stake back to itself. The receiver's total V2 Quota stake must be at least `minStake()` before those signed transactions can receive refunds.

The minimum stake is only an eligibility floor, not a spam throttle that grows automatically. Each refund is capped by the sender's available Payback quota, and every refunded transaction consumes quota for that epoch. If an eligible wallet sends enough transactions to exhaust its quota, later transactions receive smaller refunds or `feeRefund: 0x0`; they still pay normal gas. When network congestion pushes the base fee above the chain-configured floor, Payback refunds are suppressed so fee escalation can still deter spam.

The `feeRefund` receipt field reports the refund amount. dApps showing "gas spent" should subtract `feeRefund` from `gasUsed × effectiveGasPrice`.

#### `vc_getPaybackBalance`

| Field      | Value                                                                                                  |
| ---------- | ------------------------------------------------------------------------------------------------------ |
| Namespace  | `vc` (not `eth`)                                                                                       |
| Method     | `vc_getPaybackBalance`                                                                                 |
| Params     | `[address]` (20-byte hex). Optional second param: block tag (default `"latest"`).                      |
| Returns    | Hex-encoded wei. Returns `0x0` for the zero address, when Podgorica is inactive, or sub-minimum stake. |
| Rate limit | 8 in-flight, 2 s acquire timeout. Rejection error `-32005` `payback query rate-limited`.               |

```bash
curl -s -X POST http://localhost:18545/ \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"vc_getPaybackBalance","params":["0xABCDEF0123456789ABCDEF0123456789ABCDEF01"],"id":1}'
```

The `vc` namespace is intentionally separate from `eth` — the accessor is RPC-safe (never reads/writes `PaybackCache.blkCtx`, never mutates `StakesMap`), so concurrent RPC traffic cannot corrupt block-processing state.

### JSON-RPC defensive caps

| Cap                               | RPC method(s)                                    | Limit                                                           | Error on exceed                       |
| --------------------------------- | ------------------------------------------------ | --------------------------------------------------------------- | ------------------------------------- |
| Batch size                        | Any batched call                                 | 100 messages per batch                                          | `invalid request: batch too large`    |
| In-flight concurrency             | All HTTP RPC (not WS or IPC)                     | Off by default. `[Opera] MaxConcurrentRPC` in the config file   | HTTP 503                              |
| `StateOverride.code` size         | `eth_call`, `eth_estimateGas`, `debug_traceCall` | 24,576 bytes per account                                        | `code size exceeds MaxCodeSize`       |
| `StateOverride.stateDiff` entries | same as above                                    | 1,000 entries per account                                       | `stateDiff size exceeds 1000 entries` |
| `feeRefund` P2P ingress           | Internal (peer RLP decoding)                     | 32 bytes / 256 bits                                             | Peer drops the receipt                |
| Graceful shutdown                 | Any RPC method during shutdown                   | Handler returns proper JSON-RPC error                           | `handler is stopping`                 |

Indexers batching block-range queries should paginate at ≤100 messages. Spread heavy analytics workloads across endpoints.

### Pruning

To free disk space, stop the node and run `opera snapshot prune-state`. For a validator, read [How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node) first. See [Troubleshooting → Manual pruning](../nodes-and-validators/troubleshooting.md#id-2.1-manual-pruning).

Do not run `opera snapshot prune-gossip` or `opera snapshot prune-receipts` on any current version, v2.0.51 included. They delete data that the node still needs.

### Other reliability fixes

- **Peer-progress drift caps removed (v2.0.8).** `validatePeerProgress` no longer rejects peers more than 1,000 epochs / 5,000 blocks ahead. The deeper acceptance gate (`lightCheck`, `epochcheck.ErrNotRelevant`) already prevents abuse.
- **Per-peer event quota raised (v2.0.7).** `peerEventQuota` and `peerStreamQuota` raised from 200/100 to 3,250 (matches `EventsBufferLimit.Num`). DoS guarantee preserved by `Config.Validate()` — a single peer is bounded to ≤50% of capacity.
- **Tracing.** From v2.0.51, `trace_filter` returns an error if the answer would have more than 10,000 entries. Use a smaller block range, or page with `count` (at most 10,000) and `after`. `after` also works without `count`. Earlier versions cut off calls without `count` at 10,000 entries without notice. Span-leak fix on tracing on/off. `traceBlock` bounds-checks malformed receipts.
- **`eth_feeHistory`** copies the tips slice per entry (was sharing backing array — mutations cross-contaminated).
- **Gas accounting.** Block-vote gas calc uses overflow-safe addition. Gas oracle guards against `MaxAllocPeriod=0`. `MinGasPrice=0` is rejected.
- **EVM.** `eth_call` enforces `MaxCodeSize` even when code comes from `stateOverride`.
