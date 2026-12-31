---
description: How to become a Validator / Install Node
---

# Install Validator Node

## Validator Parameters

*   Minimum Staking Size:

    <pre><code><strong>200,000 VC
    </strong></code></pre>
*   Maximum Validator Size:

    ```
    16x the self-stake amount (total stake; i.e. up to 15x the self-stake in delegations on top of it)
    ```
*   Minimum Hardware Requirements: see [Node Specifications](read-only-node.md#node-specifications).
*   Unlock / withdrawal period (from when you undelegate; both must elapse):

    ```
    Validator self-stake: 180 epochs and 3 days.
    Delegations to the validator: 6 epochs and 1 day.
    ```
*   Rewards:

    ```
    Block rewards from self-stake + 15% of delegators' rewards.
    APY varies based on staked %.
    ```

## Validators

After installing a [Read-Only Node](read-only-node.md), create a wallet to sign the registration transaction. You can create the wallet before funding it. You need the minimum stake when you register the validator on-chain.

A validator is a network participant responsible for confirming and validating transactions, producing new blocks, and securing the network's consensus protocol.

## Create a validator wallet

The node is now running and syncing the network in your current console, so you need to open up a new console window, connect via **SSH** to the server and enter the following commands to **create a validator wallet:**

```
# Create validator wallet, in the datadir your node runs with
(validator)$ cd VinuChain/build
(validator)$ ./opera account new --datadir ./datadir
```

After entering the command, you will get prompted to enter a password for the account (= wallet) — use a strong one! You can e.g. use a password manager to generate a 20+ digit password to secure your wallet. It will look something like this:

<figure><img src="../../.gitbook/assets/gdhdsf.png" alt="Opera prompts for a password and displays the new wallet address and keystore location."><figcaption></figcaption></figure>

NEVER share your private key or keystore with anyone!

### **Fund your validator wallet**

The next step is to fund your validator wallet with enough VC to become a validator. That means you need to have at least **200,000 VC** in the wallet you just created (send a little more to cover transaction fees). After successfully sending the VC to your newly created Opera wallet, you can **register your validator via the SFC Smart Contract.**

Make sure you wait for your node to be fully synced, otherwise your VC will not show up in your wallet!

## Create a new validator key

We have to create validator private key to sign consensus messages with. It can be done only using **go-opera**

```
(validator)$ ./opera validator new --datadir ./datadir
```

<figure><img src="../../.gitbook/assets/asdasdas.png" alt="Opera generates a validator key and displays the public key and key file location."><figcaption></figcaption></figure>

Follow the prompts and supply the password, the output is as follows:

```
Your new key was generated

Public key: 0xPubkey
Path of the secret key file:

- You can share your public key with anyone. Others need it to validate
messages from you.
- You must NEVER share the secret key with anyone! The key controls
access to your validator!
- You must BACKUP your key file! Without the key, it's impossible to
operate the validator!
- You must REMEMBER your password! Without the password, it's
impossible to decrypt the key!
```

## Create your validator via the SFC

You should wait for your node to sync to the latest block of the network before proceeding.

### Attach to Opera console

To proceed, open up the console where you entered the commands to create the validator wallet previously and attach to the Opera node console:

```
# Attach to opera console
(validator)$ ./opera attach --datadir ./datadir
```

By doing so, you will get a JavaScript console where you can directly interact with the Opera node and e.g. send transactions (which you will do in a moment):

<figure><img src="../../.gitbook/assets/asdasdass.png" alt="The Lachesis JavaScript console opens with the node version, block number and available modules."><figcaption></figcaption></figure>

### Initialize SFC

Fetch the current SFC ABI from the authoritative contract registry ([VinuChain/Vinuchain-Lists](https://github.com/VinuChain/Vinuchain-Lists)) and build a console script — run this on the host shell:

```bash
curl -L "https://raw.githubusercontent.com/VinuChain/Vinuchain-Lists/refs/heads/main/contracts/vinuchain/SFC_abi.json" -o "$HOME/SFC_abi.json"

python3 - <<'PY'
import json, os
home = os.path.expanduser("~")
abi = json.load(open(os.path.join(home, "SFC_abi.json")))
js = "var abi = " + json.dumps(abi) + ";\n"
js += 'var sfcc = web3.vc.contract(abi).at("0xFC00FACE00000000000000000000000000000000");\n'
js += 'console.log("SFC ABI loaded. Use sfcc.functionName(...)");\n'
path = os.path.join(home, "sfc_console.js")
open(path, "w").write(js)
print('Now run in the Opera console:  loadScript("%s")' % path)
PY
```

(The script lands under your home directory rather than world-writable `/tmp`, so another local user cannot swap it before you load it.)

then **load it inside the Opera console** by pasting the `loadScript` line the script printed (this initializes both `abi` and the `sfcc` contract object in one step):

```
loadScript("/home/YOUR_USER/sfc_console.js")
```

After loading the script, you can now interact with the network's SFC. The registry ABI tracks the deployed bytecode across SFC patch upgrades — always re-fetch it rather than pasting an ABI from an old guide or pastebin (stale ABIs are missing newer functions such as `reactivateValidator`).

### Sanity check

Enter the following command to check that everything works as expected:

```
// Sanity check
sfcc.lastValidatorID() 
// if everything is all right, will return a non-zero value
```

A nonzero ID confirms the call worked. The screenshot shows a different query on the same contract, `sfcc.getValidator(1)`.

<figure><img src="../../.gitbook/assets/svsdb.png" alt="The console lists the stake and address for validator 1."><figcaption></figcaption></figure>

### Get your validator ID

Next, try to get your `ValidatorID` from the SFC using your previously generated validator wallet address:

```
sfcc.getValidatorID("VALIDATOR_WALLET_ADDRESS")
```

* Use quotes for "VALIDATOR\_WALLET\_ADDRESS".

This should return **0**, as you are not registered as a validator yet:

<figure><img src="../../.gitbook/assets/nndbd.png" alt="Before registration, getValidatorID returns 0."><figcaption></figcaption></figure>

### Unlock validator wallet

Next, unlock your validator wallet to be able to execute the registration transaction (make sure to use the password you set before).

Note that, you can perform this step (unlockAccount + createValidator) in a separate machine (different from the machine you'll run your validator node), or it'd be even more secure if you use hardware wallet to do it.

```
personal.unlockAccount("VALIDATOR_WALLET_ADDRESS", "PASSWORD", 300)
```

The unlock fails on a node with `--http` or `--ws`, unless `--allow-insecure-unlock` is set. Do not set it: use a node without `--http` and `--ws`.

* Use quotes for "VALIDATOR\_WALLET\_ADDRESS" and "PASSWORD".

This will return “**true**” if unlocking the wallet was successful:

<figure><img src="../../.gitbook/assets/ldalal.png" alt="The console returns true after unlocking the account."><figcaption></figcaption></figure>

### Register your validator

Before you register, check the minimum self-stake in wei with `sfcc.minSelfStake()`. The `value` field of `createValidator` takes wei. The example uses `web3.toWei` to convert 200,000 VC to wei.

**Do not copy the commands or amounts in the old screenshots below.** The registration screenshot shows conflicting amounts, and the receipt screenshot uses `ftm` instead of `vc`. Use the commands in the text.

{% hint style="danger" %}
**Your validator pubkey must be exactly 66 bytes:** `0xc0` (the secp256k1 type byte) followed by an uncompressed key (`0x04` + 32-byte X + 32-byte Y). As a hex string that is `0x` plus **132 characters**, and it always begins `0xc004`.

Paste the `Public key:` value from the `opera validator new` output verbatim. The SFC contract rejects any other length with `"invalid pubkey length"` and any other first byte with `"invalid pubkey type"`, but it does not check the rest. A wrong key that passes still locks your stake, and your validator **will never earn rewards**.

```bash
# check before you register: must print "66 bytes" and "c004"
(validator)$ PK=0xYOUR_PUBKEY
(validator)$ echo -n "${PK#0x}" | wc -c | awk '{print $1/2" bytes"}'
(validator)$ echo "${PK:2:4}"
```
{% endhint %}

Then send the `createValidator` transaction to register your validator:

```
tx = sfcc.createValidator("0xYOUR_PUBKEY", {from:"0xYOUR_ADDRESS", value:
web3.toWei("200000.0", "vc")}) // 200000.0 VC
```

* Use quotes for "0xYOUR\_PUBKEY" and "0xYOUR\_ADDRESS".
* `0xYOUR_ADDRESS` is the address of the validator wallet you created above.

<figure><img src="../../.gitbook/assets/bbadaa.png" alt="The registration command returns a transaction hash."><figcaption></figcaption></figure>

### Check your registration transaction

Make sure to check your registration transaction (could take a few moments to be confirmed):

```
vc.getTransactionReceipt(tx)
```

Look for the **status: “0x1”** at the bottom, which means the transaction was successful:

<figure><img src="../../.gitbook/assets/bbabdba.png" alt="The receipt for a successful registration shows status 0x1."><figcaption></figcaption></figure>

You can also copy the `transactionHash` and go to [VinuExplorer](https://vinuexplorer.org) to check your transaction there:

> https://vinuexplorer.org/tx/\[YOURTX]

The screenshot shows an older explorer, so the current page looks different. Check that the status is **Success**:

<figure><img src="../../.gitbook/assets/bjkdbgjk.png" alt="An older explorer page shows Success for the example createValidator transaction."><figcaption></figcaption></figure>

### Check your validator ID

Finally, execute the following command again to check your `validatorID`:

```
sfcc.getValidatorID("VALIDATOR_WALLET_ADDRESS")
```

It should now return something other than “**0**”:

<figure><img src="../../.gitbook/assets/ubsbjs.png" alt="After registration, getValidatorID returns 4 for this example wallet."><figcaption></figcaption></figure>

Congratulations, you are now a VinuChain validator!

Close the Opera console window by typing “exit”.

## Run your VinuChain validator node

### Restart your node in validator mode

Now **restart your node in validator mode**.

Make sure your node is already synced to the latest block in read mode, and it's synced in --syncmode full.

* Stop the opera process (read mode):

```
pgrep -af opera        # find the line of this node, the first number is its PID
kill -INT <PID>
```

Do not use `pkill` or `killall`: they stop every opera process on the host. Wait until this process has exited.

* Create an **empty file** and paste **validator node password** into it.

Then head back to the console window where you started your node with the following command:

**Mainnet:**

```
nohup ./opera --port 3000 --nat extip:YOUR_PUBLIC_IPV4 \
    --datadir ./datadir \
    --bootnodes "enode://678f242c2d60ed433c23bba0f9ea00982ea9bc5eb1d7f91337c23ccec5f41c9634705fa79994ba8f62ee893574451631a10f694cfa684f75524de79a7e50f890@54.244.138.80:3000,enode://e0d777bf4ef6318a748ffbd2c58d3b664f5132a02d711567a6df378504c49edbc3145b8f0105ea100988bd1bb57ac574a783d255b2b57abd65a5f0ae13954e77@35.161.54.139:3000,enode://0281626c7d7fc8696300688cbb19f3781aabd981d74cd16f3f5cd7885a32da4d1d9d64afbb2416b93654935a3088afbe1a4a05d823ff2146e5d1d0c2cbdeca46@188.165.195.122:3000" \
    --validator.id ID \
    --validator.pubkey VALIDATOR_PUBKEY \
    --validator.password PATH_TO_PASSWORDFILE > validator.log 2>&1 &
```

**Testnet:**

```
nohup ./opera --port 3000 --nat extip:YOUR_PUBLIC_IPV4 \
    --datadir ./datadir \
    --bootnodes "enode://e2a95c1b8d85b018b8e88133bec342801b42e19b59a52e030462d04a5549f02fc57215b4ca97771ec6b3a0d30a78603fdccd2b5091c44f6ac439d6c8be8bc539@44.239.129.39:3000,enode://7a45d086b9c82bd3677a76d36e003b9490066d56b612f33d05cb4d242212acd4e5cab4abbcb15a0df9aa499e41b4b4e868d82ba1c509c1990c9217dfe4607775@44.239.129.39:3001,enode://d8e37eeba79b2c52dcba6e396ff907f27a6a8f7db34528cb8636bc3271291657a01c5649bff53429cea8a23b03fac13a178813c34c6d17d14f7b810a988393b5@44.239.129.39:3002,enode://3f15b5ac22dea3e37a90cd9378cf0cd4ed9ea122851846c8108fcc7d2c7e709ea4a089cf3da93c0d3d3053250417cf0ea9ad9eff0aa77ff07d76b6cf267a2937@44.239.129.39:3003" \
    --validator.id ID \
    --validator.pubkey VALIDATOR_PUBKEY \
    --validator.password PATH_TO_PASSWORDFILE > validator.log 2>&1 &
```

* You must replace `YOUR_PUBLIC_IPV4` & `ID` & `VALIDATOR_PUBKEY` & `PATH_TO_PASSWORDFILE` variables with your own values.

## Update validator info

### Name & Logo

If you'd like to set up a Name and logo for your node, please go to [update-validator-info.md](update-validator-info.md "mention")
