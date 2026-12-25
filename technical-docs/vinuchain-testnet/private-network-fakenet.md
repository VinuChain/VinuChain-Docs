---
description: Create your own Private Network (Fakenet)
---

# Private Network (Fakenet)

Fakenet is a private network optimized for your private testing. It'll generate a genesis containing N validators with equal stakes. To launch a validator in this network, all you need to do is specify a validator ID you're willing to launch.

Pay attention that validator's private keys are deterministically generated in this network, so you must use it only for private testing.

Maintaining your own private network is more involved as a lot of configurations taken for granted in the official networks need to be manually set up.

To run the fakenet with just one validator (which will work practically as a PoA blockchain), use:

```
$ opera --fakenet 1/1
```

To run the fakenet with 5 validators, run the command for each validator:

```
$ opera --fakenet 1/5 # first node, use 2/5 for second node
```

If you have to launch a non-validator node in fakenet, use 0 as ID:

```
$ opera --fakenet 0/5
```

After that, you have to connect your nodes. Either connect them statically or specify a bootnode:

```
$ opera --fakenet 1/5 --bootnodes "enode://verylonghex@1.2.3.4:5050"
```

#### Scripts and an example

The node repository has scripts that start, stop and clean a local fakenet, and a worked balance transfer between two of its nodes. Clone the repository, then follow its [demo guide](https://github.com/VinuChain/VinuChain/blob/v2.0.49-elemont/demo/README.md) from the `demo/` folder.
