# Tax Rebate Automation Smart Contract

## Overview

This smart contract provides a comprehensive system for automated tax rebate processing and distribution on the Stacks blockchain. It enables tax authorities to register taxpayers, calculate rebates based on income brackets, and distribute payments automatically while maintaining security and transparency.

## Features

- **Automated Rebate Calculation**: Calculates rebates based on predefined tax brackets and income levels
- **Taxpayer Management**: Register and update taxpayer information with income and tax paid data
- **Multi-bracket System**: Supports up to 10 configurable tax brackets with different rebate percentages
- **Claim Management**: Tracks rebate claims with expiration dates and prevents double-claiming
- **Administrative Controls**: Role-based access control with owner and admin permissions
- **Emergency Controls**: Emergency pause functionality for contract operations
- **Fund Management**: Add and withdraw funds from the rebate pool
- **Bulk Processing**: Process multiple taxpayer rebates in a single transaction

## Constants and Limits

- **Tax Years**: 2020-2030
- **Maximum Rebate Percentage**: 50%
- **Maximum Income**: 100,000,000 STX
- **Rebate Validity Period**: ~1 year (5,256,000 blocks)
- **Tax Brackets**: 1-10 bracket IDs supported
- **Bulk Processing**: Up to 50 taxpayers per batch

## Default Tax Brackets

| Bracket | Income Range (STX) | Rebate Percentage |
|---------|-------------------|-------------------|
| 1 | 0 - 50,000 | 10% |
| 2 | 50,001 - 100,000 | 15% |
| 3 | 100,001 - 250,000 | 20% |
| 4 | 250,001 - 500,000 | 25% |
| 5 | 500,001+ | 30% |

## Core Functions

### Administrative Functions

#### `add-admin (admin principal)`
Adds a new administrator to the contract (Owner only).

#### `remove-admin (admin principal)`
Removes an administrator from the contract (Owner only).

#### `toggle-emergency-pause`
Toggles the emergency pause state (Admin only).

#### `set-current-tax-year (year uint)`
Updates the current tax year for processing (Admin only).

### Tax Bracket Management

#### `set-tax-bracket (bracket-id uint) (min-income uint) (max-income uint) (rebate-percentage uint)`
Creates or updates a tax bracket with specified parameters (Admin only).

Parameters:
- `bracket-id`: Unique identifier (1-10)
- `min-income`: Minimum income for bracket
- `max-income`: Maximum income for bracket
- `rebate-percentage`: Rebate percentage (0-50%)

#### `deactivate-tax-bracket (bracket-id uint)`
Deactivates a specific tax bracket (Admin only).

### Taxpayer Management

#### `register-taxpayer (taxpayer principal) (annual-income uint) (tax-paid uint)`
Registers a new taxpayer with income and tax information (Admin only).

#### `update-taxpayer-info (taxpayer principal) (annual-income uint) (tax-paid uint)`
Updates existing taxpayer information (Admin only).

### Rebate Processing

#### `process-rebate (taxpayer principal) (tax-year uint)`
Processes a rebate claim for a specific taxpayer and tax year (Admin only).

#### `distribute-rebate (taxpayer principal) (tax-year uint)`
Distributes an approved rebate to the taxpayer (Admin or Taxpayer).

#### `bulk-process-rebates (taxpayers-list (list 50 principal)) (tax-year uint)`
Processes rebates for multiple taxpayers in a single transaction (Admin only).

### Fund Management

#### `add-funds (amount uint)`
Adds funds to the rebate pool (Admin only).

#### `withdraw-funds (amount uint)`
Withdraws funds from the contract balance (Owner only).

## Query Functions

### `get-taxpayer-info (taxpayer principal)`
Returns taxpayer information including income, tax paid, and eligibility status.

### `get-rebate-claim (taxpayer principal) (tax-year uint)`
Returns rebate claim details for a specific taxpayer and tax year.

### `get-tax-bracket (bracket-id uint)`
Returns tax bracket configuration details.

### `get-contract-stats`
Returns contract statistics including balances and total distributions.

### `estimate-rebate (taxpayer principal)`
Estimates the rebate amount for a registered taxpayer.

### `check-eligibility (taxpayer principal) (tax-year uint)`
Checks if a taxpayer is eligible for a rebate in a specific tax year.

### `is-claim-expired (taxpayer principal) (tax-year uint)`
Checks if a rebate claim has expired.

### `get-blocks-until-expiry (taxpayer principal) (tax-year uint)`
Returns the number of blocks until a claim expires.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR_UNAUTHORIZED | Caller lacks required permissions |
| 101 | ERR_INVALID_AMOUNT | Invalid amount provided |
| 102 | ERR_INSUFFICIENT_BALANCE | Insufficient contract balance |
| 103 | ERR_ALREADY_CLAIMED | Rebate already claimed |
| 104 | ERR_NOT_ELIGIBLE | Taxpayer not eligible |
| 105 | ERR_INVALID_TAX_YEAR | Invalid tax year |
| 106 | ERR_REBATE_EXPIRED | Rebate claim expired |
| 107 | ERR_INVALID_PERCENTAGE | Invalid percentage value |
| 108 | ERR_CALCULATION_OVERFLOW | Calculation overflow error |
| 109 | ERR_INVALID_INCOME | Invalid income amount |
| 110 | ERR_TAXPAYER_NOT_FOUND | Taxpayer not registered |
| 111 | ERR_INVALID_PRINCIPAL | Invalid principal address |
| 112 | ERR_INVALID_BRACKET_ID | Invalid bracket identifier |

## Security Features

- **Role-based Access Control**: Owner and admin roles with different permissions
- **Input Validation**: Comprehensive validation for all parameters
- **Emergency Pause**: Ability to halt operations in case of emergency
- **Expiration Management**: Automatic expiration of unclaimed rebates
- **Double-claim Prevention**: Prevents duplicate claims for the same tax year
- **Balance Checks**: Ensures sufficient funds before processing distributions