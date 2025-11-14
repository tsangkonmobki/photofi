
PhotoFi is a blockchain-based photography marketplace built on Stacks that enables photographers to tokenize their work, establish verified ownership, and manage licensing rights through smart contracts.

## Overview

PhotoFi provides a trustless platform where photographers can:
- Register and mint unique photo assets with immutable metadata
- Set flexible pricing for different licensing types (personal, commercial, exclusive)
- Grant time-bound or perpetual licenses to buyers
- Track ownership history and licensing agreements on-chain
- Receive royalties automatically through smart contract execution
- Withdraw earnings securely

## Core Features

### Photo Registration
Photographers register their work with comprehensive metadata including title, description, IPFS hash, dimensions, and original capture date.

### Multi-tier Licensing
Three licensing tiers available:
- **Personal Use**: Non-commercial, attribution required
- **Commercial Use**: Business applications with usage rights
- **Exclusive Rights**: Full ownership transfer with perpetual exclusivity

### License Management
- Time-bound licenses with expiration tracking
- Transfer and revoke license capabilities
- License verification system for authenticity checks

### Financial Operations
- Automated escrow for license purchases
- Secure withdrawal mechanism for photographers
- Transparent pricing and transaction history

## Smart Contract Architecture

The contract manages:
- Photo asset registry with unique identifiers
- Ownership records and transfer history
- License agreements and their terms
- Financial balances and escrow operations
- Platform statistics and analytics

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
clarinet check
clarinet test
```

### Development

Run contract checks:
```bash
clarinet check
```

Run test suite:
```bash
clarinet test
```

## Usage

### For Photographers
1. Register your photo with metadata
2. Set licensing prices for different tiers
3. Manage license grants and revocations
4. Withdraw earned funds

### For Buyers
1. Browse available photos
2. Purchase appropriate license tier
3. Verify license authenticity
4. Transfer licenses if permitted

## Technical Details

- **Language**: Clarity
- **Blockchain**: Stacks
- **Storage**: On-chain metadata with IPFS references
- **Currency**: STX (Stacks tokens)

## Security Considerations

- Ownership verification on all critical operations
- License expiration validation
- Secure fund management with escrow
- Prevention of double-licensing for exclusive rights

## License

MIT License - see LICENSE file for details
