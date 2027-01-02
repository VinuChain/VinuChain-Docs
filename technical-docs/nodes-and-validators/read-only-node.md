---
description: How to run a Read-Only Node
---

# Read-Only Node

Read-only nodes sync and verify the chain but do not take part in consensus. Use one to query transaction history and balances, monitor network activity, or submit transactions, which it passes on to the other nodes.

_**You must install a read-only node before you can upgrade to a validator node!**_

## Launch cloud instance

You can either run a node on your own hardware or use a cloud provider.

We recommend one of the big cloud providers, e.g. Amazon AWS.

### **Node Specifications**

We recommend the following or better:

m5.xlarge General Purpose Instance with 4 vCPUs (3.1 GHz), 16GB of memory, up to 10 Gbps network bandwidth, and at least 500 GB of disk space. AWS m6i.2xlarge, c6i.4xlarge can provide better performance.

* CPU: faster than 3.0 GHz. More than 4 cores matters only if you serve API calls.
* Disk: SSD or NVMe with more than 5000 IOPS (AWS gp2 has up to 16000).
* Network: at least 1 Gbps.

We recommend Ubuntu Server 22.04 LTS (64-bit).

### **Network Settings**

* Open **port 22** for SSH
* Open **port 3000** for both TCP and UDP traffic. The commands on this page use it (`--port 3000`).

If you start the node with another `--port`, open that port instead. Without the flag, the node uses **5050**.

### **Set up Non-Root User**

If there is already a non-root user available, you can skip this step.

```
# SSH into your machine
(local)$ ssh root@{VALIDATOR_IP_ADDRESS}
# Update the system
(validator)$ sudo apt-get update && sudo apt-get upgrade -y
# Create a non-root user
(validator)$ USER={USERNAME}
(validator)$ sudo mkdir -p /home/$USER/.ssh
(validator)$ sudo touch /home/$USER/.ssh/authorized_keys
(validator)$ sudo useradd -d /home/$USER $USER
(validator)$ sudo usermod -aG sudo $USER
(validator)$ sudo chown -R $USER:$USER /home/$USER/
(validator)$ sudo chmod 700 /home/$USER/.ssh
(validator)$ sudo chmod 644 /home/$USER/.ssh/authorized_keys
```

* For `(validator)$ USER={USERNAME}` write your non-root username.
* Make sure to paste your public SSH key into the `authorized_keys` file of the newly created user in order to be able to log in via SSH.

```
# Set the password that sudo will ask the new user for
(validator)$ sudo passwd {USERNAME}
```

Now close the root SSH connection to the machine and log in as your newly created user:

```
# Close the root SSH connection
(validator)$ exit
# Log in as new user
(local)$ ssh {USERNAME}@{VALIDATOR_IP_ADDRESS}
```

## Install required tools

You are still logged in as the new user via SSH.

Now we are going to install **Go** and **Opera**.

First, install the required build tools:

```
# Install build-essential
(validator)$ sudo apt-get install -y build-essential
```

### **Install Go**

```
# Install go
# If Go is already installed, this moves the old version aside
(validator)$ wget -O go1.26.12.linux-amd64.tar.gz https://go.dev/dl/go1.26.12.linux-amd64.tar.gz \
    && echo "625e6b3f7170876645a980a9c5813c1bba8b3182ba2d06f002b8dcbb599b9f1f  go1.26.12.linux-amd64.tar.gz" | sha256sum -c - \
    && { [ ! -e /usr/local/go ] || sudo mv /usr/local/go "/usr/local/go.old.$(date -u +%Y%m%dT%H%M%SZ)"; } \
    && sudo tar -C /usr/local -xzf go1.26.12.linux-amd64.tar.gz \
    && echo 'BLOCK PASSED' || echo 'STOPPED: a check failed, do not continue'
```

Export the required Go paths:

```
# Export go paths
(validator)$ vi ~/.bash_aliases
# Append the following lines
export GOROOT=/usr/local/go
export GOPATH=$HOME/go
export PATH=$GOPATH/bin:$GOROOT/bin:$PATH
(validator)$ source ~/.bash_aliases
```

If the final line did not work for you, try `(validator)$ . ~/.bash_aliases` instead.

Alternatively, install Go via snap, which does not need the exports above:

```
(validator)$ sudo snap install go --classic
```

**Validate your Go installation**

```
go version
```

### **Install Opera**

```
# Install Opera
(validator)$ git clone https://github.com/VinuChain/VinuChain
(validator)$ cd VinuChain/
(validator)$ git checkout v2.0.51-elemont
(validator)$ make
```

**Validate your Opera installation**

```
$./build/opera version
Version: 2.0.51-elemont
Git Commit: 3c2a530057298a43b17d473fe438b138ee52e50d
```

### Bootstrap the Chain Data

A new node needs an existing copy of the chain before it can follow the network.

Historically that was done by replaying a **genesis file** — a configuration file describing the network's initial state — from block zero. **The original genesis files are no longer valid on either network.** Both mainnet and testnet have since activated consensus upgrades at specific epoch seals, and a replay from an old genesis re-applies those upgrades at the wrong blocks, producing a node the network rejects.

Bootstrap from the published chaindata snapshot for your network instead.

#### Check for an existing datadir

Always extract a snapshot into a new folder, never over an existing datadir. If
`build/datadir` already exists from an earlier start or attempt, follow the steps below.

**If the datadir belongs to a validator, don't use these steps.** Follow the recovery guide for
[mainnet](../vinuchain-mainnet/snapshot-recovery.md) or
[testnet](../vinuchain-testnet/chain-upgrade-guide.md#warn-incoming-event-rejected-err-wrong-event-epoch-hash),
which protect it from signing twice. The check for `chaindata/unfinished` in the box below is
for validators too.

For any other node, do this from `VinuChain/` before the download:

1. Stop the node and wait until its process has ended. `pgrep -af opera` must not list it.
2. Move the folder aside:

   ```bash
   (validator)$ mv build/datadir "build/datadir.old.$(date -u +%Y%m%dT%H%M%SZ)"
   ```

3. If you keep a wallet or the node's identity in the old folder, copy them back after you
   extract the snapshot and before the first start. Run this from `VinuChain/` too. Leave
   out a line if the old folder doesn't have that file:

   ```bash
   (validator)$ mkdir -p build/datadir/go-opera \
       && cp -a build/datadir.old.<DATE>/keystore build/datadir/ \
       && cp -a build/datadir.old.<DATE>/go-opera/nodekey build/datadir/go-opera/ \
       && echo 'COPY FINISHED'
   ```

   Don't start the node unless this prints `COPY FINISHED`.

{% hint style="warning" %}
**Before you start a node on restored data, or on a folder that already had a first start,
check for `chaindata/unfinished`.** If a validator runs on this datadir, read
[How to stop a node](troubleshooting.md#how-to-stop-a-node) first. Stop the node, wait until
it has exited, and run this with the exact `--datadir` value of your node. Write the full
path, without `~`:

```bash
ls -ld -- "<datadir>/chaindata" "<datadir>/chaindata/unfinished"
```

It is safe to go on only if `chaindata` is listed and the answer for `unfinished` is
`No such file or directory`. If both are missing, the path may be wrong. A new install that
has no `chaindata` yet doesn't need this check.

A first start from genesis that was interrupted can leave `unfinished` behind. The next
start can then remove all of `chaindata`, including data that was restored there later. If
`unfinished` is there, `chaindata` is not found, or the check fails in another way, don't
start the node and don't delete anything. If the folder holds data that you want to keep, ask
us first: [hello@vinuchain.org](mailto:hello@vinuchain.org). A genesis replay that was
interrupted can start over in a new folder, as
[described below](#alternative-bootstrap-from-the-regenerated-genesis).

We reproduced the data loss in automated tests on Linux with `v2.0.51-elemont`. We know of no
report from a real node ([#174](https://github.com/VinuChain/VinuChain/issues/174)).
{% endhint %}

Keep the old folder until the new node is in sync. Until then, the disk needs space for
both folders and the download.

#### Download and extract

**Mainnet:**

Current mainnet installs should restore the latest chaindata snapshot (or use the [regenerated genesis](#alternative-bootstrap-from-the-regenerated-genesis)):

```text
https://vinu-blockchain-mainnet-genesis.s3.amazonaws.com/chaindata-snapshots/elemont-20260829/seal-5/mainnet-chaindata-elemont-seal5-20260830T103737Z.tar.zst
```

SHA256: `969fb6acc86f1cfbc29ceed77224c25046f410c6e78726d5078c04a07afd7b31` (tip epoch 7,894 / block 14,709,230)

```bash
# download, verify, extract  (needs zstd)
(validator)$ [ ! -e build/datadir ] \
    && curl -fL -O https://vinu-blockchain-mainnet-genesis.s3.amazonaws.com/chaindata-snapshots/elemont-20260829/seal-5/mainnet-chaindata-elemont-seal5-20260830T103737Z.tar.zst \
    && echo "969fb6acc86f1cfbc29ceed77224c25046f410c6e78726d5078c04a07afd7b31  mainnet-chaindata-elemont-seal5-20260830T103737Z.tar.zst" | sha256sum -c - \
    && tar -I zstd -C build -xf mainnet-chaindata-elemont-seal5-20260830T103737Z.tar.zst \
    && echo 'BLOCK PASSED' || echo 'STOPPED: a check failed, do not continue'
```

It stops if `build/datadir` already exists. Don't start the node unless it prints `BLOCK PASSED`.

{% hint style="warning" %}
**Do not bootstrap current mainnet from the 2024 genesis file.** It pre-dates every ELEMONT-era upgrade flag. A fresh replay seals those flags at different blocks than the live chain did, so the node computes a different epoch-state hash and rejects current-tip events with `err="wrong event epoch hash"`. From `v2.0.51-elemont`, opera refuses the 2024 files for a new installation. The snapshot above, and the regenerated genesis below, were both produced after all five activation seals (2026-08-29/30); they are the only valid mainnet bootstraps. The older mainnet genesis files remain archival only.
{% endhint %}

#### Alternative: bootstrap from the regenerated genesis

Use the snapshot above unless you need to build the chain data from genesis.
This file is in the list of trusted genesis files from `v2.0.51-elemont`. Older versions
don't know it. The command below checks its sha256 against the value on this page. Don't
start the node unless it prints `OK`.

```bash
(validator)$ curl -fL -O https://vinu-blockchain-mainnet-genesis.s3.amazonaws.com/genesis/elemont-20260829/vitainu-genesis-mainnet-elemont-20260830.g
(validator)$ echo "14021d4f64e395ed705b7adfb5a29c648cfef6ae4f52abe2a2eb563c369fddd8  vitainu-genesis-mainnet-elemont-20260830.g" | sha256sum -c -
```

| | |
|---|---|
| Size | `50,791,105,980` bytes (47.3 GiB) |
| sha256 | `14021d4f64e395ed705b7adfb5a29c648cfef6ae4f52abe2a2eb563c369fddd8` |
| Exported from | epoch 7,896 / block 14,711,847 — after all five ELEMONT seals |

For the first start, use a new, empty `--datadir` and add this flag to the run command
below, which runs from `build/`:

```bash
--genesis ../vitainu-genesis-mainnet-elemont-20260830.g
```

The log shows `Genesis file is a known preset`. If opera stops with `Genesis file doesn't
refer to any trusted preset` instead, check that `opera version` prints `2.0.51-elemont` or
newer and check the sha256 again. Don't get around it with `--genesis.allowExperimental`.

Replay takes much longer than extracting the snapshot. Wait for `Applied genesis state`
in the log, and then leave the flag off.

If the node stops before that line, wait until opera has exited and run the
[`chaindata/unfinished` check](#check-for-an-existing-datadir) on its datadir:

- **`chaindata` is listed and `unfinished` is missing:** start the node again with the flag.
  It logs `Genesis is already written` if the replay had finished. Otherwise it replays from
  the beginning, so wait for `Applied genesis state`. After either line, leave the flag off.
- **In every other case:** leave that folder as it is. **For a validator, don't go on here:**
  follow the [mainnet recovery guide](../vinuchain-mainnet/snapshot-recovery.md) instead. For
  any other node, create a new, empty datadir. The disk needs room for both folders. If the
  old folder holds a wallet or the node's identity, copy them over now, as in
  [Check for an existing datadir](#check-for-an-existing-datadir). Then start the replay
  again with the flag and the new `--datadir`, and use that path from then on.

**Testnet:**

Current testnet installs must restore the latest chaindata snapshot instead of replaying from a genesis file. The testnet upgrade guide has its [address and checksum](../vinuchain-testnet/chain-upgrade-guide.md#recovery-snapshot) and the [restore steps](../vinuchain-testnet/chain-upgrade-guide.md#warn-incoming-event-rejected-err-wrong-event-epoch-hash). First [check for an existing datadir](#check-for-an-existing-datadir). On a new machine, from `VinuChain/` create the datadir with a full path — `mkdir -p "$PWD/build/datadir"` — and follow only step 4 of the restore steps (download, extract, check `SNAPSHOT_INFO.txt`), passing that full path wherever it writes `<datadir>`. Then come back here. If you moved an old datadir aside, copy its files back [as described above](#check-for-an-existing-datadir). Step 4 uses `cd` to go into `<datadir>` and then reads `<datadir>/SNAPSHOT_INFO.txt`, so a relative path such as `build/datadir` fails once you are inside it; use the full path. Return to `VinuChain/` before the start command below, which runs `cd build/` with `--datadir ./datadir` — the same `build/datadir`.

{% hint style="warning" %}
**Do not bootstrap current testnet from genesis files or pre-v2.0.47 snapshots.** Nodes that missed a seal-time upgrade compute a different epoch-state hash and reject current-tip events with `err="wrong event epoch hash"`.
{% endhint %}

### Start Opera Read-Only Node

First, start the **Opera read-only node** to interact with it and to create a validator wallet:

**Mainnet:**

```
# Start opera node (Mainnet)
(validator)$ cd build/
(validator)$ nohup ./opera --port 3000 --nat extip:<YOUR_PUBLIC_IPV4> \
    --datadir ./datadir \
    --bootnodes "enode://678f242c2d60ed433c23bba0f9ea00982ea9bc5eb1d7f91337c23ccec5f41c9634705fa79994ba8f62ee893574451631a10f694cfa684f75524de79a7e50f890@54.244.138.80:3000,enode://e0d777bf4ef6318a748ffbd2c58d3b664f5132a02d711567a6df378504c49edbc3145b8f0105ea100988bd1bb57ac574a783d255b2b57abd65a5f0ae13954e77@35.161.54.139:3000,enode://0281626c7d7fc8696300688cbb19f3781aabd981d74cd16f3f5cd7885a32da4d1d9d64afbb2416b93654935a3088afbe1a4a05d823ff2146e5d1d0c2cbdeca46@188.165.195.122:3000" \
    > opera.log 2>&1 &
```

**Testnet:**

```
# Start opera node (Testnet) after extracting the latest snapshot into ./datadir.
(validator)$ cd build/
(validator)$ nohup ./opera --port 3000 --nat extip:<YOUR_PUBLIC_IPV4> \
    --datadir ./datadir \
    --bootnodes "enode://e2a95c1b8d85b018b8e88133bec342801b42e19b59a52e030462d04a5549f02fc57215b4ca97771ec6b3a0d30a78603fdccd2b5091c44f6ac439d6c8be8bc539@44.239.129.39:3000,enode://7a45d086b9c82bd3677a76d36e003b9490066d56b612f33d05cb4d242212acd4e5cab4abbcb15a0df9aa499e41b4b4e868d82ba1c509c1990c9217dfe4607775@44.239.129.39:3001,enode://d8e37eeba79b2c52dcba6e396ff907f27a6a8f7db34528cb8636bc3271291657a01c5649bff53429cea8a23b03fac13a178813c34c6d17d14f7b810a988393b5@44.239.129.39:3002,enode://3f15b5ac22dea3e37a90cd9378cf0cd4ed9ea122851846c8108fcc7d2c7e709ea4a089cf3da93c0d3d3053250417cf0ea9ad9eff0aa77ff07d76b6cf267a2937@44.239.129.39:3003" \
    > opera.log 2>&1 &
```

**http** and **ws** must **not** be enabled on a server that stores wallet account.

These logs come from a demo validator. Look for peer networking and the IPC endpoint at startup. A read-only node does not need to unlock a validator key. The demo also starts HTTP and WebSocket servers. Do not enable them on a server that stores a wallet.

<figure><img src="../../.gitbook/assets/asasf.png" alt="The demo node applies the genesis state, starts peer networking and opens its IPC endpoint."><figcaption></figcaption></figure>

As the node syncs, look for `New block` entries with increasing indexes. The demo’s `New event emitted` lines come from its validator.

<figure><img src="../../.gitbook/assets/sagag.png" alt="The demo log switches to full sync and shows new blocks at indexes 2 and 3."><figcaption></figcaption></figure>

Wait for the node to catch up. In the [Opera console](become-a-validator.md#attach-to-opera-console), compare `vc.blockNumber` with a public RPC on the same network. `vc.syncing` alone is not enough: it returns `false` once the node is within 90 minutes of the latest block.

Then check that it is on the right chain. Choose a height a few blocks below the local one, and run this in the console of your node and in a second console. To open that one, run `./opera attach https://rpc.vinuchain.org`, or `./opera attach https://testnet-rpc.vinuchain.org` on testnet:

```
var b = vc.getBlock(<HEIGHT>); b.hash + " " + b.stateRoot
```

Both values have to match, and the local height must keep rising. On testnet, allow five minutes for that. An error such as `Cannot read property 'hash' of undefined` means that the node doesn't have that block yet: choose a lower height, or wait. If a value differs or the height stands still, [ask us](mailto:hello@vinuchain.org) before you turn the node into a validator.

A Read-Only Node can be upgraded into a [Validator](become-a-validator.md).
