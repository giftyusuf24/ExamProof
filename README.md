
ExamProof is a blockchain-based smart contract system designed to prevent exam fraud by providing immutable, verifiable proof of exam administration, submission, and grading. The system ensures transparency, prevents tampering, and creates an auditable trail of all exam-related activities.

## Core Features

### 1. Exam Management
- Create and register exams with unique identifiers
- Set exam parameters (duration, passing score, maximum attempts)
- Control exam availability and status
- Lock exams to prevent modifications after publication

### 2. Student Registration
- Register students for specific exams
- Track registration timestamps
- Manage student eligibility
- Prevent duplicate registrations

### 3. Exam Submission
- Record exam submissions on-chain
- Timestamp all submissions
- Verify submission authenticity
- Prevent late submissions
- Track submission attempts

### 4. Grading System
- Authorized graders can score exams
- Immutable grade records
- Grade verification and validation
- Pass/fail determination based on exam criteria

### 5. Certificate Issuance
- Issue verifiable certificates for passing grades
- On-chain certificate verification
- Tamper-proof credential system
- Permanent certificate records

### 6. Anti-Fraud Features
- Immutable audit trail
- Time-locked submissions
- Authorized grader verification
- Multiple integrity checks
- Transparent grade verification

## Smart Contract Architecture

The ExamProof contract implements:
- **Data Maps**: Store exams, registrations, submissions, grades, and certificates
- **Access Control**: Role-based permissions for admins and graders
- **Validation Logic**: Comprehensive checks for all operations
- **Query Functions**: Public read functions for verification

## Use Cases

1. **Educational Institutions**: Verify student exam submissions and grades
2. **Online Learning Platforms**: Provide tamper-proof certification
3. **Professional Certifications**: Issue verifiable credentials
4. **Remote Proctoring**: Create auditable exam records
5. **Academic Integrity**: Prevent grade manipulation and fraud

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
cd ExamProof
clarinet check
```

### Running Tests

```bash
clarinet test
```

## Contract Functions

### Administrative Functions
- `create-exam`: Create a new exam with parameters
- `update-exam-status`: Activate or deactivate exams
- `add-grader`: Authorize graders for specific exams

### Student Functions
- `register-for-exam`: Register to take an exam
- `submit-exam`: Submit exam answers with hash

### Grading Functions
- `submit-grade`: Record exam score (graders only)
- `issue-certificate`: Issue certificate for passing grades

### Query Functions
- `get-exam`: Retrieve exam details
- `get-registration`: Check student registration
- `get-submission`: Verify exam submission
- `get-grade`: Check exam grade
- `get-certificate`: Verify certificate authenticity

## Security Features

- **Immutability**: All records are permanent and tamper-proof
- **Timestamp Verification**: All actions are timestamped
- **Access Control**: Role-based permissions prevent unauthorized access
- **Data Integrity**: Cryptographic hashes verify submission authenticity
- **Audit Trail**: Complete history of all exam-related activities

## Project Structure

```
ExamProof/
├── contracts/
│   └── exam-proof.clar
├── tests/
│   └── exam-proof.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-title.txt
│   ├── pr-description.md
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## License

MIT License

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting.
