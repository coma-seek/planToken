# planToken

A Clarity smart contract for tokenizing architectural blueprints as non-fungible IP assets on the Stacks blockchain. This contract enables architects and designers to mint their blueprints as NFTs, license them to builders and developers, and automatically collect royalties from derivative works.

## Overview

planToken transforms architectural blueprints into tradeable intellectual property assets with built-in licensing mechanisms. The contract automates the entire lifecycle of blueprint monetization, from initial minting to licensing, derivative tracking, and royalty distribution.

## Features

- **NFT Minting**: Tokenize architectural blueprints as SIP-009 compliant NFTs
- **Automated Licensing**: Purchase and manage licenses for blueprint usage
- **Royalty System**: Automatic royalty collection and distribution for derivative works
- **License Management**: Issue, track, and revoke licenses with customizable terms
- **Derivative Tracking**: Register and monitor buildings created from licensed blueprints
- **Platform Fees**: Built-in platform fee mechanism (default 5%, max 20%)
- **Flexible Terms**: Blueprint owners can update licensing fees and royalty percentages
- **License Control**: Toggle license availability and revoke individual licenses
- **Earnings Tracking**: Monitor total royalty earnings per blueprint

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Standard**: SIP-009 NFT Standard
- **Version**: 1.0.0

### Contract Architecture

#### Data Structures

**NFT Token**
- Type: Non-fungible token identified by uint

**Blueprint Metadata**
- Title: string-ascii (100 characters max)
- URI: string-ascii (256 characters max)
- Creator: principal
- Creation Date: uint (block height)

**Licensing Terms**
- License Fee: uint (in microSTX)
- Royalty Percentage: uint (0-50%)
- Active Status: bool

**Licenses**
- License Type: string-ascii (50 characters max)
- Issue Date: uint (block height)
- Expiry Date: optional uint (block height)
- Active Status: bool

**Derivatives**
- Original Blueprint: uint (token ID)
- Creator: principal
- Creation Date: uint (block height)

#### Constants

| Constant | Value | Description |
|----------|-------|-------------|
| err-owner-only | u100 | Only contract owner can perform action |
| err-not-token-owner | u101 | Caller is not the token owner |
| err-token-exists | u102 | Token already exists |
| err-token-not-found | u103 | Token does not exist |
| err-invalid-license | u104 | Invalid license parameters |
| err-insufficient-payment | u105 | Insufficient STX balance |
| err-transfer-failed | u106 | STX transfer failed |
| err-not-licensed | u107 | No valid license found |

#### Configuration

- **Maximum Royalty Percentage**: 50%
- **Default Platform Fee**: 5%
- **Maximum Platform Fee**: 20%

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/cli) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd planToken
```

2. Install dependencies:
```bash
cd planToken_contract
npm install
```

3. Run tests:
```bash
clarinet test
```

4. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Minting a Blueprint

```clarity
(contract-call? .planToken mint-blueprint
    "Modern Villa Design"
    "ipfs://QmX...blueprint-uri"
    u1000000000  ;; 1000 STX license fee
    u10          ;; 10% royalty on derivatives
)
```

### Purchasing a License

```clarity
(contract-call? .planToken purchase-license
    u1                    ;; blueprint-id
    "commercial-use"      ;; license-type
    (some u52560)        ;; expiry-date (optional, in blocks)
)
```

### Registering a Derivative Work

```clarity
(contract-call? .planToken register-derivative
    u1            ;; original-blueprint
    u5000000000   ;; royalty-amount (5000 STX)
)
```

### Transferring a Blueprint NFT

```clarity
(contract-call? .planToken transfer
    u1                           ;; token-id
    tx-sender                    ;; sender
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
)
```

### Updating Licensing Terms

```clarity
(contract-call? .planToken update-licensing-terms
    u1           ;; token-id
    u2000000000  ;; new-license-fee (2000 STX)
    u15          ;; new-royalty-percentage (15%)
)
```

### Revoking a License

```clarity
(contract-call? .planToken revoke-license
    u1                                          ;; blueprint-id
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; licensee
)
```

## Contract Functions Documentation

### Public Functions

#### mint-blueprint
```clarity
(define-public (mint-blueprint
    (title (string-ascii 100))
    (uri (string-ascii 256))
    (license-fee uint)
    (royalty-percentage uint))
)
```
Mints a new blueprint NFT with specified metadata and licensing terms.

**Parameters:**
- `title`: Blueprint title (max 100 characters)
- `uri`: URI pointing to blueprint metadata/image
- `license-fee`: Cost to purchase a license (in microSTX)
- `royalty-percentage`: Percentage for derivative royalties (0-50%)

**Returns:** `(ok token-id)` on success

**Constraints:**
- Royalty percentage must be <= 50%

---

#### purchase-license
```clarity
(define-public (purchase-license
    (blueprint-id uint)
    (license-type (string-ascii 50))
    (expiry-date (optional uint))
)
```
Purchases a license to use a blueprint.

**Parameters:**
- `blueprint-id`: ID of the blueprint to license
- `license-type`: Type/category of license
- `expiry-date`: Optional expiration block height

**Returns:** `(ok true)` on success

**Payment Distribution:**
- Creator receives: license-fee - platform-fee
- Platform receives: license-fee × platform-fee-percentage

---

#### register-derivative
```clarity
(define-public (register-derivative
    (original-blueprint uint)
    (royalty-amount uint)
)
```
Registers a derivative work and pays royalties to the original creator.

**Parameters:**
- `original-blueprint`: ID of the original blueprint
- `royalty-amount`: Total value of the derivative project (in microSTX)

**Returns:** `(ok derivative-id)` on success

**Requirements:**
- Caller must have an active license
- Calculated royalty = royalty-amount × royalty-percentage

**Payment Distribution:**
- Creator receives: calculated-royalty - platform-fee
- Platform receives: calculated-royalty × platform-fee-percentage

---

#### transfer
```clarity
(define-public (transfer
    (token-id uint)
    (sender principal)
    (recipient principal)
)
```
Transfers blueprint NFT ownership.

**Parameters:**
- `token-id`: ID of the blueprint NFT
- `sender`: Current owner address
- `recipient`: New owner address

**Returns:** `(ok true)` on success

---

#### update-licensing-terms
```clarity
(define-public (update-licensing-terms
    (token-id uint)
    (new-license-fee uint)
    (new-royalty-percentage uint)
)
```
Updates licensing terms for a blueprint (owner only).

**Parameters:**
- `token-id`: ID of the blueprint
- `new-license-fee`: New license cost (in microSTX)
- `new-royalty-percentage`: New royalty rate (0-50%)

**Returns:** `(ok true)` on success

---

#### toggle-licensing
```clarity
(define-public (toggle-licensing (token-id uint))
```
Enables or disables licensing for a blueprint (owner only).

**Parameters:**
- `token-id`: ID of the blueprint

**Returns:** `(ok true)` on success

---

#### revoke-license
```clarity
(define-public (revoke-license
    (blueprint-id uint)
    (licensee principal)
)
```
Revokes a specific license (owner only).

**Parameters:**
- `blueprint-id`: ID of the blueprint
- `licensee`: Address of the licensee

**Returns:** `(ok true)` on success

---

#### set-platform-fee
```clarity
(define-public (set-platform-fee (new-fee-percentage uint))
```
Updates the platform fee percentage (contract owner only).

**Parameters:**
- `new-fee-percentage`: New platform fee (0-20%)

**Returns:** `(ok true)` on success

---

### Read-Only Functions

#### get-last-token-id
```clarity
(define-read-only (get-last-token-id))
```
Returns the ID of the most recently minted token.

---

#### get-blueprint-metadata
```clarity
(define-read-only (get-blueprint-metadata (token-id uint)))
```
Returns metadata for a specific blueprint.

---

#### get-licensing-terms
```clarity
(define-read-only (get-licensing-terms (token-id uint)))
```
Returns licensing terms for a blueprint.

---

#### has-valid-license
```clarity
(define-read-only (has-valid-license
    (blueprint-id uint)
    (licensee principal)
))
```
Checks if an address has a valid, non-expired license.

---

#### get-license
```clarity
(define-read-only (get-license
    (blueprint-id uint)
    (licensee principal)
))
```
Returns complete license details for a specific licensee.

---

#### get-derivative
```clarity
(define-read-only (get-derivative (derivative-id uint)))
```
Returns information about a derivative work.

---

#### get-royalty-earnings
```clarity
(define-read-only (get-royalty-earnings (blueprint-id uint)))
```
Returns total royalties earned by a blueprint.

---

#### get-platform-fee
```clarity
(define-read-only (get-platform-fee))
```
Returns the current platform fee percentage.

---

#### get-owner
```clarity
(define-read-only (get-owner (token-id uint)))
```
Returns the owner of a blueprint NFT.

---

#### get-token-uri
```clarity
(define-read-only (get-token-uri (token-id uint)))
```
Returns the URI for a blueprint's metadata.

---

## Deployment Guide

### Local Deployment (Clarinet)

1. Configure your deployment settings in `Clarinet.toml`:
```toml
[project]
name = "planToken"
requirements = []

[contracts.planToken]
path = "contracts/planToken.clar"
```

2. Deploy to local testnet:
```bash
clarinet integrate
```

### Testnet Deployment

1. Configure your Stacks wallet and ensure you have testnet STX

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Audit the contract thoroughly before mainnet deployment

2. Ensure you have sufficient STX for deployment fees

3. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

4. Verify the contract on the Stacks Explorer

### Post-Deployment Configuration

After deployment, the contract owner may want to:

1. Set the appropriate platform fee:
```clarity
(contract-call? .planToken set-platform-fee u5)
```

2. Verify all constants and initial state

3. Document the contract address for frontend integration

## Security Considerations

### Access Control

- **Contract Owner**: Has exclusive rights to modify platform fees
- **Token Owner**: Has exclusive rights to update licensing terms, toggle licensing, and revoke licenses
- **License Validation**: All derivative registrations verify active license status

### Payment Security

- All STX transfers are executed atomically
- Insufficient balance checks prevent failed transactions
- Platform fees are capped at 20% maximum
- Royalty percentages are capped at 50% maximum

### License Integrity

- Licenses are immutably recorded on-chain
- Expiry dates are enforced during validation
- License revocation is permanent and only available to token owners

### Recommendations

1. **Audit**: Conduct a professional security audit before mainnet deployment
2. **Testing**: Thoroughly test all functions on testnet with various scenarios
3. **Documentation**: Maintain clear documentation of all licensing terms
4. **Monitoring**: Implement event monitoring for license purchases and derivative registrations
5. **Upgrades**: Consider implementing a contract upgrade mechanism for future improvements
6. **Fee Management**: Regularly review and adjust platform fees based on network conditions
7. **Metadata**: Store blueprint metadata on IPFS or similar decentralized storage
8. **License Terms**: Clearly define license types and their legal implications off-chain

### Known Limitations

- License types are stored as strings without formal validation
- No built-in dispute resolution mechanism
- License terms cannot be retroactively applied to existing licenses
- Platform fee changes affect all future transactions immediately

## License

This project is provided as-is for educational and commercial purposes. Please ensure compliance with local regulations regarding intellectual property and smart contracts.

## Contributing

Contributions are welcome. Please ensure all code follows Clarity best practices and includes appropriate tests.

## Support

For questions, issues, or feature requests, please open an issue in the repository.
