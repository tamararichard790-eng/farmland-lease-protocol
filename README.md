## Overview

This protocol enables landowners to list their agricultural properties for seasonal leasing while farmers can browse, rent, and manage their farmland agreements through smart contracts. The system handles security deposits, rental payments, lease terms, and automated enforcement of seasonal agreements.

## Core Features

### For Landowners
- Register farmland parcels with detailed specifications (size, location, soil type)
- Set rental rates per season and required security deposits
- Define seasonal availability windows
- Approve or reject lease applications
- Receive rental payments automatically
- Track lease history and tenant performance

### For Farmers/Tenants
- Browse available farmland listings
- Submit lease applications with security deposits
- Make scheduled rental payments
- Renew leases for consecutive seasons
- Receive security deposit refunds upon lease completion
- Maintain rental history on-chain

### Automated Enforcement
- Season-based lease expiration
- Security deposit locking and release
- Payment scheduling and verification
- Lease status tracking (pending, active, completed, terminated)
- Dispute flags for conflict resolution

## Technical Specifications

### Data Structures

**Land Parcels**: Comprehensive property information including acreage, coordinates, soil classification, and rental terms

**Lease Agreements**: Full lease lifecycle management from application to completion with payment tracking

**Payment Records**: Transparent history of all financial transactions

### Security Features

- Owner-only controls for land management
- Tenant-verified payment processing
- Security deposit escrow mechanism
- Prevention of double-booking
- Immutable lease terms once active

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js environment

### Installation

```bash
git clone <repository-url>
cd farmland-lease-protocol
npm install
```

### Testing

```bash
clarinet check
clarinet test
```

### Deployment

```bash
clarinet console
clarinet deploy
```

## Usage Examples

### Register Farmland
Landowners register their property with rental terms and seasonal availability.

### Apply for Lease
Farmers submit applications including security deposit and desired lease duration.

### Activate Lease
Once approved, lease becomes active and rental payment schedule begins.

### Complete Lease
Upon successful completion, security deposits are returned and lease history is recorded.

## Contract Functions

### Public Functions
- `register-land` - Add new farmland to the marketplace
- `update-land-status` - Modify availability and terms
- `apply-for-lease` - Submit rental application
- `approve-lease` - Landowner accepts tenant
- `reject-lease` - Landowner declines application
- `make-rental-payment` - Process scheduled payments
- `complete-lease` - Finalize agreement and release deposits
- `terminate-lease` - Early termination with penalty handling
- `renew-lease` - Extend for additional seasons

### Read-Only Functions
- `get-land-details` - Retrieve property information
- `get-lease-details` - View agreement specifics
- `get-available-lands` - List open properties
- `get-tenant-leases` - View farmer's active rentals
- `get-owner-lands` - View landowner's properties

## Economic Model

### Fee Structure
- Security deposits: Defined per property (typically 1-2x monthly rental)
- Rental rates: Set by landowners (STX per season)
- Early termination: Forfeit security deposit
- Platform fees: Optional future enhancement

### Payment Flow
1. Tenant deposits security amount when applying
2. First rental payment due upon lease activation
3. Subsequent payments processed per schedule
4. Security deposit returned on successful completion
5. Penalties deducted from deposit for violations

## Seasonal Management

The protocol operates on seasonal cycles (Spring, Summer, Fall, Winter) allowing flexible agricultural planning. Leases are tied to specific seasons and automatically track expiration dates.

## Future Enhancements

- Multi-season bulk leasing
- Yield-sharing arrangements
- Equipment rental integration
- Crop insurance coupling
- DAO governance for disputes
- Reputation scoring system

## License

MIT License

## Support

For questions and support, please open an issue in the repository.
