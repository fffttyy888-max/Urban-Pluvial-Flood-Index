## Summary

This PR introduces a comprehensive parametric insurance system for urban pluvial flooding built on the Stacks blockchain. The system provides automated coverage for short-duration intense rainfall events and drainage exceedance, enabling rapid payouts based on verifiable weather data.

## Changes

### New Smart Contracts

#### 1. **qpe-oracle.clar** (211 lines)
Manages quantitative precipitation estimation (QPE) data from MRMS/NEXRAD weather radar systems.

**Key Features:**
- Stores and validates rainfall measurements at sub-hourly cadence
- Maintains temporal and spatial indexes for efficient data retrieval
- Implements access control for authorized data providers
- Tracks provider statistics and data provenance
- Calculates rainfall intensity (mm/hour) from precipitation readings

**Public Functions:**
- `submit-reading`: Submit precipitation data with location, duration, and timestamp
- `add-provider`: Authorize new data providers (owner only)
- `remove-provider`: Revoke provider authorization (owner only)

**Read-Only Functions:**
- `get-reading`: Retrieve precipitation reading by ID
- `get-latest-reading-for-location`: Get most recent data for coordinates
- `get-readings-by-timestamp`: Query readings by time
- `calculate-intensity`: Convert precipitation to intensity rate

---

#### 2. **runoff-thresholds.clar** (264 lines)
Defines critical rainfall thresholds that trigger insurance payouts through return-period mapping.

**Key Features:**
- Maps rainfall intensities to return periods (2, 5, 10, 25, 50, 100-year events)
- Covers rainfall durations from 5 to 60 minutes
- Maintains location-specific thresholds for different urban areas
- Validates threshold exceedance for payout determination
- Calculates exceedance factors for proportional claims

**Public Functions:**
- `register-location`: Add new urban location with drainage characteristics
- `set-threshold`: Define precipitation threshold for location/duration/return-period
- `set-design-standard`: Set baseline design standard for location
- `update-location-status`: Activate/deactivate location coverage

**Read-Only Functions:**
- `get-threshold`: Retrieve threshold value for parameters
- `exceeds-threshold`: Check if observed rainfall exceeds threshold
- `exceeds-design-standard`: Validate against location's design standard
- `calculate-exceedance-factor`: Compute how much threshold was exceeded

---

#### 3. **pluvial-payouts.clar** (322 lines)
Manages the insurance policy lifecycle and processes automated payouts when thresholds are exceeded.

**Key Features:**
- Policy purchase with customizable coverage amounts and durations
- Automated claim processing based on rainfall exceedance
- Insurance pool management with premium collection
- Multiple policy support per user
- Proportional payouts based on exceedance severity
- Configurable coverage tiers with risk-based pricing

**Public Functions:**
- `purchase-policy`: Buy parametric flood coverage for a location
- `submit-claim`: Process payout when rainfall exceeds thresholds
- `cancel-policy`: Terminate active policy
- `set-coverage-tier`: Configure pricing tiers (owner only)
- `deposit-to-pool`: Add funds to insurance pool (owner only)

**Read-Only Functions:**
- `get-policy`: Retrieve policy details by ID
- `get-user-policies`: List all policies for a user
- `is-policy-active`: Check if policy is currently valid
- `calculate-premium`: Compute premium for coverage parameters
- `calculate-payout`: Determine payout amount from exceedance

---

## Architecture

### Data Flow
1. **Weather Data Ingestion**: QPE Oracle receives and validates precipitation data from authorized providers
2. **Threshold Evaluation**: Runoff Thresholds contract determines if rainfall exceeds design standards
3. **Automated Claims**: Pluvial Payouts processes claims and distributes funds when thresholds are breached

### Key Design Decisions

**Parametric Approach**: Claims are triggered by objective weather data, not subjective damage assessment, enabling instant payouts without claims adjusters.

**No Cross-Contract Calls**: Each contract operates independently for maximum reliability and gas efficiency.

**Sub-Hourly Resolution**: Supports 5-60 minute duration windows to capture intense short-duration rainfall events typical of urban flash flooding.

**Flexible Thresholds**: Location-specific thresholds account for varying urban drainage capacities and flood risk profiles.

**Proportional Payouts**: Claims scale with exceedance severity, providing fair compensation proportional to event magnitude.

## Technical Details

### Contract Statistics
- **Total Lines of Code**: 797 lines across 3 contracts
- **Language**: Clarity (Stacks blockchain)
- **Validation**: All contracts pass `clarinet check` with 0 errors

### Data Types
- **Precipitation**: Stored in millimeters (uint)
- **Durations**: Minutes for weather data, blocks for policy periods
- **Locations**: Latitude/longitude in micro-degrees (int)
- **Amounts**: MicroSTX for premiums and payouts

### Coverage Tiers
- 1M µSTX coverage: 5 per 1000 blocks
- 5M µSTX coverage: 10 per 1000 blocks
- 10M µSTX coverage: 15 per 1000 blocks

## Testing

All contracts include generated TypeScript test scaffolds for unit testing with Clarinet.

**Recommended Test Coverage:**
- QPE Oracle: Data submission, provider authorization, intensity calculations
- Runoff Thresholds: Threshold setting, exceedance detection, location management
- Pluvial Payouts: Policy lifecycle, claim processing, premium calculations

## Benefits

✅ **Trustless**: Smart contracts eliminate need for claims adjusters  
✅ **Fast**: Automated payouts within minutes of threshold breach  
✅ **Transparent**: All rules and thresholds publicly verifiable on-chain  
✅ **Objective**: Based on verifiable weather radar data  
✅ **Accessible**: Lower overhead enables coverage for underserved markets

## Use Cases

- Homeowner protection against basement flooding
- Business interruption insurance for retail/restaurants
- Municipal risk transfer for drainage inadequacies
- Critical infrastructure protection in flood-prone areas

## Future Enhancements

- Integration with live MRMS/NEXRAD data feeds via oracles
- Multi-region threshold configurations
- Historical event backtesting framework
- Reinsurance pool management
- Dynamic premium adjustment based on claim history

## Deployment Readiness

✅ All contracts pass syntax validation  
✅ Comprehensive error handling implemented  
✅ Access controls for sensitive operations  
✅ No cross-contract dependencies  
✅ Gas-optimized data structures

---

**Note**: This is a demonstration/MVP implementation. Production deployment requires integration with licensed weather data providers, regulatory approval, comprehensive risk modeling, and third-party security audit.
