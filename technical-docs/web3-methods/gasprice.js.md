---
description: Gas price and fee history
---

# gasprice.js

```
var Web3 = require('web3');

const { MAINNET_RPC } = require('../constants');

var web3 = new Web3(MAINNET_RPC);

const historicalBlocks = 4;

const hexToDecimal = (hex) => parseInt(hex, 16);
const weiToGwei = (price) =>
  parseFloat(web3.utils.fromWei(String(price), 'gwei'));
function avg(arr) {
  const sum = arr.reduce((a, v) => a + v);
  return Math.round(sum / arr.length);
}

const gasPrices = async () => {
  const [gasPrice, feeHistory, block] = await Promise.all([
    web3.eth.getGasPrice(),
    web3.eth.getFeeHistory(historicalBlocks, 'pending', [1, 50, 99]),
    web3.eth.getBlock('pending')
  ]);

  console.log('Gas price (Gwei):', weiToGwei(gasPrice));
  console.log('Before formatting:', feeHistory);

  const blocks = formatFeeHistory(feeHistory);
  console.log('Blocks:', blocks);
  if (!blocks.length) throw new Error('No fee history returned.');

  const baseFee = Number(block.baseFeePerGas);
  const estimate = (index) =>
    weiToGwei(baseFee + avg(blocks.map((b) => b.priorityFeePerGas[index])));

  console.log('Manual estimate (Gwei):', {
    slow: estimate(0),
    average: estimate(1),
    fast: estimate(2)
  });
};

function formatFeeHistory(result) {
  const oldestBlock = hexToDecimal(result.oldestBlock);
  const reward = result.reward || [];
  const blocks = [];
  for (let index = 0; index < reward.length; index++) {
    blocks.push({
      block: oldestBlock + index,
      baseFeePerGas: Number(result.baseFeePerGas[index]),
      gasUsedRatio: result.gasUsedRatio[index],
      priorityFeePerGas: reward[index].map((x) => Number(x))
    });
  }
  return blocks;
}

module.exports = { gasPrices };
```
