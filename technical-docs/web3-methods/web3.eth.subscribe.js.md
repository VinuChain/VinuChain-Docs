---
description: Subscribe to specific events in the blockchain
---

# web3.eth.subscribe.js

```
var Web3 = require('web3');

const { RPC2, CONTRACT_ADDRESS, TOPIC0 } = require('../constants');

const localProvider = new Web3.providers.WebsocketProvider(RPC2);
const web3 = new Web3(localProvider);

let options = {
  address: CONTRACT_ADDRESS,
  topics: [TOPIC0]
};

const web3Subscribe = () => {
  web3.eth
    .subscribe('logs', options)
    .on('connected', function (subscriptionId) {
      console.log(subscriptionId);
    })
    .on('data', function (log) {
      console.log(log);
    })
    .on('error', console.error);
};

web3Subscribe();
```
