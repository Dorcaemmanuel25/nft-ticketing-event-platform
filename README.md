# NFT Ticketing Event Platform

A revolutionary event ticketing system built on the Stacks blockchain that leverages NFTs to transform the ticketing industry. This platform eliminates scalping, ensures ticket authenticity, and enables artists to earn royalties on secondary sales.

## Features

- **NFT-Based Tickets**: Each ticket is a unique NFT with built-in transfer rules
- **Royalty Mechanism**: Artists earn from secondary market sales
- **Dynamic Metadata**: Tickets can be updated with proof of attendance and exclusive content
- **Access Control**: VIP and general admission management
- **Anti-Scalping**: Built-in mechanisms to prevent ticket scalping
- **Post-Event Rewards**: Automatic distribution of attendance rewards

## Smart Contracts

1. **Dynamic Ticket NFT Contract**
   - NFT minting with transfer restrictions
   - Secondary market royalty implementation
   - Metadata management for exclusive content

2. **Event Access Validator Contract**
   - Ticket verification system
   - Check-in management
   - Access level control
   - Post-event reward distribution

## Development

Built using Clarinet, a Clarity smart contract development framework.

```bash
# Install dependencies
npm install

# Run tests
npm test

# Check contracts
clarinet check
```