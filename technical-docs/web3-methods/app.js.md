# app.js

```
require('dotenv').config();

const { basic, getPastLogs } = require('./scripts/web3.eth');
const { gasPrices } = require('./scripts/gasprice');
const { transfer, transferWithParams } = require('./scripts/transfer');
const { web3ABI } = require('./scripts/web3.eth.abi');
const {
  createAccounts,
  signAndRecoverMessage,
  encryptAndDecrypt,
  wallets
} = require('./scripts/web3.eth.accounts');
const {
  deploy,
  getEvents,
  updateProperties,
  batchRequest
} = require('./scripts/web3.eth.contract');
const { web3Iban } = require('./scripts/web3.eth.iban');
const { web3Utils } = require('./scripts/web3.eth.utils');
const { web3NetGetId } = require('./scripts/web3.eth.net');

const examples = {
  // Gas price data
  gasPrices,

  // Transfers: both send a real transaction, on testnet by default
  transfer,
  transferWithParams: () => transferWithParams(process.argv[3] === 'mainnet'),

  // web3.eth
  basic,
  getPastLogs,

  // web3.eth.Contract: deploy and updateProperties send testnet transactions
  deploy,
  updateProperties,
  getEvents,
  batchRequest,

  // web3.eth.accounts
  createAccounts,
  signAndRecoverMessage,
  encryptAndDecrypt,
  wallets,

  // web3.eth.Iban
  web3Iban,

  // web3.eth.abi
  web3ABI,

  // web3.utils
  web3Utils,

  // web3.eth.net
  web3NetGetId
};

const run = async () => {
  const name = process.argv[2];
  if (!Object.keys(examples).includes(name)) {
    console.log('Usage: node app.js <example>\n');
    console.log(Object.keys(examples).join('\n'));
    return;
  }
  await examples[name]();
};

run().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
```
