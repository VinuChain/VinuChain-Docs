# Troubleshooting

{% hint style="warning" %}
**Testnet operators running or installing v2.x-elemont**: see the [Chain Upgrade Guide](../vinuchain-testnet/chain-upgrade-guide.md) first. Two failure modes need dedicated recovery steps that the legacy procedures on this page do not cover:

- **Validator offline >1,000 epochs cannot rejoin** → upgrade to v2.0.51-elemont. The `validatePeerProgress` drift cap that caused this was removed in v2.0.8 (see [§8.2](#id-8-2)). If the peer count then stays at 1, see [Chain Upgrade Guide → stuck peercount](../vinuchain-testnet/chain-upgrade-guide.md#stuck-at-net.peercount-1-with-one-stale-peer).
- **`WARN Incoming event rejected ... err="wrong event epoch hash"`** → don't stop a validator because of this line alone: a healthy node can log it too. [How to stop a node](#how-to-stop-a-node) says what to do first. If your node has left the network's chain, a resync from any published testnet genesis **does not work** on current binary rules because every one predates the sealed `SfcV2Patch10` activation. Restore the [current snapshot](../vinuchain-testnet/chain-upgrade-guide.md#recovery-snapshot) — see [Chain Upgrade Guide → wrong event epoch hash](../vinuchain-testnet/chain-upgrade-guide.md#warn-incoming-event-rejected-err-wrong-event-epoch-hash) for the recovery procedure.

The current public snapshot, with its address and checksum, is in the [Chain Upgrade Guide](../vinuchain-testnet/chain-upgrade-guide.md#recovery-snapshot). It leaves out `nodekey`, `keystore/` and `static-nodes.json`, so extract it into a new folder and copy those files back from the old datadir ([step 5 of the recovery procedure](../vinuchain-testnet/chain-upgrade-guide.md#warn-incoming-event-rejected-err-wrong-event-epoch-hash)). A validator must also keep its own `go-opera/emitter/` and follow that whole procedure, which protects it from signing twice.
{% endhint %}

## 1. Supported go-opera version <a href="#id-1.-current-version-of-go-opera" id="id-1.-current-version-of-go-opera"></a>

The current node release is **v2.0.51-elemont** on both mainnet and testnet. Build it from the `v2.0.51-elemont` tag with Go 1.26.12+ (see [Read-Only Node](read-only-node.md)).

**Mainnet** completed the ELEMONT upgrade on **2026-08-29/30** and uses the same release as testnet, `v2.0.51-elemont`. Historical detail is in the [Mainnet Upgrade Guide (ELEMONT)](../vinuchain-mainnet/chain-upgrade-guide.md).

### **1.0 Pre-flight checklist** <a href="#id-1.0-pre-flight-checklist" id="id-1.0-pre-flight-checklist"></a>

Before restarting opera — whether after a crash, after a binary swap, or during a planned maintenance window — verify the host has adequate headroom. Before you stop a running validator, read [How to stop a node](#how-to-stop-a-node).

* `df -h /home` → **≥ 20 GiB free**. Opera's built-in watchdog gracefully shuts the node down at `available=<8 GiB` to prevent LevelDB corruption. A restart triggers compactions that consume roughly 1.5-2 GiB in the first 2-3 minutes (allocating scratch equal to the compacted tier). If you start with <10 GiB free, you may see `ERROR Low disk space. Gracefully shutting down Vinu to prevent database corruption.` within minutes of startup and have to clean up before retry.
* `free -h` → swap not saturated. Swap thrash makes LevelDB open extremely slow and can tip a borderline-healthy restart into OOM.
* `systemctl is-active opera` (use your own unit name) → `inactive` or `failed`. Never start a second opera process on a box that already has one running — two opera processes opening the same `datadir/chaindata/leveldb-fsh/` produces `LOCK: permission denied` on the slower loser, and can corrupt the winner if the loser gets partial write through.

Common cleanup targets if you need to free space urgently:

* `sudo du -ah /var/log | sort -h | tail` shows the largest logs. Delete old rotated copies such as `syslog.1` and `syslog.*.gz`, and set a size limit in `/etc/logrotate.d/rsyslog`. Do not empty the current syslog: you may need it to look into a crash. If the current syslog is itself huge and you need space now, save any part you still need, then rotate it by hand the way the system does: `sudo mv /var/log/syslog /var/log/syslog.old && sudo systemctl kill -s HUP rsyslog.service`. The `HUP` makes rsyslog reopen its files and start a fresh `/var/log/syslog` — this is exactly what Ubuntu's packaged log rotation runs (`/usr/lib/rsyslog/rsyslog-rotate`). Then compress or delete `syslog.old`.
* `journalctl --vacuum-size=200M` — quick journal trim.
* Delete old rotated opera logs, but keep the most recent one in case you need it to look into a crash.
* `apt-get clean` — typically 100-500 MiB.

### 1.1 Reinstalling Opera

Follow [§4.1](#id-4.1-syncing-error). For a validator, it links to the recovery guide, which says when you can turn validation on again.

### **1.2 Release binary download fails or produces an empty file** <a href="#id-1.2-release-binary-download-fails" id="id-1.2-release-binary-download-fails"></a>

`github.com` does not serve release assets itself. It answers with an HTTP 302 redirect to `release-assets.githubusercontent.com`, and the file is delivered from there. A download that does not follow that redirect writes a **0-byte file and still exits 0** — so a broken download looks like a successful one until the checksum or `./opera version` fails.

Always pass `-L` (follow redirects) and `-f` (fail loudly on an HTTP error):

```bash
curl -fLO https://github.com/VinuChain/VinuChain/releases/download/v2.0.51-elemont/opera-v2.0.51-elemont-linux-amd64 \
  && echo "dcd43cf58a7aad875d1b58e1f2682c0ae7c205aaf412892cd4dc66db53eb0cf2  opera-v2.0.51-elemont-linux-amd64" | sha256sum -c - \
  && chmod 0755 opera-v2.0.51-elemont-linux-amd64 \
  && ./opera-v2.0.51-elemont-linux-amd64 version
```

Expected: `opera-v2.0.51-elemont-linux-amd64: OK`, a 39,383,032-byte file, and `Version: 2.0.51-elemont`. `curl -O` writes mode 644, so the `chmod` is required — and it comes *after* the checksum so the file only becomes executable once it is verified.

Diagnose by symptom:

| Symptom | Cause | Fix |
| --- | --- | --- |
| Empty (0-byte) file, no error | The redirect was not followed | Add `-L` |
| `curl: (22)` or a 404 page saved to disk | Wrong tag or filename | Copy the URL from the [release page](https://github.com/VinuChain/VinuChain/releases/tag/v2.0.51-elemont) |
| Download hangs or times out *after* starting | The host reaches `github.com` but not `release-assets.githubusercontent.com` | Allowlist that hostname in the firewall/proxy, or use one of the fallbacks below |
| Checksum mismatch, or a file smaller than 39 MB | Truncated or partially resumed download | Delete the file and download again — do not run it |

If the asset host cannot be reached from the node at all, either download the binary on a machine that can reach it and copy it across (re-verify the checksum on the node afterwards), or build from source using the *Alternative: build from source* section of the [Mainnet Upgrade Guide](../vinuchain-mainnet/chain-upgrade-guide.md).

Never run a binary whose published SHA256 does not match.

### **1.3 Resuming an interrupted snapshot download** <a href="#id-1.3-resuming-an-interrupted-snapshot-download" id="id-1.3-resuming-an-interrupted-snapshot-download"></a>

Testnet chaindata snapshots from `s3://vinu-blockchain-genesis/chaindata-snapshots/` are ~1.4 GiB compressed; the [mainnet snapshot](../vinuchain-mainnet/snapshot-recovery.md) is 70.1 GiB. Long downloads can be cut short by a remote session timeout or a network drop. To make the download resumable, always pass `curl -C - -o <file> <url>`:

```
curl -C - -o testnet-chaindata-v2.0.47-elemont-20260820T113052Z-clean.tar.gz \
  https://vinu-blockchain-genesis.s3.amazonaws.com/chaindata-snapshots/testnet-chaindata-v2.0.47-elemont-20260820T113052Z-clean.tar.gz
```

The `-C -` flag auto-resumes from the byte offset already on disk if the file exists, or starts from zero if it doesn't. Without it, an interrupted `curl` forces a full redownload and wastes the partial bytes.

Verify the checksum after a successful (or resumed) download — the published SHA256 is in the guide for [testnet](../vinuchain-testnet/chain-upgrade-guide.md#recovery-snapshot) or [mainnet](../vinuchain-mainnet/snapshot-recovery.md).

## 2. Pruning node state <a href="#id-2.-pruning-node-state" id="id-2.-pruning-node-state"></a>

If your node is about to run out of space, extend the machine's storage or prune the datadir.

### **2.1 Manual pruning** <a href="#id-2.1-manual-pruning" id="id-2.1-manual-pruning"></a>

* [Stop the node](#how-to-stop-a-node)
* Run at the terminal: `./opera snapshot prune-state --datadir <datadir>`

The state pruning process may take a couple of hours for every hundreds of GBs of data and the amount of time required will depend on the machine's speed. Thus, you can run with `nohup`.

### **2.2 Automatic pruning** <a href="#id-2.2-automatic-pruning" id="id-2.2-automatic-pruning"></a>

The node already prunes new state by default, the same as `--gcmode light`. `--gcmode full` prunes more.

Note that

* Neither mode removes state written before the node last started. Use [manual pruning](#id-2.1-manual-pruning) for that.
* Validator node can use `--gcmode light` but should not use `--gcmode full`.
* `--gcmode full` prunes many more EVM nodes than `--gcmode light`, but is slower and needs more RAM. It often needs `--cache 15000` or more.
* A change of mode needs a restart: for a validator, read [How to stop a node](#how-to-stop-a-node) first.

## 3. Validator node <a href="#id-3.-validator-node" id="id-3.-validator-node"></a>

### **3.0 Multi-opera safety** <a href="#id-3.0-multi-opera-safety" id="id-3.0-multi-opera-safety"></a>

If one host runs more than one opera process, treat each one as an **independent node**.

**Never use `pkill opera` on such a host**, or a service that does the same, and don't reboot or shut down the host while more than one validator runs on it. All of these stop every validator at once. If together they hold a third or more of the active stake, the network stops producing blocks. With one validator on the host, a reboot or shutdown is still a stop: do what this section asks first.

Restart them one at a time.

{% hint style="warning" %}
No check can show that a validator stopped a moment ago. Before **every** stop, make a new agreement with the other operators: no other validator was stopped in the last four minutes, and nobody will stop one until yours has passed every check in step 6. If yours will stay down, they must instead wait until you have told them that it has stopped, and count it as stopped. If you can't reach all of them, don't stop yours. Ask us: [hello@vinuchain.org](mailto:hello@vinuchain.org).
{% endhint %}

**On mainnet, ask us before every stop:** [hello@vinuchain.org](mailto:hello@vinuchain.org). It has too many validators to check by hand, so you can't be sure on your own that enough of them would stay online. Don't stop yours until we have answered and agreed a time with you. If you can't reach every other operator, say so when you ask, so that we can agree how to check that nobody else has stopped one. Then follow the numbered steps.

**On a small network such as testnet, do this check before every stop**, including the first.

* Do steps 1 and 2 below first, because the check is only good for 90 seconds.
* Use one Opera console for the whole check, on a computer with a synchronized clock. Attach it to a synced node that isn't one of the validators. On testnet you can use `./opera attach https://testnet-rpc.vinuchain.org`. [Load the SFC](become-a-validator.md#initialize-sfc) in it.
* Set `var E = sfcc.currentEpoch()` and list the active validator IDs with `sfcc.getEpochValidatorIDs(E)`.
* Read each ID's weight with `sfcc.getEpochReceivedStake(E, id)`. The `receivedStake` field from `getValidator` can change before those changes count toward consensus.
* Take a first reading of each validator's newest event:
  * `var T = Date.now(); dag.getHeads("pending")` saves the time and lists the IDs of the newest events. `dag.getEvent("<ID>")` shows an event's `creator` (the validator ID), `epoch`, `seq`, `creationTime` (in nanoseconds since 1970) and `parents`.
  * Start from the heads and follow the `parents` back, but not past an event that is more than two minutes old. The first parent is usually the same validator's previous event, so follow the others first. For each validator, note the event with the highest `seq`. The first one you meet isn't always the newest.
  * Work out how old each noted event was, in seconds: `(T - <creationTime> / 1e6) / 1000`. If an age is below -5, check this computer's clock with `timedatectl`. If it was wrong, fix it and start again. If it is right, that validator's clock is wrong: count the validator as stopped.
* Take a second reading in the same way, two to three minutes after the first. You can end this reading early once you have confirmed enough validators. If any event's `epoch` isn't `E`, start the whole check again, because `seq` starts again at 1 in each epoch.
* A validator is confirmed only if it was in the first reading, its `seq` is now higher, and its event was less than 75 seconds old when the second reading started. Count every other validator as stopped.
* Add the weights of the validators you confirmed, excluding the one you plan to stop. Continue only if that sum is **at least 75%** of the weight of **all** active validators. The network stops at about two thirds, so don't plan close to that limit. If less than 75% would stay online, or you aren't sure, ask us first: [hello@vinuchain.org](mailto:hello@vinuchain.org).

1. `ps -eo pid,cmd | grep '[o]pera'` → note each PID and its full command line.
2. Save the command line and working directory of the one you are restarting: `cat /proc/$PID/cmdline > "$HOME/node-$PID.cmdline.bin"` and `readlink /proc/$PID/cwd`. Keep one file per PID, and check that it isn't empty before you stop the process. Copying a 130-character public key by hand is error-prone. If a service or container runs the node, also do points 1 and 2 of [§3.3](#how-to-stop-a-node) now.
3. Check that no other validator was stopped in the last four minutes. On mainnet, if you can't reach every operator, check this in the way we agreed. Also check there that you are within the time we agreed, and that we haven't told you to wait. On other networks, check that `sfcc.currentEpoch()` is still `E` and that no more than 90 seconds have passed since you started the second reading. If any of this fails, or you can't check it, don't stop the validator. On mainnet, ask us again. On other networks, repeat the whole check. If it all holds, stop it: through its service or container if it has one (point 3 of [§3.3](#how-to-stop-a-node)), otherwise with `kill -INT $PID`, for that process only. SIGINT gives opera time to close LevelDB cleanly. SIGKILL during a write corrupts chaindata.
4. Wait at least 20 seconds, until the process has exited and the other validators are producing blocks.
5. Relaunch it from the same working directory with the saved command line: `readarray -d '' argv < "$HOME/node-$PID.cmdline.bin"` (the same `$PID` you saved in step 2, even though that process has now exited), then `nohup "${argv[@]}" >> node.log 2>&1 &`. If a service or container ran it, start it through that instead, and use its log in step 6.
6. Before you touch the next one, confirm all of this. If any check fails or you can't complete it, stop the rollout.
   * This node's peer count is back to normal, blocks are advancing, and a recent block has the same `hash` and `stateRoot` as on the public RPC.
   * `grep "New event emitted" node.log | grep "by=<this validator's ID> " | tail -3` shows new lines after the relaunch. Compare the newest line's timestamp with the current time. It must be less than two minutes old. Ignore `age=`, which is measured when the line is written. Keep the trailing space, so that `by=1` does not also match `by=12`. Validators that share a working directory append to the same `node.log`.
   * `grep "Self-event connection failed" node.log | tail -3` shows no lines from after the relaunch.
   * An independent node has received the newest event. The log line alone doesn't prove that, because opera writes it before it sends the event out. Look the event up on a node you don't run:

     ```bash
     RPC=https://rpc.vinuchain.org   # testnet: https://testnet-rpc.vinuchain.org
     EVENT=$(grep "New event emitted" node.log | grep "by=<this validator's ID> " | tail -1 | grep -o ' id=[^ ]*' | cut -d= -f2)
     curl -s "$RPC" -H 'content-type: application/json' \
       -d "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"dag_getEvent\",\"params\":[\"$EVENT\"]}"
     ```

     The reply must contain the event, with your validator ID in hex as `creator`. If it says `event not found`, wait a few seconds and retry that ID. If the epoch has changed or the event is now two minutes old, repeat the check with a fresh event from the current epoch. Stop if you can't confirm one.

   A freshly restarted validator logs `Emitting is paused` and stays silent for a few minutes, while the other validators keep the tip advancing. If you restart the next one during that pause, two are down at once.

On a host with a single opera process, stop it with SIGINT or SIGTERM too, never SIGKILL.

### **3.1 How to rerun a node if it is stopped** <a href="#how-to-rerun-a-node-if-it-is-stopped" id="how-to-rerun-a-node-if-it-is-stopped"></a>

Check the server log for the cause and fix it. Then run the node in read mode until it has synced to the latest block, stop it, and start it in validator mode. Never start directly in validator mode.

### **3.2 Migration to a new server** <a href="#migration-to-a-new-server" id="migration-to-a-new-server"></a>

1. Set up a read node on the new server and let it sync to the latest block.
2. Make sure that nothing starts opera again on the old server, also after a reboot: turn off its service, script or container restart policy. With systemd, `sudo systemctl disable <service>` does this without stopping the node. Then [stop the old node](#how-to-stop-a-node), and check with `pgrep -af opera` that no process uses its datadir. If you can't reach the old server, don't start validator mode on the new one until you are sure that the old one can't come back, for example because its disk is deleted. If you aren't sure, [ask us](mailto:hello@vinuchain.org).
3. Copy `<datadir>/go-opera/emitter/` from the old server. It records the last event that your validator signed, and it keeps the new node from signing over it. If you can't copy it, write down the last epoch that your validator signed in. Do this only after the process has exited, because it can sign until then:

   ```bash
   grep "New event emitted" <old opera log> | grep "by=<your validator ID> " | tail -1
   ```

   The epoch is the first number of the event ID: `7888` in `id=7888:29:...`. If you find no such line, or are not sure that the log is complete, write down the network's current epoch instead (`eth_currentEpoch` on the public RPC, in hex).
4. Keep the read node on the new server running and synced, and wait at least 40 minutes after the old node stopped. Without the copied files, also wait until the network is in a later epoch than the one you wrote down.
5. Stop the read node. If you could copy the files, put them into the same place in its datadir, readable and writable by the user that runs opera.
6. Start validator mode on the new server.

Never let the old node run again: it would double-sign, and your validator would be slashed.

### **3.3 How to stop a node** <a href="#how-to-stop-a-node" id="how-to-stop-a-node"></a>

**Before you stop a validator**, even the only one on its host, do what [§3.0](#id-3.0-multi-opera-safety) asks before every stop. In these cases:

* **You think that your node has left the network's chain**, for example because it logs `wrong event epoch hash`, stops advancing, or shows another `hash` or `stateRoot` for the same block than a second node. Don't stop it at once: a healthy node can show the same signs when other nodes have the problem, so many operators could stop together. On mainnet, [ask us](mailto:hello@vinuchain.org) at once and say that it is urgent. On other networks, you can stop it after the full §3.0 check and agreement, done from another node that is in sync. If you can't complete that, ask us. When you ask, send the log line, and the `number`, `hash` and `stateRoot` of the same recent block from your node and from two other nodes.
* **It will stay down**, for example for pruning, a migration or a permanent shutdown. Do everything §3.0 asks, and also tell the other operators for how long. Everyone counts it as stopped until it has passed every check in step 6 of §3.0.
* **You have just restarted it, and it hasn't emitted yet.** You can stop it again without a new check if its log shows both, right before you stop it: an `Emitting is paused` line from this start, and no `New event emitted` line with `by=<this validator's ID> ` anywhere since this start. Tell the other operators, and on mainnet also us, that it stays down. If you can't show both, or several validators write to the same log, do what §3.0 asks: the `Emitting is paused` line doesn't name the validator.

Find the running process of opera using `ps`, and then `kill` the process by id.

If a service, supervisor or container runs the node, stop it through that instead, because it can start the node again after a `kill`. Do points 1 and 2 before the §3.0 check, because that is only good for 90 seconds:

1. Check that it runs only this one node. If it runs more than one validator, don't stop it: [ask us](mailto:hello@vinuchain.org).
2. Make sure that it allows 15 minutes for the stop, because otherwise it can kill the node. Systemd needs `TimeoutStopSec=900`, and Docker needs `docker stop -t 900`. The upgrade guides for [mainnet](../vinuchain-mainnet/chain-upgrade-guide.md) and [testnet](../vinuchain-testnet/chain-upgrade-guide.md) show how to check and change this.
3. Stop it, for example with `sudo systemctl stop <service>`.

In both cases, check with `pgrep -af opera` afterwards that no process uses the node's datadir.

To start it again after a planned restart, follow steps 5 and 6 of §3.0. In every other case, follow [§3.1](#how-to-rerun-a-node-if-it-is-stopped).

### **3.4 Offline node** <a href="#offline-node" id="offline-node"></a>

If your validator node stays down long enough to cross the SFC offline-penalty threshold — **more than 7,200 missed blocks _and_ at least ~5 days offline** (both conditions must be met) — the SFC deactivates it and drops it from the active validator set. You can reactivate a validator that was only offline, but not one that was **slashed** (double-sign): see [§8.5](#id-8-5).

{% hint style="success" %}
**Came back before the threshold tripped?** You can revive the **same** validator (same validator ID and stake) instead of recreating it — even if the node fell thousands of blocks/epochs behind. See [§8 Reviving a dead or long-offline validator](#id-8.-reviving-a-dead-or-long-offline-validator-testnet). If the SFC has **already** deactivated it, [§8.5](#id-8-5) covers the reactivate-vs-recreate decision; the undelegate/withdraw/recreate steps below are the path when reactivation isn't possible.
{% endhint %}

For an offline node, you can [undelegate](delegation-calls.md) and wait the validator self-stake withdrawal period — **180 epochs and 3 days** (both must elapse) — before you can withdraw. After that, you can transfer funds to a new wallet and make a new validator if you wish.

Note that, if [undelegating](delegation-calls.md) a locked stake or locked delegation before the locked period is expired, it will incur a penalty.

The old screenshot below shows 18 epochs. The current validator period is 180 epochs.

<figure><img src="../../.gitbook/assets/image (2).png" alt="Old contract values for validators: 18 epochs and 259,200 seconds." width="375"><figcaption><p>Validator Withdrawal Times</p></figcaption></figure>

### **3.5 How to permanently shut down a node** <a href="#how-to-permanently-shut-down-a-node" id="how-to-permanently-shut-down-a-node"></a>

To shut down a node permanently, [stop it](#how-to-stop-a-node) and don't run it in validator mode for 5 days or more. After that, it will become Offline.

### **3.6 How to unstake / withdraw** <a href="#how-to-unstake" id="how-to-unstake"></a>

If your node stake is locked, you will first need to call [unlockStake()](lockup-calls.md) to unlock it.

* A penalty will apply for early unlocking before lockup is expired, based on all lock-up rewards earned (including already-claimed ones). See [Unlock stake prematurely](lockup-calls.md#unlock-stake-prematurely).

Then you can call [undelegate()](delegation-calls.md), to unstake your stake.

Then there is a validator self-stake bonding period — **180 epochs and 3 days** (both must elapse) — after undelegation. This is required before you can call [withdraw()](delegation-calls.md) to take out your stake.

The old screenshot below shows 18 epochs. The current validator period is 180 epochs.

<figure><img src="../../.gitbook/assets/image (1).png" alt="Old contract values: 6 epochs and 86,400 seconds for delegators, 18 epochs and 259,200 seconds for validators." width="375"><figcaption><p>Withdrawal Times</p></figcaption></figure>

## 4. Syncing <a href="#id-4.-troubleshooting" id="id-4.-troubleshooting"></a>

### **4.1 Syncing error** <a href="#id-4.1-syncing-error" id="id-4.1-syncing-error"></a>

If your node is in dirty state (it may happen occasionally), it needs a fresh resync.

**For a validator**, follow the recovery guide for [mainnet](../vinuchain-mainnet/snapshot-recovery.md) or [testnet](../vinuchain-testnet/chain-upgrade-guide.md#warn-incoming-event-rejected-err-wrong-event-epoch-hash), which protect it from signing twice. For any other node:

* [Stop the node](#how-to-stop-a-node)
* Back up `<datadir>/go-opera/nodekey` and, if you keep a wallet there, `<datadir>/keystore/`, then move the broken datadir aside (the legacy default is `~/.opera`)
* Rebuild the current binary: `cd VinuChain && git fetch --tags && git checkout v2.0.51-elemont && make opera` (requires Go 1.26.12+). On a new machine, run `git clone https://github.com/VinuChain/VinuChain.git` first.
* Bootstrap the datadir again — see [Read-Only Node → Bootstrap the Chain Data](read-only-node.md). A fresh datadir cannot be replayed from an old genesis file on either network, and starting opera on an empty datadir with no bootstrap fails with `Failed to make engine: missing --genesis flag for an empty datadir`.
* Put the backed-up files back in the same places in the new datadir
* Run your node again

### **4.2 Slow syncing** <a href="#id-4.2-slow-syncing" id="id-4.2-slow-syncing"></a>

Check that your machine meets the [Node Specifications](read-only-node.md#node-specifications).

You can also check the following flags, if you're using them to run your node. You can adjust to values suitable to your usage. A change needs a restart: for a validator, read [How to stop a node](#how-to-stop-a-node) first.

* maxpeers flag: default is 50, you can adjust it depending on your machine.
* cache flag: --cache 15792 (A larger value can give better performance).
* gcmode: without this flag the node prunes old state, the same as `--gcmode light`. `--gcmode full` prunes more but is slower. `--gcmode archive` turns pruning off.

You can also increase the value of `ulimit` on your machine.

## **5. Increase open files limit** <a href="#increase-open-files-limit" id="increase-open-files-limit"></a>

You can check your current limit value on Linux with the command `ulimit -n`.

The default value of 1024 may not be enough in some cases. You can adjust the value to the recommended 500,000 open files limit by either:

* `ulimit -n 500000`
* change it in `/etc/security/limits.conf` configuration file, limit type nofile.

A change needs a restart: for a validator, read [How to stop a node](#how-to-stop-a-node) first.

## 6. Delegated stake stuck on a non-rewarding validator

If your delegation to a particular validator returns "zero rewards" on `claimRewards` and `restakeRewards`, AND `undelegate` reverts with `"not enough unlocked stake"` even though you can see your stake on-chain, the validator you delegated to may have been admitted with a malformed pubkey before the canonical-pubkey enforcement landed in `v2.0.14-elemont`. A validator with a non-`0xc0`-prefixed pubkey produces no consensus-verifiable events, earns zero uptime, and never accumulates rewards-per-token, so any stake delegated to it is permanently stuck until you unwind it manually.

### How to confirm

Read the validator's pubkey from the SFC contract (replace `<VID>` with the validator ID you delegated to):

```javascript
sfcc.getValidatorPubkey(<VID>)
```

A canonical pubkey is **66 bytes / 134 hex characters** and starts with `0xc004…`. Anything shorter (especially 65 bytes / 132 hex characters starting with `0x04…`) is malformed. For such a validator, the node logs `Skipping validator with malformed pubkey at epoch seal`.

You can also confirm by reading `getEpochAccumulatedRewardPerToken(epoch, <VID>)` for several recent epochs — a malformed validator returns `0` at every epoch, while a healthy validator's value strictly increases.

### How to recover (zero penalty, but in three phases)

`unlockStake` cannot be called directly on a stuck delegation — it reverts with `"claim rewards blocked by corruption; wait for epoch correction"`. The revert comes from a per-delegator reward-stashing cursor (`stashedRewardsUntilEpoch[delegator][validatorID]`) that advances by **at most 100 epochs per call** to any function that triggers `_stashRewards`. For a delegator on a long-active malformed validator, the cursor lags `currentSealedEpoch` by hundreds or thousands of epochs, and `unlockStake`'s guard refuses the call until the cursor is fully caught up.

The fix is to call `stashRewards` repeatedly until the cursor catches up, then unlock and withdraw.

#### Phase 1 — advance the cursor

`stashRewards` advances the cursor by up to 100 epochs per call and adds no stake. Send one transaction at a time and wait for it to confirm:

```javascript
sfcc.stashRewards(yourAddress, <VID>, { from: yourAddress })
sfcc.stashedRewardsUntilEpoch(yourAddress, <VID>)   // the cursor
```

Repeat until `stashRewards` reverts with `"nothing to stash"`. The cursor is then at the last payable epoch (`sfcc.currentSealedEpoch()`, or the validator's `deactivatedEpoch` if it was deactivated) and the corruption guard in `unlockStake` will pass. Each call costs only gas.

#### Phase 2 — unlock the locked stake (zero penalty)

```javascript
sfcc.unlockStake(<VID>, <originalLockedAmount>)
```

Because the malformed validator never accumulates rewards, `getStashedLockupRewards` is `(0, 0, 0)` and the early-unlock penalty math at `_popDelegationUnlockPenalty` evaluates to `lockupExtraRewardShare + lockupBaseRewardShare / 2 = 0 + 0 / 2 = 0`. `unlockStake` imposes **zero penalty**; the full locked amount becomes unlocked stake. Verify before calling:

```javascript
const stash = await sfcc.getStashedLockupRewards(yourAddress, <VID>)
// stash should be [0, 0, 0]
```

If any value is non-zero, the validator was rewarding for some span of its lifetime and the penalty is non-zero — simulate the unlock through a tracer (`debug_traceCall`) before sending it on-chain.

#### Phase 3 — undelegate and withdraw

```javascript
// Undelegate everything.
const total = (await sfcc.getStake(yourAddress, <VID>))
sfcc.undelegate(<VID>, total)
// Note the wrID emitted by Undelegated(delegator, <VID>, wrID, total).

// Wait at least 6 epochs AND 1 day, then withdraw:
sfcc.withdraw(<VID>, <wrID>)
```

You receive the full delegation back to your wallet at `withdraw`. No fees beyond gas.

### Why this dance is necessary

The reward-stashing cursor is bounded by `MAX_CORRUPTION_CHECK_EPOCHS = 100` per call to limit gas. The cursor was designed to keep a per-delegator scan of `accumulatedRewardPerToken[validatorID]` monotonic so a downward "rate inversion" cannot mint phantom rewards — but the same scan also has to walk forward through quiet (zero-reward) epochs to update the cursor, even when there's nothing to stash. `claimRewards` and `restakeRewards` revert on `"zero rewards"`, which also rolls back the cursor. `stashRewards` counts cursor movement as progress since the Cycle-165 SFC, which is live on both networks, so it can cross those epochs.

### Future prevention

The current SFC bytecode rejects malformed pubkeys at `createValidator` ingress, so this condition cannot recur for new admissions. The `ElemontPubkeyValidation` upgrade flag also ejects already-admitted malformed validators from the active set at the next epoch seal. See [Become a Validator](become-a-validator.md#register-your-validator) and [Validator Calls → Create validator](validator-calls.md#create-validator) for the canonical pubkey format requirements.

## 7. Pending rewards shown, but Claim / Restake fails with "zero rewards"

If your staking page shows a **non-zero pending rewards** balance for a validator, but `claimRewards` and `restakeRewards` revert with `"zero rewards"`, your delegation's reward cursor is stuck. This was a **testnet** bug, fixed on 2026-06-21 at block 1,508,211 (`SfcV2Patch7`, v2.0.41). New delegations no longer get stuck, and a migration corrected the 12 delegations known to be stuck. Mainnet went straight to the fixed contract on 2026-08-29.

This is different from [§6](#id-6.-delegated-stake-stuck-on-a-non-rewarding-validator): in §6 the validator genuinely never earned rewards, so the pending-rewards figure is zero. Here the validator **is** healthy and earning, the pending-rewards **view** over-reports a non-zero figure, and the claim path reverts because the cursor lags behind.

### How to confirm

* Your staking page (or `pendingRewards(yourAddress, <VID>)`) shows a non-zero amount.
* `claimRewards(<VID>)` and `restakeRewards(<VID>)` both revert with `"zero rewards"`.
* The validator is otherwise healthy — it has a canonical `0xc0…` pubkey (66 bytes) and `getEpochAccumulatedRewardPerToken(epoch, <VID>)` strictly increases over recent epochs (i.e. it is **not** the malformed-validator case in §6).

### What to do — and what NOT to do

* **Do NOT** call `delegate`, `undelegate` or `stashRewards` to move the cursor yourself. Retry as below, and report it if it still fails.
* Check that your node or RPC is past block 1,508,211 and runs v2.0.47-elemont or newer. An older node diverges with `wrong event epoch hash` and shows stale state: upgrade it and restore the current snapshot with the [recovery procedure](../vinuchain-testnet/chain-upgrade-guide.md#warn-incoming-event-rejected-err-wrong-event-epoch-hash). For a validator, follow every step: they protect it from signing twice. Then retry Claim or Restake.
* If it still fails on a current node, report it on the [official Discord](https://discord.gg/vinu). The team can correct a delegation that the migration missed.

## 8. Reviving a dead or long-offline validator <a href="#id-8.-reviving-a-dead-or-long-offline-validator-testnet" id="id-8.-reviving-a-dead-or-long-offline-validator-testnet"></a>

If your validator has been down, or fell so far behind that it can no longer catch up — the classic "dead validator" — you can in most cases bring **the same validator** (same validator ID, same stake) back to life. The rules are the same on mainnet and testnet. If it is still active on-chain, follow [8.4](#id-8-4). If the SFC has already deactivated it for being offline, you can reactivate it yourself ([8.5](#id-8-5)).

{% hint style="warning" %}
**There is a hard deadline.** Two separate clocks decide whether you revive in place or have to start over:

1. **The node re-sync clock** — a node that has been offline a long time used to be permanently locked out of re-peering. That limit was removed in `v2.0.8-elemont` (see [8.2](#id-8-2)), so on a current binary a stale node can always re-peer and sync forward, no matter how far behind.
2. **The on-chain SFC offline clock.** The SFC deactivates an offline validator once it has missed **more than `offlinePenaltyThresholdBlocksNum` (7,200 blocks) _and_ been offline for at least `offlinePenaltyThresholdTime` (~5 days)** — _both_ conditions must hold. Until that trips, your validator keeps `status = 0` and you revive it entirely yourself ([8.4](#id-8-4)). After it trips, your validator leaves the active set and needs [8.5](#id-8-5).
{% endhint %}

### 8.1 First, check your on-chain status <a href="#id-8-1" id="id-8-1"></a>

The deciding fact is the SFC's view of your validator, not the state of your box. Attach to any synced node's Opera console and initialise the `sfcc` object exactly as in [Become a Validator → Initialize SFC](become-a-validator.md#initialize-sfc), then read (replace `<VID>` with your validator ID):

```javascript
sfcc.getValidator(<VID>)
// returns (status, deactivatedTime, deactivatedEpoch, receivedStake, createdEpoch, createdTime, auth)
```

- **`status == 0` and `deactivatedEpoch == 0`** → your validator is still **active**. Proceed with [8.4](#id-8-4) — you keep your ID and stake.
- **`status != 0`, or a non-zero `deactivatedEpoch` / `deactivatedTime`** → the SFC has already **deactivated** your validator. Check **why** with `sfcc.isSlashed(<VID>)` and the status bits (`8` = offline, `128` = double-sign / cheater, `1` = withdrawn). Skip to [8.5](#id-8-5); the node-level steps alone cannot put a deactivated validator back into the set, and whether it can be reactivated at all depends on the reason for deactivation.

Confirm your stake is still committed (a fully undelegated/withdrawn self-stake is terminal):

```javascript
sfcc.getSelfStake(<VID>)   // must still be >= sfcc.minSelfStake()
```

### 8.2 Why a long-dead node can rejoin at all <a href="#id-8-2" id="id-8-2"></a>

Earlier testnet binaries (`v1.0.0-elemont` … `v2.0.7-elemont`) carried a peer-progress sanity check that rejected any peer reporting progress **more than 1,000 epochs or 5,000 blocks ahead** of the local head. A validator offline long enough to fall past those bounds therefore rejected **every** current-tip peer on the handshake and could never catch up. The fingerprint, seen on the healthy (tip-side) peer, is a ~30-second churn loop:

```text
Adding p2p peer    conn=inbound ...
Removing p2p peer  req=true err="subprotocol error"     (~175 ms later)
```

— while the stale node itself sits at `net.peerCount == 0/1` and never advances its head.

`v2.0.8-elemont` removed those drift caps (`validatePeerProgress` now only rejects a structurally invalid zero-epoch progress), so a node re-peers with the tip regardless of how far behind it is — the deeper acceptance checks still gate actual state changes on epoch equality, so this is safe. **You must therefore be on `v2.0.8-elemont` or later to revive a long-dead validator; use the current release `v2.0.51-elemont`.** If you still see the `subprotocol error` churn above, you are on a pre-`v2.0.8` binary and must upgrade first.

{% hint style="info" %}
**Scope.** The node-level steps in [8.2](#id-8-2) / [8.4](#id-8-4) are written for operators on the **public testnet** running the `v2.x-elemont` binary line — the drift-cap regression and its fix were confined to that lineage — so mainnet operators must substitute the canonical mainnet bootnodes and RPC endpoint from the [Mainnet Upgrade Guide (ELEMONT)](../vinuchain-mainnet/chain-upgrade-guide.md). The on-chain offline-deactivation behaviour in [8.1](#id-8-1) / [8.5](#id-8-5) is enforced by the SFC contract itself, is independent of the node binary, and applies unchanged to both chains.
{% endhint %}

### 8.3 Step 0 — double-sign safety (do this first) <a href="#id-8-3" id="id-8-3"></a>

{% hint style="danger" %}
**Never run two copies of the same validator key.** If a second process signs consensus events with your validator key while the first is (or comes back) online, you double-sign — which is slashed and **permanently** deactivates the validator. Before starting the revived node, make sure no other instance of this validator is running anywhere, and that no service or script can start one, also after a reboot. If you can't reach the old server, don't start validator mode on the new one until you are sure that the old one can't come back, for example because its disk is deleted. If you aren't sure, [ask us](mailto:hello@vinuchain.org). If you are reviving on a **new** host, follow [§3.2 Migration to a new server](#migration-to-a-new-server): stop the old node, bring its `go-opera/emitter/` files over or wait for a later epoch, and wait **at least 40 minutes** before starting validator mode on the new host.
{% endhint %}

### 8.4 Revival procedure <a href="#id-8-4" id="id-8-4"></a>

{% stepper %}
{% step %}

#### Upgrade to the current binary

Build and verify the current release tag, following [Chain Upgrade Guide → Download and build](../vinuchain-testnet/chain-upgrade-guide.md#download-and-build-the-new-binary):

```bash
# If $HOME/vinuchain-upgrade already exists from an earlier git build, skip the
# clone and run `cd $HOME/vinuchain-upgrade && git fetch --tags` first. If it has
# no .git (it came from the binary download), build from a fresh path instead.
git clone https://github.com/VinuChain/VinuChain.git $HOME/vinuchain-upgrade
cd $HOME/vinuchain-upgrade && git fetch --tags && git checkout v2.0.51-elemont && make opera
./build/opera version   # Expected: Version: 2.0.51-elemont
```

Anything `>= v2.0.8-elemont` clears the drift-cap lockout; `v2.0.51-elemont` is the current release and is compatible with the post-Patch10 chaindata snapshot.
{% endstep %}

{% step %}

#### Restore chain state

- **Datadir intact and not past a missed consensus seal** → just restart in read mode; with the drift caps gone it peers with the tip and syncs forward on its own.
- **Long-dead, corrupted, or stale across a fork seal** → a stale datadir replays historical forks under the wrong rules and halts with `WARN Incoming event rejected ... err="wrong event epoch hash"`. Restore from the latest chaindata snapshot per [Chain Upgrade Guide → wrong event epoch hash](../vinuchain-testnet/chain-upgrade-guide.md#warn-incoming-event-rejected-err-wrong-event-epoch-hash). For any validator dead more than a few hours this is the reliable path.

{% hint style="warning" %}
**Preserve your identity files.** Back up `<datadir>/keystore/` and `<datadir>/go-opera/nodekey` before deleting any chaindata. On a validator, also back up and keep `<datadir>/go-opera/emitter/`: it records the last event that your validator signed, and without it the restored validator can doublesign. Even with these files, don't start in validator mode until the network is in a later epoch than the last event that your validator signed ([how to find it](#migration-to-a-new-server), step 3). The published snapshots deliberately exclude `nodekey`, `keystore/`, `static-nodes.json`, and `trusted-nodes.json`, so copy these files back after you extract one. Extract only into a new folder, never over an existing datadir. **Do not resync from any published testnet genesis** — every one predates the sealed `SfcV2Patch10` activation. Restore the verified post-Patch10 snapshot instead; see the [Chain Upgrade Guide's *Fresh install?* note](../vinuchain-testnet/chain-upgrade-guide.md).
{% endhint %}
{% endstep %}

{% step %}

#### Bring it up as a read node and confirm it re-peers

Start **without** the validator flags first ([check your `--config` file](../vinuchain-mainnet/snapshot-recovery.md#step-7-start-without-validator-flags) too) and let it catch up. `--nat extip` is effectively required — without it your node advertises `127.0.0.1` and stalls at `net.peerCount == 1` (see [Stuck at net.peerCount == 1](../vinuchain-testnet/chain-upgrade-guide.md#stuck-at-net.peercount-1-with-one-stale-peer)). The commands below listen on port 5050. If your firewall opens another port, such as 3000, add `--port 3000` to both:

```bash
cd $HOME/vinuchain-upgrade/build
nohup ./opera \
  --bootnodes "enode://e2a95c1b8d85b018b8e88133bec342801b42e19b59a52e030462d04a5549f02fc57215b4ca97771ec6b3a0d30a78603fdccd2b5091c44f6ac439d6c8be8bc539@44.239.129.39:3000,enode://7a45d086b9c82bd3677a76d36e003b9490066d56b612f33d05cb4d242212acd4e5cab4abbcb15a0df9aa499e41b4b4e868d82ba1c509c1990c9217dfe4607775@44.239.129.39:3001,enode://d8e37eeba79b2c52dcba6e396ff907f27a6a8f7db34528cb8636bc3271291657a01c5649bff53429cea8a23b03fac13a178813c34c6d17d14f7b810a988393b5@44.239.129.39:3002,enode://3f15b5ac22dea3e37a90cd9378cf0cd4ed9ea122851846c8108fcc7d2c7e709ea4a089cf3da93c0d3d3053250417cf0ea9ad9eff0aa77ff07d76b6cf267a2937@44.239.129.39:3003" \
  --nat extip:<your_public_ipv4> \
  --datadir <datadir> \
  > sync.log 2>&1 &
echo $! > opera.pid    # record THIS read node's PID for a targeted stop in step 4
```

`<datadir>` is the directory you restored the snapshot into in the previous step — the one holding your preserved `keystore/` and `go-opera/nodekey`. **Always pass `--datadir`.** Without it the node opens the default directory (on Linux `~/.vinuchain`, or an existing legacy `~/.opera`), which can be the wrong database without your validator identity.

Verify catch-up — attach with `./opera attach <datadir>/opera.ipc`:

- `net.peerCount` climbs to 4+.
- `New DAG summary` log lines show `age=` in seconds/milliseconds, not hours.
- `eth_syncing` returns `false`, and a block a few below your tip matches the public RPC:

```bash
./opera attach --exec 'vc.blockNumber' <datadir>/opera.ipc   # the local height

# <HEIGHT>: a few blocks below the local height, the same in both commands
# On mainnet, use https://rpc.vinuchain.org in the second command
./opera attach --exec 'var b = vc.getBlock(<HEIGHT>); b.hash + " " + b.stateRoot' <datadir>/opera.ipc
./opera attach --exec 'var b = vc.getBlock(<HEIGHT>); b.hash + " " + b.stateRoot' https://testnet-rpc.vinuchain.org
```

Both the `hash` and the `stateRoot` have to match. The `hash` is the ID of the event that decided the block, so it can match even when your node's state is wrong. An error such as `Cannot read property 'hash' of undefined` means that the node doesn't have that block yet. Check also that the local height keeps rising. On testnet, allow three minutes for that, because a gap between two blocks can last more than two. If a value differs or the height stands still, don't go on to the next step: leave validator mode off and [ask us](mailto:hello@vinuchain.org).

You should **not** see the `Removing p2p peer ... err="subprotocol error"` churn from [8.2](#id-8-2); if you do, you are still on a pre-`v2.0.8` binary.
{% endstep %}

{% step %}

#### Restart in validator mode

Once the node is fully synced, both values matched in step 3 and, if you restored a snapshot, the network is in a later epoch than the last event that your validator signed ([how to find it](#migration-to-a-new-server), step 3), stop **only the read node you started in step 3** (never `pkill opera` — on a host running more than one validator that stops every validator at once; see [§3.0 Multi-opera safety](#id-3.0-multi-opera-safety)) and relaunch with your validator flags — the **same** ID and pubkey you registered, and always an **absolute** path for the password file:

```bash
# Stop ONLY the read node started in step 3, by its recorded PID.
kill -TERM "$(cat opera.pid)"
# Wait for a clean exit (releases the datadir/IPC lock) before relaunch. If it is
# still running after 15 minutes, check the logs to find out why. Never send SIGKILL.
while kill -0 "$(cat opera.pid)" 2>/dev/null; do sleep 1; done

nohup ./opera \
  --bootnodes "<full canonical testnet bootnodes — copy the complete string from step 3>" \
  --nat extip:<your_public_ipv4> \
  --datadir <datadir> \
  --validator.id <YOUR_VALIDATOR_ID> \
  --validator.pubkey 0xYOUR_PUBKEY \
  --validator.password /absolute/path/to/password.txt \
  > validator.log 2>&1 &
```

The `--bootnodes` value is the **same complete four-enode string** shown in step 3 — copy it verbatim; truncated enodes will fail to peer. Your validator ID and stake are unchanged — you are **resuming the existing validator**, not creating a new one.
{% endstep %}

{% step %}

#### Verify the revival

- **Emitting again:** `validator.log` shows new `New event emitted` lines with `by=<VID>` and no new `Self-event connection failed` lines, and the public RPC returns your newest event (look it up as in step 6 of [§3.0](#id-3.0-multi-opera-safety), with `validator.log` instead of `node.log`). The local height keeps rising, and a recent block has the same `hash` and `stateRoot` as on the public RPC. If not, don't stop a validator because of that alone: [How to stop a node](#how-to-stop-a-node) says what to do first.
- **Still active on-chain:** `sfcc.getValidator(<VID>)` still returns `status == 0`, and at the next epoch seal `sfcc.getEpochValidatorIDs(sfcc.currentEpoch())` includes your `<VID>` — confirming you are back in the active set.
- **Stake intact:** `sfcc.getSelfStake(<VID>)` is unchanged.
{% endstep %}
{% endstepper %}

### 8.5 If your validator was already deactivated <a href="#id-8-5" id="id-8-5"></a>

If [8.1](#id-8-1) showed a non-zero `status` / `deactivatedEpoch`, the SFC removed your validator from the active set. What you can do next depends on **why** it was deactivated. Mainnet and testnet run the same SFC bytecode, so the rules are the same on both.

An **offline-deactivated** validator (status bit `8` only — not slashed, not withdrawn) can be reactivated **in place**, keeping the same validator ID and stake. This is **self-service**: you call `reactivateValidator(<VID>)` from the validator's own `auth` key, provided (a) its status is offline-only, (b) its self-stake still meets `minSelfStake()`, and (c) the anti-flap cooldown has elapsed (`offlinePenaltyThresholdTime`, ~5 days after `deactivatedTime`). The SFC owner can also call it, without the cooldown, as a lost-key fallback. **Slashed (double-sign) or withdrawn validators cannot be reactivated — use the recreate path below.**

First bring your node back in synced **validator mode** ([8.4](#id-8-4)) so it resumes emitting the moment the SFC re-adds it, observing double-sign safety ([8.3](#id-8-3)).

**Load the SFC into the Opera console** (`./opera attach <datadir>/opera.ipc`) as in [Become a Validator → Initialize SFC](become-a-validator.md#initialize-sfc).

**Reactivate** — from the validator's `auth` address (self-service) or the SFC owner address (fallback). Replace `15` with your validator ID:

```javascript
var addr = "0xYOUR_AUTH_OR_OWNER_ADDRESS";
sfcc.getValidator(15)                        // confirm status == 8 (offline only)
personal.unlockAccount(addr, "your-password", 900)
vc.defaultAccount = addr                     // set the sender
vc.defaultAccount                            // confirm the sender
sfcc.reactivateValidator(15, {from: addr})   // reactivate
```

`personal.unlockAccount` fails on a node with `--http` or `--ws`, unless `--allow-insecure-unlock` is set. Do not set it: use a node without `--http` and `--ws`.

Verify:

```javascript
sfcc.getValidator(15)                                         // status == 0, deactivatedEpoch == 0
sfcc.getEpochValidatorIDs(sfcc.currentEpoch())                // your validator ID (15) should appear in this list
```

#### Slashed / double-sign or withdrawn → recreate

If `sfcc.isSlashed(<VID>)` is `true` (`DOUBLESIGN_BIT = 128`), the validator **cannot be reactivated** — `reactivateValidator` reverts with `"cheaters cannot be reactivated"`. A fully withdrawn validator cannot be reactivated either. Unwind and start over (same as the [§3.4 Offline node](#offline-node) path):

1. If your stake is locked, [`unlockStake()`](lockup-calls.md) first (an early-unlock penalty may apply).
2. [`undelegate()`](delegation-calls.md) your self-stake and wait the validator bonding period — **180 epochs and 3 days** (both must elapse).
3. [`withdraw()`](delegation-calls.md) your stake back to your wallet.
4. Start over from [Become a Validator](become-a-validator.md) with a fresh `createValidator` — this mints a **new** validator ID.

(For a cheater, the SFC owner may separately refund a portion of slashed stake via the slashing-refund flow, but the validator ID itself stays dead.)

To avoid this next time, bring a downed node back **before** the offline-penalty threshold trips (see the deadline box at the top of this section), and keep `nodekey` + `keystore/` backed up so a fast snapshot-restore is always available. Copy `go-opera/emitter/` only after the node has stopped, because an older copy does not protect you. If an older copy is all you have, treat the files as lost: don't start in validator mode until the network is in a later epoch than the last event that your validator signed ([how to find it](#migration-to-a-new-server), step 3).
