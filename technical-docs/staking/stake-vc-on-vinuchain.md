---
description: Stake on VinuChain
---

# Stake VC on VinuChain

VinuChain uses a proof-of-stake consensus algorithm to validate transactions and secure the network. You can participate by staking your VC. In exchange, you are rewarded with VC tokens or zero gas transactions.

To stake, you do not need any dedicated special hardware or device. You can do it directly from your phone or PC. Staked tokens move from your wallet to the SFC staking contract, and only your wallet can withdraw them. Withdrawing takes 1 day and 6 epochs, [unlocking early](faq-staking.md#can-i-unlock-my-delegation-before-the-lock-up-period-ends) costs a penalty, and you can [lose stake](faq-staking.md#can-i-lose-my-tokens-when-staking) if your validator is slashed.

## Staking parameters <a href="#staking-parameters" id="staking-parameters"></a>

* Minimum amount: 0.01 VC (the SFC's `minDelegation()`).
* Minimum lock-up period: none required - unlocked stake earns the base reward rate. If you do lock up, the SFC requires a duration of at least 14 days.
* Maximum lock-up period: 365 days, earning the maximum reward rate.
* Unbonding time (time between unstaking and funds becoming available): 1 day and 6 epochs (both must elapse).
* Delegation fee: The network has set a fixed fee of 15% on staking rewards paid from stakers to validators for running their nodes. See [Stake for APY](overview.md#stake-for-apy-delegating) for an example.
* Payback: You can also stake separately to get gas fee refunds instead of rewards. See [Stake for Payback](overview.md#stake-for-payback-zero-gas-fee-transactions) for the quota and `stakeFor` rules. The contract owner can change the [minimum stake](../smart-contracts/feeless-transactions.md#the-minimum-stake).

## How to Stake <a href="#how-to-stake" id="how-to-stake"></a>

You can stake on the [VinuChain staking app](https://vinuchain.org/staking).

### Reading epoch data <a href="#reading-epoch-data" id="reading-epoch-data"></a>

The per-epoch values in the formulas below (`epochDuration`, `totalBaseRewardWeight`) come from
the epoch snapshot held on-chain by the SFC staking contract at
`0xFC00FACE00000000000000000000000000000000`. Read the current epoch number first, then that
epoch's snapshot:

```bash
# current epoch
curl -s -X POST https://rpc.vinuchain.org -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","method":"eth_currentEpoch","params":[],"id":1}'

# snapshot for a sealed epoch (replace the padded epoch number)
curl -s -X POST https://rpc.vinuchain.org -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","method":"eth_call","params":[{"to":"0xFC00FACE00000000000000000000000000000000","data":"0x39b80c000000000000000000000000000000000000000000000000000000000000001e91"},"latest"],"id":1}'
```

`getEpochSnapshot(uint256)` (selector `0x39b80c00`) returns the epoch's end time, fee, and
`totalBaseRewardWeight`. Query a **sealed** epoch (one below the current one) — the in-progress
epoch has no final snapshot yet. A mainnet epoch seals at most every 4 hours.

## How Staking Rewards are Calculated <a href="#how-staking-rewards-are-calculated" id="how-staking-rewards-are-calculated"></a>

Both formulas below use these values:

* `lockRate` = 0.30 + 0.70 \* lock-up days / 365. That is 0.3268 for 14 days and 1 for 365 days.
* `epochDuration` = the epoch duration in seconds _(an epoch is approximately 4 hours / 14,400 seconds)._
* `validatorEpochUptime` _=_ the epoch duration in seconds _(if validator was online for 100% of the time, otherwise pro-rata it)._
* `baseRewardPerSecond` = 0.75.
* `totalBaseRewardWeight` = a field in that epoch's on-chain snapshot — see [Reading epoch data](#reading-epoch-data).

### Validators

Validators receive a **base reward** and **15% of delegator rewards** per epoch.

* If a validator stake is locked, it receives `lockRate` of the base reward.
* If a validator stake is unlocked, it only receives 30% of the base reward.
  * `validatorStake` = the amount you have staked.
  * `delegatorStake` = the amount delegated to the validator excluding its own stake.

```
Total Validator Reward = Validator Reward + Delegator Fees

Validator Reward per epoch (locked stake):
validator_BaseReward = (epochDuration * baseRewardPerSecond) * [(validatorStake * (validatorEpochUptime/epochDuration)^2) / totalBaseRewardWeight] * lockRate

Validator Reward per epoch (unlocked stake):
validator_BaseReward = (epochDuration * baseRewardPerSecond) * [(validatorStake * (validatorEpochUptime/epochDuration)^2) / totalBaseRewardWeight] * 0.30

Delegator Fee per epoch (gets paid to Validator; lockRate is the validator's own, 0.30 if unlocked):
delegator_Fee = (epochDuration * baseRewardPerSecond) * [(delegatorStake * (validatorEpochUptime/epochDuration)^2) / totalBaseRewardWeight] * lockRate * 0.15
```

### Delegators

Delegators receive a **base reward** **less** **15% fee sent to the validator** per epoch.

* If a delegator stake is locked, it receives `lockRate` x 85% _(100% - 15%)_ of the base reward per epoch: from 27.8% for 14 days to 85% for 365 days.
* If a delegator stake is unlocked, it receives 25.5% _(30% x (100%-15%))_ of the base reward per epoch.
  * `delegatorStake` = the amount you have staked as a delegator.

```
Delegator Reward per epoch (locked stake):
delegator_BaseReward = (epochDuration * baseRewardPerSecond) * [(delegatorStake * (validatorEpochUptime/epochDuration)^2) / totalBaseRewardWeight] * lockRate * (1 - 0.15)

Delegator Reward per epoch (unlocked stake):
delegator_BaseReward = (epochDuration * baseRewardPerSecond) * [(delegatorStake * (validatorEpochUptime/epochDuration)^2) / totalBaseRewardWeight] * 0.30 * (1 - 0.15)
```
