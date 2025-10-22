# InvoiceOracle

A decentralized invoice verification system built on the Stacks blockchain that uses external oracle data feeds for delivery confirmation and quality assurance verification.

## Overview

InvoiceOracle is a smart contract solution that enables trustless invoice management by integrating external oracle services to verify delivery and quality of goods or services. The system provides a transparent, immutable record of invoice transactions with automated verification workflows.

## Features

- **Invoice Management**: Create and track invoices with seller, buyer, amount, and description details
- **Oracle Integration**: Authorize trusted oracles to provide delivery confirmation and quality assurance data
- **Multi-Stage Verification**: Two-tier verification process including delivery confirmation and quality assurance
- **Status Tracking**: Comprehensive invoice status lifecycle (Pending, Delivered, Quality Verified, Rejected, Completed)
- **Access Control**: Role-based permissions for contract owner, sellers, buyers, and oracles
- **Audit Trail**: Immutable records with timestamps for all invoice updates and verification events
- **Quality Scoring**: Oracle-provided quality scores and detailed notes for verification

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Status States**: 5 distinct invoice statuses
- **Error Codes**: 7 custom error types for comprehensive error handling

### Invoice Status Codes

| Status | Code | Description |
|--------|------|-------------|
| Pending | 0 | Invoice created, awaiting verification |
| Delivered | 1 | Delivery confirmed by oracle |
| Quality Verified | 2 | Quality assurance passed |
| Rejected | 3 | Invoice or verification rejected |
| Completed | 4 | Invoice fully processed and completed |

### Error Codes

| Error | Code | Description |
|-------|------|-------------|
| ERR-NOT-AUTHORIZED | 100 | Caller lacks required permissions |
| ERR-INVOICE-NOT-FOUND | 101 | Invoice ID does not exist |
| ERR-INVOICE-ALREADY-EXISTS | 102 | Invoice ID already in use |
| ERR-INVALID-STATUS | 103 | Invalid status transition |
| ERR-NOT-ORACLE | 104 | Caller is not an authorized oracle |
| ERR-ALREADY-VERIFIED | 105 | Verification already submitted |
| ERR-INVALID-AMOUNT | 106 | Invoice amount must be greater than zero |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/InvoiceOracle.git
cd InvoiceOracle
```

2. Install dependencies:
```bash
cd InvoiceOracle_contract
npm install
```

3. Verify contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Creating an Invoice

```clarity
;; Seller creates an invoice for buyer
(contract-call? .InvoiceOracle create-invoice
    'ST1BUYER-ADDRESS
    u1000000  ;; Amount in micro-STX
    "Website development services - Phase 1"
)
;; Returns: (ok u1) - Invoice ID
```

### Authorizing an Oracle

```clarity
;; Contract owner authorizes a delivery oracle
(contract-call? .InvoiceOracle authorize-oracle
    'ST1ORACLE-ADDRESS
    "delivery"
)
```

### Submitting Delivery Confirmation

```clarity
;; Authorized oracle confirms delivery
(contract-call? .InvoiceOracle submit-delivery-confirmation
    u1  ;; Invoice ID
    true  ;; Confirmed
    "Tracking: ABC123456789"
)
```

### Submitting Quality Assurance

```clarity
;; Authorized oracle submits quality verification
(contract-call? .InvoiceOracle submit-quality-assurance
    u1  ;; Invoice ID
    true  ;; Passed
    u95  ;; Quality score (0-100)
    "All deliverables meet specifications"
)
```

### Completing an Invoice

```clarity
;; Buyer completes the invoice after verifications
(contract-call? .InvoiceOracle complete-invoice u1)
```

### Rejecting an Invoice

```clarity
;; Seller or buyer can reject an invoice
(contract-call? .InvoiceOracle reject-invoice
    u1
    "Requirements not met"
)
```

## Contract Functions Documentation

### Public Functions

#### `authorize-oracle`
Authorizes an oracle to submit verification data.

**Parameters:**
- `oracle` (principal): The oracle's address
- `oracle-type` (string-ascii 20): Type of oracle (e.g., "delivery", "quality")

**Access:** Contract owner only

**Returns:** `(ok true)` on success

---

#### `revoke-oracle`
Revokes oracle authorization.

**Parameters:**
- `oracle` (principal): The oracle's address to revoke

**Access:** Contract owner only

**Returns:** `(ok true)` on success

---

#### `create-invoice`
Creates a new invoice.

**Parameters:**
- `buyer` (principal): Buyer's address
- `amount` (uint): Invoice amount (must be > 0)
- `description` (string-ascii 256): Invoice description

**Access:** Any user (becomes the seller)

**Returns:** `(ok invoice-id)` with the new invoice ID

---

#### `submit-delivery-confirmation`
Oracle submits delivery confirmation data.

**Parameters:**
- `invoice-id` (uint): Invoice to verify
- `confirmed` (bool): Delivery status
- `tracking-info` (string-ascii 128): Tracking information

**Access:** Authorized oracles only

**Returns:** `(ok true)` on success

**Requirements:**
- Invoice must exist
- Caller must be authorized oracle
- Delivery not already confirmed

---

#### `submit-quality-assurance`
Oracle submits quality assurance verification.

**Parameters:**
- `invoice-id` (uint): Invoice to verify
- `passed` (bool): Quality check result
- `quality-score` (uint): Quality score (0-100)
- `notes` (string-ascii 256): Quality notes

**Access:** Authorized oracles only

**Returns:** `(ok true)` on success

**Requirements:**
- Invoice must exist
- Caller must be authorized oracle
- Delivery must be confirmed
- Quality not already verified

---

#### `complete-invoice`
Buyer marks invoice as completed after all verifications.

**Parameters:**
- `invoice-id` (uint): Invoice to complete

**Access:** Buyer only

**Returns:** `(ok true)` on success

**Requirements:**
- Invoice must exist
- Delivery must be confirmed
- Quality must be verified

---

#### `reject-invoice`
Seller or buyer rejects an invoice.

**Parameters:**
- `invoice-id` (uint): Invoice to reject
- `reason` (string-ascii 256): Rejection reason

**Access:** Seller or buyer

**Returns:** `(ok true)` on success

---

### Read-Only Functions

#### `get-invoice`
Retrieves complete invoice details.

**Parameters:**
- `invoice-id` (uint): Invoice ID to query

**Returns:** Invoice data or none

---

#### `get-delivery-confirmation`
Retrieves delivery confirmation data.

**Parameters:**
- `invoice-id` (uint): Invoice ID to query

**Returns:** Delivery confirmation data or none

---

#### `get-quality-assurance`
Retrieves quality assurance data.

**Parameters:**
- `invoice-id` (uint): Invoice ID to query

**Returns:** Quality assurance data or none

---

#### `is-oracle-authorized`
Checks if an address is an authorized oracle.

**Parameters:**
- `oracle` (principal): Oracle address to check

**Returns:** `(ok true)` if authorized, `(ok false)` otherwise

---

#### `get-invoice-count`
Returns the total number of invoices created.

**Returns:** `(ok count)` with total invoice count

---

#### `get-invoice-status`
Retrieves the current status of an invoice.

**Parameters:**
- `invoice-id` (uint): Invoice ID to query

**Returns:** `(ok status)` with status code

---

#### `is-invoice-verified`
Checks if an invoice has passed both delivery and quality verification.

**Parameters:**
- `invoice-id` (uint): Invoice ID to query

**Returns:** `(ok true)` if fully verified, `(ok false)` otherwise

---

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and test functions interactively in the console.

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Note the deployed contract address for integration.

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Update network configuration:
```bash
clarinet deploy --mainnet
```

3. Verify deployment:
```bash
clarinet contracts
```

## Workflow

The typical invoice lifecycle follows this workflow:

1. **Creation**: Seller creates invoice with buyer address, amount, and description
2. **Delivery Oracle**: Authorized delivery oracle confirms delivery with tracking info
3. **Quality Oracle**: Authorized quality oracle verifies quality with score and notes
4. **Completion**: Buyer confirms and completes the invoice
5. **Alternative**: Any party can reject the invoice at appropriate stages

## Data Structures

### Invoice Structure
```clarity
{
    seller: principal,
    buyer: principal,
    amount: uint,
    description: (string-ascii 256),
    status: uint,
    delivery-confirmed: bool,
    quality-verified: bool,
    created-at: uint,
    updated-at: uint
}
```

### Delivery Confirmation Structure
```clarity
{
    oracle: principal,
    confirmed: bool,
    timestamp: uint,
    tracking-info: (string-ascii 128)
}
```

### Quality Assurance Structure
```clarity
{
    oracle: principal,
    passed: bool,
    timestamp: uint,
    quality-score: uint,
    notes: (string-ascii 256)
}
```

## Security Notes

### Access Control
- **Contract Owner**: Only the deployer can authorize/revoke oracles
- **Oracles**: Must be explicitly authorized to submit verification data
- **Sellers**: Can create invoices and reject their own invoices
- **Buyers**: Can complete and reject invoices they are party to

### Best Practices

1. **Oracle Management**
   - Only authorize trusted oracle services
   - Regularly audit oracle authorizations
   - Use different oracle types for different verification needs

2. **Invoice Creation**
   - Validate buyer addresses before creating invoices
   - Use descriptive invoice descriptions
   - Ensure amount is correctly specified

3. **Verification Process**
   - Delivery confirmation must occur before quality assurance
   - Both verifications required before invoice completion
   - Verify oracle type matches verification purpose

4. **Data Immutability**
   - Once submitted, oracle data cannot be modified
   - Invoice status changes are permanent
   - All actions are recorded with block height timestamps

### Known Limitations

- Oracle data submissions are single-use (cannot be updated once submitted)
- No built-in dispute resolution mechanism
- No automatic payment processing (manual STX transfer required)
- String field length limits may restrict detailed descriptions

### Recommended Security Measures

1. Use multi-signature oracle services for critical verifications
2. Implement off-chain monitoring for oracle responses
3. Establish clear oracle service-level agreements
4. Regular security audits of oracle integrations
5. Implement additional payment escrow contract for automated settlements

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with clear description

## License

This project is licensed under the MIT License.

## Support

For issues, questions, or contributions, please open an issue on the GitHub repository.

## Acknowledgments

Built with Clarity on the Stacks blockchain for transparent, verifiable invoice management.
