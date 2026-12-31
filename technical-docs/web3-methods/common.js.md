# common.js

```
var Web3 = require('web3');
const { TESTNET_RPC } = require('./constants');

const web3 = new Web3(new Web3.providers.HttpProvider(TESTNET_RPC));

// Sending with a key that belongs to another account would spend that account's funds
const requireSender = () => {
  const { FROM_ADDRESS, PRIVATE_KEY } = process.env;
  if (!PRIVATE_KEY || !web3.utils.isAddress(FROM_ADDRESS)) {
    throw new Error('Set PRIVATE_KEY and a valid FROM_ADDRESS in .env.');
  }
  const signer = web3.eth.accounts.privateKeyToAccount(PRIVATE_KEY);
  if (signer.address !== web3.utils.toChecksumAddress(FROM_ADDRESS)) {
    throw new Error('PRIVATE_KEY does not match FROM_ADDRESS.');
  }
  return signer.address;
};

const signTransaction = async (tx, myContract, contractGas = false) => {
  const account = requireSender();

  const gas = await tx.estimateGas({ from: account });
  const gasPrice = await web3.eth.getGasPrice();
  const data = tx.encodeABI();
  const nonce = await web3.eth.getTransactionCount(account);

  var options = {
    data,
    gas,
    gasPrice,
    nonce,
    chainId: await web3.eth.getChainId() // matches the connected RPC (207 mainnet / 206 testnet)
  };

  if (contractGas) {
    options.to = myContract.options.address;
  }

  const signedTx = await web3.eth.accounts.signTransaction(options, process.env.PRIVATE_KEY);
  return web3.eth
    .sendSignedTransaction(signedTx.rawTransaction)
    .on('transactionHash', (hash) => console.log(`Transaction hash: ${hash}`));
};

module.exports = { signTransaction, requireSender };
```
