---
description: Transactions and signatures
---

# transfer.js

```
var Web3 = require('web3');

const { MAINNET_RPC, TESTNET_RPC } = require('../constants');
const { requireSender } = require('../common');

var web3 = new Web3(TESTNET_RPC);

const requireRecipient = () => {
  const to = process.env.TO_ADDRESS;
  if (!web3.utils.isAddress(to) || /^(0x)?0{40}$/i.test(to)) {
    throw new Error('Set TO_ADDRESS to a valid nonzero recipient.');
  }
  return to;
};

const transfer = async () => {
  const address = requireSender();
  const to = requireRecipient();
  let balance = await web3.eth.getBalance(address);

  console.log(`Get balance of ${address} in Wei: `, balance);

  console.log(
    `Get balance of ${address} in VC: `,
    web3.utils.fromWei(balance, 'ether')
  );

  const gasPrice = await web3.eth.getGasPrice();

  const transaction = {
    to,
    value: web3.utils.toWei('0.1', 'ether'),
    gas: 21000,
    gasPrice
  };

  const signedTx = await web3.eth.accounts.signTransaction(
    transaction,
    process.env.PRIVATE_KEY
  );

  // The hash prints on submission; the receipt arrives once the transaction is mined
  return web3.eth
    .sendSignedTransaction(signedTx.rawTransaction)
    .on('transactionHash', (hash) =>
      console.log(`Submitted: https://testnet.vinuexplorer.org/tx/${hash}`)
    );
};

const transferWithParams = async (mainnet = false) => {
  const address = requireSender();
  const to = requireRecipient();
  let RPC, chainId;
  let URL;

  if (mainnet) {
    RPC = MAINNET_RPC;
    chainId = 207;
    URL = 'https://vinuexplorer.org/tx/';
  } else {
    RPC = TESTNET_RPC;
    chainId = 206;
    URL = 'https://testnet.vinuexplorer.org/tx/';
  }

  var testWeb3 = new Web3(RPC);

  var nonceVal = await testWeb3.eth.getTransactionCount(address);

  // Change maxFeePerGas and maxPriorityFeePerGas as per the current gas prices
  var transaction = {
    to,
    from: address,
    nonce: nonceVal,
    value: testWeb3.utils.toHex(testWeb3.utils.toWei('0.1', 'ether')),
    gas: testWeb3.utils.toHex(21000),
    maxFeePerGas: '0x174876E800', // 100 Gwei
    maxPriorityFeePerGas: '0xBA43B7400', // 50 Gwei
    chainId
  };

  const signedTx = await testWeb3.eth.accounts.signTransaction(
    transaction,
    process.env.PRIVATE_KEY
  );

  return testWeb3.eth
    .sendSignedTransaction(signedTx.rawTransaction)
    .on('transactionHash', (hash) => console.log(`Submitted: ${URL}${hash}`));
};

module.exports = { transfer, transferWithParams };
```
