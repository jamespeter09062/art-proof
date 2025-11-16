
## Overview

ArtProof is a blockchain-based creative ownership registry that enables artists to permanently record and verify their creative works on-chain. The system provides immutable proof of creation, ownership tracking, and portfolio management for digital and physical artworks.

## Core Features

### Artwork Registration
- Permanent on-chain records of creative works
- Timestamped creation proofs
- Comprehensive metadata storage (title, description, medium, dimensions)
- IPFS hash support for digital assets
- Edition tracking for limited releases

### Portfolio Management
- Multi-work portfolio creation and management
- Artist profile information
- Categorization by medium, style, or collection
- Ownership history and provenance tracking
- Public verification of authenticity

### Verification System
- Cryptographic proof of ownership
- Immutable creation timestamps
- Transfer history logging
- Public lookup functionality
- Artist identity verification

## Technical Architecture

### Data Structures
- **Artworks**: Core registry mapping artwork IDs to complete metadata
- **Artist Profiles**: Creator information and portfolio statistics
- **Ownership Records**: Current ownership state for all registered works
- **Transfer History**: Complete provenance chain for each artwork

### Key Functions
- `register-artwork`: Submit new creative work to the registry
- `update-artwork-metadata`: Modify descriptive information
- `transfer-ownership`: Record ownership changes
- `create-artist-profile`: Establish creator identity
- `verify-authenticity`: Confirm work legitimacy
- `get-artwork-details`: Retrieve complete work information

## Use Cases

1. **Digital Artists**: Establish creation dates and ownership for NFTs or digital portfolios
2. **Traditional Artists**: Document physical works with immutable records
3. **Collectors**: Verify authenticity and provenance before acquisition
4. **Galleries**: Maintain transparent exhibition and ownership records
5. **Legal Protection**: Timestamped proof for copyright disputes

## Security Features

- Immutable records prevent tampering or backdating
- Principal-based ownership verification
- Authorization checks on all state-changing operations
- Public transparency with private control
- No centralized authority can alter records

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation
```bash
clarinet check
clarinet test
```

### Deployment
Deploy to Stacks blockchain using Clarinet or Hiro Platform.

## Contract Specifications

- **Language**: Clarity (Stacks blockchain)
- **Version**: Clarity 2
- **Network**: Stacks Mainnet compatible
- **Dependencies**: None (standalone contract)

## Future Enhancements

- Edition management for prints and series
- Collaborative work attribution
- Gallery and exhibition tracking
- Bidding and sale price history
- Artist verification badges
- Cross-reference to external marketplaces

## License

This project is provided as-is for educational and commercial use.

## Support

For questions, issues, or contributions, please refer to the project repository.
