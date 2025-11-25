# TutorChain

A decentralized peer-to-peer learning platform built on the Stacks blockchain, connecting students with tutors for educational sessions through a trustless, transparent marketplace.

## Overview

TutorChain enables students to post learning requests and tutors to submit proposals, creating a decentralized educational marketplace. The platform handles payment escrow, session management, and tutor ratings entirely on-chain, ensuring transparency and trust between parties.

## Key Features

- **Decentralized Session Marketplace**: Students post learning requests with locked payments; tutors submit competitive proposals
- **Escrow Payment System**: Funds are securely locked in the smart contract until session completion
- **Tutor Profiles & Ratings**: Comprehensive tutor profiles with expertise areas, ratings, and session history
- **Session Lifecycle Management**: Complete workflow from session creation to payment distribution
- **Platform Commission**: Sustainable 8% platform fee (adjustable up to 20%)
- **Trustless Transactions**: No intermediaries needed; smart contract handles all logic and payments

## How It Works

### For Students

1. **Create a Learning Session**
   - Post a session request with subject, topic, details, and payment amount
   - Payment is locked in escrow upon creation
   - Session becomes available for tutor proposals

2. **Review Proposals**
   - Tutors submit proposals with their fee and introduction
   - Review tutor profiles, ratings, and expertise

3. **Book a Tutor**
   - Select your preferred tutor
   - Session status changes to "booked"

4. **Complete Session**
   - Tutor marks session as ongoing when started
   - Tutor marks session as finished upon completion

5. **Distribute Payment**
   - Release payment to tutor after successful session
   - Rate the tutor to help future students

### For Tutors

1. **Register as a Tutor**
   - Create profile with display name and expertise
   - Build your reputation through completed sessions

2. **Submit Proposals**
   - Browse available learning sessions
   - Submit proposals with your fee and introduction

3. **Conduct Sessions**
   - Mark session as ongoing when you begin
   - Mark as finished when completed

4. **Receive Payment**
   - Student releases payment upon satisfaction
   - Earnings automatically transferred minus platform commission

## Session States

Sessions progress through the following states:

- **Available (1)**: Open for tutor proposals
- **Booked (2)**: Tutor selected, awaiting session start
- **Ongoing (3)**: Session in progress
- **Finished (4)**: Session completed, pending payment
- **Withdrawn (5)**: Cancelled by student before booking
- **Under Review (6)**: Reserved for future dispute resolution

## Smart Contract Functions

### Student Functions

#### `create-learning-session`
Create a new learning session request
```clarity
(create-learning-session 
  (subject (string-ascii 100))
  (details (string-ascii 500))
  (topic (string-ascii 50))
  (payment uint))
```

#### `book-tutor`
Select a tutor from submitted proposals
```clarity
(book-tutor (session-id uint) (tutor principal))
```

#### `distribute-payment`
Release payment to tutor after session completion
```clarity
(distribute-payment (session-id uint))
```

#### `withdraw-session`
Cancel session and receive refund (only before booking)
```clarity
(withdraw-session (session-id uint))
```

#### `rate-tutor`
Rate tutor after session (1-5 stars)
```clarity
(rate-tutor (tutor principal) (score uint))
```

### Tutor Functions

#### `register-tutor`
Create tutor profile
```clarity
(register-tutor
  (display-name (string-ascii 50))
  (expertise (string-ascii 200)))
```

#### `submit-proposal`
Submit teaching proposal for a session
```clarity
(submit-proposal
  (session-id uint)
  (proposed-fee uint)
  (introduction (string-ascii 300)))
```

#### `begin-session`
Mark session as ongoing
```clarity
(begin-session (session-id uint))
```

#### `finish-session`
Mark session as completed
```clarity
(finish-session (session-id uint))
```

### Read-Only Functions

- `get-learning-session`: Retrieve session details
- `get-tutor-profile`: View tutor information
- `get-proposal`: View specific proposal
- `get-locked-payment`: Check escrowed amount
- `get-commission-rate`: View current platform fee
- `get-session-counter`: Get total sessions created

### Admin Functions

#### `set-commission-rate`
Update platform commission (owner only, max 20%)
```clarity
(set-commission-rate (new-rate uint))
```

## Payment Flow

1. **Student posts session**: Payment locked in contract
2. **Tutor completes session**: Status set to "finished"
3. **Student releases payment**: 
   - Platform commission (8%) sent to contract owner
   - Remaining funds (92%) sent to tutor
   - Tutor's session count incremented

## Error Codes

- `u100`: Owner-only function
- `u101`: Resource not found
- `u102`: Unauthorized action
- `u103`: Resource already exists
- `u104`: Invalid status for operation
- `u105`: Insufficient funds
- `u106`: Invalid amount

## Security Features

- **Escrow Protection**: Payments locked until session completion
- **Role-Based Access**: Functions restricted to appropriate parties
- **Status Validation**: State machine prevents invalid transitions
- **Refund Mechanism**: Students can withdraw before tutor booking

## Technical Details

- **Language**: Clarity (Stacks blockchain)
- **Storage**: On-chain data maps for sessions, profiles, and proposals
- **Payments**: Native STX token transfers
- **Default Commission**: 8% (configurable)

## Future Enhancements

Potential improvements for future versions:

- Dispute resolution mechanism (utilizing status-under-review)
- Multi-session packages
- Advanced tutor search and filtering
- Session scheduling functionality
- Reputation decay for inactive tutors
- Student reviews and feedback storage

## Getting Started

### Prerequisites
- Stacks wallet
- STX tokens for payments and gas fees
- Clarity development environment (for testing)

### Deployment
Deploy the contract to Stacks blockchain using Clarinet or Hiro Platform.

### Interaction
Interact with the contract through:
- Stacks CLI
- Web3 dApp interface
- Hiro Wallet integration

## Contributing

This is an open educational project. Contributions, suggestions, and improvements are welcome.