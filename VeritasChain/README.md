# VeritasChain - Academic Credential Registry

## Overview

VeritasChain is a decentralized academic credential verification system built on the Stacks blockchain. It provides an immutable, transparent, and tamper-proof registry for educational institutions, certification bodies, and training organizations to issue and verify academic credentials.

## Features

- **Immutable Credential Issuance**: Issue academic credentials that are permanently recorded on the blockchain
- **Instant Verification**: Authenticate credentials in real-time without intermediaries
- **Bulk Issuance**: Process multiple credentials simultaneously for efficiency
- **Credential Management**: Update credential information while maintaining authenticity
- **Cost Control**: Configurable issuance fees with administrative controls
- **Statistical Tracking**: Monitor issuance metrics and issuer statistics

## Use Cases

- University degree verification
- Professional certification tracking
- Training completion certificates
- Micro-credentials and badges
- Continuing education records
- Skill validation programs

## Smart Contract Functions

### Public Functions

#### `issue-credential`
Issue a new academic credential with hash and description.

**Parameters:**
- `credential-hash` (buff 32): SHA-256 hash of the credential
- `description` (string-ascii 256): Credential description

**Returns:** Credential details with timestamp and block height

#### `authenticate-credential`
Verify the authenticity of a credential.

**Parameters:**
- `credential-hash` (buff 32): Hash to verify

**Returns:** Complete credential record or error

#### `append-info`
Add or update credential information (only by holder).

**Parameters:**
- `credential-hash` (buff 32): Target credential
- `new-description` (string-ascii 256): Updated information

#### `bulk-issue`
Issue multiple credentials in a single transaction.

**Parameters:**
- `credential-hashes` (list 10): List of credential hashes
- `descriptions` (list 10): Corresponding descriptions

### Admin Functions

#### `adjust-issuance-cost`
Update the cost for issuing credentials (admin only).

#### `control-registry`
Enable or disable the registry (admin only).

#### `extract-funds`
Withdraw accumulated fees (admin only).

### Read-Only Functions

- `retrieve-credential`: Get credential details
- `retrieve-holder`: Get credential holder
- `credential-exists`: Check if credential is registered
- `get-issuer-total`: Get issuer's credential count
- `get-issuance-cost`: Current issuance fee
- `get-credentials-issued`: Total credentials in registry
- `is-registry-active`: Registry operational status
- `get-registry-info`: Complete registry information
- `validate-hash`: Check hash format validity
- `get-issuer-stats`: Issuer statistics and costs

## Getting Started

### Prerequisites

- Stacks wallet with STX tokens
- Clarity CLI or Stacks development environment
- Basic understanding of blockchain transactions

### Deployment

1. Deploy the contract to Stacks blockchain
2. Configure initial issuance cost
3. Activate the registry
4. Begin issuing credentials

### Issuing a Credential

```clarity
(contract-call? .veritaschain issue-credential 
  0x1234... 
  "Bachelor of Science - Computer Science - 2024")
```

### Verifying a Credential

```clarity
(contract-call? .veritaschain authenticate-credential 0x1234...)
```

## Security Considerations

- Credentials are immutable once issued
- Only holders can update credential information
- All transactions are transparent and auditable
- Hash validation prevents invalid data
- Duplicate prevention ensures uniqueness
- Admin functions are restricted to contract owner

## Cost Structure

- Default issuance cost: 2 STX per credential
- Bulk issuance: Calculated per credential
- Admin can adjust fees based on network conditions
- All fees accumulated in contract for later withdrawal

## Technical Details

- **Blockchain**: Stacks
- **Language**: Clarity
- **Hash Algorithm**: SHA-256 (32 bytes)
- **Metadata Limit**: 256 ASCII characters
- **Bulk Limit**: 10 credentials per transaction

## Roadmap

- [ ] Multi-signature credential issuance
- [ ] Credential expiration dates
- [ ] Revocation mechanism
- [ ] Cross-institutional verification
- [ ] NFT integration for digital certificates
- [ ] API for third-party integration
