---
description: Stake lockup calls reference
---

# Lockup Calls

### Lock up stake

Reward for a non-locked stake is 30% (base rate) of the full reward for a locked stake.

* Minimum lock-up period is 14 days.

Note that validator's stake must be locked up before validator's delegations can lock their stake. The specified lockup period of a delegation must not exceed the validator's current lockup period.

Delegation can be locked partially according to the specified amount.

`lockupDuration` is lockup duration in **seconds**. Must be >= 14 days, <= 365 days. Read the limits with `sfcc.minLockupDuration()` and `sfcc.maxLockupDuration()`.

**Example:**

* **To lock up for 14 days, `lockupDuration` = 86400 x 14 = 1209600**

`lockupDuration` proportionally increases `lockup rate` for rewards.

* For 14 days, rewards are `30%+2.684931%` of the total reward rate.
* For 365 days, rewards are `30%+70%` of the total reward rate.
  * In general: `30% + 70% * days / 365`

```
sfcc.lockStake(validatorID, lockupDuration, web3.toWei("amount", "vc"), {from: "0xAddress"})
```

**Checks**

* Amount is greater than zero
* Amount is smaller or equal to `unlocked stake`
* Previous lockup period (if any) must end before the new period starts.
* `lockupDuration` >= 14 days
* `lockupDuration` <= 365 days
* Validator's lockup period must end after delegation's lockup period will expire
* Validator is active
* If you already have a lockup with this validator, even an expired one, settle its rewards first: call `stashRewards` until it reverts with `nothing to stash`, as in step 1 under [Unlock stake prematurely](#unlock-stake-prematurely). If too many epochs are unsettled, the call reverts with `unsettled rewards`.

### Re-lock stake

Increase the locked stake, extend the lockup period, or both. Each call must add some unlocked stake, even if you only want to extend.

If the user already has a lockup, the call will create a new lockup entry with parameters: lockedStake=`prevLockedStake+amount` and lockup duration=`newLockupDuration`.

`newLockupDuration` is also in **seconds**. For a 365-day re-lock, use 31536000.

Example:

1. Alice had locked up 10 VC for 3 months a month ago, and she has to wait 2 months until lockup expiration
2. She called relockStake(validatorID, 4 months, 5 VC)
3. As a result, now she has 15 VC as locked up, and she has to wait 4 months until lockup expiration (2 months longer, despite new lockup duration being only 1 month longer)

```
sfcc.relockStake(validatorID, newLockupDuration, web3.toWei("amount", "vc"), {from: "0xAddress"})
```

**Checks**

* Amount is greater than zero
* Amount is smaller or equal to `unlocked stake`
* The new lock must end no earlier than the current one (now + `newLockupDuration` >= current end time)
* `lockupDuration` >= 14 days
* `lockupDuration` <= 365 days
* Validator's lockup period must end not earlier than delegation's lockup period will expire
* Validator is active
* If you already have a lockup with this validator, even an expired one, settle its rewards first: call `stashRewards` until it reverts with `nothing to stash`, as in step 1 under [Unlock stake prematurely](#unlock-stake-prematurely). If too many epochs are unsettled, the call reverts with `unsettled rewards`.

### Unlock stake prematurely

Unlock the stake before lockup duration has elapsed.

The following penalty will be withheld from the unlocked amount:

* `(base rate = 30%)/2 + lockup rate` of rewards received for epochs during the lockup period

In the SFC this is `lockupExtraReward + lockupBaseReward / 2`, taken from `getStashedLockupRewards(delegator, validatorID)` and scaled by `amount / lockedStake` for a partial unlock. The penalty is removed from your stake (`_rawUndelegate`) and counted in `totalPenalty`.

{% hint style="warning" %}
`getStashedLockupRewards` accumulates for the **whole lockup** and is **not reduced by `claimRewards`**. Rewards you already claimed or restaked still count towards the penalty. The contract gives no discount for the time remaining: the penalty is charged on all rewards accumulated up to the unlock, and it is capped only at the amount being unlocked, so your staked balance can drop below the amount you originally delegated. Together with the rewards you received you still end up with at least your original stake.
{% endhint %}

Read the exact penalty before unlocking. `unlockStake` first stashes any pending epochs and only then calculates the penalty, so bring the stash up to date first, otherwise the numbers below can be too low. The result is exact only for the chain state at the moment you read it: if another epoch seals before your `unlockStake` is mined, that epoch's rewards are added and the penalty is slightly larger, especially if the transaction stays pending across an epoch boundary.

```
// 1. Stash pending rewards. Each call advances at most 100 epochs; repeat until it reverts with
//    "nothing to stash", which means the cursor is already at the last payable epoch.
//    (That epoch is currentSealedEpoch(), or the validator's deactivatedEpoch if it was deactivated.)
sfcc.stashRewards("0xAddress", validatorID, {from: "0xAddress"})
sfcc.stashedRewardsUntilEpoch("0xAddress", validatorID)

// 2. Read the stash and the lockup
var s = sfcc.getStashedLockupRewards("0xAddress", validatorID)  // [lockupExtraReward, lockupBaseReward, unlockedReward]
var lock = sfcc.getLockupInfo("0xAddress", validatorID)         // [lockedStake, fromEpoch, endTime, duration]
// extraShare = s[0] * amount / lock[0]      (integer division)
// baseShare  = s[1] * amount / lock[0]      (integer division)
// penalty for unlocking `amount` = min(amount, extraShare + baseShare / 2)
// Once the current time is past lock[2] (endTime) the stake counts as unlocked: do NOT call unlockStake
// (it reverts with "not locked up"); undelegate it directly, with no penalty.
```

```
sfcc.unlockStake(validatorID, web3.toWei("amount", "vc"), {from: "0xAddress"})
```

**Checks**

* Amount is greater than zero
* Amount is smaller or equal to `locked stake`
* Delegation is locked up (fully or partially)
