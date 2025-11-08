# Aave Token Design

AAVE is an ERC-20 compatible token. It implements governance-inspired features and enables Aave to bootstrap the rewards program for safety and ecosystem growth. This document explains the main features of AAVE, its monetary policy, and the redemption process from LEND.

## Roles

The initial AAVE token implementation has no admin roles configured. The contract is proxied using OpenZeppelin’s EIP-1967 Transparent Proxy pattern. The proxy has an Admin role, and the Admin of the proxy contract will be set upon deployment to the Aave governance contracts.

## ERC-20

The AAVE token implements the standard ERC-20 interface. A balance snapshot feature keeps track of user balances at specific block heights to support Aave governance. AAVE also integrates the EIP-2612 `permit` function, allowing gasless approvals and one-tx approval/transfer.

# LendToAaveMigrator

Smart contract for LEND holders to migrate to AAVE using part of the initial AAVE emission.

The contract is behind a proxy owned by Aave governance. After governance approves the proposal, the proxy connects to the implementation and LEND holders can call `migrateFromLend()`, which (after LEND approval) pulls LEND from the holder and returns an equivalent AAVE amount defined by `LEND_AAVE_RATIO`.

### Trade-off

Because AAVE total supply < LEND, `LEND_AAVE_RATIO` > 1, which can cause precision loss for LEND amounts not divisible by the ratio. Example: with ratio 100, sending `1.000000000000000022 LEND` yields `0.01 AAVE`, losing the final tiny units. Alternatives considered:
1. Round half up → exploitable via dust.
2. Return excess LEND → leaves LEND in circulation.
3. Require multiples of ratio → poor UX.
The implemented approach is preferred.

## Redemption Process

Deploy **AaveToken** and **LendToAaveMigrator**, then transfer proxy ownerships to Aave Governance. The Aave team creates an AIP; once approved, the LEND/AAVE redemption and incentives activate, marking AAVE’s initial market emission. LEND supply becomes locked in the new AAVE contract while equivalent AAVE is issued. The AAVE corresponding to LEND burned in the initial phase remains locked in the migrator.

## Technical Implementation

### Changes to OpenZeppelin

- In `/contracts/open-zeppelin/ERC20.sol` lines 44–45, `_name` and `_symbol` changed from `private` to `internal`.
- Added `VersionedInitializable` (extends OZ `Initializable`):
  1. Replaces `bool initialized` with `uint256 latestInitializedRevision`.
  2. `initializer()` reads implementation revision via `getRevision()`.
  3. Allows initializing only when the incoming revision is higher.
This enables calling `initialize()` across multiple implementations.

### `_beforeTokenTransfer` Hook

Overridden to:
1. Snapshot balances on each `mint`, `burn`, `transfer`, `transferFrom` (skip self-transfer).
2. Call Aave governance with the same parameters (assumed trusted; it must handle reentrancy). Skipped for self-transfers.

## Development Deployment

```bash
npm run dev:deployment
```

For any other network, you can run the deployment in the following way

```
npm run ropsten:deployment
```

You can also set an optional `$AAVE_ADMIN` enviroment variable to set an ETH address as the admin of the AaveToken and LendToAaveMigrator proxies. If not set, the deployment will set the second account of the `accounts` network configuration at `buidler.config.ts`.

## Mainnet deployment

You can deploy AaveToken and LendToAaveMigrator to the mainnet network via the following command:

```
AAVE_ADMIN=governance_or_ETH_address
LEND_TOKEN=lend_token_address
npm run main:deployment
```

The `$AAVE_ADMIN` enviroment variable is required to run, set an ETH address as the admin of the AaveToken and LendToAaveMigrator proxies. Check `buidler.config.ts` for more required enviroment variables for Mainnet deployment.

The proxies will be initialized during the deployment with the `$AAVE_ADMIN` address, but the smart contracts implementations will not be initialized.

## Enviroment Variables

| Variable                | Description                                                                         |
| ----------------------- | ----------------------------------------------------------------------------------- |
| \$AAVE_ADMIN            | ETH Address of the admin of Proxy contracts. Optional for development.              |
| \$LEND_TOKEN            | ETH Address of the LEND token. Optional for development.                            |
| \$INFURA_KEY            | Infura key, only required when using a network different than local network.        |
| \$MNEMONIC\_\<NETWORK\> | Mnemonic phrase, only required when using a network different than local network.   |
| \$ETHERESCAN_KEY        | Etherscan key, not currently used, but will be required for contracts verification. |

## Audits

The Solidity code in this repository has undergone 2 traditional smart contracts' audits by Consensys Diligence and Certik, and properties' verification process by Certora. The reports are:
- [Consensys Diligence](https://diligence.consensys.net/audits/2020/07/aave-token/)
- [Certik](audits/AaveTokenReport_CertiK.pdf)
- [Certora](audits/AaveTokenVerification_by_Certora.pdf)

## Current Mainnet contracts (25/09/2020)

- **AaveToken proxy**: [0x7fc66500c84a76ad7e9c93437bfc5ac33e2ddae9](https://etherscan.io/address/0x7fc66500c84a76ad7e9c93437bfc5ac33e2ddae9)
- **AaveToken implementation**: [0xea86074fdac85e6a605cd418668c63d2716cdfbc](https://etherscan.io/address/0xea86074fdac85e6a605cd418668c63d2716cdfbc)
- **LendToAaveMigrator proxy**: [0x317625234562b1526ea2fac4030ea499c5291de4](https://etherscan.io/address/0x317625234562b1526ea2fac4030ea499c5291de4)
- **LendToAaveMigrator implementation**: [0x86241b6c526998582556f7c0342d8863b604b17b](https://etherscan.io/address/0x86241b6c526998582556f7c0342d8863b604b17b)

## Credits

For the proxy-related contracts, we have used the implementation of our friend from [OpenZeppelin](https://github.com/OpenZeppelin/openzeppelin-sdk/).

## License

The contents of this repository are under the AGPLv3 license.
