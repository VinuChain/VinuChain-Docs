---
description: JavaScript examples for VinuChain that use web3.js
---

# Web3 Methods

These pages show web3.js examples that run on VinuChain, an EVM-compatible chain secured by the Lachesis consensus algorithm.

## Examples and shared methods <a href="#user-content-common-methods" id="user-content-common-methods"></a>

| Page | What it shows |
| --- | --- |
| [gasprice.js](gasprice.js.md) | Read the gas price and fee history |
| [transfer.js](transfer.js.md) | Sign and send a VC transfer |
| [web3.eth.abi.js](web3.eth.abi.js.md) | Encode and decode parameters to ABI |
| [web3.eth.accounts.js](web3.eth.accounts.js.md) | Create accounts, sign and recover messages, encrypt keys, and manage a wallet |
| [web3.eth.contract.js](web3.eth.contract.js.md) | Deploy a contract, call its methods, and read its events |
| [web3.eth.iban.js](web3.eth.iban.js.md) | Convert wallet addresses from and to IBAN |
| [web3.eth.js](web3.eth.js.md) | Read blocks, balances, transactions, and logs |
| [web3.eth.net.js](web3.eth.net.js.md) | Read the network ID |
| [web3.eth.subscribe.js](web3.eth.subscribe.js.md) | Subscribe to contract events |
| [web3.eth.utils.js](web3.eth.utils.js.md) | Use the web3.js utility functions |
| [app.js](app.js.md) | List examples and run one by name |
| [common.js](common.js.md) | Estimate gas, sign locally, submit a testnet contract transaction, and return its receipt |
| [constants.js](constants.js.md) | Configure RPC endpoints, the Greeter contract, and event filters |
| [package.json](package.json.md) | Install the dependencies used by these examples |

## Create the files <a href="#user-content-build" id="user-content-build"></a>

Copy the code from each page into a new folder with this layout:

```
app.js
common.js
constants.js
package.json
scripts/
  gasprice.js
  transfer.js
  web3.eth.abi.js
  web3.eth.accounts.js
  web3.eth.contract.js
  web3.eth.iban.js
  web3.eth.js
  web3.eth.net.js
  web3.eth.subscribe.js
  web3.eth.utils.js
```

### Configure your local environment <a href="#user-content-configure-local-environment" id="user-content-configure-local-environment"></a>

Create a local `.env` file in the same folder. Never commit it, or any private key, wallet password, or funded-account credential: if you use Git, add `.env` to `.gitignore`. Use only a disposable test account and keep the values local:

```
FROM_ADDRESS=
PRIVATE_KEY=
TO_ADDRESS=
IBAN=
WALLET_PASSWORD=
```

Fill in the values that your example needs:

* `basic` and `batchRequest`: a valid wallet address in `FROM_ADDRESS`.
* The account examples (`createAccounts`, `signAndRecoverMessage`, `encryptAndDecrypt`, `wallets`): `PRIVATE_KEY` and `WALLET_PASSWORD`.
* The examples that send transactions: the `PRIVATE_KEY` of `FROM_ADDRESS`, with enough VC on the selected network for the transaction and its fees. Both transfer examples send 0.1 VC to `TO_ADDRESS` and pay the fees from `FROM_ADDRESS`. Use a nonzero recipient address that accepts a standard 21,000-gas transfer.
* `web3Iban`: a direct Ethereum IBAN, for example `XE09MLZLIYUR1FXAKQ7C5VNJVAB2ICGVZ1P`.

Then install the packages:

```
npm install
```

## Run an example <a href="#user-content-run" id="user-content-run"></a>

Run `node app.js` to list the examples, then add the name of the one you want:

```
node app.js gasPrices
```

### Sending transactions with node app.js <a href="#user-content-node-appjs" id="user-content-node-appjs"></a>

`transfer`, `transferWithParams`, `deploy`, and `updateProperties` send real transactions from `FROM_ADDRESS`. They use testnet by default. **Running `node app.js transferWithParams mainnet` spends 0.1 VC plus fees from your mainnet account.** `gasPrices` reads mainnet fees and sends nothing.

Stopping a command does not cancel a submitted transaction. If the command stops or times out, check the transaction hash on the [testnet](https://testnet.vinuexplorer.org/) or [mainnet](https://vinuexplorer.org/) explorer. If the connection drops before a hash appears, the node may still have accepted the transaction. Allow time for the explorer to update and check the recent transactions of `FROM_ADDRESS`. Wait until you know the outcome before retrying. Repeating a transfer could spend another 0.1 VC plus fees.

### Contract events and subscriptions

Before you run `updateProperties`, `getEvents`, `batchRequest`, `getPastLogs`, or the subscribe example, run `node app.js deploy` and copy the address it prints into `CONTRACT_ADDRESS` in `constants.js`. `batchRequest` reads the greeting and account balance. `updateProperties` emits the event that `getEvents`, `getPastLogs`, and the subscribe example read.

The subscription shows only new events. Start it in one terminal and wait for the subscription ID.

```
node scripts/web3.eth.subscribe.js
```

Leave the subscription running, then run `node app.js updateProperties` in another terminal.
