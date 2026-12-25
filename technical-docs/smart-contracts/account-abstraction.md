# Account Abstraction (ERC-4337)

[ERC-4337](https://eips.ethereum.org/EIPS/eip-4337) account abstraction lets users
transact through smart-contract accounts: paying gas via paymasters, batching calls,
or using custom signature schemes. The EntryPoint uses its canonical, cross-chain
address, so existing tooling (account SDKs, bundler clients, paymaster services)
works with it. The account factory has its own address on VinuChain, so pass
that address to your SDK.

## Availability

| Network | Chain ID | ERC-4337 | Notes |
| --------- | ---------- | ---------- | --- |
| Mainnet | 207 | **Not yet** | The contracts are not deployed (`eth_getCode` = `0x`, checked 2026-12-26). |
| Testnet | 206 | **Live** | EntryPoint v0.7 (16,035 bytes) and SimpleAccountFactory (2,288 bytes) deployed. |

Mainnet has been ready for it since the [ELEMONT upgrade](../vinuchain-mainnet/elemont-upgrade.md):
the canonical
[Arachnid deterministic-deployment proxy](https://github.com/Arachnid/deterministic-deployment-proxy)
transaction is allowlisted, so the EntryPoint can be placed at its canonical address.
What remains is to deploy the proxy, the EntryPoint and the factory.

Check before you build against mainnet:

```bash
curl -s -X POST https://rpc.vinuchain.org -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","method":"eth_getCode","params":["0x0000000071727De22E5E9d8BAf0edAc6f37da032","latest"],"id":1}'
# "0x" means the EntryPoint is not deployed on mainnet yet.
```

## Contract addresses

| Contract | Address |
| ---------- | --------- |
| EntryPoint v0.7 | `0x0000000071727De22E5E9d8BAf0edAc6f37da032` |
| SimpleAccountFactory | `0x27e13cC69A1d0cb6205153f89Be711B1872CfFd6` |

The EntryPoint lives at the same canonical address used on Ethereum and other EVM
chains. It is deployed deterministically through the Arachnid
deterministic-deployment proxy at
`0x4e59b44847b379578588920cA78FbF26c0B4956C`, so the address is identical
everywhere the proxy exists.

The `SimpleAccountFactory` address is specific to VinuChain. SDKs default to a
different factory that is not deployed here, so set this one explicitly.

## Bundlers

A public ERC-4337 bundler (Skandha) is available on testnet:

```
https://bundler-testnet.vinuexplorer.org/rpc
```

It exposes the standard bundler RPC methods. Confirm the supported EntryPoint
before submitting:

```bash
curl -s -X POST https://bundler-testnet.vinuexplorer.org/rpc \
  -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"eth_supportedEntryPoints","params":[]}'
# -> ["0x0000000071727De22E5E9d8BAf0edAc6f37da032"]
```

A bundler is simply an ERC-4337-aware relayer pointed at a node's RPC. No
bundler can submit UserOperations on mainnet until the EntryPoint is deployed
there.

## Submitting a UserOperation

The flow is the standard ERC-4337 flow — nothing VinuChain-specific:

1. Compute your smart-account address from the `SimpleAccountFactory` (or your
   chosen factory) and fund it, or attach a paymaster.
2. Build and sign a `UserOperation` for EntryPoint v0.7.
3. Send it to a bundler with `eth_sendUserOperation`, passing the EntryPoint
   address as the second parameter.
4. Poll `eth_getUserOperationReceipt` for inclusion.

```bash
curl -s -X POST <bundler-endpoint> \
  -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"eth_sendUserOperation",
       "params":[<userOp>, "0x0000000071727De22E5E9d8BAf0edAc6f37da032"]}'
```

SDKs such as [permissionless.js](https://docs.pimlico.io/permissionless),
[userop.js](https://github.com/stackup-wallet/userop.js), and the
[aa-sdk](https://accountkit.alchemy.com/) can be pointed at the VinuChain
testnet RPC (`https://testnet-rpc.vinuchain.org`) and a bundler endpoint.

## Exploring UserOperations

Indexed UserOperations are available through the VinuExplorer account-abstraction
API, for example (testnet):

```
https://testnet.vinuexplorer.org/api/v2/proxy/account-abstraction/operations
```

The mainnet explorer at [vinuexplorer.org](https://vinuexplorer.org) surfaces the
same account-abstraction views.

## How it works at the protocol level

ERC-4337 runs entirely in contracts. The one thing it needs from the chain is a way
to place the EntryPoint at its canonical CREATE2 address. The Arachnid
deterministic-deployer transaction is pre-EIP-155 (chain-id-less). A node only
admits such transactions over RPC when started with the
`--rpc.allow-unprotected-txs` flag, which is **refused on mainnet (NetworkID
207)** by a node-level guard. To still allow the canonical deployment, mainnet
admits **only the single canonical Arachnid deployer transaction** (pinned by
exact transaction hash) so the EntryPoint can be placed at its canonical
address without otherwise relaxing replay protection.

Separately, **EIP-7702 set-code transactions** (Prague) are active on both networks.
They let an ordinary wallet address delegate to contract code. ERC-4337 does not need them.
