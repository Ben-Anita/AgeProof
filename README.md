# AgeProof

A privacy-preserving age verification smart contract for dating apps and age-restricted platforms built on the Stacks blockchain. AgeProof enables users to prove they are 18 years or older without revealing their exact date of birth using cryptographic commitments.

## Overview

AgeProof solves a critical problem in digital identity verification: proving age eligibility while maintaining privacy. Traditional age verification systems require users to expose their full date of birth, creating unnecessary privacy risks. This smart contract uses cryptographic commitments to allow users to prove they meet age requirements without disclosing their exact birthdate.

## Features

- **Privacy-Preserving Verification**: Users prove they are 18+ without revealing their exact birth date
- **Cryptographic Commitments**: Uses hash-based commitments (keccak256) to secure user data
- **Self-Verification**: Users can self-verify by revealing their birth timestamp and salt to the contract
- **Trusted Verifier System**: Support for authorized third-party verifiers for enhanced trust
- **Revocation Mechanism**: Contract owner and trusted verifiers can revoke verifications if needed
- **Verification Status Tracking**: On-chain record of verification status and timestamps
- **Access Control**: Owner-only functions for managing trusted verifiers

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Minimum Age Requirement**: 18 years (568,036,800 seconds)
- **Hash Algorithm**: keccak256
- **Maximum Trusted Verifiers**: 10

## How It Works

### Commitment Scheme

1. **Commitment Creation**: User creates a commitment by hashing their birth timestamp with a random salt:
   ```
   commitment = keccak256(birth_timestamp || salt)
   ```

2. **Commitment Submission**: User submits the commitment hash to the blockchain without revealing the underlying data

3. **Verification**: User can later prove their age by revealing the birth timestamp and salt, allowing the contract to:
   - Verify the commitment matches the previously submitted hash
   - Calculate the user's age
   - Confirm they meet the 18+ requirement

### Verification Methods

**Method 1: Self-Verification**
Users reveal their birth timestamp and salt to the contract, which verifies the commitment and age requirement.

**Method 2: Trusted Verifier**
Authorized verifiers can confirm a user's age verification status after off-chain verification.

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v2.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet)

### Setup

1. Clone the repository:
   ```bash
   git clone <repository-url>
   cd AgeProof
   ```

2. Navigate to the contract directory:
   ```bash
   cd AgeProof_contract
   ```

3. Install dependencies:
   ```bash
   npm install
   ```

4. Verify the contract compiles:
   ```bash
   clarinet check
   ```

5. Run tests (if available):
   ```bash
   clarinet test
   ```

## Usage Examples

### Submit Age Commitment

```clarity
;; User generates commitment off-chain:
;; birth_timestamp = 820454400 (Unix timestamp for a date 18+ years ago)
;; salt = random 32-byte buffer
;; commitment = keccak256(birth_timestamp || salt)

(contract-call? .AgeProof submit-age-commitment 0x1234...abcd)
```

### Self-Verify Age

```clarity
;; User reveals birth timestamp and salt to prove they are 18+
(contract-call? .AgeProof self-verify-age
  u820454400                    ;; birth-timestamp
  0xabcd...1234                 ;; salt
  u1704067200)                  ;; current-timestamp
```

### Check Verification Status

```clarity
;; Check if a user is verified
(contract-call? .AgeProof is-age-verified 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get detailed verification status
(contract-call? .AgeProof get-verification-status 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Add Trusted Verifier (Owner Only)

```clarity
(contract-call? .AgeProof add-trusted-verifier 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Verify User Age (Trusted Verifier)

```clarity
;; Trusted verifier confirms user is 18+
(contract-call? .AgeProof verify-age
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; user
  true)                                        ;; is-over-18
```

### Revoke Verification

```clarity
(contract-call? .AgeProof revoke-verification 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions

### Public Functions

#### `submit-age-commitment`
Submit a cryptographic commitment of your birth date.

**Parameters:**
- `commitment` (buff 32): Hash of birth timestamp concatenated with salt

**Returns:** `(response bool uint)`

**Errors:**
- `err-already-verified (u101)`: User already has a commitment

---

#### `self-verify-age`
Verify your age by revealing birth timestamp and salt.

**Parameters:**
- `birth-timestamp` (uint): Unix timestamp of birth date
- `salt` (buff 32): Random salt used in commitment
- `current-timestamp` (uint): Current Unix timestamp

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-verified (u102)`: No commitment found
- `err-invalid-commitment (u103)`: Commitment doesn't match
- `err-age-verification-failed (u104)`: User is under 18
- `err-invalid-timestamp (u105)`: Invalid timestamp value

---

#### `verify-age`
Verify a user's age (trusted verifier only).

**Parameters:**
- `user` (principal): User address to verify
- `is-over-18` (bool): Age verification result

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only (u100)`: Caller is not authorized
- `err-not-verified (u102)`: No commitment found
- `err-age-verification-failed (u104)`: User failed verification

---

#### `add-trusted-verifier`
Add a trusted verifier address (owner only).

**Parameters:**
- `verifier` (principal): Address to authorize as verifier

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only (u100)`: Caller is not contract owner

---

#### `revoke-verification`
Revoke a user's verification status (owner/verifier only).

**Parameters:**
- `user` (principal): User address to revoke

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only (u100)`: Caller is not authorized

---

### Read-Only Functions

#### `is-age-verified`
Check if a user is currently verified and not revoked.

**Parameters:**
- `user` (principal): User address to check

**Returns:** `bool`

---

#### `get-commitment`
Retrieve commitment data for a user.

**Parameters:**
- `user` (principal): User address

**Returns:** `(optional {commitment: (buff 32), verified-at: uint, verifier: principal})`

---

#### `get-verification-status`
Get verification status details for a user.

**Parameters:**
- `user` (principal): User address

**Returns:** `(optional {is-verified: bool, verified-timestamp: uint})`

---

#### `is-trusted-verifier`
Check if an address is a trusted verifier.

**Parameters:**
- `verifier` (principal): Address to check

**Returns:** `bool`

---

#### `get-trusted-verifiers`
Get list of all trusted verifiers.

**Returns:** `(response (list 10 principal) uint)`

---

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
   ```bash
   clarinet console
   ```

2. Deploy the contract:
   ```clarity
   (contract-call? .AgeProof submit-age-commitment 0x...)
   ```

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy to testnet:
   ```bash
   clarinet deploy --testnet
   ```

3. Note the deployed contract address for frontend integration

### Mainnet Deployment

1. Update `settings/Mainnet.toml` with your deployment configuration

2. Deploy to mainnet:
   ```bash
   clarinet deploy --mainnet
   ```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/)

## Security Considerations

### Privacy

- **Salt Generation**: Users must generate cryptographically secure random salts (32 bytes minimum)
- **Commitment Storage**: Never store birth timestamp and salt together off-chain
- **Revelation Timing**: Self-verification reveals birth timestamp on-chain; use trusted verifiers for maximum privacy

### Access Control

- Only contract owner can add trusted verifiers
- Maximum of 10 trusted verifiers to prevent centralization
- Both owner and trusted verifiers can revoke verifications

### Timestamp Validation

- Birth timestamps must be greater than 0
- Age calculation uses 18 years = 568,036,800 seconds (accounts for leap years: 18 * 365.25 days)
- Current timestamp should be reasonably recent to prevent replay attacks

### Commitment Security

- Uses keccak256 for cryptographic commitments
- One commitment per user to prevent double verification attempts
- Commitment cannot be changed once submitted

### Known Limitations

1. **Timestamp Precision**: Uses Unix timestamps; assumes users know their birth date in UTC
2. **Self-Verification Privacy**: Self-verification reveals birth timestamp on-chain
3. **Trusted Verifier Model**: Requires trust in authorized verifiers for privacy-preserving verification
4. **No Automatic Expiry**: Verifications do not expire automatically; must be manually revoked

## Integration Guide

### Frontend Integration

```javascript
import { openContractCall } from '@stacks/connect';

// Submit commitment
const submitCommitment = async (commitment) => {
  await openContractCall({
    contractAddress: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM',
    contractName: 'AgeProof',
    functionName: 'submit-age-commitment',
    functionArgs: [bufferCV(commitment)],
  });
};

// Check verification status
const checkVerification = async (userAddress) => {
  const result = await callReadOnlyFunction({
    contractAddress: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM',
    contractName: 'AgeProof',
    functionName: 'is-age-verified',
    functionArgs: [principalCV(userAddress)],
  });
  return result;
};
```

### Off-Chain Commitment Generation

```javascript
import { createHash } from 'crypto';
import { randomBytes } from 'crypto';

// Generate commitment
function generateCommitment(birthTimestamp) {
  const salt = randomBytes(32);
  const timestampBuffer = Buffer.alloc(8);
  timestampBuffer.writeBigUInt64BE(BigInt(birthTimestamp));

  const commitment = createHash('sha3-256')
    .update(Buffer.concat([timestampBuffer, salt]))
    .digest();

  return { commitment, salt };
}

// Store salt securely off-chain
const birthTimestamp = Math.floor(new Date('1990-01-01').getTime() / 1000);
const { commitment, salt } = generateCommitment(birthTimestamp);
```

## Testing

Run the test suite:

```bash
clarinet test
```

Check for common issues:

```bash
clarinet check
```

Run with analysis:

```bash
clarinet check --enable-analysis
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

This project is licensed under the MIT License. See LICENSE file for details.

## Support

For questions or issues:
- Open an issue on GitHub
- Review existing documentation
- Check Stacks community forums

## Acknowledgments

Built with Clarity on the Stacks blockchain, enabling secure and private age verification for the decentralized web.
