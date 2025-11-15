# Insurance Telematics Consulting

Smart contract system that enables usage-based insurance programs. This platform manages device selection, enrollment, telematics data recording, and dynamic pricing based on driving behavior.

## System Features

- **Program Creation**: Setup usage-based insurance programs with device types and base pricing
- **Participant Enrollment**: Enable drivers to join telematics programs
- **Telemetry Recording**: Track driving miles, safe driving events, and risk events
- **Dynamic Pricing**: Calculate personalized discounts based on safe driving ratio
- **Pricing Management**: Update discount percentages as program parameters change

## How It Works

Insurance operators create programs specifying device types and initial discount structures. Participants enroll and record their driving telemetry. The contract calculates individual discounts based on the ratio of safe events to total miles driven, enabling truly usage-based pricing.

## Technical Design

Implemented with composite keys for efficient participant data storage indexed by program and principal. Pricing models stored separately for easy updates without modifying participant records.

## Public Functions

- `create-program` - Initialize new telematics insurance program
- `enroll-participant` - Add driver to program
- `record-telemetry` - Log driving miles and safety events
- `calculate-discount` - Compute personalized discount rate
- `update-pricing` - Adjust program discount parameters

## Read-Only Functions

- `get-program` - Retrieve program details
- `get-pricing` - Query program pricing model
- `get-participant-data` - Access driver's telemetry history
- `get-active-programs` - Count active programs
