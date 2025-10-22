# MicroMove

A comprehensive smart contract system for tracking and analyzing urban mobility metrics on the Stacks blockchain. MicroMove provides synthetic tracking of e-scooters, bike-shares, and last-mile transportation solutions, enabling data-driven insights into urban mobility patterns.

## Overview

MicroMove is a Clarity smart contract that enables decentralized tracking and management of urban mobility services. The system records vehicle deployments, trip data, and usage statistics across different geographic zones and operators, creating a transparent and immutable record of urban transportation patterns.

## Features

- **Operator Management**: Register and manage mobility service operators with on-chain credentials
- **Geographic Zone Tracking**: Define and monitor transportation activity across multiple urban zones
- **Vehicle Registry**: Track individual vehicles (e-scooters, bikes, e-bikes) with detailed status information
- **Trip Recording**: Immutable record of transportation usage including distance, duration, and timestamps
- **Statistical Analytics**: Aggregated metrics per zone and vehicle type for data analysis
- **Access Control**: Owner-managed zones and operator-level permissions for data submission
- **Multi-Vehicle Support**: Support for e-scooters, standard bikes, e-bikes, and other vehicle types
- **Real-time Status**: Track vehicle availability, maintenance status, and usage patterns

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Data Structures

The contract maintains the following key data structures:

- **Operators**: Registered mobility service providers with activity statistics
- **Zones**: Geographic areas for tracking transportation metrics
- **Vehicles**: Individual vehicle registry with type, status, and usage data
- **Trips**: Complete trip records with distance, duration, and metadata
- **Zone Statistics**: Aggregated metrics by zone and vehicle type

### Vehicle Types

- Type 1: E-Scooter
- Type 2: Bike
- Type 3: E-Bike
- Type 4: Other

### Vehicle Status Values

- `available`: Ready for use
- `in-use`: Currently in a trip
- `maintenance`: Under repair or service
- `retired`: Removed from active fleet

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MicroMove
```

2. Navigate to the contract directory:
```bash
cd MicroMove_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register as an Operator

```clarity
(contract-call? .MicroMove register-operator "CityScooters")
```

### Create a Geographic Zone (Owner Only)

```clarity
(contract-call? .MicroMove create-zone u1 "Downtown District")
```

### Register a Vehicle

```clarity
;; Register an e-scooter (type 1) in zone 1
(contract-call? .MicroMove register-vehicle u100 u1 u1)
```

### Record a Trip

```clarity
;; Record trip: trip-id, vehicle-id, distance (meters), duration (seconds), zone-id
(contract-call? .MicroMove record-trip u1 u100 u2500 u600 u1)
```

### Update Vehicle Status

```clarity
(contract-call? .MicroMove update-vehicle-status u100 "maintenance")
```

### Query Data

```clarity
;; Get operator information
(contract-call? .MicroMove get-operator 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get vehicle details
(contract-call? .MicroMove get-vehicle u100)

;; Get trip information
(contract-call? .MicroMove get-trip u1)

;; Get zone statistics for e-scooters
(contract-call? .MicroMove get-zone-stats u1 u1)

;; Get total metrics
(contract-call? .MicroMove get-total-operators)
(contract-call? .MicroMove get-total-zones)
(contract-call? .MicroMove get-total-vehicles)
(contract-call? .MicroMove get-total-trips)
```

## Contract Functions Documentation

### Public Functions

#### register-operator
```clarity
(define-public (register-operator (name (string-ascii 50))))
```
Registers a new mobility operator. Can only be called once per principal.

**Parameters:**
- `name`: Operator name (max 50 characters)

**Returns:** `(ok true)` on success

**Errors:**
- `u103`: Operator already exists

---

#### create-zone
```clarity
(define-public (create-zone (zone-id uint) (name (string-ascii 50))))
```
Creates a new geographic zone for tracking. Owner-only function.

**Parameters:**
- `zone-id`: Unique zone identifier
- `name`: Zone name (max 50 characters)

**Returns:** `(ok true)` on success

**Errors:**
- `u100`: Not contract owner
- `u103`: Zone already exists

---

#### register-vehicle
```clarity
(define-public (register-vehicle (vehicle-id uint) (vehicle-type uint) (zone-id uint)))
```
Registers a new vehicle in the system. Only active operators can register vehicles.

**Parameters:**
- `vehicle-id`: Unique vehicle identifier
- `vehicle-type`: Vehicle type (1=e-scooter, 2=bike, 3=e-bike, 4=other)
- `zone-id`: Initial deployment zone

**Returns:** `(ok true)` on success

**Errors:**
- `u101`: Zone not found
- `u102`: Invalid vehicle type
- `u103`: Vehicle already exists
- `u104`: Operator not authorized

---

#### record-trip
```clarity
(define-public (record-trip (trip-id uint) (vehicle-id uint) (distance uint) (duration uint) (zone-id uint)))
```
Records a completed trip. Only the vehicle's operator can record trips.

**Parameters:**
- `trip-id`: Unique trip identifier
- `vehicle-id`: Vehicle used for the trip
- `distance`: Trip distance in meters (must be > 0)
- `duration`: Trip duration in seconds (must be > 0)
- `zone-id`: Zone where trip occurred

**Returns:** `(ok true)` on success

**Errors:**
- `u101`: Vehicle or zone not found
- `u102`: Invalid distance or duration
- `u103`: Trip ID already exists
- `u104`: Unauthorized operator

---

#### update-vehicle-status
```clarity
(define-public (update-vehicle-status (vehicle-id uint) (new-status (string-ascii 20))))
```
Updates a vehicle's operational status. Only the vehicle's operator can update status.

**Parameters:**
- `vehicle-id`: Vehicle to update
- `new-status`: New status string (e.g., "available", "in-use", "maintenance", "retired")

**Returns:** `(ok true)` on success

**Errors:**
- `u101`: Vehicle not found
- `u104`: Unauthorized operator

---

#### deactivate-operator
```clarity
(define-public (deactivate-operator (operator principal)))
```
Deactivates an operator. Owner-only function.

**Parameters:**
- `operator`: Principal address of operator to deactivate

**Returns:** `(ok true)` on success

**Errors:**
- `u100`: Not contract owner
- `u101`: Operator not found

---

### Read-Only Functions

#### get-operator
```clarity
(define-read-only (get-operator (operator principal)))
```
Returns operator information including name, registration time, status, and statistics.

---

#### get-zone
```clarity
(define-read-only (get-zone (zone-id uint)))
```
Returns zone information including name, creator, status, and statistics.

---

#### get-vehicle
```clarity
(define-read-only (get-vehicle (vehicle-id uint)))
```
Returns vehicle details including operator, type, zone, status, and usage statistics.

---

#### get-trip
```clarity
(define-read-only (get-trip (trip-id uint)))
```
Returns trip details including vehicle, operator, zone, distance, duration, and timestamp.

---

#### get-zone-stats
```clarity
(define-read-only (get-zone-stats (zone-id uint) (vehicle-type uint)))
```
Returns aggregated statistics for a specific vehicle type in a zone.

---

#### get-total-operators
```clarity
(define-read-only (get-total-operators))
```
Returns the total number of registered operators.

---

#### get-total-zones
```clarity
(define-read-only (get-total-zones))
```
Returns the total number of zones created.

---

#### get-total-vehicles
```clarity
(define-read-only (get-total-vehicles))
```
Returns the total number of registered vehicles.

---

#### get-total-trips
```clarity
(define-read-only (get-total-trips))
```
Returns the total number of recorded trips.

---

#### is-contract-owner
```clarity
(define-read-only (is-contract-owner (caller principal)))
```
Checks if the provided principal is the contract owner.

---

## Deployment Guide

### Development Network (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .MicroMove register-operator "TestOperator")
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and audit the contract code thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

4. Verify contract on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Steps

1. Verify contract owner address
2. Create initial geographic zones
3. Register authorized operators
4. Document contract address for integration

## Security Notes

### Access Control

- **Contract Owner**: The deploying address has exclusive rights to create zones and deactivate operators
- **Operator Authorization**: Only registered and active operators can register vehicles and record trips
- **Vehicle Ownership**: Only the vehicle's operator can update its status or record trips

### Best Practices

1. **Operator Registration**: Operators should register immediately after contract deployment to prevent address squatting
2. **Zone Management**: Carefully plan zone IDs as they cannot be reused once created
3. **Vehicle IDs**: Use a consistent vehicle ID scheme to prevent collisions
4. **Trip IDs**: Ensure trip IDs are unique across all operators to avoid conflicts
5. **Data Validation**: The contract validates distance and duration parameters; ensure client-side validation matches
6. **Status Updates**: Use consistent status strings to enable proper filtering and analytics

### Known Limitations

1. **No Vehicle Transfer**: Vehicles cannot be transferred between operators
2. **No Zone Deletion**: Zones cannot be deleted, only deactivated
3. **Immutable Trips**: Trip records cannot be modified or deleted once created
4. **Fixed Vehicle Types**: Vehicle types are predefined and cannot be extended without contract upgrade
5. **No Authorization Revocation**: Once registered, operators can only be deactivated, not removed

### Security Considerations

- Contract owner private key must be secured with appropriate key management practices
- Consider using a multi-sig wallet for owner address on mainnet deployments
- Implement off-chain validation for data integrity before submitting transactions
- Monitor for unusual activity patterns that might indicate misuse
- Regular audits of operator activity and data submission patterns recommended

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation requires contract owner privileges |
| u101 | err-not-found | Requested resource does not exist |
| u102 | err-invalid-params | Invalid parameters provided |
| u103 | err-already-exists | Resource with this ID already exists |
| u104 | err-unauthorized | Caller not authorized for this operation |

## Data Analytics

The contract provides comprehensive data for urban mobility analysis:

- **Operator Performance**: Total vehicles and trips per operator
- **Zone Activity**: Vehicle deployments and trip counts per zone
- **Vehicle Utilization**: Individual vehicle trip counts and distances
- **Vehicle Type Trends**: Zone statistics broken down by vehicle type
- **Temporal Patterns**: Block height timestamps for trend analysis

## Contributing

Contributions are welcome. Please ensure:

1. All Clarity code follows best practices
2. New features include appropriate tests
3. Documentation is updated for any interface changes
4. Security implications are carefully considered

## License

This project is provided as-is for urban mobility tracking purposes. Please review the license file for specific terms and conditions.

## Support

For issues, questions, or contributions, please refer to the project's issue tracker or documentation repository.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language, enabling transparent and decentralized urban mobility tracking.
