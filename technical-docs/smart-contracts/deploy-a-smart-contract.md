# Deploy a Smart Contract

VinuChain is a full EVM-compatible chain. Smart contracts written in Solidity
deploy and run on VinuChain mainnet (chain 207) as they do on Ethereum, except
for the blob features listed below.

Deploying a smart contract involves sending a VinuChain transaction containing
your compiled bytecode with no recipient address. You need VC to cover gas fees.

**Mainnet** (chain 207, `https://rpc.vinuchain.org`) is the primary deployment
target. **Testnet** (chain 206, `https://testnet-rpc.vinuchain.org`) is available
for testing before mainnet deployment; request testnet VC in the
[VinuChain Discord](https://discord.gg/vinu).

## EVM target support

**Both networks** support the full ELEMONT EVM feature set today. Mainnet
activated Shanghai, Cancun and Prague across successive epoch seals during the
[ELEMONT upgrade](../vinuchain-mainnet/chain-upgrade-guide.md) on 2026-08-29. You
can confirm the active set at any time with `vc_getRules` → `Upgrades`.

Once active on a network, you can use:

* `evmVersion: "cancun"` or `"prague"` in your Solidity/Hardhat compiler config
* `PUSH0` (EIP-3855), transient storage `TLOAD`/`TSTORE` (EIP-1153), and `MCOPY`
  (EIP-5656)
* EIP-7702 set-code transactions for smart-account delegation
* ERC-4337 account abstraction via the canonical EntryPoint v0.7
  (`0x0000000071727De22E5E9d8BAf0edAc6f37da032`) — **deployed on testnet only**;
  the EntryPoint has not yet been placed on mainnet. See
  [Account Abstraction](./account-abstraction.md).

VinuChain implements **selected (non-blob) Cancun**: EIP-4844 blob transactions
and the `BLOBBASEFEE` opcode (EIP-7516) are **not** supported. Avoid relying on
`block.blobbasefee` or blob-carrying transactions in your contracts.

Both networks also include the EIP-2537 BLS12-381 precompiles (`VinuBLS12381`)
and the P256VERIFY precompile, EIP-7212 (`VinuLatestEVM`). Check the active set
on either network with `vc_getRules`.

## **Requirements**

* Bytecode (compiled code) of your smart contract
* VC for gas costs (mainnet VC for mainnet deployment; testnet VC requested in the [VinuChain Discord](https://discord.gg/vinu) for testing)
* Deployment script or plugin (Hardhat, Foundry, Remix, etc.)
* Access to a VinuChain node — use the public RPC endpoints or run your own node

## Example of smart contract deployment

### Deployment using Hardhat

A minimal [Hardhat](https://hardhat.org/) setup for VinuChain:

```bash
mkdir my-contract && cd my-contract
npm init -y
npm install --save-dev hardhat@2 @nomicfoundation/hardhat-toolbox@5
npx hardhat init   # choose "Create a JavaScript project"
```

(The walkthrough below uses Hardhat 2. Hardhat 3 changes both the init
command — `npx hardhat --init` — and the config format; if you use
Hardhat 3, follow the [Hardhat docs](https://hardhat.org/docs) for project
setup and add the two VinuChain networks with the same URLs and chain IDs
shown here.)

Configure the VinuChain networks in `hardhat.config.js`:

```js
require("@nomicfoundation/hardhat-toolbox");

module.exports = {
  solidity: "0.8.24",
  networks: {
    vinuchainTestnet: {
      url: "https://testnet-rpc.vinuchain.org",
      chainId: 206,
      accounts: [process.env.DEPLOYER_PRIVATE_KEY].filter(Boolean),
    },
    vinuchain: {
      url: "https://rpc.vinuchain.org",
      chainId: 207,
      accounts: [process.env.DEPLOYER_PRIVATE_KEY].filter(Boolean),
    },
  },
};
```

Never hardcode your private key — export it as an environment variable
(`export DEPLOYER_PRIVATE_KEY=0x...`) or use a secret manager.

Add a minimal contract at `contracts/Greeter.sol` (the template's own sample
contract and Ignition modules work too; this walkthrough is self-contained):

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract Greeter {
    string public greeting = "Hello, VinuChain!";
}
```

…and a deploy script at `scripts/deploy.js`:

```js
const hre = require("hardhat");

async function main() {
  const greeter = await hre.ethers.deployContract("Greeter");
  await greeter.waitForDeployment();
  console.log(`Greeter deployed to ${greeter.target}`);
}

main().catch((e) => { console.error(e); process.exitCode = 1; });
```

Deploy it to testnet:

```bash
npx hardhat run scripts/deploy.js --network vinuchainTestnet
```

Once it confirms, look the contract address up on the testnet explorer at
[testnet.vinuexplorer.org](https://testnet.vinuexplorer.org) (for mainnet
deployments, use [vinuexplorer.org](https://vinuexplorer.org)).

### Deployment using Remix

To deploy a smart contract using **Remix** on the **VinuChain Testnet**, follow these steps:

1. Connect your Metamask wallet to the VinuChain Testnet.
2. In the Environment option, select 'Injected Provider - Metamask.'
3. Check that Remix shows network **206**, the VinuChain Testnet (mainnet is **207**). It comes from the network selected in Metamask.
4. Deploy the contract and confirm the transaction in Metamask.

## **Additional resources**

* [Compiling](https://ethereum.org/en/developers/docs/smart-contracts/compiling/)
* [Deploying a smart contract on Ethereum](https://ethereum.org/en/developers/tutorials/deploying-your-first-smart-contract/)

## **Tools**

* [Hardhat](https://hardhat.org/): compile, test, debug and deploy contracts from your computer.
* [Remix](https://remix.ethereum.org/): write, compile, debug and deploy Solidity in your browser.
* [Solidity](https://docs.soliditylang.org/): the contract language's documentation.
* [OpenZeppelin](https://github.com/OpenZeppelin/openzeppelin-contracts): a library of reusable contracts.
* [thirdweb](https://thirdweb.com/): tools to connect apps and games to a network.
