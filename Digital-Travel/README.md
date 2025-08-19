# Tourism Experience Management Platform Smart Contract

## Overview

The Tourism Experience Management Platform is a comprehensive decentralized smart contract built for the Stacks blockchain using Clarity language. This platform enables tourism operators to manage destinations, track visitor experiences, analyze tourism patterns, and maintain detailed analytics for data-driven decision making.

## Features

### Core Functionality
- **Destination Management**: Create and manage tourism destinations with capacity tracking
- **Visitor Experience Recording**: Track visitor stays, ratings, and reviews
- **Real-time Analytics**: Monitor occupancy, revenue, and performance metrics
- **Loyalty Program**: Point-based system rewarding visitor engagement
- **Comprehensive Reporting**: Daily, monthly, and overall performance analytics

### Key Capabilities
- Visitor registration and profile management
- Dynamic capacity management with real-time occupancy tracking
- Multi-tier loyalty program with verified visitor status
- Emergency operations for mass destination control
- Detailed financial tracking and revenue analytics

## Contract Architecture

### Data Structures

#### Tourism Destinations
- Destination metadata (name, category, location)
- Capacity and occupancy management
- Revenue and rating tracking
- Operational status control

#### Visitor Profiles
- Visit history and spending analytics
- Loyalty points accumulation
- Verification status
- Favorite destination categories

#### Visit Records
- Individual transaction logging
- Duration and rating tracking
- Optional written reviews
- Timestamp and financial data

#### Analytics Maps
- Daily performance metrics per destination
- Monthly aggregated analytics
- Real-time occupancy tracking

### Constants and Configuration

```clarity
max-destinations-tracked: 100
max-entry-fee-limit: 1,000,000
max-visit-duration-seconds: 86,400 (24 hours)
loyalty-points-high-rating: 10
loyalty-points-standard: 5
minimum-rating-threshold: 3
```

## Public Functions

### Administrative Functions

#### `create-tourism-destination`
Creates a new tourism destination (administrator only)
- **Parameters**: name, category, location, admission fee, maximum capacity
- **Returns**: New destination ID
- **Access**: Administrator only

#### `modify-destination-status`
Updates operational status of a destination
- **Parameters**: destination ID, new status (boolean)
- **Access**: Administrator only

#### `grant-visitor-verification`
Grants verified status to a visitor
- **Parameters**: visitor wallet address
- **Access**: Administrator only

#### Emergency Operations
- `emergency-deactivate-all-destinations`: Deactivates all destinations
- `emergency-reactivate-all-destinations`: Reactivates all destinations
- **Access**: Administrator only

### Visitor Functions

#### `record-visitor-experience`
Records a visitor's experience at a destination
- **Parameters**: destination ID, stay duration, rating (1-5), optional review
- **Returns**: Visit transaction ID
- **Features**: 
  - Automatic capacity checking
  - Loyalty points calculation
  - Revenue tracking
  - Analytics updates

#### `process-visitor-departure`
Processes visitor checkout, updating occupancy
- **Parameters**: destination ID
- **Returns**: Success confirmation

## Read-Only Functions

### Information Retrieval

#### `get-destination-details`
Retrieves complete destination information
- **Parameters**: destination ID
- **Returns**: Destination record or none

#### `get-visitor-profile-details`
Retrieves visitor profile information
- **Parameters**: visitor wallet address
- **Returns**: Visitor profile or none

#### `get-visit-transaction-details`
Retrieves specific visit transaction record
- **Parameters**: visit transaction ID
- **Returns**: Visit record or none

### Analytics Functions

#### `get-platform-statistics`
Returns comprehensive platform statistics
- Global visitor count
- Total destinations
- Total revenue
- Next available IDs

#### `calculate-occupancy-percentage`
Calculates current occupancy rate for a destination
- **Parameters**: destination ID
- **Returns**: Occupancy percentage (0-100)

#### `determine-visitor-loyalty-tier`
Determines visitor's loyalty tier based on accumulated points
- **Parameters**: visitor wallet address
- **Returns**: Tier string (bronze/silver/gold/platinum-member)

#### `compute-destination-popularity-index`
Calculates popularity score based on visits, ratings, and revenue
- **Parameters**: destination ID
- **Returns**: Popularity index score

#### `generate-destination-performance-report`
Creates comprehensive performance report for a destination
- **Parameters**: destination ID
- **Returns**: Detailed performance metrics

## Error Codes

```clarity
ERR-UNAUTHORIZED-ACCESS (u100)     - Access denied
ERR-INVALID-DESTINATION-DATA (u101) - Invalid destination data
ERR-INVALID-VISITOR-DATA (u102)     - Invalid visitor data
ERR-INVALID-RATING-VALUE (u103)     - Rating must be 1-5
ERR-RECORD-ALREADY-EXISTS (u104)    - Record already exists
ERR-RECORD-NOT-FOUND (u105)         - Record not found
ERR-INVALID-AMOUNT-VALUE (u106)     - Invalid amount value
ERR-INSUFFICIENT-CAPACITY (u107)    - Destination at capacity
```

## Usage Examples

### Creating a New Destination
```clarity
(contract-call? .tourism-platform create-tourism-destination 
  "Central Park Tours" 
  "Nature & Parks" 
  "New York, NY" 
  u25000  ; 250 STX admission fee
  u50     ; Maximum 50 visitors
)
```

### Recording a Visit Experience
```clarity
(contract-call? .tourism-platform record-visitor-experience 
  u1          ; Destination ID
  u7200       ; 2 hours stay (7200 seconds)
  u4          ; 4-star rating
  (some "Great experience, well organized tour!")
)
```

### Checking Destination Status
```clarity
(contract-call? .tourism-platform get-destination-details u1)
```

## Loyalty Program

The platform includes a comprehensive loyalty program:

- **Standard Rating (1-3)**: 5 loyalty points
- **High Rating (4-5)**: 10 loyalty points

### Loyalty Tiers
- **Bronze**: 0-19 points
- **Silver**: 20-49 points
- **Gold**: 50-99 points
- **Platinum**: 100+ points

## Analytics and Reporting

### Daily Metrics
- Visitor count per destination
- Revenue tracking
- Average stay duration
- Average experience rating

### Monthly Analytics
- Aggregated visitor totals
- Monthly revenue summaries
- Peak activity day identification
- Rating averages

### Real-time Data
- Current occupancy levels
- Live capacity utilization
- Instant revenue updates
- Dynamic popularity indexing

## Security Features

- Administrator-only functions for critical operations
- Input validation on all user inputs
- Capacity overflow prevention
- Safe mathematical operations with zero-division protection
- Emergency shutdown capabilities

## Technical Requirements

- **Blockchain**: Stacks blockchain
- **Language**: Clarity smart contract language
- **Dependencies**: None (pure Clarity implementation)

## Deployment Notes

1. The contract administrator is set to the deploying wallet address
2. All tracking lists and counters are initialized to zero
3. Maximum destination limit is set to 100 destinations
4. Block height is used for timestamp calculations