# Recovering a Node That Missed the ELEMONT Upgrade

This guide is for mainnet nodes that did **not** upgrade during the 2026-08-29
activation window and can no longer follow the chain.

Mainnet activated `SfcV2`, `Elemont`, `ElemontPubkeyValidation`, `Shanghai` and
`PaybackV2` at the first epoch seal on **29 August 2026**, then `Cancun`, `Prague`,
`VinuBLS12381` and `VinuLatestEVM` across four further seals. The final seal is
recorded by the node itself: `eth_config` reports the current fork activating at
block `14,707,397` on **2026-08-30 05:38:56 UTC**. A node that was not running
`v2.0.49-elemont` when its epoch sealed computed a different result and is now on a
chain the network rejects.

## Do you need this guide?

You need it if **any** of these are true:

- your node has left the network's chain. Repeated `wrong event epoch hash` lines are a sign, not
  proof. For a validator, [ask us first](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node);
- `eth_currentEpoch` on your node is behind the public RPC and not catching up;
- `eth_getCode` for the SFC on your node is **not** 48,757 bytes;
- your node ran an older binary through the 2026-08-29 window;
- `v2.0.51-elemont` or newer [refuses your datadir](chain-upgrade-guide.md#startup-refuses-the-datadir),
  and your previous version also stops or no longer follows the network.

Check quickly:

```bash
# your node
<OPERA> attach --exec 'vc.currentEpoch()' <YOUR_IPC>
# the network
curl -s -X POST https://rpc.vinuchain.org -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","method":"eth_currentEpoch","params":[],"id":1}'
```

If the two match, your node is advancing, and check 4 in
[Step 8](#step-8-confirm-you-are-on-the-canonical-chain) gives the same values on both sides,
you do **not** need this guide — just upgrade the binary normally per the
[Mainnet Upgrade Guide](chain-upgrade-guide.md).

---

## Read this before you touch anything

**If your validator emitted events on the diverged chain, restoring a snapshot and
validating again in the same epoch can produce a doublesign — and a doublesign
permanently deactivates your validator.**

A doublesign is two differently-signed events from your key at the same epoch and
sequence number. After restoring, your node's event history is replaced by the
network's; if it then emits at sequence numbers it already used on the fork, both
versions exist and are provable.

This guide avoids that by having you **re-sync with validation switched off first**,
and only re-enable validation once your node is demonstrably on the canonical chain in
a **later** epoch than the last one your validator signed in.

Do not skip that. Losing a few hours of rewards is recoverable. A deactivated
validator is not.

---

## What you keep and what you replace

The published snapshot is deliberately **identity-free**. It contains chain data only.

| Keep — these are yours, never in the snapshot | Replace from the snapshot |
|---|---|
| `keystore/` (your validator's consensus key) | `chaindata/` |
| `go-opera/nodekey` (your node's network identity) | the rest of the datadir |
| `go-opera/emitter/` (the last event that your validator signed) | |
| `validator.env` / your `--validator.*` flags | |
| your password file | |

**Step 2 backs these up, after the node has stopped.** Copy `go-opera/emitter/` only then,
because an earlier copy is out of date. If you lose `keystore/`, your validator cannot be
recovered by anyone.

---

## Step 1 — Stop the node cleanly

Systemd force-kills the node when `TimeoutStopSec` runs out (90 seconds by default). Make
sure your unit allows 15 minutes first. Step 1 of "Upgrade day" in the
[mainnet upgrade guide](chain-upgrade-guide.md) shows how to check and raise it.

Before you stop the node, find its PID, and write down the full path of the binary that it
runs. Step 3 replaces that file:

```bash
pgrep -af opera                          # find the line of this node, the first number is its PID
PID=<PID of this node>
sudo readlink -f "/proc/$PID/exe"
```

If the path ends in ` (deleted)`, the file was replaced while the node ran: leave that
ending out. If the node is already stopped, take the path from your launch command. For
`./opera`, add the directory that the command runs in.

For a validator, read [How to stop a node](../nodes-and-validators/troubleshooting.md#how-to-stop-a-node) first.

If a service, script or container can start opera on its own, also after a reboot, turn that
off now and keep it off until step 9. Otherwise it can start your validator too early, and it
can sign twice. With systemd, `sudo systemctl disable <your-service>` does this without
stopping the node.

Then stop this node only. Do not use `pkill` or `killall`: they stop every opera process on
the host.

```bash
sudo systemctl stop <your-service>       # or, without systemd: kill -INT "$PID"
```

**Never `SIGKILL` (`kill -9`) opera.** A hard kill corrupts LevelDB and turns this into
a multi-day resync. Wait for the process to exit on its own; give it up to 15 minutes.

```bash
ps -p "$PID" -o pid=,args= || echo "stopped"
```

Then check with `pgrep -af opera` that no process uses this datadir.

**On a validator, now write down the last epoch it signed in.** Do this only after the
process has exited, because it can sign until then:

```bash
grep "New event emitted" <your opera log> | grep "by=<your validator ID> " | tail -1
```

The epoch is the first number of the event ID: `7888` in `id=7888:29:...`. If you find no
such line, or are not sure that the log is complete, write down the network's current epoch
instead:

```bash
curl -s https://rpc.vinuchain.org -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","method":"eth_currentEpoch","params":[],"id":1}'   # hex: printf '%d\n' 0x...
```

You need this epoch in step 9.

## Step 2 — Back up your identity

```bash
DD=<your datadir>
B=~/vinu-identity-backup-$(date -u +%Y%m%dT%H%M%SZ)     # a new directory each time
install -d -m 700 "$B"
cp -a "$DD/keystore"          "$B/"
cp -a "$DD/go-opera/nodekey"  "$B/"
cp -a "$DD/go-opera/emitter"  "$B/"
cp -a <your validator.env / password file> "$B/"
ls -la "$B"; echo "$B"
```

Write down the path that the last line prints. Step 6 needs it. Never use a backup from an
earlier recovery: its `emitter` files are out of date.

If any `cp` prints an error, fix it before you continue. Only a node that never validated can
lack a keystore or password file. Such a node also has no `go-opera/emitter`. If this directory of a
validator is lost or cannot be copied completely, run `rm -rf "$B/emitter"` and continue, but
follow the later-epoch rule of step 9 exactly.

Copy that directory somewhere off the machine as well.

## Step 3 — Install `v2.0.51-elemont`

Replace the file from step 1, even if you downloaded the new binary before. Use its
absolute path: with `./opera`, you could install a second copy somewhere else, and your
launch command would still start the old one.

```bash
OPERA=<absolute path of the opera binary that your node runs>
curl -fsSLO https://github.com/VinuChain/VinuChain/releases/download/v2.0.51-elemont/opera-v2.0.51-elemont-linux-amd64 \
  && echo "dcd43cf58a7aad875d1b58e1f2682c0ae7c205aaf412892cd4dc66db53eb0cf2  opera-v2.0.51-elemont-linux-amd64" \
  | sha256sum -c - \
  && sudo install -m 755 opera-v2.0.51-elemont-linux-amd64 "$OPERA"   # must print: OK
"$OPERA" version     # must print 2.0.51-elemont
```

Requires x86-64 Linux with glibc `2.34` or newer.

## Step 4 — Download and verify the snapshot

**Do not extract an unverified archive.**

```bash
BASE=https://vinu-blockchain-mainnet-genesis.s3.amazonaws.com/chaindata-snapshots/elemont-20260829/seal-5
F=mainnet-chaindata-elemont-seal5-20260830T103737Z.tar.zst

curl -fL -O "$BASE/$F" \
  && echo "969fb6acc86f1cfbc29ceed77224c25046f410c6e78726d5078c04a07afd7b31  $F" | sha256sum -c -   # must print: OK
```

| | |
|---|---|
| Size | `75,284,772,274` bytes (70.1 GiB compressed) |
| sha256 | `969fb6acc86f1cfbc29ceed77224c25046f410c6e78726d5078c04a07afd7b31` |
| Taken at | epoch `7894`, block `14,709,230` — after all five seals |
| Client | `v2.0.49-elemont` |

You need roughly **180 GB free**: ~70 GB for the archive plus ~110 GB extracted.

## Step 5 — Replace the chain data

Move the old datadir aside rather than deleting it, until you are sure recovery worked.
If the datadir is itself a mounted disk or volume, it can't be renamed:
[ask us first](mailto:hello@vinuchain.org).
Extract only into a new folder. If you already put chain data into an existing one, first
check it for [`chaindata/unfinished`](../nodes-and-validators/read-only-node.md#check-for-an-existing-datadir).

```bash
DD="<your datadir>"                     # full path, e.g. /home/ubuntu/.opera
DD="${DD%/}"
NOW=$(date -u +%Y%m%dT%H%M%SZ)
NEW="$DD.new.$NOW"
mkdir "$NEW" \
  && tar -I zstd -xf "$F" -C "$NEW" \
  && [ -d "$NEW/datadir/chaindata" ] \
  && [ ! -e "$NEW/datadir/chaindata/unfinished" ] \
  && mv "$DD" "$DD.diverged.$NOW" \
  && mv -T "$NEW/datadir" "$DD" \
  && { rmdir "$NEW" || echo "other files from the archive are left in $NEW"; } \
  && du -sh "$DD" \
  && echo 'BLOCK PASSED' || echo 'STOPPED: a check failed, do not continue'
```

The archive holds a `datadir/` directory. The block extracts it into a new folder next to
your datadir, and swaps the two only if the extraction worked. Expect about 110 GB and
`BLOCK PASSED`. If it prints `STOPPED`, don't start the node. Your old datadir is either
still in place or at the `.diverged` path. Find it first. If it is still in place, delete the
unfinished `.new` folder, which can take up to 110 GB, and run the block again. If it is at
the `.diverged` path, [ask](#getting-help) before you go on.

## Step 6 — Put your identity back

```bash
(
set -e
DD="<your datadir>"
B="<the backup directory from step 2>"  # the full path that step 2 printed
test -d "$DD/chaindata"
mkdir -p "$DD/go-opera"
if [ -d "$B/keystore" ]; then cp -a "$B/keystore" "$DD/"; else echo "not found: keystore"; fi
cp -a "$B/nodekey" "$DD/go-opera/"
rm -rf "$DD/go-opera/emitter"           # never keep one that came with the snapshot
if [ -d "$B/emitter" ]; then cp -a "$B/emitter" "$DD/go-opera/"; else echo "not found: emitter"; fi
chown -R "$(id -un):$(id -gn)" "$DD"
chmod 600 "$DD/go-opera/nodekey"
)
[ $? -eq 0 ] && echo 'COPY FINISHED' || echo 'STOPPED: a check failed, do not continue'
```

Don't start the node unless this prints `COPY FINISHED`. Only a node that never validated may
print `not found: keystore`. If a validator prints `not found: emitter`, follow the
later-epoch rule of step 9 exactly.

## Step 7 — Start **without** validator flags

This is the step that protects you. Start as a plain syncing node — **no
`--validator.id`, no `--validator.pubkey`, no `--validator.password`.** A node with no
identity cannot doublesign.

Before the start, [check for `chaindata/unfinished`](../nodes-and-validators/read-only-node.md#check-for-an-existing-datadir) in the restored datadir.

If you start opera with `--config`, that file can also turn validation on. Use a copy of it
without the sections `[Emitter.Validator]` and `[Emitter.Validator.PubKey]`. Before the
start, check the flags that you are going to use:

```bash
<OPERA> --datadir "<your datadir>" <your other flags> dumpconfig | grep -A 5 '^\[Emitter.Validator\]'
```

It must print `ID = 0` and `Raw = []`. If not, don't start the node.

Then start the node:

```bash
OPERA=<absolute path of the opera binary that your node runs>
"$OPERA" \
  --datadir "<your datadir>" \
  --port 3000 \
  --nat "extip:<YOUR_PUBLIC_IP>" \
  --bootnodes "enode://678f242c2d60ed433c23bba0f9ea00982ea9bc5eb1d7f91337c23ccec5f41c9634705fa79994ba8f62ee893574451631a10f694cfa684f75524de79a7e50f890@54.244.138.80:3000,enode://e0d777bf4ef6318a748ffbd2c58d3b664f5132a02d711567a6df378504c49edbc3145b8f0105ea100988bd1bb57ac574a783d255b2b57abd65a5f0ae13954e77@35.161.54.139:3000,enode://0281626c7d7fc8696300688cbb19f3781aabd981d74cd16f3f5cd7885a32da4d1d9d64afbb2416b93654935a3088afbe1a4a05d823ff2146e5d1d0c2cbdeca46@188.165.195.122:3000" \
  --verbosity=3
```

Keep every other flag exactly as it was — same datadir, same ports.

## Step 8 — Confirm you are on the canonical chain

All five must hold before you go further.

```bash
# 1. no divergence errors since the start in step 7 (ignore older lines in the same log)
grep "wrong event epoch hash" <your log> | tail -3   # expect: no line from after that start

# 2. your epoch matches the network
<OPERA> attach --exec 'vc.currentEpoch()' <YOUR_IPC>
curl -s -X POST https://rpc.vinuchain.org -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","method":"eth_currentEpoch","params":[],"id":1}'

# 3. the SFC matches
<OPERA> attach --exec 'vc.getCode("0xFC00FACE00000000000000000000000000000000").length' <YOUR_IPC>
#    hex string length 97516  ==  48,757 bytes

# 4. same block hash and same stateRoot as the public RPC at a fixed height
#    pick a <HEIGHT> above 14709230, the snapshot's block, and a few blocks below your local height
<OPERA> attach --exec 'var b = vc.getBlock(<HEIGHT>); b.hash + " " + b.stateRoot' <YOUR_IPC>
<OPERA> attach --exec 'var b = vc.getBlock(<HEIGHT>); b.hash + " " + b.stateRoot' https://rpc.vinuchain.org

# 5. the height keeps advancing: run this again after a minute, and expect a higher number
<OPERA> attach --exec 'vc.blockNumber' <YOUR_IPC>
```

In check 4, both values have to match, because the hash alone doesn't show that the state is
right. An error such as `Cannot read property 'hash' of undefined` means that the node doesn't
have that block yet. Choose a lower height then, or wait.

If `wrong event epoch hash` still appears, a value in check 4 differs, or the height in check 5
doesn't rise, **don't go on, and [ask](#getting-help) first** — do not re-enable
validation. The line can also come from another node's bad event, so send it to us.

## Step 9 — Re-enable validation

Only once step 8 passes **and** the network's current epoch is **later than the epoch you
wrote down in step 1**. The same epoch is not enough.

Stop the node cleanly, add your `--validator.*` flags or your usual `--config` file back, and start it again.
If you turned off a service in step 1, turn it on again and start the node through it, not by
hand. If the service runs as another user, first give the datadir back to that user:

```bash
sudo chown -R <user>:<group> "<your datadir>"
```

Expect roughly five minutes of:

```text
Emitting is paused    reason="waiting additional time"
```

That is deliberate doublesign protection. **Do not restart again inside that window.**
It clears on its own, then your validator resumes emitting.

Confirm you are live:

```bash
grep "New event emitted" /path/to/your/validator.log | tail -3      # check your validator ID
```

Opera writes that line before it sends the event out. Look up your newest event on the public
RPC as in step 6 of [Multi-opera safety](../nodes-and-validators/troubleshooting.md#id-3.0-multi-opera-safety).
Replace `node.log` in the commands with the path to your validator log.

Your validator ID, stake and delegations are unchanged throughout — you are resuming an
existing validator, not creating a new one.

---

## If it goes wrong

| Symptom | What it means | Do |
|---|---|---|
| `wrong event epoch hash` persists after restore | datadir did not actually get replaced, or the wrong path was extracted | Re-check step 5; confirm `du -sh` shows ~110 GB and the SFC is 48,757 bytes |
| `Bootstrap URL invalid … no such host` | a stale bootnode hostname in your launch command | Use the three enodes in step 7 |
| Node starts but finds no peers | discovery has not populated | Add a `static-nodes.json` in `<datadir>/go-opera/` listing the same three enodes |
| `sha256sum -c` fails | truncated or corrupted download | Delete and re-download; do not extract it |

Keep `${DD}.diverged.*` until your validator has been emitting normally for at least a
full epoch. Then remove it to reclaim disk.

## Getting help

Ask in [Discord](https://discord.gg/vinu) or email [hello@vinuchain.org](mailto:hello@vinuchain.org), and bring these:

- `opera version` output
- your node's `vc.currentEpoch` vs the public RPC's
- the count of `wrong event epoch hash` in your log
- the last `New event emitted` line before you started recovery
