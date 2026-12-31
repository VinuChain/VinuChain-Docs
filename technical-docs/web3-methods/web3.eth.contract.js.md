---
description: Interact with smart contracts on the blockchain
---

# web3.eth.contract.js

```
var Web3 = require('web3');
const { signTransaction, requireSender } = require('../common');
const { TESTNET_RPC, ABI, CONTRACT_ADDRESS, BYTE_CODE } = require('../constants');

const web3 = new Web3(new Web3.providers.HttpProvider(TESTNET_RPC));

var myContract = new web3.eth.Contract(ABI, CONTRACT_ADDRESS);

const firstMessage = 'Hello, Hardhat!';

const deploy = async () => {
  let deployContract = new web3.eth.Contract(ABI);

  let payload = {
    data: BYTE_CODE,
    arguments: ['Hello!']
  };

  const tx = deployContract.deploy(payload);

  const receipt = await signTransaction(tx);
  console.log(`Contract address: ${receipt.contractAddress}`);
};

const updateProperties = async () => {
  web3.eth.defaultAccount = requireSender();
  console.log('Setting the default account: ', web3.eth.defaultAccount);

  let message = await myContract.methods.greet().call();
  console.log('Using method.call() to get value: ', message);

  const messageToUpdate =
    message === firstMessage ? 'Hello, Hardhat again!' : firstMessage;

  console.log('Signing and sending setGreeting()');

  const tx = myContract.methods.setGreeting(messageToUpdate);

  await signTransaction(tx, myContract, true);

  console.log(`New data value: ${await myContract.methods.greet().call()}`);
};

const getEvents = async () => {
  const events = await myContract.getPastEvents(
    'UpdateGreeting',
    {
      // VinuChain public RPCs reject a filtered eth_getLogs spanning more than
      // 100,000 blocks (only 100 blocks with no address/topics filter), so a
      // fromBlock: 0 scan fails with -32000 'too wide blocks range'. Leave
      // headroom: 'latest' advances between this call and the getLogs call.
      fromBlock: (await web3.eth.getBlockNumber()) - 99000,
      toBlock: 'latest'
    }
  );

  if (!events.length) console.log('No UpdateGreeting events found.');
  for (const event of events) {
    console.log('Event Blocknumber: ', event.blockNumber);
    console.log('Event Data: ' + event.returnValues.greeting);
  }
  return events;
};

const batchRequest = async () => {
  const batch = new web3.BatchRequest();
  const request = (build) =>
    new Promise((resolve, reject) => {
      batch.add(
        build((error, result) => (error ? reject(error) : resolve(result)))
      );
    });

  const from = process.env.FROM_ADDRESS;
  const balance = request((cb) =>
    web3.eth.getBalance.request(from, 'latest', cb)
  );
  const greeting = request((cb) =>
    myContract.methods.greet().call.request({ from }, cb)
  );

  batch.execute();
  const [wei, message] = await Promise.all([balance, greeting]);
  console.log('Balance (VC):', web3.utils.fromWei(wei, 'ether'));
  console.log('Greeting:', message);
  return { wei, message };
};

module.exports = { deploy, updateProperties, getEvents, batchRequest };
```
